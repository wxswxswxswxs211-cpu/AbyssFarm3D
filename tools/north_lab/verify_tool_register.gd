extends "res://verify_field_route.gd"
# Resolve the actual item ID used on the map, including repeated regional
# instances. A valid thumbnail with the wrong model name is still a failure.
const Studio=preload("res://verify_goods_studio.gd")
func run():
	await start("lite","stock")
	var covered={}
	var goods=Studio.LARDER if "--larder" in OS.get_cmdline_user_args() else Studio.BENCH
	if "--outfit" in OS.get_cmdline_user_args():goods=Studio.OUTFIT
	if "--motor" in OS.get_cmdline_user_args():goods=Studio.PARTS
	for id in g.WORLD:
		var key=id if id==preload("res://port_layout.gd").DISPATCH else g.WORLD[id][1]
		key=Studio.Tailor.artwork(id,key)
		if key not in goods:continue
		var icon=g.ui.icon_for(id)
		t.check(icon!=null and icon==g.ui.tex("item_"+key) and icon.get_size()==Vector2(72,72),"current card "+id)
		if not g.drops.has(id):continue
		var body=g.drops[id]
		var valid=false
		for m in body.find_children("*","MeshInstance3D",true,false):
			if key in Studio.TAILORED:
				if m.mesh and m.mesh.resource_name==key and m.mesh.has_meta("lod_triangles"):valid=true
				continue
			if not m.mesh or not m.mesh.has_meta(&"counts"):continue
			var finish=m.get_active_material(0)
			if not finish is ShaderMaterial:continue
			var baked=finish.get_shader_parameter("cavities")
			if baked and baked.resource_name=="Cabinet_"+key:valid=true
		t.check(valid,"world mesh matches card "+id)
		if valid:covered[key]=true
	for k in goods:t.check(k in covered,"present on site "+k)
	end()
