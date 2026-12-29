extends SceneTree
# Offline orthographic cards. Use the in-world meshes, lighting and labels.
# Save both full-size study cards and the transparent inventory versions.
const Set=preload("res://field_kit.gd")
const Tailor=preload("res://tailor_mesh.gd")
func _initialize():call_deferred("bake")

func pose(key):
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
	var kit=Tailor if OS.get_cmdline_user_args().has("--sewn") else Set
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
	for id in items:
		var mesh=z.make_asset(id)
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
		if im.save_png(path+"study_"+id+".png")!=OK:break
		im.resize(72,72,Image.INTERPOLATE_LANCZOS)
		im.fix_alpha_edges()
		var region=im.get_used_rect()
		if region.size.x<24 or region.size.y<19 or im.save_png(path+"item_"+id+".png")!=OK:break
		print("PASS  in-engine item ",id," ",region)
		n+=1
		mesh.free()
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",n," checks, ",items.size()-n," failures")
	quit(0 if n==items.size() else 1)
