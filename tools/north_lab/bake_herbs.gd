extends SceneTree
# Read back both DDS and silhouette. Alpha is linear coverage also in the
# reduced levels. Use the low-pass colour of each clump, not a black fringe.
var out=OS.get_environment("NORTH_QA_PROOF")
var checks=0
var failures=0
var PLATE=Vector2i(4096,3072)
var farm=false
func test(value,note):
	checks+=1
	if not value:failures+=1
	print("PASS " if value else "FAIL ",note)
	return value

func level(image,i):
	var lo=image.get_mipmap_offset(i)
	var hi=image.get_mipmap_offset(i+1)
	return Image.create_from_data(PLATE.x>>i,PLATE.y>>i,false,image.get_format(),image.get_data().slice(lo,hi))

func develop(file,key,direction):
	var paper=Image.load_from_file(out.path_join(file+".png"))
	if not test(paper and paper.get_size()==PLATE,"source "+file):return
	paper.convert(Image.FORMAT_RGBA8)
	var prints={}
	var panels=8 if farm else 12
	for n in panels:
		var area=Rect2i(n%4*1024,n/4*1024,1024,1024)
		var sample=paper.get_region(area)
		prints[hash(sample.get_data())]=true
		var flowers=n<4 if farm else n in [4,5,6,11]
		var amount=0;var outside=0
		var features=0
		for y in range(0,1024,5):
			for x in range(0,1024,5):
				var p=sample.get_pixel(x,y)
				if p.a<=.32:continue
				amount+=1
				if x<12 or x>1012 or y<12 or y>1012:outside+=1
				if (absf(p.r-.5)+absf(p.g-.5)>.132 if direction else p.b>.41):features+=1
		print("PANEL ",n," cover ",amount/42025.," accent ",features," edge ",outside)
		test(amount>3100 and amount<(32800 if flowers else 25400) and outside==0 and (features>.27*amount if direction else (features>32 if flowers else features==0)),key+str(n))
	if not test(prints.size()==panels,"unique plates"):return
	if direction:
		paper.fix_alpha_edges()
		paper.convert(Image.FORMAT_RGB8)
	else:
		# Thin awns must keep the average pigment at distance. Transparent
		# texels receive the average dry fibre shade. Reduce pressure on the
		# dry/straw channel by packing half range and decoding in the shader.
		paper.fix_alpha_edges()
		var dye=paper.get_data()
		for j in range(0,dye.size(),4):
			var cover=minf(1.,dye[j+3]*.007)
			dye[j]=roundi(128.+(dye[j]-128.)*cover)
			dye[j+1]=roundi(24.+(dye[j+1]*.5-24.)*cover)
			dye[j+2]=roundi(dye[j+2]*cover)
		paper.set_data(PLATE.x,PLATE.y,false,Image.FORMAT_RGBA8,dye)
	if not test(paper.generate_mipmaps()==OK,"mipmap generation"):return
	var compressed=paper.duplicate()
	if not test(compressed.compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_GENERIC)==OK,"BC7"):return
	var target=Image.new()
	var blob=compressed.save_dds_to_buffer()
	if not test(target.load_dds_from_buffer(blob)==OK and target.get_format()==Image.FORMAT_BPTC_RGBA and target.get_mipmap_count()==12 and target.decompress()==OK,"reload with complete mips"):return
	for i in 5:
		var a=level(paper,i)
		var b=level(target,i)
		var step=maxi(1,8>>i)
		var lost=0;var visible=0
		var variance=.0
		for y in range(0,a.get_height(),step):
			for x in range(0,a.get_width(),step):
				var u=a.get_pixel(x,y);var v=b.get_pixel(x,y)
				if (u.a>.32)!=(v.a>.32):lost+=1
				if u.a<=.32:continue
				visible+=1
				var d=u-v
				variance+=(d.r*d.r+d.g*d.g+d.b*d.b)/3.
		var rms=255.*sqrt(variance/maxi(visible,1))
		print("PLATE ",key," MIP ",i," RMS ",rms," silhouette ",lost," / ",visible)
		test(rms<9. and lost<visible*.042,"pigment and edge "+str(i))
	if failures==0:test(compressed.save_dds(out.path_join(key+".dds"))==OK,"encoded "+key)

func _initialize():
	if not out.is_absolute_path():quit(2);return
	farm=OS.get_cmdline_user_args().has("harvest")
	if farm:PLATE=Vector2i(4096,2048)
	var tag="harvest" if farm else "sward"
	develop(tag+"_sap",tag,false)
	develop(tag+"_ribs",tag+"_nr",true)
	test(checks==(38 if farm else 46),"all checks executed")
	print("RESULT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
