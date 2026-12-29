extends SceneTree
# Game material packer. Use the original 512 px scalar bands from our
# local CC0 MPFB system assets for eyebrows and eyelashes. One packed
# texture is shared by all four heads. Never sample the neighbouring tile.
var source=OS.get_environment("NORTH_FEATURES")
var out=OS.get_environment("NORTH_QA_PROOF")
var checks=0
var failures=0
func test(value,note):
	checks+=1
	if not value:failures+=1
	print("PASS " if value else "FAIL ",note)
	return value

func _initialize():
	if not source.is_absolute_path() or not out.is_absolute_path():quit(2);return
	var bytes=PackedByteArray()
	bytes.resize(512*512*4)
	var unique={}
	var k=0
	for sex in ["ilya","mira"]:
		for organ in ["2","3"]:
			var origin=Image.load_from_file(source.path_join(sex+organ+".png"))
			if not test(origin and origin.get_size()==Vector2i(512,512),sex+organ+" full registration"):quit(1);return
			origin.convert(Image.FORMAT_RGBA8)
			var src=origin.get_data()
			unique[hash(src)]=true
			var strands=0
			for j in 512*512:
				bytes[j*4+k]=src[j*4+3]
				if bytes[j*4+k]>117:strands+=1
			test(strands>516 and strands<83000,"ink samples "+str(strands))
			k+=1
	test(unique.size()==4,"different brow and lash bands")
	var surface=Image.create_from_data(512,512,false,Image.FORMAT_RGBA8,bytes)
	test(surface.generate_mipmaps()==OK,"raw mip chain")
	# Keep strand coverage lossless on disk. Compression of the thin edges
	# alters the density of the brow on the second and third mip.
	var dst=Image.new()
	var blob=surface.save_dds_to_buffer()
	test(dst.load_dds_from_buffer(blob)==OK and dst.get_format()==Image.FORMAT_RGBA8 and dst.get_mipmap_count()==9,"four independent channels with all mips")
	test(surface.get_data()==dst.get_data(),"identical coverage")
	if not failures:test(surface.save_dds(out.path_join("ciliary.dds"))==OK,"fiber atlas ready")
	print("RESULT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
