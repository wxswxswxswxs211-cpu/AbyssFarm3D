extends SceneTree
# Pack the botanical exposures as linear BC7 data. RG normals stay in the
# frame of the shoot. Bare stems have their own coverage for the cold season.
var out=OS.get_environment("NORTH_QA_PROOF")
var count=0
var errors=0

func check(ok,label):
	count+=1
	if not ok:errors+=1
	print("PASS  " if ok else "FAIL  ",label)
	return ok

func read_frame(label):
	var im=Image.load_from_file(out.path_join(label+".png"))
	if not check(im and im.get_size()==Vector2i(2048,2048),"source "+label):return
	im.convert(Image.FORMAT_RGBA8)
	return im.get_data()

func save_map(im,name_,normals):
	if not check(im.generate_mipmaps()==OK,"mips "+name_):return
	var raw=im.duplicate()
	if not check(im.compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_GENERIC)==OK,"encoded "+name_):return
	var back=Image.new()
	if not check(back.load_dds_from_buffer(im.save_dds_to_buffer())==OK and back.get_format()==Image.FORMAT_BPTC_RGBA and back.decompress()==OK,"readback "+name_):return
	var missed=0
	var visible=0
	var variance=0.
	var total=0
	for y in range(0,2048,4):
		for x in range(0,2048,4):
			var a=raw.get_pixel(x,y)
			var b=back.get_pixel(x,y)
			if normals:
				var e=a-b
				variance+=e.r*e.r+e.g*e.g
				total+=2
			else:
				if maxf(a.b,a.g)>.36:visible+=1
				if (maxf(a.b,a.g)>.36)!=(maxf(b.b,b.g)>.36):missed+=1
				variance+=(a.r-b.r)*(a.r-b.r)
				total+=1
	var rms=255.*sqrt(variance/total)
	print("SHEET ",name_," error ",rms," mask ",missed," / ",visible)
	if check(rms<8. and (normals or (visible>22000 and missed<visible*.036)),"retained shape "+name_):
		check(im.save_dds(out.path_join(name_+".dds"))==OK,"wrote "+name_)

func pack_plate(plant,ink):
	var foliage=read_frame(plant+"_blade")
	var branch=read_frame(plant+"_bare")
	var petals=read_frame(plant+"_bloom") if plant=="apple" else null
	if not foliage or not branch:return
	var mark=PackedByteArray()
	var vector=PackedByteArray()
	mark.resize(2048*2048*4)
	vector.resize(2048*2048*3)
	var j=0
	for k in range(0,foliage.size(),4):
		var cover=foliage[k+3]
		var wood=branch[k+3]
		mark[k]=foliage[k+2] if cover>8 else 88
		mark[k+1]=wood
		mark[k+2]=cover
		mark[k+3]=roundi(petals[k]*petals[k+3]/255.) if petals!=null else 255
		var fade=cover/255.
		vector[j]=roundi(128.+(foliage[k]-128.)*fade)
		vector[j+1]=roundi(128.+(foliage[k+1]-128.)*fade)
		vector[j+2]=roundi((.5+.5*fade)*255.)
		j+=3
	var atlas=Image.create_from_data(2048,2048,false,Image.FORMAT_RGBA8,mark)
	var key={}
	for i in 4:
		var tile=atlas.get_region(Rect2i((i%2)*1024,(i/2)*1024,1024,1024))
		key[hash(tile.get_data())]=true
		var b=0
		var w=0
		var f=0
		for y in range(0,1024,4):
			for x in range(0,1024,4):
				var q=tile.get_pixel(x,y)
				if q.b>.345:b+=1
				if q.g>.298:w+=1
				if q.a>.19:f+=1
		print("SHAPE ",plant," ",i," leaves ",b/65536.," winter ",w/65536.," flowers ",f/65536.)
		check(b>9437 and b<45154 and w>852 and w<b and (not petals or f>113),plant+" foliage density "+str(i))
	check(key.size()==4,plant+" unique sprays")
	save_map(atlas,ink,false)
	save_map(Image.create_from_data(2048,2048,false,Image.FORMAT_RGB8,vector),ink+"_nr",true)

func _initialize():
	if not out.is_absolute_path():quit(2);return
	var choices=OS.get_cmdline_user_args()
	for pair in [["birch","silverleaf"],["spruce","needles"],["hazel","thicket"],["apple","pome"]]:
		if choices.size()==0 or choices.has(pair[0]):pack_plate(pair[0],pair[1])
	print("RESULT ",count," checks, ",errors," failures")
	quit(int(errors>0))
