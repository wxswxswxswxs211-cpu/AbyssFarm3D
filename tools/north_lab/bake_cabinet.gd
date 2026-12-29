extends SceneTree
# Authoring utility. Send this game's own mesh arrays to pipeline/optical.py
# before saving independent, static UV / ambient / LOD records.
const Refit=preload("res://refit_arms.gd")
const Cast=preload("res://armorer_mesh.gd")
const Patina=preload("res://case_horizon.gd")
var folder=OS.get_environment("NORTH_QA_PROOF")
func _initialize():call_deferred("run")
func ink_threshold():return 15.5
func write_source(id,parts):
	var out=FileAccess.open(folder+"/"+id+".blank",FileAccess.WRITE)
	for m in parts:
		var a=m.mesh.surface_get_arrays(0)
		if m.transform!=Transform3D.IDENTITY:
			var normals=a[Mesh.ARRAY_NORMAL]
			var normal=m.transform.basis.inverse().transposed()
			for i in normals.size():normals[i]=(normal*normals[i]).normalized()
			a[Mesh.ARRAY_VERTEX]=m.transform*a[Mesh.ARRAY_VERTEX]
			a[Mesh.ARRAY_NORMAL]=normals
		var indices=a[Mesh.ARRAY_INDEX]
		out.store_32(a[0].size())
		out.store_32(indices.size())
		for array in [a[0],a[1],indices]:out.store_buffer(array.to_byte_array())
		# Ink has zero thickness. It receives light but casts no silhouette.
		var solid=PackedByteArray()
		var flags=a[Mesh.ARRAY_TEX_UV2]
		var print_at=ink_threshold()
		solid.resize(indices.size()/3)
		for k in solid.size():
			solid[k]=1 if flags==null or flags[indices[k*3]].x<print_at else 0
		out.store_buffer(solid)
	out.close()
	var info=FileAccess.open(folder+"/"+id+".stamp",FileAccess.WRITE)
	info.store_string(Patina.seal(parts))
	info.close()
	print("BLANK ",id," ",parts.size())

func read_cavities(id,parts):
	var seal=Patina.seal(parts)
	var path=folder+"/"+id
	if not seal or seal!=FileAccess.get_file_as_string(path+".stamp"):return false
	var f=FileAccess.open(path+".cavity",FileAccess.READ)
	if not f:return false
	var w=f.get_32()
	var h=f.get_32()
	if f.get_32()!=parts.size():return false
	var count=f.get_32()
	var positions=f.get_buffer(count*4).to_int32_array()
	var ao=f.get_buffer(count)
	var field=PackedByteArray()
	field.resize(w*h)
	field.fill(211)
	for i in count:field[positions[i]]=ao[i]
	var out={"version":Patina.VERSION,"width":w,"height":h,"sha":seal,"parts":[],"ambient":Patina.encode(field)}
	for m in parts:
		var a=m.mesh.surface_get_arrays(0)
		var extra=f.get_32()
		var remap=f.get_32()
		var total=f.get_32()
		if total!=extra+a[0].size():return false
		var entry={"levels":[]}
		if extra:
			entry["copy"]=Patina.encode(f.get_buffer(extra*4))
			entry["patch"]=Patina.encode(f.get_buffer(remap*8))
		entry["uv"]=Patina.encode(f.get_buffer(total*8))
		out.parts.append(entry)
	if f.get_position()!=f.get_length():return false
	f.close()
	return out

func save_table(id,parts):
	var out=read_cavities(id,parts)
	if not out:return false
	for i in parts.size():
		var entry=out.parts[i]
		var a=Patina.seam(parts[i].mesh.surface_get_arrays(0),entry)
		var total=a[0].size()
		var indices=a[Mesh.ARRAY_INDEX]
		var last=indices.size()
		if last>=3*92:
			var im=ImporterMesh.new()
			# Keep all original vertices. LODs require only source positions,
			# normals and indices. The mapped UVs travel on the same corners.
			var input=[]
			input.resize(Mesh.ARRAY_MAX)
			for flag in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_INDEX]:input[flag]=a[flag]
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES,input)
			im.generate_lods(42.,180.,[])
			for j in im.get_surface_lod_count(0):
				var other=im.get_surface_lod_indices(0,j)
				if other.size()>=last*.81 or other.size()<18 or entry.levels.size()>=Patina.DISTANCE.size():continue
				if other.size()%3 or other.is_empty():return false
				for k in other:
					if k<0 or k>=total:return false
				last=other.size()
				entry.levels.append(Patina.encode(other.to_byte_array()))
	return commit_table(id,parts,out)

func commit_table(id,parts,out):
	var tally=[0,0,0,0,0]
	for i in parts.size():
		var n=parts[i].mesh.surface_get_array_index_len(0)/3
		var levels=out.parts[i].levels
		for j in tally.size():
			if j>0 and j<=levels.size():n=int(levels[j-1][0])/12
			tally[j]+=n
	if id in Patina.COMMON:
		print("SHARED ",id," ",Patina.COMMON[id])
		return true
	var file=FileAccess.open(Patina.path_for(id),FileAccess.WRITE)
	if not file:return false
	file.store_line(JSON.stringify(out))
	print("CACHE ",id," ",out.width,"x",out.height," ",tally," ",file.get_position())
	file.close()
	return true

func run():
	var args=Array(OS.get_cmdline_user_args())
	var emit=args.has("--pack")
	args.erase("--pack")
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var factory=Cast.new()
	if not args:args=factory.list_all()+Refit.IDS+Cast.Hush.PARTS.keys()
	factory.build(z,args,false)
	var good=true
	for id in args:
		var model=z.make_asset(id)
		var parts=model.find_children("*","MeshInstance3D",true,false)
		if emit:
			if not save_table(id,parts):
				push_error("Mismatched source for "+id)
				good=false
		else:write_source(id,parts)
		model.free()
		if not good:break
	z.free()
	quit(0 if good else 2)
