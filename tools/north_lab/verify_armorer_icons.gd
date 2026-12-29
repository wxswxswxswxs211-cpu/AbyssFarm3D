extends SceneTree
# Offline orthographic cards. Use the in-world meshes, lighting and labels.
# Save both full-size study cards and the transparent inventory versions.
const Set=preload("res://armorer_mesh.gd")
const Book=preload("res://arsenal_book.gd")
func _initialize():call_deferred("bake")

func pose(key):
	if key=="carton_quarrel":return Vector3(.12,1.68,-.704)
	if key in Book.GUNS and Book.action(key)=="bow":return Vector3(-.756,1.794,-.928)
	if key in Book.SLING or key in ["awm","barrett","sling1","sling2","double12"]:return Vector3(.125,1.748,-.829)
	if key in Book.GUNS or key in ["eagle","pistol"]:return Vector3(.182,1.835,-1.084)
	if key.begins_with("quiet_"):return Vector3(.288,1.736,-.746)
	if key.begins_with("m_") or key.ends_with("_mag") or key=="mag9":return Vector3(.302,1.867,-.323)
	return Vector3(.39,-.5,-.164)

func bake():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder or DisplayServer.get_name()=="headless":quit(2);return
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var kit=Set.new()
	var ids=kit.list_all()+Set.Imported.IDS+Set.Hush.PARTS.keys()
	kit.build(z,ids)
	var view=SubViewport.new()
	view.size=Vector2i(416,416)
	view.msaa_3d=Viewport.MSAA_4X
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
	cam.environment.ambient_light_energy=.968
	for angle in [Vector3(-46.,-47.,0.),Vector3(-22.,139.,0.),Vector3(22.,16.,0.)]:
		var key=DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees=angle
		key.light_color=Color("ffe2c1") if angle.y<0 else Color("b5dcfb")
		key.light_energy=1.246 if angle.y>0 else 1.03
	var stage=Node3D.new()
	view.add_child(stage)
	var n=0
	for id in ids:
		var print_face=id.ends_with("_box") or (id.begins_with("carton_") and id!="carton_quarrel") or id in ["ammo9","bird12","buck12","slug12","ns_gold","ns_silver","ns_rose"]
		cam.environment.tonemap_exposure=.712 if print_face else 1.243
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
		if region.size.x<10 or region.size.y<7 or im.save_png(path+"item_"+id+".png")!=OK:break
		print("PASS  in-engine item ",id," ",region)
		n+=1
		mesh.free()
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",n," checks, ",ids.size()-n," failures")
	quit(0 if n==ids.size() else 1)
