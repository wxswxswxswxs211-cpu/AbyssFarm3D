extends "res://verify_parked.gd"
const Sites=preload("res://road_sites.gd")
const TRIP_FILE="user://street_audit.json"
var repaired=0
var filled=0
var entered=0
var travelled=0
var original
var petrol

func target_service(car,action):
	if action.begins_with("seat") and not fleet.doors.has(car.slot,int(action.right(1))):
		if not target_service(car,"door"+action.right(1)):return false
		press()
		if not fleet.doors.has(car.slot,int(action.right(1))):return false
	var tr=fleet.matrix(car)
	var side=1. if action in ["seat1","seat3","door1","door3"] else -1.
	var centre=-.296 if Sites.seats(car.slot)==4 else -.084
	if action in ["seat2","seat3","door2","door3"]:centre=.648
	if action=="fuel":centre=1.41
	var expected=fleet.road.service.key(car.slot,action)
	for depth in [2.12,1.9,2.4,1.56,1.42,2.75]:
		for offset in [0.,-.3,.31,-.57,.68,-.88,.96]:
			var pos=Vector3(side*depth,-.006,centre+offset)
			if action=="fix":pos=Vector3(offset,-.006,(depth+1.19)*fleet.SKIN.sign_at(car.engine_end))
			var at=footprint(tr*pos)
			if at==null:continue
			for pick in fleet.road.service.points(car,tr.affine_inverse()*at,true,fleet.doors):
				if pick[0]!=action:continue
				look_at_(at,tr*pick[1])
				if g.focused()==expected:return true
	print("NO_TARGET ",car.slot," ",action," ",g.focused()," ",tr.origin)
	return false

func press():
	t.press_key(KEY_F);g.timeline(.99);m.tick(1.)
	if m.seat>=0:secure_driver()

func repair(car):
	var end=car.engine_end
	var slot=car.slot
	hit(car,end)
	if not target_service(car,"fix"):
		t.check(false,"inspect "+str(slot));return
	press()
	t.check(fleet.road.rows.has(slot) and fleet.road.rows[slot].fault==0,"work under raised lid "+str(slot))
	hit(car,end)
	repaired+=1

func refuel(car):
	var slot=car.slot
	var depot=g.region.stations
	depot.litres[petrol]=2.
	if not target_service(car,"fuel"):
		t.check(false,"filler cap "+str(slot));return
	g.interact(true);g.timeline(.99)
	t.check(is_equal_approx(fleet.road.status(slot).fuel,.5) and is_equal_approx(depot.litres[petrol],1.5),"fuel half litre "+str(slot))
	filled+=1

func driver_photo(label):
	if not proof or DisplayServer.get_name()=="headless":return
	for view in [false,true]:
		g.first=view;g.yaw=m.heading;g.pitch=-.17;g.camera_tick(.1);g.refresh()
		g.frames=551;g.note_time=0.;g.prompts=m.hint(g,"");g.ui.status()
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var key="fleet_"+label+("_cab" if view else "_out")
		t.check(root.get_texture().get_image().save_jpg(proof.path_join(key+".jpg"),.94)==OK,key)
	g.first=false;g.camera_tick(.1)

func drive_site(slot):
	var tag=" car "+str(slot)
	if not fleet.live.has(slot):t.check(false,"registered"+tag);return
	var car=fleet.live[slot]
	var tr=fleet.matrix(car)
	t.check(Sites.START[slot][0]==car.model and tr.origin.distance_to(Sites.START[slot][2])<.014 and absf(angle_difference(Sites.START[slot][3],tr.basis.get_euler().y))<.01,"authored site"+tag)
	for i in Sites.seats(slot):
		t.check(target_service(car,"seat"+str(i)),"reach seat "+str(i)+tag)
	if fleet.road.status(slot).fault:repair(car)
	if not fleet.road.status(slot).fuel:refuel(car)
	if not target_service(car,"seat0"):t.check(false,"driver"+tag);return
	var paint=car.source.get_active_material(0).albedo_color
	var tank=fleet.road.status(slot).fuel
	var wagon=m.legacy_record()
	press()
	if m.seat!=0 or m.site!=slot:t.check(false,"activate"+tag);return
	entered+=1
	var shell=m.shell
	var mobile=fleet.live[slot]
	t.check(m.storage.hold(g)==slot and m.garage.tune(m)==Sites.tuning(slot) and m.fuel==tank and m.ready_to_move(),"own cabinet, engine and fuel"+tag)
	t.check(shell.hubs.size()==4 and not car.node.visible and not car.body.collision_layer and mobile.body.collision_layer==1,"four wheels and single physical car"+tag)
	t.check(mobile.source.get_active_material(0).albedo_color.to_html()==paint.to_html() and fleet.matrix(mobile).origin.distance_to(tr.origin)<.015,"same model"+tag)
	if slot in [0,16,19,27]:
		await driver_photo(str(slot))
		for view in [true,false]:
			g.first=view;g.camera_tick(.1)
			t.check(g.pawn.visible!=view and shell.cabin.is_visible_in_tree() and mobile.node.visible and not mobile.far.visible and m.driving_arms.visible==view,"clear glass and shared cockpit"+tag+str(view))
	var before=m.position
	for axis in [-1.,1.]:
		for j in 32:m.drive(g,1./60.,Vector2(0.,axis),false)
		if before.distance_to(m.position)>.15:break
		m.speed=0.
	for j in 20:m.drive(g,1./60.,Vector2.ZERO,true)
	if m.distance>.15:travelled+=1
	else:print("STUCK ",slot," ",before," ",m.position," ",m.contacts.last_normal," ",m.contacts.walls)
	t.check(m.distance>.15 and m.fuel<tank and m.body.position.distance_to(before)>.09 and m.engine.model==Sites.tuning(slot),"supported road movement"+tag)
	t.check(absf(m.speed)<.08,"brake"+tag)
	var at=m.position
	exit_car()
	t.check(m.seat==-1 and m.site==-1 and not m.home and fleet.road.rows.has(slot) and Sites.origin(fleet.road.rows[slot]).distance_to(at)<.02,"safe exit"+tag)
	if m.seat>=0:m.release(g)
	t.check(wagon==m.legacy_record(),"independent station car"+tag)
	t.check(mobile.node.visible and shell.cabin.visible and mobile.detail.close!=mobile.far.visible,"exterior parked with furnished cabin"+tag)

func travel_log():
	var row=fleet.road.rows[19]
	var car=fleet.live[19]
	if not target_service(car,"seat0"):t.check(false,"return driver");return
	press()
	if m.site!=19:t.check(false,"re-enter");return
	t.check(fleet.road.mobile.has(19) and m.seat==0 and m.parts[0] and m.parts[1],"coupe reattached")
	for i in 90:m.drive(g,1./60.,Vector2.ZERO,true)
	t.press_key(KEY_L);t.press_key(KEY_I)
	t.check(m.lamps and m.engine.cut,"lights on / intentional ignition cut")
	g.slots.pet=m.storage.cell(19,0);g.refresh()
	g.store_game(TRIP_FILE)
	var data=FileAccess.get_file_as_bytes(TRIP_FILE)
	var d=JSON.parse_string(data.get_string_from_utf8())
	t.check(d is Dictionary and g.street.valid(d.duplicate(true)),"valid seated street driver")
	if not d is Dictionary:return
	for prop in ["n","seat","lights","duplicate","fuel","rider","distance","missing","overlap","door","simultaneous"]:
		var copy=d.duplicate(true)
		var road=copy.motor.road
		match prop:
			"n":road.cars[0].n=-1
			"seat":road.seat=2
			"lights":road.cars[0].lights=1
			"duplicate":road.cars[1].n=road.cars[0].n
			"fuel":road.cars[3].fuel=NAN
			"rider":copy.p[0]+=1.
			"distance":road.cars[0].xyz[2]+=140.
			"missing":road.cars=[]
			"overlap":road.site=-1
			"door":copy.motor.street_cars.append([19,2])
			"simultaneous":copy.motor.seat=0
		t.check(not g.street.valid(copy),"invalid fleet record "+prop)
	m.leave(g)
	await relocate(Vector3.ZERO)
	t.check(not fleet.live.has(19),"stream driver car out")
	g.restore(TRIP_FILE);m.tick(1.)
	t.check(m.site==19 and m.seat==0 and m.lamps and m.engine.cut and m.speed==0. and m.position.distance_to(Sites.origin(row))<.01 and is_equal_approx(m.fuel,row.fuel),"reload correct vehicle and ignition")
	t.check(FileAccess.get_file_as_bytes(TRIP_FILE)==data and g.slots.pet==m.storage.cell(19,0),"archive untouched, own cargo")
	if m.site!=19:return
	t.check(fleet.live[19].body==m.body and fleet.road.native.has(19) and not fleet.road.native[19].node.visible,"no duplicate on tile return")
	t.check(not fleet.road.service.damage(m,3.) and not m.parts.has(false),"curb contact is not breakdown")
	t.check(fleet.road.service.damage(m,12.9) and not m.parts[1] and not m.can_roll(),"hard impact breaks cooling")
	m.leave(g)
	var broken=fleet.live[19]
	repair(broken)
	if target_service(broken,"seat0"):
		press()
		t.check(m.site==19 and m.ready_to_move(),"repaired after impact")
		m.leave(g)
	else:t.check(false,"return after impact")
	await relocate(M.ORIGIN+Vector3(414.,.13,1.))
	var sport=fleet.live[27]
	if target_service(sport,"seat1"):
		press()
		t.check(m.seat==1 and m.storage.hold(g)==27 and not m.can_roll() and m.storage.owner_of(g.slots.pet)==19,"sports passenger cannot drive or access other boot")
		m.leave(g)
	else:t.check(false,"passenger")
	m.restore(g,original)
	t.check(fleet.live[19].node.visible and fleet.live[19].body.collision_layer==1 and not fleet.road.rows and not fleet.road.native,"restore originals from pre-fleet save")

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
	original={"motor":m.record()}
	original.motor.erase("road")
	petrol="petrol_2"
	g.slots[petrol]=g.bag_slot();g.refresh()
	t.check(Sites.START.size()==fleet.SITES.size(),"all authored parking sites covered")
	for span in [[0,8],[9,15],[16,28],[29,40],[41,46]]:
		await relocate(Sites.START[span[0]][2]+Vector3(0.,.18,3.2))
		for slot in range(span[0],span[1]+1):
			await drive_site(slot)
	print("FLEET active ",entered," mobile ",travelled," fixed ",repaired," fueled ",filled)
	t.check(entered==fleet.SITES.size() and travelled==entered and repaired>10 and filled>=4,"drive all")
	await relocate(M.ORIGIN+Vector3(501.,.13,1.))
	if fleet.road.rows.size()==fleet.SITES.size():await travel_log()
	else:t.check(false,"all moved before save audit")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
