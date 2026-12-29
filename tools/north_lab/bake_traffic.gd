extends SceneTree
const Coach=preload("res://coach_detail.gd")
const Motion=preload("res://city_traffic.gd")

func _initialize():
	call_deferred("build")

func build():
	var check=OS.get_cmdline_user_args().has("--verify")
	var packed={}
	for slot in Coach.Book.STOPS:
		if not Coach.Book.curb(slot):continue
		var key=Coach.Book.model(slot)
		if packed.has(key):continue
		var node=Node3D.new()
		root.add_child(node)
		var car=Coach.new()
		car.fit(node,key,slot,[])
		var mesh=Motion.combine(car)
		var packet=[Motion.revision(car)]
		for i in mesh.get_surface_count():packet.append(mesh.surface_get_arrays(i))
		packed[key]=packet
		if check:
			var ready=Motion.from_disk(car)
			if not ready or ready.get_surface_count()!=mesh.get_surface_count():
				push_error("Refresh road mesh "+key);quit(1);return
			for i in ready.get_surface_count():
				# Geometry is packed through the rendering server. Compare the
				# topology, attributes and the full uncompressed points.
				var a=ready.surface_get_arrays(i)
				for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
					if a[channel]!=packet[i+1][channel]:
						push_error("Refresh "+key+"/"+str(channel));quit(1);return
		print("CURB ",key," ",mesh.surface_get_array_len(0)," ",mesh.surface_get_array_index_len(0)/3," ",mesh.get_surface_count())
		node.free()
	if not check:
		var f=FileAccess.open_compressed(Motion.SEDANS,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
		if not f:quit(1);return
		f.store_var(packed,false)
		f.close()
	quit()
