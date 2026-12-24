extends RefCounted
func bake(g):
	# One isolated orthographic portrait per inventory mesh. No capture of the game HUD.
	var v=SubViewport.new()
	v.size=Vector2i(112,112)
	v.transparent_bg=true;v.own_world_3d=true;v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	g.add_child(v)
	var cam=Camera3D.new();v.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color.WHITE;cam.environment.ambient_light_energy=.65
	var light=DirectionalLight3D.new();v.add_child(light)
	light.rotation_degrees=Vector3(-53.,-28.,0.);light.light_energy=1.24
	var stage=Node3D.new();v.add_child(stage)
	var baked=[]
	for id in g.WORLD:
		var model=g.WORLD[id][1]
		if model in baked:continue
		baked.append(model)
		var obj=g.item(id,stage,Vector3.ZERO,g.WORLD[id][3])
		if model in ["pistol","double12"]:
			obj.rotation=Vector3(0.,PI*.5,-.49)
		var b=g.zone.bounds(stage)
		var look=b.get_center()
		cam.size=maxf(b.size.x,maxf(b.size.y,b.size.z))*1.37
		cam.look_at_from_position(look+Vector3(.73,.76,1.54),look)
		await g.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var pic=v.get_texture().get_image()
		pic.save_png(ProjectSettings.globalize_path("res://art/thumb_"+model+".png"))
		obj.free()
	v.queue_free()
	print("THUMBS ",baked.size())
