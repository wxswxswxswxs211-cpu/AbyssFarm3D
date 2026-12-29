extends SceneTree
# Run at authoring time. Godot stores reduced vertex-index lists beside
# the GLB. Existing position, normal, colour and UV arrays are reused.
func _initialize():
	for key in OS.get_cmdline_user_args():
		if not key.is_valid_identifier():quit(2);return
		var path="res://art/"+key+".glb"
		var table={"sha":FileAccess.get_sha256(path),"parts":{}}
		var raw=GLTFDocument.new()
		var state=GLTFState.new()
		if raw.append_from_file(path,state)!=OK:quit(2);return
		var scene=raw.generate_scene(state)
		var tris=[0,0,0,0]
		for part in scene.find_children("*","MeshInstance3D",true,false):
			var mesh=part.mesh
			var id=String(part.name)
			if mesh.get_surface_count()!=1:continue
			var source=mesh.surface_get_arrays(0)
			var indices=source[Mesh.ARRAY_INDEX]
			if indices==null:continue
			var prior=indices.size()
			var entry=[]
			var quality=[prior/3]
			if prior>=3*170 and not id.ends_with("_Glass"):
				var author=ImporterMesh.new()
				author.add_surface(Mesh.PRIMITIVE_TRIANGLES,source)
				# Lock hard edges and keep author-space vertices intact.
				author.generate_lods(32.,180.,[])
				var total=author.get_surface_lod_count(0)
				for i in total:
					if entry.size()>=3:break
					var reduced=author.get_surface_lod_indices(0,i)
					if reduced.size()>=prior*.79 or reduced.size()<36:continue
					var valid=true
					for index in reduced:
						if index>=source[0].size() or index<0:valid=false;break
					if not valid:continue
					quality.append(reduced.size()/3)
					prior=reduced.size()
					var data=reduced.to_byte_array().compress(FileAccess.COMPRESSION_DEFLATE)
					entry.append([reduced.size(),Marshalls.raw_to_base64(data)])
			if entry:table.parts[id]=entry
			for i in 4:tris[i]+=quality[mini(i,quality.size()-1)]*(4 if id in ["Wheel","Caliper"] else 1)
		scene.free()
		if not table.parts:
			push_error("Run the bake in an editor build with mesh reduction enabled.")
			quit(3);return
		var out=FileAccess.open("res://art/"+key+"_levels.txt",FileAccess.WRITE)
		out.store_line(JSON.stringify(table))
		print("PRESSED ",key," ",table.parts.size()," groups ",tris," ",out.get_position())
		out.close()
	quit(0)
