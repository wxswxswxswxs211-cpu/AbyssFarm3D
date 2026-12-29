extends "res://verify_shutters.gd"
# --headless -s verify_freight.gd -- --quay in a clean isolated profile.
var cargo
var case_id
var jug_id
var manifest

func look(point):
	var d=g.eye().direction_to(point)
	t.head(g.pawn.position,atan2(-d.x,-d.z),asin(d.y))

func load_file():
	g.running_tests=true;g.field_test=false
	g.restore(SAVE)
	g.running_tests=false;g.field_test=true

func persistence(state):
	var data=snapshot()
	t.check(data.freight.where==state and g.street.valid(data.duplicate(true)) and g.play.load_state(data.duplicate(true)),"consistent "+state)
	cargo.at=Vector3(50,0,50);cargo.hp=3;cargo.loaded=false;cargo.carrying=false
	load_file()
	t.check(cargo.hp==data.freight.hp and cargo.loaded==(state=="wagon") and cargo.carrying==(state=="hands") and cargo.at.x>4900.,"reload "+state)
	return data

func obsolete():
	var data=snapshot()
	for code in ["missing","duplicate","bad_lid","impossible","broken","active","bad_point"]:
		var bad=data.duplicate(true)
		match code:
			"missing":bad.erase("freight")
			"duplicate":bad.scene.drops.can_freight=[0.,0.,0.]
			"bad_lid":bad.freight.lid=1.2
			"impossible":bad.freight.where="wagon";bad.freight.open=true
			"broken":bad.freight.hp=0
			"active":bad.freight.where="hands";bad.active="knife"
			"bad_point":bad.freight.p[2]=INF
		t.check(not g.street.valid(bad),"reject "+code)
	data.erase("freight")
	data.opened.erase("can_freight")
	for id in cargo.STOCK:data.items.erase(id)
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	var text=JSON.stringify(data)
	file.store_string(text);file.close()
	cargo.hp=0
	load_file()
	t.check(cargo.hp==4 and not cargo.opened and not cargo.loaded and cargo.at.is_equal_approx(cargo.HOME),"P3Z creates warehouse box")
	t.check(FileAccess.get_file_as_string(SAVE)==text,"migration leaves original save untouched")

func warehouse():
	visit_at(420.8,-42.04)
	await t.wait_frames(2)
	var point=cargo.at+Vector3.UP*.28
	look(point)
	t.check(g.focused()==cargo.KEY and not g.near("can_freight") and not g.near("gauze_freight"),"sealed before interaction")
	t.press_key(KEY_F);g.timeline(.08);g.cancel()
	t.check(not cargo.opened,"cancel before latch")
	use(cargo.KEY,point)
	cargo.tick(g,.08)
	t.check(cargo.opened and not g.near("can_freight"),"no early grab through lid")
	persistence("floor")
	t.check(cargo.opened and cargo.lid>.1 and cargo.lid<.5,"partial lid restored")
	cargo.tick(g,1.)
	t.check(g.near("gauze_freight") and g.near("can_freight"),"real contents accessible")
	t.press_key(KEY_TAB)
	g.ui.show_tasks(false)
	t.check(g.inspection and g.ui.uid("near0")=="gauze_freight" and g.ui.uid("near1")=="can_freight" and g.ui.cells.near0.is_visible_in_tree() and g.ui.cells.near1.is_visible_in_tree(),"both items in vicinity")
	var dest=g.bag_slot()
	t.drag("near0",dest)
	t.check(g.slots.gauze_freight==dest and g.ui.uid("near0")=="can_freight","drag one item into inventory")
	t.press_key(KEY_TAB)
	t.check(g.owns("gauze_freight") and not cargo.box.get_node("Gauze").visible and cargo.box.get_node("Tin").visible,"one picked, one left")
	t.press_key(KEY_G);cargo.tick(g,.5)
	t.check(not cargo.opened and not g.near("can_freight") and not g.drops.can_freight.visible,"closed contents hidden")
	t.press_key(KEY_G);g.camera_tick(.15)
	t.check(cargo.carrying and cargo.body.collision_layer==0 and g.active=="","carry with empty hands")
	t.press_key(KEY_TAB);t.press_key(KEY_C);t.press_key(KEY_SPACE);t.press_key(KEY_1);t.mouse_press(MOUSE_BUTTON_LEFT)
	t.check(not g.inspection and not g.jumped and not g.play.stance and not g.lock and not g.active,"no competing action")
	t.head(g.pawn.position,0.,-.14)
	await t.wait_frames(4)
	for mode in [true,false]:
		var ik=cargo.carry.view if mode else cargo.carry.body
		print("GRIP ",mode," ",ik.primary_error," ",ik.support_error)
		t.check(g.first==mode and g.hand_view.visible==mode and ik.primary_error<.06 and ik.support_error<.06,"grip alignment "+str(mode))
		t.press_key(KEY_H);g.camera_tick(.25)
		await t.wait_frames(3)
	persistence("hands")
	var barrier=g.zone.collide(g.zone,g.pawn.position+Vector3(0.,.54,-.55),Vector3(2.,1.08,.1))
	await t.wait_frames(2)
	t.press_key(KEY_G)
	t.check(cargo.carrying,"cannot push box through wall")
	barrier.free()
	await t.wait_frames(2)
	t.press_key(KEY_G);g.camera_tick(.1)
	t.check(not cargo.carrying and cargo.body.collision_layer==1 and cargo.carry.body==null,"lower and release hands")
	look(cargo.at+Vector3.UP*.28)
	t.press_key(KEY_G)
	t.check(cargo.carrying,"pick up after lowering")

func park():
	m.position=location(433.5,-47.);m.heading=0.
	m.driven=true;m.distance=275.;m.sync_body()
	case_id=M.DISPATCH
	jug_id=g.region.stations.litres.keys()[0]
	for id in [case_id,jug_id]:
		g.slots[id]=g.bag_slot()
		g.street.dropped.erase(id)
	g.refresh()
	port.dispatch.refresh(g)

func load_wagon():
	park()
	t.check(walk(425.,-42.2) and walk(433.5,-42.2) and walk(433.5,-43.84),"carry across actual repair bay")
	look(m.matrix()*Vector3(0,.91,2.13))
	t.check(g.focused()=="motor:1" and g.action_hint(g.focused()).contains("后备箱"),"both hands occupied, latch accessible")
	t.press_key(KEY_F);g.timeline(1.25);m.tick(.1)
	t.check(not cargo.by_hatch(g) and m.opened[1],"hatch still lifting")
	m.tick(.9)
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_G);cargo.tick(g,.01);g.camera_tick(.1)
	t.check(cargo.loaded and not cargo.carrying and cargo.body.collision_layer==0,"load from rear")
	action("package",port.dispatch.HOLD+Vector3.UP*.135)
	action("rack",Vector3(.226,.68,1.795))
	t.check(g.slots[case_id]=="cargo" and m.rack==jug_id and g.slots[jug_id]=="rack" and cargo.loaded,"all three compartments usable")
	var data=persistence("wagon")
	manifest=data.duplicate(true)
	t.check(cargo.box.position.distance_to(m.matrix()*cargo.HOLD)<.01 and m.rack==jug_id and g.slots[case_id]=="cargo","rebuild whole trunk on restore")
	t.check(data.items.can_freight=="world" and not data.street.dropped.has("can_freight") and g.owns("gauze_freight"),"partial stock survives")
	action("1",Vector3(0,1.68,2.87))
	t.check(not m.opened[1] and not cargo.by_hatch(g),"closed hatch prevents unloading")
	t.press_key(KEY_G);t.check(cargo.loaded,"closed rear remains secured")
	m.sit(g,0)
	var start=m.position
	for i in 125:
		m.drive(g,DT,Vector2.UP,false)
		cargo.tick(g,DT)
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	cargo.tick(g,.1)
	t.check(m.position.distance_to(start)>3. and cargo.box.position.distance_to(m.matrix()*cargo.HOLD)<.01,"box follows moving wagon")
	exit_car()
	var park_at=m.position
	visit_at(-2400.,0.)
	m.stream(g);cargo.tick(g,.1)
	t.check(not port.road and not m.body and not cargo.box.visible,"tiles and vehicle unloaded")
	g.pawn.position=park_at+Vector3.BACK*3.16
	g.region.ensure(g);m.stream(g);m.sync_body();cargo.tick(g,.1)
	t.check(port.road and m.body and cargo.box.visible and cargo.loaded,"return to loaded wagon")
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_G)
	t.check(cargo.carrying and not cargo.loaded and m.rack==jug_id and g.slots[case_id]=="cargo","remove only wood box")
	t.head(g.pawn.position,PI,-.35)
	t.press_key(KEY_G);g.camera_tick(.1)
	t.check(not cargo.carrying and cargo.body.collision_layer==1,"lower near wagon")
	t.check(cargo.hit(g,cargo.body,4) and cargo.hp==0,"break partially emptied box")
	persistence("floor")
	t.check(g.owns("gauze_freight") and "gauze_freight" not in g.street.dropped and "can_freight" in g.street.dropped,"only remaining item spills")
	t.check(not cargo.hit(g,cargo.body,4) and not cargo.box.get_node("Tin").visible,"broken box stays empty")
	use("can_freight",g.drops.can_freight.position)
	t.check(g.owns("can_freight"),"retrieve last item")

func wagon_walk(x,z):
	var p=m.matrix()*Vector3(x,0.,z)-M.ORIGIN
	return walk(p.x,p.z)

func voyage():
	# Restore the already tested loaded wagon. From here the route uses
	# continuous steering, on-foot movement, the actual latch and the door.
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest));file.close()
	load_file()
	g.first=true
	action("1",Vector3(0,1.898,2.756))
	t.check(wagon_walk(-1.85,3.16) and wagon_walk(-1.85,-.17),"round to driver's side")
	action("2",Vector3(-.915,.88,-.367))
	action("seat0",Vector3(-.69,.796,-.367))
	m.tick(1.)
	t.check(m.ready_to_move() and cargo.loaded,"set off with all three loads")
	if not m.ready_to_move():return
	var start=m.distance
	var reserve=m.fuel
	for i in 610:
		m.drive(g,DT,Vector2.DOWN,false);cargo.tick(g,DT)
		if m.position.z-M.ORIGIN.z>2.5 or is_zero_approx(m.speed):break
	for i in 50:m.drive(g,DT,Vector2.ZERO,true)
	print("APRON ",m.position-M.ORIGIN)
	t.check(m.position.z-M.ORIGIN.z>2.5,"reverse out through open bay")
	for i in 2400:
		var p=m.position-M.ORIGIN
		var aim=-PI*.5+atan2(p.z+1.82,9.)
		var steer=clampf((m.heading-aim)*3.5,-1.,1.)
		m.drive(g,DT,Vector2(steer,-1.),false);cargo.tick(g,DT)
		if i%24==0:g.region.tick(g,.4)
		if m.position.x-M.ORIGIN.x>881.9 or is_zero_approx(m.speed):break
	for i in 120:
		m.drive(g,DT,Vector2.ZERO,true)
		cargo.tick(g,DT)
	var pos=m.position-M.ORIGIN
	print("SHIPYARD ",pos," metres ",m.distance-start," litres ",reserve-m.fuel)
	t.check(m.distance-start>490. and m.fuel<reserve and absf(pos.x-894.)<4. and is_zero_approx(m.speed),"drive east past pump 11 and stop at canteen")
	if absf(pos.x-894.)>4.:return
	exit_car();g.first=true
	t.check(wagon_walk(-1.68,3.19) and wagon_walk(0.,3.19),"reach rear of parked wagon")
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_G)
	t.check(cargo.carrying and not cargo.loaded,"carry consignment")
	t.check(walk(pos.x-3.19,-10.) and walk(894.,-10.) and walk(894.,-21.47),"cross to canteen with crate")
	var room=port.dock
	var handle=room.leaf.to_global(Vector3(1.04,1.16,0.))
	look(handle)
	t.check(g.action_hint(g.focused()).contains("食堂"),"door usable while carrying")
	use("port:canteen",handle)
	room.tick(g,.9)
	await t.wait_frames(2)
	t.check(room.angle>1.5 and walk(894.,-26.6) and walk(892.51,-26.6) and walk(892.51,-27.1),"walk in to marked receiving point")
	t.head(g.pawn.position,0.,-.39)
	t.press_key(KEY_G);g.camera_tick(.1)
	t.check(cargo.destination(g) and Shop.guide(g).contains("补给已送到"),"deliver remaining supplies")
	t.check(m.rack==jug_id and g.slots[case_id]=="cargo","other loads unaffected")
	persistence("floor")
	t.check(cargo.destination(g) and not g.near("can_freight"),"delivery survives reload without leaking items")
	use(cargo.KEY,cargo.at+Vector3.UP*.25)
	cargo.tick(g,1.)
	use("can_freight",g.drops.can_freight.position)
	t.check(not cargo.destination(g) and g.owns("can_freight") and g.owns("gauze_freight"),"real item retrieved at destination")

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight
	exit_car();g.first=true
	await t.wait_frames(2)
	obsolete()
	await warehouse()
	load_wagon()
	await voyage()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
