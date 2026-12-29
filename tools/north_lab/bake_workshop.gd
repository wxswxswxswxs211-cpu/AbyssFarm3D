extends "res://bake_tools.gd"
const Depot=preload("res://workshop_stock.gd")
func ink_threshold():return 30.
func run():
	var args=Array(OS.get_cmdline_user_args())
	var emit=args.has("--pack")
	args.erase("--pack")
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var all_ids=Depot.PARTS
	if not args:args=all_ids
	var good=not folder.is_empty()
	for id in args:
		if not good or id not in all_ids:
			push_error("NORTH_QA_PROOF and a valid product key are required")
			good=false
			break
		Depot.provide(z,id,false)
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
