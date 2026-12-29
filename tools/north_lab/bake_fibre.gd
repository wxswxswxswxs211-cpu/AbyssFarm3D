extends SceneTree
# Offline comb plate. R = tint, G = cross section, B = longitudinal
# highlight offset, A = true coverage. All four channels are linear.
const WIDTH=256
const HEIGHT=1024
const PLATE=Vector2i(WIDTH*8,HEIGHT)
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

var rng=RandomNumberGenerator.new()

func draw_fibre(layer,slot:int,center:float,width_:float,variation:float,start:float,stop:float,phase:float,drift:float):
	var centerzero=WIDTH*slot
	var offset=rng.randf_range(.211,.841)
	var length_=rng.randf_range(2.1,6.2)
	var strength=rng.randf_range(.48,1.)
	var turn=rng.randf_range(-1.,1.)
	var frizz=lerpf(.84,4.75,float(slot)/7.)*rng.randf_range(.39,1.14)
	for y in range(floori(start*HEIGHT),mini(HEIGHT,ceili(stop*HEIGHT))):
		var t=float(y)/HEIGHT
		var v=(t-start)/(stop-start)
		var fade=smoothstep(.0,.086,v)*(1.-smoothstep(.769,1.,v))
		var half=width_*sqrt(fade)
		if half<.015:continue
		var fan=1.-.197*pow(1.-t,4.)-.247*t*t*t
		var waves=sin(t*length_+phase)*drift+frizz*sin(7.6*t+phase)*sin(PI*t)
		var strand=sin(9.1*t+turn*9.)*1.65+turn*(1.13+14.*t*t*t)
		var mid=center*fan+waves+strand
		var x0=WIDTH*.5+mid
		var long_wave=.02*sin(32.*t+phase+turn)*(.21+v*.79)+.064*sin(6.31*t+turn*4.)
		for x in range(maxi(2,int(x0-half-1)),mini(WIDTH-2,ceili(x0+half+1.))):
			var d=x+.5-x0
			var cover=clampf(minf(half+.5-abs(d),2.*half),0.,1.)*strength*sqrt(fade)
			if cover<=.001:continue
			var under=layer.get_pixel(x+centerzero,y)
			var a=under.a+(1.-under.a)*cover
			var slope=clampf(d/maxf(.71,half),-1.,1.)
			var tone=clampf(variation+long_wave-.106*slope*slope,.092,.957)
			var info=under.lerp(Color(tone,.5+.34*slope,offset,1.),cover/maxf(.001,a))
			info.a=a
			layer.set_pixel(x+centerzero,y,info)

func plate():
	var layer=Image.create_empty(PLATE.x,PLATE.y,false,Image.FORMAT_RGBA8)
	layer.fill(Color(.409,.5,.5,0.))
	for slot in 8:
		rng.seed=79131+4721*slot
		var bundles=[42,39,27,28,12,15,5,4][slot]
		for i in bundles:
			var u=(float(i)+rng.randf_range(.216,.817))/bundles
			var center=(u-.5)*203.
			var tone=rng.randf_range(.37,.68)
			var phase=TAU*rng.randf()
			var drift=rng.randf_range(2.,7.55)
			var stop=rng.randf_range(.756,.973)-absf(center)*.00027
			var root=rng.randf_range(.009,.076)
			var number=rng.randi_range(5,9) if slot<4 else rng.randi_range(3,6)
			for strand in number:
				var end=clampf(stop+rng.randf_range(-.081,.108),.512,.996)
				var start=clampf(root+rng.randf_range(-.052,.061),.003,.25)
				var radius=[1.42,1.21,1.,1.126,1.32,1.44,1.43,1.66][slot]
				var width_=radius*rng.randf_range(.59,1.26)
				draw_fibre(layer,slot,center+rng.randf_range(-6.,6.),width_,tone+rng.randf_range(-.106,.155),start,end,phase+rng.randf_range(-.483,.483),drift)
	return layer

func density(layer,slot:int,w:int,y0:float,y1:float):
	var value=.0
	var samples=0
	for y in range(roundi(y0*layer.get_height()),roundi(y1*layer.get_height()),maxi(1,w/39)):
		for x in range(slot*w+w/8,slot*w+w*7/8):
			value+=layer.get_pixel(x,y).a
			samples+=1
	return value/maxi(samples,1)

func _initialize():
	if not out.is_absolute_path():quit(2);return
	var master=plate()
	var values=[]
	for i in 8:
		var body=density(master,i,WIDTH,.22,.63)
		var end=density(master,i,WIDTH,.943,.998)
		var root=density(master,i,WIDTH,0.,.031)
		values.append(body)
		print("BAND ",i," coverage ",snappedf(body,.001)," end ",snappedf(end,.001)," root ",snappedf(root,.001))
		test(body>.051 and end<body*.31 and root<body*.31,"tapered ends "+str(i))
	for j in 6:test(values[j]>values[j+2],"graded thickness "+str(j))
	if failures:quit(1);return
	test(master.generate_mipmaps()==OK,"full pyramid")
	var dds=master.duplicate()
	test(dds.compress(Image.COMPRESS_BPTC)==OK,"BC7")
	var target=Image.new()
	if not test(target.load_dds_from_buffer(dds.save_dds_to_buffer())==OK and target.get_format()==Image.FORMAT_BPTC_RGBA and target.get_mipmap_count()==11 and target.decompress()==OK,"read back"):quit(1);return
	for m in 5:
		var a=level(master,m)
		var b=level(target,m)
		var d=0.
		var energy=0.
		var n=0
		for j in range(0,a.get_width(),maxi(1,5>>m)):
			for x in range(0,a.get_height(),maxi(1,5>>m)):
				var err=a.get_pixel(j,x).a-b.get_pixel(j,x).a
				energy+=err*err
				n+=1
		for k in 8:
			d=maxf(d,absf(density(a,k,WIDTH>>m,.2,.65)-density(b,k,WIDTH>>m,.2,.65)))
		var rms=sqrt(energy/n)*255.
		print("LEVEL ",m," alpha error ",rms," density bias ",d)
		test(d<.016 and rms<10.,"coverage preserved "+str(m))
	if not failures:test(dds.save_dds(out.path_join("combed.dds"))==OK,"saved")
	print("RESULT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
