extends SceneTree

# Bake once in the editor toolchain. Keep the full mip chain and all three
# components of packed tangents + roughness. No compression on the game thread.
func _initialize():
	var dir=ProjectSettings.globalize_path("res://../proof/")
	var book=preload("res://shore_materials.gd").SHEETS.duplicate()
	book.merge(preload("res://field_surfaces.gd").SHEETS)
	var count=0
	var fail=0
	var start=0
	var end=0
	for id in book:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has("--"+id):continue
		for suffix in ["","_nr"] if book[id][1]>0. else [""]:
			var item=id+suffix
			var n=book[id][2]
			var im=Image.load_from_file(dir+item+".png")
			if not im or im.get_size()!=Vector2i(n,n) or im.generate_mipmaps()!=OK:
				fail+=1
				print("FAIL  original plate ",item)
				continue
			start+=im.get_data_size()
			var p=im.duplicate()
			var mode=Image.COMPRESS_SOURCE_GENERIC if suffix or item in ["catchment","wavelet"] else Image.COMPRESS_SOURCE_SRGB
			if p.compress(Image.COMPRESS_BPTC,mode)!=OK:
				fail+=1
				print("FAIL  compression ",item)
				continue
			var packed=p.save_dds_to_buffer()
			var after=Image.new()
			if after.load_dds_from_buffer(packed)!=OK or after.get_format()!=Image.FORMAT_BPTC_RGBA or after.get_mipmap_count()!=im.get_mipmap_count() or after.decompress()!=OK:
				fail+=1
				print("FAIL  reload ",item)
				continue
			var total=.0
			var samples=0
			for x in range(0,n,7):
				for y in range(0,n,7):
					var diff=im.get_pixel(x,y)-after.get_pixel(x,y)
					total+=diff.r*diff.r+diff.g*diff.g+diff.b*diff.b
					samples+=3
			var rms=255.*sqrt(total/samples)
			var limit=6.5 if suffix else 3.5
			if rms>limit or p.save_dds(dir+item+".dds")!=OK:
				fail+=1
				print("FAIL  quality ",item," ",rms)
				continue
			end+=packed.size()
			count+=1
			print("PASS  ",item," rms %.2f"%rms)
	print("bytes RGB+levels ",start," -> DDS ",end)
	print("RESULT ",count+fail," checks, ",fail," failures")
	quit(1 if fail or not count else 0)
