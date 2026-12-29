extends "res://bake_tools.gd"
const Field=preload("res://harvest.gd")
const Tin=preload("res://tinned.gd")
const Drink=preload("res://bottles.gd")
# A printed circumference is part of the shell, not a separate ink film.
func ink_threshold():return 27.
func write_source(id,parts):
	# Bake the open meal. A closed seal would obscure it even after
	# rotation. Commit only if the regular closed transforms still match.
	var seal=null
	var at=Transform3D.IDENTITY
	for m in parts:
		if m.name=="Seal":
			at=m.transform
			seal=m
			m.position.x+=.19
	super.write_source(id,parts)
	if seal:
		seal.transform=at
		var file=FileAccess.open(folder+"/"+id+".stamp",FileAccess.WRITE)
		file.store_string(Patina.seal(parts))
		file.close()

func run():
	var args=Array(OS.get_cmdline_user_args())
	var emit=args.has("--pack")
	args.erase("--pack")
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var media=preload("res://galley_mesh.gd").new()
	media.prepare(z)
	Tin.new().prepare_batch(z,media.cloth,false)
	Drink.new().prepare_batch(z,media.cloth,Drink.COLD+Drink.CANTEENS,false)
	Field.new().prepare_batch(z,media.cloth,false)
	var all_ids=Tin.RECIPES+Drink.COLD+Drink.CANTEENS+Field.HARVEST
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
