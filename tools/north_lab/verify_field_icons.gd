extends SceneTree
# Offline orthographic cards. Use the in-world meshes, lighting and labels.
# Save both full-size study cards and the transparent inventory versions.
const Set=preload("res://field_kit.gd")
const Tailor=preload("res://tailor_mesh.gd")
func _initialize():call_deferred("bake")

func pose(key):
	if key.begins_with("nr_"):return Vector3(1.047,-.179,-.131)
	if key.begins_with("fold_") or key in ["mitts","mitt_linen"]:return Vector3(1.034,-.211,-.137)
	if key in ["boots","sneakers","wraps"]:return Vector3(.49,.61,-.135)
	if key in Tailor.STOCK:return Vector3(.17,.324,-.024)
	if key=="chart":return Vector3(1.033,PI,-.243)
	if key=="MedKit_Gdt":return Vector3(.621,PI-.42,.0)
	if key=="gauze":return Vector3(.583,PI-.32,.032)
	if key=="venison":return Vector3(.76,.341,.275)
	if key in ["skewer","spit","supper","pole"]:return Vector3(.21,.22,-.873)
	if key=="logpiece":return Vector3(.392,.342,-.966)
	if key=="Flashlight":return Vector3(.834,PI+.211,-.737)
	if key=="scissors":return Vector3(.209,PI+.23,-.422)
	return Vector3(.163,PI-.175,-.153)

func bake():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder or DisplayServer.get_name()=="headless":quit(2);return
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var starter=OS.get_cmdline_user_args().has("--starter")
	var riders=OS.get_cmdline_user_args().has("--riders")
	var kit=Tailor if riders or starter or OS.get_cmdline_user_args().has("--sewn") else Set
	kit.new().build(z)
	var view=SubViewport.new()
	view.size=Vector2i(416,416)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("e2eff9")
	cam.environment.ambient_light_energy=.612
	for angle in [Vector3(-32.,34.,0.),Vector3(-29.,-138.,0.)]:
		var key=DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees=angle
		key.light_color=Color("ffe2c1") if angle.y>0 else Color("b5dcfb")
		key.light_energy=1.246 if angle.y>0 else 1.03
	var stage=Node3D.new()
	view.add_child(stage)
	var n=0
	var items=Tailor.GOODS if kit==Tailor else Set.STOCK
	if riders:items=preload("res://riding_kit.gd").KEY
	var plate=Image.create_empty(432,576,false,Image.FORMAT_RGBA8) if starter else null
	var who=preload("res://survivor.gd").new() if starter else null
	if starter:
		items=[]
		who.fitted=true
		for i in 48:items.append("fold_tee" if i<36 else "fold_pants" if i<42 else "sneakers")
	for id in items:
		var mesh=z.make_asset(id)
		if starter:
			var column=n%6
			if n>=42:
				Tailor.Palette.stock(z.materials,mesh.get_node("Body"))
				Tailor.Palette.dye_canvas(z.materials.get_meta(Tailor.Palette.ORIGINAL),column)
			else:
				var dye=z.materials.get_meta(id)
				who.style.outfit=column
				who.style.coat=n/6 if n<36 else 0
				var top=preload("res://looks.gd").TOP[[0,0,1,2,0,2][who.style.coat]]
				dye.set_shader_parameter("stock_colour",who.cloth_tint(Color(top)))
				dye.set_shader_parameter("outfit",column)
		stage.add_child(mesh)
		mesh.rotation_order=EULER_ORDER_ZXY
		mesh.rotation=pose(id)
		var bound=z.bounds(stage)
		var center=bound.get_center()
		cam.size=maxf(bound.size.x,bound.size.y)*1.089
		cam.look_at_from_position(center+Vector3(.0,.0,2.12),center)
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im=view.get_texture().get_image()
		var path=folder+"/"
		var label="starter_%02d"%n if starter else id
		if im.save_png(path+"study_"+label+".png")!=OK:break
		im.resize(72,72,Image.INTERPOLATE_LANCZOS)
		im.fix_alpha_edges()
		var region=im.get_used_rect()
		if region.size.x<24 or region.size.y<19:break
		if starter:
			im.convert(Image.FORMAT_RGBA8)
			plate.blit_rect(im,Rect2i(0,0,72,72),Vector2i(72*(n%6),72*(n/6)))
		elif im.save_png(path+"item_"+id+".png")!=OK:break
		print("PASS  in-engine item ",id," ",region)
		n+=1
		mesh.free()
	if starter and n==items.size():
		if plate.save_png(folder+"/starter_sheet.png")!=OK:quit(2);return
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",n," checks, ",items.size()-n," failures")
	quit(0 if n==items.size() else 1)
