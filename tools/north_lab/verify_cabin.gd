extends "res://verify_motor.gd"
# Use --script verify_cabin.gd -- --motor with a fresh temporary profile.
# Forward+ additionally checks the shader using actual rendered rain and snow.
func check_pose():
	for emitter in [g.kit.rain,g.kit.flakes]:
		var mat=emitter.mesh.material
		if not mat.get_shader_parameter("cabin_active"):return false
		var inverse=mat.get_shader_parameter("world_to_cabin")
		if not inverse is Transform3D:return false
		for seat in m.SEATS:
			var local=seat+Vector3.UP*1.218
			if (inverse*(m.body.global_transform*local)).distance_to(local)>.003:return false
	return true

func check_riders(day):
	var sky=g.zone.shift
	sky.set_day(day)
	sky.set_time(840.)
	sky.set_weather(g,sky.Weather.PRECIPITATION,true)
	var winter=day==24
	for index in 4:
		m.sit(g,index)
		g.kit.temperature=36.8
		for id in g.kit.wet:g.kit.wet[id]=0.
		var soles=g.kit.soles.duplicate()
		var dry=true
		var aligned=true
		for j in 12:
			# Move, turn, pitch and roll between the ordinary stream updates.
			m.heading=.41*j
			m.slope=Vector2(.15*sin(j),.09*cos(j))
			m.position=b+Vector3(14.+.13*j,.04,7.+.36*j)
			m.sync_body()
			g.pawn.transform=m.matrix().translated_local(m.SEATS[index])
			g.kit.previous=g.pawn.position
			g.region.tick(g,DT)
			g.kit.tick(DT)
			aligned=aligned and check_pose()
			dry=dry and not g.kit.outdoors and g.kit.wet.values().max()==0. and soles==g.kit.soles
		var label=" day %d seat %d"%[day,index]
		t.check(aligned,"cabin follows four axes and slope"+label)
		t.check(dry,"dry clothes and unchanged boots"+label)
		t.check((g.kit.flakes.emitting if winter else g.kit.rain.emitting) and g.kit.snowing()==winter,"weather continues"+label)
		g.ui.redraw_bag()
		t.check(g.ui.health.text.begins_with("车内"),"shelter description"+label)
		g.ui.dashboard.tick(g.ui)
		var gauges=g.ui.dashboard.dials
		t.check(gauges.visible and not g.ui.dashboard.panel.visible,"only dials while seated"+label)
		t.check(Rect2(0,0,1366,768).encloses(gauges.get_rect()),"dials within HUD"+label)
		m.release(g)
		g.ui.dashboard.tick(g.ui)
		t.check(not gauges.visible,"hide dials after exit"+label)
	g.pawn.position=m.position+Vector3.RIGHT*4.
	g.kit.clock=0.
	g.kit.tick(.3)
	t.check(g.kit.outdoors and g.kit.wet.values().max()>0.,"wet outside "+str(day))

func shader_samples(emitter):
	# Same material, roof atlas and world coordinates. Put the camera beside
	# each sample to keep distance fading from hiding a false positive.
	var vp=SubViewport.new()
	vp.size=Vector2i(48,48)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera=Camera3D.new()
	vp.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.2
	camera.current=true
	var sample=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(.065,.08)
	quad.material=emitter.mesh.material
	sample.mesh=quad
	vp.add_child(sample)
	for pair in [[Vector3(-.425,1.218,-.16),false],[Vector3(.425,1.218,.824),false],
			[Vector3(0,1.,-.83),false],[Vector3(0,1.41,-.83),true],
			[Vector3(.99,1.2,.2),true],[Vector3(0.,1.65,.3),true]]:
		sample.position=m.matrix()*pair[0]
		camera.position=sample.position+Vector3.BACK*3.5
		for i in 2:await RenderingServer.frame_post_draw
		var pixel=vp.get_texture().get_image().get_pixel(24,24)
		t.check((pixel.a>.04)==pair[1],"render %s %s alpha %.2f"%["snow" if emitter==g.kit.flakes else "rain",pair[0],pixel.a])
	vp.free()

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		push_error("Use -- --motor with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	m=g.motor;b=m.base
	t.check(g.motor_test and m.body!=null,"wagon is available")
	for day in [17,24]:check_riders(day)
	if DisplayServer.get_name()!="headless":
		for emitter in [g.kit.rain,g.kit.flakes]:await shader_samples(emitter)
	g.pawn.position=b+Vector3(54.,0.,5.)
	g.region.tick(g,DT)
	for emitter in [g.kit.rain,g.kit.flakes]:
		t.check(not emitter.mesh.material.get_shader_parameter("cabin_active"),"clear distant cabin")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
