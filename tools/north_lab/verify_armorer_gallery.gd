extends SceneTree
# Offline orthographic cards. Use the in-world meshes, lighting and labels.
# Save both full-size study cards and the transparent inventory versions.
const Set=preload("res://armorer_mesh.gd")
const Book=preload("res://arsenal_book.gd")
func _initialize():call_deferred("bake")

const REFERENCE=["ns_m14","ns_scarh","ns_sv98","ns_pkm","ns_m249","ns_r12","ns_uzi","ns_rak","ns_ots14","ns_pb","ns_18gas","ns_famas_s","ns_bizon","ns_vss","ns_val","ns_red9","ns_flare","eagle","ns_gold","ns_silver","ns_g19","ns_1911","ns_fnx","ns_revolver","ns_makarov","ns_longhorn","ns_rose","ns_scorpion","ns_mp5","ns_akm","ns_aks","ns_m4glass","ns_m16","ns_fal","ns_famas","ns_aug","ns_svd","ns_mosin","ns_tundra","ns_sks","ns_bk43","ns_pump","ns_vaiga","ns_cross","ns_rpk"]
func pose(key):
	if key!="eagle" and Book.action(key)=="bow":return Vector3(-.95,1.835,-1.439)
	if key in Book.SLING:return Vector3(.395,1.893,-1.431)
	return Vector3(.29,1.783,-1.369)

func bake():
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder or DisplayServer.get_name()=="headless":quit(2);return
	var z=preload("res://district.gd").new()
	root.add_child(z)
	var kit=Set
	kit.new().build(z)
	var view=SubViewport.new()
	view.size=Vector2i(1024,512)
	view.transparent_bg=false
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("62696c")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("e2eff9")
	cam.environment.ambient_light_energy=.75
	for angle in [Vector3(-48.,-47.,0.),Vector3(-28.,137.,0.)]:
		var key=DirectionalLight3D.new()
		view.add_child(key)
		key.rotation_degrees=angle
		key.light_color=Color("ffe2c1") if angle.y<0 else Color("b5dcfb")
		key.light_energy=1.246 if angle.y<0 else 1.03
	var stage=Node3D.new()
	view.add_child(stage)
	var n=0
	for id in REFERENCE:
		var mesh=z.make_asset(id)
		stage.add_child(mesh)
		mesh.rotation_order=EULER_ORDER_ZXY
		mesh.rotation=pose(id)
		var bound=z.bounds(stage)
		var center=bound.get_center()
		cam.size=maxf(bound.size.x*.5,bound.size.y)*1.075
		cam.look_at_from_position(center+Vector3(.0,.0,2.12),center)
		for j in 3:await process_frame
		await RenderingServer.frame_post_draw
		var im=view.get_texture().get_image()
		var path=folder+("/draft_" if "--draft" in OS.get_cmdline_user_args() else "/detail_")
		if im.save_jpg(path+id+".jpg",.965)!=OK:break
		print("PASS  side study ",id)
		n+=1
		mesh.free()
	view.queue_free()
	z.queue_free()
	await process_frame
	print("RESULT ",n," checks, ",REFERENCE.size()-n," failures")
	quit(0 if n==REFERENCE.size() else 1)
