extends "res://verify_coach.gd"

# Run in an isolated --motor profile. The GPU pass also records the
# actual Forward+ view from outside and from the driver's eyes.
func inspect(d,model):
	var tag=" "+model
	t.check(d.loaded and is_instance_valid(d.panels.get("Hull")),"load pressing"+tag)
	if not d.loaded:return
	var hull=d.panels.Hull
	var salon=d.panels.Saloon
	t.check(hull.mesh.get_meta(&"draw_levels",0)==4 and salon.mesh.get_meta(&"draw_levels",0)==4,"four draw levels"+tag)
	t.check(hull.mesh.surface_get_array_index_len(0)>31500 and salon.mesh.surface_get_array_index_len(0)>19200,"body and interior geometry"+tag)
	var sheet=hull.material_override.get_shader_parameter("surface_map")
	t.check(sheet and sheet.get_size()==Vector2(2048,2048) and sheet.get_image().has_mipmaps(),"shared finish and instruments"+tag)
	t.check(hull.get_child(0).material_override.render_priority>g.zone.post.material_override.render_priority,"glass survives print pass"+tag)
	t.check(d.wheels.size()==4 and d.wheels[0][0].mesh==d.wheels[3][0].mesh and d.wheels[0][0].mesh.surface_get_array_index_len(0)>=1700*3,"four detailed wheels, one mesh"+tag)
	d.distance_lod(0.)
	t.check(d.visible and d.far.all(func(n):return not n.visible),"close shell only"+tag)
	d.distance_lod(73.*73.)
	t.check(d.visible,"linger at outer boundary"+tag)
	d.distance_lod(83.*83.)
	t.check(not d.visible and d.far.all(func(n):return n.visible),"stock at distance"+tag)
	d.distance_lod(73.*73.)
	t.check(not d.visible,"linger at inner boundary"+tag)
	d.distance_lod(5.)
	var arm=d.panels.Steering
	var wheel=d.wheels[0]
	var basis=arm.basis
	var vertices=arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var rim_top=Vector3.ZERO
	for pos in vertices:
		if pos.y>rim_top.y:rim_top=pos
	t.check(rim_top.z<-.021 and rim_top.y>.162 and d.RAKE<0.,"rim top leans away from the driver"+tag)
	var start=wheel[0].position
	d.turn(.216)
	d.spin(1.25,.216,Transform3D.IDENTITY,[.041,.0,.0,.0])
	t.check(not basis.is_equal_approx(arm.basis) and absf(wheel[0].global_position.distance_to(wheel[3].global_position))<.002,"handwheel turns, hub and brake share travel"+tag)
	t.check(not wheel[0].basis.is_equal_approx(wheel[3].basis) and absf(wheel[0].position.y-start.y-.041)<.0002,"disc spins inside fixed caliper"+tag)
	d.display(100./3.6,4800.,true,true)
	t.check(d.indicators.x==1. and d.indicators.y==1. and absf(d.panels.Speed.rotation.z-.383333)<.001 and absf(d.panels.Tacho.rotation.z+.46)<.001,"speed, tachometer and brake switch"+tag)
	d.display(.0,.0,false)
	d.turn(.0)
	d.spin(.0,.0)
	t.check(is_equal_approx(d.panels.Speed.rotation.z,2.3) and is_equal_approx(d.panels.Tacho.rotation.z,2.3),"two zero stops"+tag)

func service_car():
	var d=m.shell.detail
	inspect(d,"quay_estate")
	var mat=m.matrix()
	m.sync_body()
	t.check(not d.wheels[0][0].visible and not d.wheels[0][3].visible,"missing left wheel and caliper")
	await snap("works_empty",mat*Vector3(-3.565,1.367,-3.73),mat*Vector3(.0,.746,-.173))
	var states=m.parts.duplicate()
	var pose=m.angles.duplicate()
	m.parts=[true,true,true,true,true,true]
	m.angles=[1.25,1.67,1.04,1.04,.86,.86]
	m.sync_body()
	for j in 6:
		var panel=d.panels[["Bonnet","Hatch","Leaf0","Leaf1","Leaf2","Leaf3"][j]]
		t.check(panel.transform.is_equal_approx(m.shell.panels[j].transform),"service hinge "+str(j))
	t.check(d.wheels[0][0].visible and d.wheels[0][3].visible,"left wheel installed with brake")
	await snap("works_open",mat*Vector3(-3.602,1.926,-3.967),mat*Vector3(.0,.89,-.124))
	await snap("works_motor",mat*Vector3(-1.271,1.936,-3.391),mat*Vector3(.0,.717,-1.326))
	await snap("works_boot",mat*Vector3(-1.382,1.837,3.947),mat*Vector3(.0,.873,1.661))
	m.angles=pose;m.parts=states;m.sync_body()

func doors_and_wells(car):
	var d=car.detail
	inspect(d,car.model)
	for i in gates.Sites.seats(car.slot):
		gates.toggle(fleet,car,i);m.tick(.12)
		var leaf=d.panels["Leaf"+str(i)]
		t.check(leaf.get_child(0).visible and leaf.get_child(0).transform==Transform3D.IDENTITY and leaf.transform.is_equal_approx(car.leaves[i].transform),"glass follows hinge "+car.model+str(i))
		gates.toggle(fleet,car,i);m.tick(.6)
		t.check(is_zero_approx(leaf.rotation.y),"door returns to jamb "+car.model+str(i))
	for i in 2:
		fleet.set_panel(car,i,true);m.tick(.192)
		var cover=d.panels["Hatch" if i else "Bonnet"]
		t.check(cover.transform.is_equal_approx(car.panels[i].transform) and car.bays[i].get_parent()==car.node and car.bays[i].visible,"same clearance and service parts "+car.model+str(i))
		fleet.set_panel(car,i,false);m.tick(.46)
		t.check(not car.bays[i].visible and is_zero_approx(cover.rotation.x),"close compartment "+car.model+str(i))

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;gates=fleet.doors
	capsule.radius=.286;capsule.height=1.795
	g.zone.shift.set_day(9);g.zone.shift.set_time(911.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	await service_car()
	await relocate(M.ORIGIN+Vector3(464.,.13,.4))
	for slot in [16,17,19,27]:
		var key="press%d_"%slot
		var car=fleet.live[slot]
		var mat=fleet.matrix(car)
		await doors_and_wells(car)
		await snap(key+"glow",mat*Vector3(1.34,.84,-3.939),mat*Vector3(0.,.64,-.456))
		await snap(key+"nose",mat*Vector3(-3.412,1.272,-3.25),mat*Vector3(0.,.682,-.23))
		await snap(key+"long",mat*Vector3(-4.13,1.119,.07),mat*Vector3(0.,.742,.013))
		await snap(key+"tail",mat*Vector3(3.312,1.828,3.45),mat*Vector3(0.,.686,.23))
		await snap(key+"glass",mat*Vector3(-1.926,1.237,-2.39),mat*Vector3(-.41,.926,-.831))
		gates.toggle(fleet,car,0);m.tick(.8)
		await snap(key+"door",mat*(Vector3(-1.989,1.316,.289) if slot==27 else Vector3(-2.783,1.412,.881)),mat*Vector3(-.766,.824,-.103))
		gates.toggle(fleet,car,0);m.tick(.8)
		var end=car.engine_end
		fleet.set_panel(car,end,true);m.tick(1.)
		var s=fleet.SKIN.sign_at(end)
		await snap(key+"bay",mat*Vector3(1.368,2.127,3.48*s),mat*Vector3(0.,.993,1.461*s))
		fleet.set_panel(car,end,false);m.tick(1.)
		if fleet.road.status(slot).fault:repair(car)
		if not fleet.road.status(slot).fuel:refuel(car)
		var reach=target_service(car,"seat0")
		t.check(reach,"reach mounted camera "+str(slot))
		if reach:
			press()
			t.check(m.seat==0,"mounted "+str(slot))
			if m.seat==0:
				var mobile=fleet.live[slot]
				t.check(mobile.detail.panels.Hull.mesh==car.detail.panels.Hull.mesh and not car.node.visible,"cache and hide parked copy "+key)
				m.tick(1.)
				g.first=false;g.camera_tick(.1)
				t.check(g.pawn.visible and mobile.detail.visible and not mobile.far.visible,"chase with driver "+key)
				await driver_photo(key+"drive")
				# Mounted view outside with visible driver and fitted cap.
				g.first=false;g.camera_tick(.1)
				await show_rider(key+"rider",mat*Vector3(-1.823,1.26,-.334),mat*Vector3(-.394,1.101,-.123))
				g.first=true;g.pitch=-.33;g.yaw=m.heading;m.yaw_offset=-.45;g.camera_tick(.1)
				await snap(key+"seat",g.cam.global_position,g.cam.global_transform*Vector3(0,.0,-.74))
				t.check(not g.pawn.visible and m.driving_arms.visible and mobile.detail.visible and m.shell.cabin.is_visible_in_tree(),"shared first-person interior "+key)
				g.first=true;g.pitch=-.557;g.yaw=m.heading;m.yaw_offset=.0;g.camera_tick(.1)
				await snap(key+"instruments",g.cam.global_position,g.cam.global_transform*Vector3(0.,0.,-.551))
				m.leave(g)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
func show_rider(key,view,aim):
	if not proof or DisplayServer.get_name()=="headless":return
	var tr=g.cam.transform;var fov=g.cam.fov
	var before=g.ui.visible
	g.ui.hide();g.hand_view.hide()
	g.cam.fov=44.;g.cam.look_at_from_position(view,aim)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	print("DRIVER ",key," ",g.pawn.is_visible_in_tree()," ",m.shell.detail.close," ",m.shell.detail.panels.Hull.get_child(0).is_visible_in_tree())
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("road_"+key+".jpg"),.94)==OK,"frame "+key)
	g.cam.transform=tr;g.cam.fov=fov;g.ui.visible=before
	await physics_frame
