extends SceneTree
# Offline masters. One BC5 stores independent optical slopes, the other
# the finish and depth of follicles. Both textures are linear data.
const WIDTH=2048
const PIXELS=WIDTH*WIDTH
const PLATE=Vector2i(WIDTH,WIDTH)
var out=OS.get_environment("NORTH_QA_PROOF")
var checks=0
var failures=0

func test(value,note):
	checks+=1
	if not value:failures+=1
	print("PASS " if value else "FAIL ",note)
	return value

func level(image,i):
	var lo=image.get_mipmap_offset(i)
	var hi=image.get_mipmap_offset(i+1)
	return Image.create_from_data(PLATE.x>>i,PLATE.y>>i,false,image.get_format(),image.get_data().slice(lo,hi))

func band(seed_:int,frequency:float,flow:float,cell=false,edges=false)->PackedByteArray:
	var noise=FastNoiseLite.new()
	noise.seed=seed_
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=frequency
	noise.fractal_type=FastNoiseLite.FRACTAL_FBM
	noise.fractal_gain=.414
	noise.fractal_octaves=3
	if cell:
		noise.noise_type=FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB if edges else FastNoiseLite.RETURN_DISTANCE
		noise.cellular_distance_function=FastNoiseLite.DISTANCE_EUCLIDEAN
		noise.fractal_type=FastNoiseLite.FRACTAL_NONE
	noise.domain_warp_enabled=true
	noise.domain_warp_amplitude=flow
	noise.domain_warp_frequency=.04636
	noise.domain_warp_fractal_octaves=2
	var image=noise.get_seamless_image(WIDTH,WIDTH,false,false,.126)
	test(image.get_format()==Image.FORMAT_L8 and image.get_data_size()==PIXELS,"seamless plate "+str(seed_))
	return image.get_data()

func impression():
	var freckles=band(15487,.0184,11.1)
	var grit=band(2069,.2917,2.27)
	var cavities=band(4793,.1731,3.693,true)
	var lines=band(1789,.1062,3.795,true,true)
	var ridge=PackedFloat32Array()
	var slope=PackedByteArray()
	var profile=PackedByteArray()
	ridge.resize(PIXELS);slope.resize(PIXELS*2);profile.resize(PIXELS*2)
	var n=0
	for i in PIXELS:
		var broad=freckles[i]/255.
		var coarseness=grit[i]/255.
		var gap=cavities[i]/255.
		var pit=(1.-smoothstep(.019,.237,gap))*smoothstep(.124,.637,broad)
		var edge=(1.-smoothstep(.003,.129,lines[i]/255.))*(.363+.575*coarseness)
		var lip=(1.-smoothstep(.007,.119,absf(gap-.226)))*smoothstep(.231,.672,broad)
		ridge[i]=.148*broad+.089*coarseness-.143*pit-.091*edge+.039*lip
		profile[i*2]=clampi(roundi(128.+(broad-.5)*145.+(coarseness-.5)*43.+18.*edge),0,255)
		profile[i*2+1]=clampi(roundi(60.*pit+24.*edge+19.*(1.-coarseness)),0,255)
		if pit>.331:n+=1
	test(n>PIXELS*.014 and n<PIXELS*.171,"localized follicles "+str(n))
	for j in WIDTH:
		var prev=((j-1)&(WIDTH-1))*WIDTH
		var next=((j+1)&(WIDTH-1))*WIDTH
		for x in WIDTH:
			var i=j*WIDTH+x
			var nx=ridge[j*WIDTH+((x-1)&(WIDTH-1))]-ridge[j*WIDTH+((x+1)&(WIDTH-1))]
			var ny=ridge[next+x]-ridge[prev+x]
			slope[i*2]=clampi(roundi(127.5+nx*265.),0,255)
			slope[i*2+1]=clampi(roundi(127.5+ny*265.),0,255)
	return {"cutis":slope,"cutis_finish":profile}

func pack(key:String,bytes:PackedByteArray):
	var original=Image.create_from_data(WIDTH,WIDTH,false,Image.FORMAT_RG8,bytes)
	test(original.generate_mipmaps()==OK,"raw mip chain")
	var dds=original.duplicate()
	test(dds.compress(Image.COMPRESS_S3TC,Image.COMPRESS_SOURCE_NORMAL)==OK,"BC5")
	var target=Image.new()
	if not test(target.load_dds_from_buffer(dds.save_dds_to_buffer())==OK and target.get_format()==Image.FORMAT_RGTC_RG and target.get_mipmap_count()==11 and target.decompress()==OK,"reload microdetail"):quit(1);return
	for m in range(5):
		var a=level(original,m)
		var b=level(target,m)
		var energy=Vector2.ZERO
		var bias=Vector2.ZERO
		var n=0
		for j in range(0,a.get_width(),maxi(1,7>>m)):
			for x in range(0,a.get_height(),maxi(1,7>>m)):
				var color=b.get_pixel(x,j)
				var d=a.get_pixel(x,j)-color
				energy+=Vector2(d.r*d.r,d.g*d.g)
				bias+=Vector2(color.r-.5,color.g-.5)
				n+=1
		for channel in 2:energy[channel]=sqrt(energy[channel]/n)*255.
		print(key," LEVEL ",m," RMS ",energy," slope bias ",bias/n)
		test((key!="cutis" or bias.length()/n<.009) and energy[energy.max_axis_index()]<5.,"tangent and material channels "+str(m))
	if not failures:test(dds.save_dds(out.path_join(key+".dds"))==OK,"stored plate")

func _initialize():
	if not out.is_absolute_path():quit(2);return
	var plates=impression()
	for key in plates:pack(key,plates[key])
	print("RESULT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
