extends SceneTree
# Convert licensed tree surfaces to the two channels used by grove_surface.
# These textures stay in the offline material library. No input is modified.
var source=OS.get_environment("NORTH_GRAIN")
var out=OS.get_environment("NORTH_QA_PROOF")
var registry=JSON.parse_string(FileAccess.get_file_as_string("res://finishes/bark_sources.txt"))
var checked=0
var errors=0

func check(ok,label):
	checked+=1
	if not ok:errors+=1
	print("PASS  " if ok else "FAIL  ",label)
	return ok

func plate(name_,stem):
	var path=source.path_join(stem)
	if not check(FileAccess.get_sha256(path)==registry[name_].inputs[stem],"indexed source "+stem):return
	var im=Image.load_from_file(path)
	if not check(im.get_size()==Vector2i(2048,2048),"registered size "+stem):return
	im.convert(Image.FORMAT_RGB8)
	return im.get_data()

func write_map(n,bytes,colour):
	var im=Image.create_from_data(2048,2048,false,Image.FORMAT_RGB8,bytes)
	if not check(im.generate_mipmaps()==OK,"mips "+n):return
	var raw=im.duplicate()
	# Blue stores roughness, so an RG-only normal compressor would lose it.
	var intent=Image.COMPRESS_SOURCE_SRGB if colour else Image.COMPRESS_SOURCE_GENERIC
	if not check(im.compress(Image.COMPRESS_BPTC,intent)==OK,"BC7 "+n):return
	var result=Image.new()
	if not check(result.load_dds_from_buffer(im.save_dds_to_buffer())==OK and result.get_format()==Image.FORMAT_BPTC_RGBA and result.decompress()==OK,"decode "+n):return
	var channel=Vector3.ZERO
	var delta=.0
	var total=0
	for y in range(0,2048,6):
		for x in range(0,2048,6):
			var d=result.get_pixel(x,y)-raw.get_pixel(x,y)
			delta+=d.r*d.r+d.g*d.g+d.b*d.b
			channel+=Vector3(d.r*d.r,d.g*d.g,d.b*d.b)
			total+=3
	var rms=sqrt(delta/total)*255.
	print("PLATE ",n," RMS ",rms," bytes ",im.get_data_size()," mse ",channel/total*195075.)
	if check(rms<(5. if colour else 8.),"bounded error "+n):
		check(im.save_dds(out.path_join(n+".dds"))==OK,"wrote "+n)

func bark(pine):
	var name_="pine_bark" if pine else "wood_0027"
	var albedo=plate(name_,"pine_bark_diff_2k.jpg" if pine else "wood_0027_color_2k.jpg")
	var grain=plate(name_,"pine_bark_nor_gl_2k.jpg" if pine else "wood_0027_normal_opengl_2k.png")
	var cavity=plate(name_,"pine_bark_arm_2k.jpg" if pine else "wood_0027_ao_2k.jpg")
	var rough=cavity if pine else plate(name_,"wood_0027_roughness_2k.jpg")
	if errors:return
	if not pine:
		# Average the roughness response over the footprint of the peeling
		# bark. Preserve the full spatial frequency of the normal vector.
		var spec=Image.create_from_data(2048,2048,false,Image.FORMAT_RGB8,rough)
		spec.resize(1024,1024,Image.INTERPOLATE_BILINEAR)
		spec.resize(2048,2048,Image.INTERPOLATE_BILINEAR)
		rough=spec.get_data()
	var tint=Vector3(.939,.977,1.024) if pine else Vector3(1.018,1.018,.958)
	var grey=.24 if pine else .081
	for j in range(0,albedo.size(),3):
		var ao=.79+.21*(cavity[j]/255.)
		var luma=.277*albedo[j]+.618*albedo[j+1]+.105*albedo[j+2]
		albedo[j]=clampi(roundi(ao*tint.x*lerpf(albedo[j],luma,grey)),0,255)
		albedo[j+1]=clampi(roundi(ao*tint.y*lerpf(albedo[j+1],luma,grey)),0,255)
		albedo[j+2]=clampi(roundi(ao*tint.z*lerpf(albedo[j+2],luma,grey)),0,255)
		if not pine:
			# Papery exfoliation is shallow. Temper the extremely steep
			# tangent normals in the source before minification.
			grain[j]=roundi(127.5+.51*(grain[j]-127.5))
			grain[j+1]=roundi(127.5+.51*(grain[j+1]-127.5))
		grain[j+2]=clampi(roundi(.872*rough[j+(1 if pine else 0)]+27.),89,252)
	var tag="furrow" if pine else "silver"
	write_map(tag,albedo,true)
	write_map(tag+"_nr",grain,false)

func _initialize():
	if not source.is_absolute_path() or not out.is_absolute_path():quit(2);return
	bark(true)
	bark(false)
	print("RESULT ",checked," checks, ",errors," failures")
	quit(int(errors>0))
