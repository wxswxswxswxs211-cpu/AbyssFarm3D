extends "res://verify_fleet.gd"
const CAB_FILE="user://north_cabin_steps.json"

func frame(label,offset=null):
	if DisplayServer.get_name()=="headless" or not proof:return
	var saved=g.cam.transform
	var fov=g.cam.fov
	var before=g.ui.visible
	if offset!=null:
		g.ui.visible=false
		var tr=m.matrix()
		g.cam.look_at_from_position(tr*offset,tr*Vector3(-.814,.974,-.097))
		g.cam.fov=47.
	else:
		g.prompts=m.hint(g,"");g.frames=751;g.note_time=0.;g.ui.status()
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("cabin_"+label+".jpg"),.96)==OK,"capture "+label)
	g.cam.transform=saved;g.cam.fov=fov;g.ui.visible=before

func elapse(seconds):
	var steps=maxi(1,ceili(seconds*60.))
	for i in steps:
		var dt=seconds/steps
		m.drive(g,dt,Vector2.ZERO,false)
		m.tick(dt)
		g.camera_tick(dt)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet
	capsule.radius=.286;capsule.height=1.795
	g.zone.shift.set_day(9);g.zone.shift.set_time(766.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	await relocate(Sites.START[16][2]+Vector3(0.,.18,3.2))
	var car=fleet.live[16]
	var cabinet=m.cabin
	t.check(target_service(car,"seat0"),"open driver door and point through aperture")
	t.press_key(KEY_F);g.timeline(.95)
	t.check(m.seat==0 and m.site==16 and cabinet.busy() and m.engine.cut,"no free engine on entry")
	if m.seat!=0:
		await t.finish();return
	g.first=false
	var shoulder=Vector3(-3.841,1.311,1.436)
	var pos=m.position
	for i in 7:
		elapse(.132)
		if i in [0,2,3,4,6]:await frame("step"+str(i),shoulder)
		t.check(not m.can_roll() and m.speed==0.,"no throttle on threshold "+str(i))
		var place=g.actor.position
		t.press_key(KEY_C);t.press_key(KEY_TAB);t.press_key(KEY_I);t.press_key(KEY_F)
		t.check(g.actor.position.is_equal_approx(place) and not g.inspection and m.engine.cut and m.seat==0,"guard transitions "+str(i))
	elapse(.18)
	t.check(not cabinet.busy() and g.actor.position.is_zero_approx() and cabinet.latch(m,0),"driver sits with door still open")
	t.press_key(KEY_I);m.drive(g,.22,Vector2.UP,false)
	t.check(m.engine.cut and m.position==pos and not m.ready_to_move(),"open driver door inhibits starter")
	g.store_game(CAB_FILE)
	var raw=FileAccess.get_file_as_string(CAB_FILE)
	var d=JSON.parse_string(raw)
	t.check(d is Dictionary and g.street.valid(d.duplicate(true)),"save stopped driver and open door")
	if d is Dictionary:
		var wrong=d.duplicate(true);wrong.motor.road.off=false
		t.check(not g.street.valid(wrong),"no open travelling save")
		g.restore(CAB_FILE);elapse(.06)
		t.check(cabinet.latch(m,0) and m.engine.cut and m.seat==0,"restore door state without starting")
	t.press_key(KEY_E);elapse(.17)
	t.check(fleet.doors.angle(fleet.live[16],0)>.2 and not m.can_roll(),"moving door blocks drive")
	await frame("pull",shoulder)
	elapse(.42)
	t.check(cabinet.ready(m) and m.can_roll() and not m.ready_to_move(),"closed but ignition off")
	for i in [1,2,3,0]:
		t.press_key(KEY_C);elapse(.34)
		t.check(cabinet.busy() and m.seat!=i,"cross console "+str(i))
		elapse(.53)
		t.check(m.seat==i and g.actor.position.is_zero_approx() and g.pawn.position.distance_to(m.matrix()*m.seating())<.004,"land in cushion "+str(i))
		if i!=0:
			t.press_key(KEY_I);m.drive(g,.21,Vector2.UP,false)
			t.check(m.position==pos and not m.ready_to_move(),"passenger cannot drive "+str(i))
	t.press_key(KEY_I);elapse(.18)
	t.check(m.engine.mode=="running" and not m.ready_to_move(),"starter transient")
	elapse(.4);t.press_key(KEY_C);t.press_key(KEY_E)
	t.check(m.ready_to_move() and not cabinet.busy() and m.seat==0 and not cabinet.latch(m,0),"running driver stays put")
	g.first=true;m.yaw_offset=-.08;g.pitch=-.343;g.camera_tick(.1);await frame("dash")
	g.first=false;g.camera_tick(.1)
	t.press_key(KEY_I);elapse(.68)
	t.press_key(KEY_F)
	elapse(.53)
	t.check(m.seat==0 and cabinet.latch(m,0) and not m.can_roll(),"open door before stepping down")
	await frame("stepout",shoulder)
	elapse(1.)
	t.check(m.seat<0 and g.pawn.collision_layer!=0 and g.actor.position.is_zero_approx() and not fleet.doors.has(16,0),"clear sill then close, standing collision restored")
	car=fleet.live[16]
	t.check(target_service(car,"seat1"),"passenger side reachable")
	t.press_key(KEY_F);g.timeline(.98);g.first=true;elapse(.5)
	await frame("low")
	elapse(.61);t.press_key(KEY_F);elapse(1.23)
	t.check(m.seat<0 and fleet.doors.has(16,1) and fleet.doors.angle(car,1)>.9,"intentional open door retained on exit")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
