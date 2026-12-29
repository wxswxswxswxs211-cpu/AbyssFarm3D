extends "res://bake_cabinet.gd"
# Use the same ray integration and Godot LOD import as the arsenal. The
# optical code receives only the triangles generated here by North Shore.
# The upper half of stamp 15 is solid brass viewed from the side.
# Only actual printing at 16 and higher is free of shadow.
func ink_threshold():return 16.
func write_source(id,parts):
	super.write_source(id,parts)
	var dye=FileAccess.open(folder+"/"+id+".stock",FileAccess.WRITE)
	for m in parts:
		var a=m.mesh.surface_get_arrays(0)
		var tint=a[Mesh.ARRAY_COLOR]
		var finish=a[Mesh.ARRAY_TEX_UV2]
		for i in a[0].size():
			dye.store_float(floorf(finish[i].x))
			dye.store_float(tint[i].r)
			dye.store_float(tint[i].g)
			dye.store_float(tint[i].b)
	dye.close()

# Carry one small connected-chart identifier per vertex in the integer
# part of the second LIGHT coordinate. A reduced triangle that leaves
# its source chart must never interpolate across an unrelated UV island.
func area_labels(entry,original):
	var uv=Patina.unpack(entry.uv).to_float32_array()
	var roots=PackedInt32Array()
	roots.resize(uv.size()/2)
	for j in roots.size():roots[j]=j
	for j in range(0,original.size(),3):
		var a=original[j]
		while a!=roots[a]:a=roots[a]
		for k in [1,2]:
			var b=original[j+k]
			while b!=roots[b]:b=roots[b]
			if a!=b:roots[b]=a
	var ids={}
	for j in roots.size():
		var k=j
		while k!=roots[k]:k=roots[k]
		if not ids.has(k):ids[k]=ids.size()
		uv[j*2+1]=clampf(uv[j*2+1],.00024,.99976)+float(ids[k])
	entry.uv=Patina.encode(uv.to_byte_array())

func save_table(id,parts):
	var step=FileAccess.open(folder+"/"+id+".steps",FileAccess.READ)
	if not step:return false
	var record=read_cavities(id,parts)
	if not record:return false
	for i in parts.size():
		var a=Patina.seam(parts[i].mesh.surface_get_arrays(0),record.parts[i])
		var original=a[Mesh.ARRAY_INDEX]
		var entry=record.parts[i]
		area_labels(entry,original)
		var size=original.size()
		entry.levels.clear()
		var count=step.get_32()
		if count>Patina.DISTANCE.size():return false
		for level in count:
			var n=step.get_32()
			if n%3 or n<6 or n>=size:return false
			var ix=step.get_buffer(n*4).to_int32_array()
			if ix.size()!=n:return false
			for j in n:
				if ix[j]<0 or ix[j]>=original.size():return false
				ix[j]=original[ix[j]]
			entry.levels.append(Patina.encode(ix.to_byte_array()))
			size=n
	if step.get_position()!=step.get_length():return false
	step.close()
	return commit_table(id,parts,record)

func run():
	var args=Array(OS.get_cmdline_user_args())
	var emit=args.has("--pack")
	args.erase("--pack")
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var media=preload("res://galley_mesh.gd").new()
	media.prepare(z)
	preload("res://matchbook.gd").new().prepare_batch(z,media.cloth,false)
	preload("res://cutlery.gd").new().prepare_batch(z,media.cloth,false)
	var field=preload("res://field_kit.gd").new()
	field.prepare(z)
	preload("res://pocket_tools.gd").new().prepare_batch(z,field.cloth,false)
	preload("res://long_tools.gd").new().long_set(z,media.cloth,false)
	var all_ids=preload("res://long_tools.gd").EXTRA+preload("res://pocket_tools.gd").LIST+["lighter","flip","opener"]+preload("res://cutlery.gd").SIZES.keys()
	if not args:args=all_ids
	var good=not folder.is_empty()
	for id in args:
		if not good or id not in all_ids:
			push_error("NORTH_QA_PROOF and a valid product key are required")
			good=false
			break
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
