extends "res://bake_tools.gd"
# Run without arguments first, then pipeline/optical.py and tool_lods.py
# on the same keys. --pack writes the derived records under art/ after the QA bake.
const Cart=preload("res://needle_cases.gd")
func run():
	var pack=OS.get_cmdline_user_args().has("--pack")
	var z=preload("res://district.gd").new()
	root.add_child(z)
	Cart.new().build(z,false)
	var ok=not folder.is_empty()
	var selection=Array(OS.get_cmdline_user_args())
	selection.erase("--pack")
	for key in Cart.KEY:
		if not ok:break
		if selection and key not in selection:continue
		var model=z.make_asset(key)
		var parts=model.find_children("*","MeshInstance3D",true,false)
		if pack:ok=save_table(key,parts)
		else:write_source(key,parts)
		var dims=parts[0].mesh.get_aabb().size*1000.
		print("PROTOTYPE ",key," ",dims," triangles ",parts[0].mesh.surface_get_array_index_len(0)/3)
		model.free()
	z.free()
	quit(0 if ok else 2)
