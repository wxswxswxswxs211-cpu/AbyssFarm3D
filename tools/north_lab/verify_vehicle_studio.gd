extends SceneTree
const Shape=preload("res://convoy_shapes.gd")
const Coach=preload("res://coach_detail.gd")
var folder=OS.get_environment("NORTH_QA_PROOF")
var cam
var count=0
var bad=0

func _initialize():call_deferred("start")

func shoot(id,d,where,look,fov,tag):
	cam.fov=fov
	cam.look_at_from_position(where,look)
	for j in 2:await process_frame
	await RenderingServer.frame_post_draw
	var path=folder.path_join("profile_"+id+tag+".jpg")
	if root.get_texture().get_image().save_jpg(path,.966)==OK:count+=1;print("PASS  view ",id,tag)
	else:bad+=1

func start():
	if not folder or DisplayServer.get_name()=="headless":quit(2);return
	root.size=Vector2i(1200,722)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_size=root.size
	root.msaa_3d=Viewport.MSAA_4X
	var scene=Node3D.new()
	root.add_child(scene)
	cam=Camera3D.new();cam.near=.024
	scene.add_child(cam)
	cam.environment=Environment.new()
	var env=cam.environment
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("5b7a9d");sky.sky_horizon_color=Color("ccd6dc")
	sky.ground_horizon_color=Color("aab0b3");sky.ground_bottom_color=Color("494746")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e2eff9")
	env.ambient_light_energy=.61
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.
	env.ssao_enabled=true;env.ssao_radius=.75;env.ssao_intensity=2.5
	var sun=DirectionalLight3D.new()
	scene.add_child(sun)
	sun.rotation_degrees=Vector3(-38.,217.,0.)
	sun.shadow_enabled=true;sun.directional_shadow_max_distance=32.
	sun.light_color=Color("ffe8cb");sun.light_energy=2.08
	var floor_node=MeshInstance3D.new()
	scene.add_child(floor_node)
	var p=PlaneMesh.new()
	p.size=Vector2(446.,446.);floor_node.mesh=p;floor_node.position.y=-.008
	var tile=StandardMaterial3D.new()
	tile.albedo_color=Color("858583");tile.roughness=.86
	floor_node.material_override=tile
	var select=OS.get_cmdline_user_args()
	var extra=select.has("--detail")
	if "--case" in select:
		root.transparent_bg=true
		root.content_scale_size=Vector2i(256,256)
		root.size=Vector2i(256,256)
		floor_node.hide()
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color.TRANSPARENT
		var luggage=preload("res://luggage_rack.gd")
		luggage.loose(luggage.stock(112),scene,Vector3.ZERO,true)
		cam.fov=34.
		cam.look_at_from_position(Vector3(.78,.614,.616),Vector3.UP*.14)
		for j in 4:await process_frame
		await RenderingServer.frame_post_draw
		var err=root.get_texture().get_image().save_png("res://finishes/item_bike_case.png")
		print("PASS  case" if err==OK else "FAIL case")
		print("RESULT 1 checks, ",int(err!=OK)," failures")
		quit(err);return
	var ids=[]
	var list=Shape.MODELS.duplicate()
	list.merge(preload("res://marina_shapes.gd").MODELS)
	for id in list:
		if "--"+id in select or "--all" in select:ids.append(id)
	for id in ids:
		var data=list[id]
		var n=Node3D.new();scene.add_child(n)
		var view=Coach.new();n.add_child(view)
		var pack=Coach.shapes(id)
		if not pack:
			print("FAIL  ",id)
			bad+=1;n.free();continue
		Coach.inks()
		var tone=Color(data.profile[5][0])
		view.dye=Vector4(tone.r,tone.g,tone.b,.43)
		view.set_process(false)
		var parts={}
		for label in pack:
			if label in ["Wheel","Caliper"]:continue
			parts[label]=view.add_piece(pack[label],label)
		if data.has("axles"):
			for z in data.axles:
				for s in ([-1.,1.] if data.profile[0]>.0 else [0.]):
					for k in ["Wheel","Caliper"]:
						if not k in pack:continue
						var wheel=view.add_piece(pack[k],k+"A"+str(n.get_child_count()))
						wheel.position=Vector3(s*data.profile[0],data.profile[1],z)
						wheel.rotation.y=PI if s<0 else 0.
		var scale_factor=maxf(1.682,data.size.z)
		var height=data.height
		var aim=Vector3(0.,height*.472,.0)
		var near_pos=Vector3(-scale_factor*.938,height*.969,-scale_factor*1.081)
		if data.category=="lorry":near_pos.y+=.671
		await shoot(id,data,near_pos,aim,30.1,"")
		if extra:
			await shoot(id,data,Vector3(.818,.479,1.134)*scale_factor,aim,30.,"_back")
			await shoot(id,data,Vector3(-1.583*scale_factor,height*.585,.01),aim,26.,"_side")
			if data.category not in ["bike","boat"]:
				var eye=Vector3(-.425,1.218+data.lift,data.dz-.14)
				await shoot(id,data,eye,eye+Vector3(.17,-.469,-1.),77.,"_wheel")
		n.free()
	print("RESULT %d checks, %d failures"%[bad+count,bad]);quit(0 if bad==0 else 1)
