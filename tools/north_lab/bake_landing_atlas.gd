extends SceneTree
# Stage the interiors rendered by pipeline/bake_residential.py. The lower
# two rows carry the wide and narrow door families, in that order.
const TILE=Vector2i(512,1024)
func _initialize():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder.is_absolute_path():quit(2);return
	var sheet=Image.create(TILE.x*4,TILE.y*4,false,Image.FORMAT_RGB8)
	var printed={}
	var failed=0
	for i in 16:
		var plate=Image.load_from_file(folder.path_join("flat_%02d.png"%i))
		if not plate or plate.get_size()!=TILE:
			print("FAIL  size ",i)
			failed+=1
			continue
		plate.convert(Image.FORMAT_RGB8)
		var checksum=hash(plate.get_data())
		if printed.has(checksum):
			failed+=1
			print("FAIL  duplicate ",i)
			continue
		printed[checksum]=true
		sheet.blit_rect(plate,Rect2i(Vector2i.ZERO,TILE),Vector2i(i%4,i/4)*TILE)
		print("PASS  panel ",i)
	if failed or sheet.generate_mipmaps()!=OK:quit(1);return
	var raw=sheet.duplicate()
	if sheet.compress(Image.COMPRESS_BPTC,Image.COMPRESS_SOURCE_SRGB)!=OK:quit(1);return
	var disk=Image.new()
	var ok=disk.load_dds_from_buffer(sheet.save_dds_to_buffer())==OK
	ok=ok and disk.get_format()==Image.FORMAT_BPTC_RGBA and disk.decompress()==OK
	var energy=.0
	var steps=0
	if ok:
		for x in range(0,raw.get_width(),7):
			for y in range(0,raw.get_height(),7):
				var e=raw.get_pixel(x,y)-disk.get_pixel(x,y)
				energy+=e.r*e.r+e.g*e.g+e.b*e.b
				steps+=3
		var rms=255.*sqrt(energy/steps)
		print("RMS ",rms," on ",steps," channels, bytes ",sheet.get_data_size())
		ok=rms<3.5
	ok=ok and sheet.save_dds(folder.path_join("landing.dds"))==OK
	print(("PASS  " if ok else "FAIL  ")+"resident atlas")
	print("RESULT 17 checks, ",int(not ok)," failures")
	quit(int(not ok))
