extends SceneTree
# Re-bake the small inventory cards directly from the game geometry.
const Motors=preload("res://engine_models.gd")
const SHOP=["v6","v8","v12","carrier","battery","reservoir","plugs","motor_block","motor_rad","motor_wheel"]
const Drinks=preload("res://drink_art.gd")
const Accessories=preload("res://quiet_parts.gd")
const Tools=preload("res://hand_tools.gd")
func _initialize():call_deferred("capture")
func capture():
	var path=OS.get_environment("NORTH_QA_PROOF")
	if not path or DisplayServer.get_name()=="headless":quit(2);return
	var z=preload("res://district.gd").new()
	root.add_child(z)
	Tools.new().build(z)
	Accessories.new().build(z)
	Drinks.new().build(z)
	var v=SubViewport.new()
	v.size=Vector2i(288,288)
	v.own_world_3d=true
	v.transparent_bg=true
	v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam=Camera3D.new()
	v.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color.WHITE
	cam.environment.ambient_light_energy=.58
	var light=DirectionalLight3D.new()
	v.add_child(light)
	light.rotation_degrees=Vector3(-33.,21.,0.)
	light.light_energy=.87
	var stage=Node3D.new()
	v.add_child(stage)
	var models=Tools.TOOLS.duplicate()
	models.merge(Accessories.PARTS)
	for id in Drinks.COLORS:models[id]=[id,Drinks.HEIGHT]
	models["glass"]=["glass",.267]
	for id in SHOP:models[id]=[id,0.]
	for key in models:
		var h=models[key][1]
		var ob=Motors.piece(z,key) if key in SHOP else z.fit(key,stage,Vector3.ZERO,h)
		if key in SHOP:stage.add_child(ob)
		ob.rotation=Vector3(.16,.335,-.86 if key!="lug" else -.63)
		if key in SHOP:ob.rotation=Vector3(.43,-.57,-.04)
		if key=="glass":ob.rotation=Vector3(.22,-.26,-.31)
		if key in Drinks.COLORS:ob.rotation=Vector3(.34,-.2,-.17)
		if key==Accessories.PACK:ob.rotation=Vector3(.23,-.48,.16)
		if key=="tool_baseball_bat":ob.rotation.y=-.105
		var b=z.bounds(stage)
		var look=b.get_center()
		cam.size=maxf(b.size.x,b.size.y)*1.1
		cam.look_at_from_position(look+Vector3(0.,.0,2.1),look)
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var pic=v.get_texture().get_image()
		pic.save_png(path+"/card_"+key+".png")
		pic.resize(72,72,Image.INTERPOLATE_LANCZOS)
		pic.fix_alpha_edges()
		if pic.get_used_rect().size.x<20 or pic.save_png(path+"/item_"+key+".png")!=OK:
			printerr("Failed ",key);quit(1);return
		print("PASS  render ",key," bounds ",b," pixels ",pic.get_used_rect())
		ob.free()
	print("RESULT %d checks, 0 failures"%models.size())
	quit()
