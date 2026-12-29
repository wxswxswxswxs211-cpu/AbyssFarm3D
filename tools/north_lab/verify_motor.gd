extends "res://verify_port.gd"
# Run in an isolated empty profile. Travel and repairs go through real controls,
# then a separate save/restore pass checks discarded and damaged records.
var m
var b

func approach(x,z):
	var p=b+Vector3(x,0.,z)-M.ORIGIN
	var ok=walk(p.x,p.z)
	t.check(ok,"walk to %s %s"%[x,z])
	return ok

func action(key,point):
	use("motor:"+key,m.matrix()*point)
	m.tick(.98)
	if key.begins_with("seat") and m.seat>=0:secure_driver()

func secure_driver():
	# Actuate the real interior latch and starter, including any second
	# door deliberately left open by a multi-seat access audit.
	if m.site>=0:
		for i in m.cabin.count(m):
			if i!=m.seat and m.cabin.latch(m,i):m.cabin.set_door(m,i,false)
	if m.cabin.latch(m,m.seat):t.press_key(KEY_E)
	m.tick(.5)
	if m.seat==0 and m.engine.cut:
		t.press_key(KEY_I)
		m.tick(.52)

func exit_car():
	t.press_key(KEY_F)
	for i in 90:m.tick(1./60.)

func supply(i):
	var id=m.IDS[i]
	var p=m.bench[i]
	approach(18.42,p.z-b.z)
	use(id,p+Vector3.UP*m.SIZES[i]*.5)
	t.check(g.owns(id) and not g.drops[id].visible,"pick up "+id)
	t.check(g.ui.icon_for(id)!=null,"icon "+id)

func visitor():
	approach(14.,10.24)
	action("0",Vector3(0,.87,-2.11))
	g.ui.status()
	t.check(m.opened[0] and m.inspected and g.ui.dashboard.panel.visible,"inspect at raised bonnet")
	for i in 2:
		approach(17.7,10.31)
		supply(i)
		approach(17.7,10.31);approach(14.,10.24)
		action("install",Vector3(0,.66,-1.85))
		t.check(m.parts[i] and g.slots[m.IDS[i]]=="used","secure component "+str(i))
	action("0",Vector3(0,1.86,-1.29))
	g.ui.status()
	t.check(not g.ui.dashboard.panel.visible,"hide dashboard on foot")
	approach(17.7,10.31);supply(2)
	approach(15.97,8.39)
	action("wheel",Vector3(-.89,.344,-1.39))
	t.check(m.parts.all(func(v):return v) and g.slots.motor_wheel=="used","all four wheels mounted")
	approach(16.2,10.48);approach(1.56,10.48);approach(1.04,5.64)
	var station=g.region.stations
	use("petrol_11",station.defaults.petrol_11+Vector3.UP*.123)
	t.check(g.owns("petrol_11"),"station jug")
	var count=station.reserves["11"]
	use("pump:11",b+station.TARGET)
	t.check(station.litres.petrol_11==1 and station.reserves["11"]==count-1,"station to jug")
	approach(11.57,5.56);approach(11.64,3.58);approach(14.,3.49)
	action("1",Vector3(0,.91,2.13))
	t.check(m.opened[1] and m.angles[1]>.9,"tailgate up")
	action("rack",Vector3(.226,.68,1.795))
	t.check(m.rack=="petrol_11" and not g.owns("petrol_11") and is_instance_valid(m.reserve_mesh),"stow full spare jug in cargo bay")
	t.check(not g.move_item("petrol_11","grip") and not m.jug(g),"no refuel from closed inventory")
	g.running_tests=true;g.field_test=false
	g.store_game("user://rack.json")
	var sample=JSON.parse_string(FileAccess.get_file_as_string("user://rack.json"))
	var wrong=sample.duplicate(true);wrong.motor.rack=""
	t.check(not g.street.valid(wrong),"reject dangling jug")
	wrong=sample.duplicate(true);wrong.quick[0]="petrol_11"
	t.check(not g.play.load_state(wrong),"reject jug in quick bar while stowed")
	m.transfer(g)
	g.restore("user://rack.json")
	t.check(g.slots.petrol_11=="rack" and m.rack=="petrol_11" and station.litres.petrol_11==1,"restore full reserve and open tailgate")
	g.running_tests=false;g.field_test=true
	action("rack",Vector3(.226,.68,1.795))
	t.check(g.owns("petrol_11") and not m.rack and not m.reserve_mesh,"retrieve jug once")
	action("1",Vector3(0,1.68,2.87))
	t.check(not m.opened[1],"tailgate down")
	approach(16.,3.48);approach(16.,5.42)
	action("fuel",Vector3(-.945,.792,1.574))
	t.check(m.fuel==1. and station.litres.petrol_11==0 and g.owns("petrol_11"),"jug emptied into tank and retained")
	action("fuel",Vector3(-.945,.792,1.574))
	t.check(m.fuel==1.,"empty jug cannot create fuel")
	approach(16.,3.5)
	for i in [3,1,2,0]:
		var side=-1. if i%2==0 else 1.
		var z=-.367 if i<2 else .741
		approach(14.-side*2.31,3.5)
		approach(14.-side*2.31,7.-z)
		action(str(i+2),Vector3(side*.915,.88,z))
		t.check(m.opened[i+2],"open door "+str(i))
		action("seat"+str(i),Vector3(side*.69,.796,z))
		t.check(m.seat==i and not m.opened[i+2] and g.pawn.collision_layer==0,"sit and close "+str(i))
		if m.seat!=i:return
		g.camera_tick(.1)
		t.check(g.first and not g.pawn.visible,"entry keeps first person "+str(i))
		t.press_key(KEY_H);g.camera_tick(.1)
		t.check(not g.first and g.pawn.visible,"orbit from seat "+str(i))
		t.press_key(KEY_H);g.camera_tick(.1)
		t.check(g.first and not g.pawn.visible,"inside view "+str(i))
		if i==0:break
		m.drive(g,.12,Vector2.UP,false)
		t.check(m.speed==0.,"no passenger throttle")
		exit_car()
		t.check(m.seat==-1 and g.pawn.collision_layer!=0,"exit "+str(i))
		g.first=true
		approach(14.-side*2.31,3.5)

func travelling():
	t.press_key(KEY_L)
	t.check(m.lamps and m.lights[0].visible,"headlights")
	t.press_key(KEY_F4)
	t.check(g.region.stop==10,"no teleport behind the wheel")
	for i in 6:
		m.parts[i]=false
		m.drive(g,.1,Vector2.UP,false)
		t.check(m.speed==0.,"cannot start with part missing "+str(i))
		m.parts[i]=true
		m.opened[i]=true
		m.drive(g,.1,Vector2.UP,false)
		t.check(m.speed==0.,"interlock for open panel "+str(i))
		m.opened[i]=false
	var block=StaticBody3D.new()
	var col=CollisionShape3D.new()
	col.shape=BoxShape3D.new();col.shape.size=Vector3(4.,1.25,.084)
	block.add_child(col);g.zone.add_child(block)
	block.position=m.position+Vector3(0,.625,2.42)
	block.force_update_transform()
	var original=m.position
	m.drive(g,.3,Vector2.UP,false)
	t.check(m.speed==0. and m.position.distance_to(original)<.16,"thin wall stops a long physics step")
	block.position=m.position+Vector3(1.7,.84,0.)
	col.shape.size=Vector3(.12,1.68,4.6)
	block.force_update_transform()
	m.leave(g)
	t.check(m.seat==-1 and g.pawn.position.x<m.position.x-1.,"parked next to wall uses opposite exit")
	m.sit(g,0);m.tick(1.);g.first=true
	col.shape.size=Vector3(4.,1.68,4.6);block.position=m.position+Vector3.UP*.84
	block.force_update_transform();m.leave(g)
	t.check(m.seat==0,"all exits blocked stays in car")
	block.free()
	g.kit.raining=true;g.kit.shelter=false;g.kit.clock=1.
	var soles=g.kit.soles.duplicate()
	g.kit.tick(.1)
	t.check(not g.kit.outdoors and soles==g.kit.soles,"closed cabin shelters passengers")
	g.kit.raining=false
	var snow=g.zone.shift.snow_depth
	g.zone.shift.snow_depth=.35
	var depth=g.region.powder(g)
	m.drive(g,.14,Vector2.UP,false)
	t.check(depth>.1 and m.speed<.65,"thick snow on apron limits acceleration")
	g.zone.shift.snow_depth=snow;m.speed=0.
	g._physics_process(DT)
	t.check(m.seat==0 and g.pawn.position.distance_to(m.position)<1.1 and not g.lock,"real physics frame with vehicle controls")
	for step in 150:
		m.drive(g,DT,Vector2.UP,false)
		if m.position.z-b.z>=22.:break
	print("APRON ",m.position-b," speed ",m.speed)
	t.check(m.speed>5.,"leave service bay")
	t.press_key(KEY_F)
	t.check(m.seat==0,"reject unsafe exit in motion")
	for i in 94:
		m.drive(g,DT,Vector2(1.,-.23),false)
		if absf(wrapf(m.heading-PI*.5,-PI,PI))<.065:break
	print("CORNER ",m.position-b," heading ",m.heading)
	for i in 455:
		var turn=clampf((m.heading-PI*.5)*3.,-1.,1.)
		m.drive(g,DT,Vector2(turn,-1.),false)
		if i%20==0:g.region.tick(g,DT*20)
	print("HIGHWAY ",m.position-b," heading ",m.heading," odometer ",m.distance)
	t.check(m.distance>=100. and m.position.x<b.x-65.,"drive 100 metres along harbor road")
	t.check(absf(m.fuel+m.distance*.00112-1.)<.0001,"distance metering")
	t.check(g.pawn.position.distance_to(m.position)<1.05,"driver follows chassis")
	g.camera_tick(.1)
	t.check(m.driving_arms.visible and m.driving_arms.get_node(m.driving_arms.skeleton)==g.rig,"first-person hands share seated bones")
	# Continue west through two terrain cell boundaries and reach the skyline.
	for i in 1650:
		m.drive(g,DT,Vector2.UP,false)
		if i%24==0:g.region.tick(g,.4)
		if m.speed==0.:break
	print("URBAN ",m.position-b," speed ",m.speed)
	t.check(m.position.x<4710. and m.speed>5. and port.root,"continuous service to city drive")
	for i in 125:m.drive(g,DT,Vector2.ZERO,true)
	t.check(m.speed==0. and not m.goals().has(false),"brake and complete")
	var weather=g.zone.shift
	var old_ice=weather.ice
	weather.ice=0.;m.speed=10.;m.drive(g,.15,Vector2.ZERO,true)
	var dry=m.speed
	weather.ice=1.;m.speed=10.;m.drive(g,.15,Vector2.ZERO,true)
	t.check(m.speed>dry+.3,"slower braking on a frozen road")
	weather.ice=old_ice;m.speed=0.
	t.press_key(KEY_V);g.camera_tick(.1)
	t.check(not g.first and g.pawn.visible,"chase view")
	m.drive(g,.18,Vector2.DOWN,false)
	t.check(m.speed<0.,"reverse")
	m.drive(g,.22,Vector2.ZERO,true)
	var left=m.fuel;m.fuel=.00001
	m.drive(g,.14,Vector2.UP,false)
	t.check(m.fuel==0. and m.speed==0.,"last drop stops motor")
	m.drive(g,.14,Vector2.UP,false)
	t.check(m.speed==0.,"empty tank interlock")
	m.fuel=left

func saved():
	g.running_tests=true;g.field_test=false
	var file="user://motor_check.json"
	g.store_game(file)
	var d=JSON.parse_string(FileAccess.get_file_as_string(file))
	t.check(d is Dictionary and d.has("motor"),"vehicle saved")
	if not d is Dictionary:return
	var at=m.position
	var tank=m.fuel
	m.leave(g)
	t.check(m.seat==-1 and g.pawn.collision_layer!=0,"driver leaves safely")
	m.fuel=0.;m.position=b
	g.restore(file)
	t.check(m.seat==0 and m.speed==0. and m.position.distance_to(at)<.01 and absf(m.fuel-tank)<.0001 and m.lamps,"restore parked driver, fuel and headlights")
	for key in ["motor","part","tank","open","hidden","angle","road","p","wheel","slot"]:
		var bad=d.duplicate(true)
		match key:
			"motor":bad.erase("motor")
			"part":bad.motor.parts[0]=false
			"tank":bad.motor.fuel=13.
			"open":bad.motor.doors[4]=1
			"hidden":bad.scene.drops.motor_rad=[0,0,0]
			"angle":bad.motor.slope[0]=2
			"road":bad.motor.xyz[0]=8800.
			"p":bad.p[0]+=50.
			"wheel":bad.motor.parts[4]=false
			"slot":bad.items.erase("motor_wheel")
		t.check(not g.street.valid(bad),"reject invalid "+key)
	d.erase("motor")
	for id in m.garage.places:
		d.items.erase(id);d.scene.drops.erase(id)
	for id in m.IDS:
		d.items.erase(id);d.scene.drops.erase(id)
	d.p=[b.x+14.,b.y+.02,b.z+7.]
	var old="user://motor_legacy.json"
	var f=FileAccess.open(old,FileAccess.WRITE)
	f.store_string(JSON.stringify(d));f.close()
	var bytes=FileAccess.get_file_as_bytes(old)
	g.restore(old)
	t.check(g.pawn.position.distance_to(b+Vector3(16.4,.03,10.6))<.01,"move prior apron save out of new chassis")
	t.check(bytes==FileAccess.get_file_as_bytes(old) and m.seat==-1 and m.fuel==0. and m.parts==m.START_PARTS,"restore previous version without rewriting file")
	for i in 3:
		var id=m.IDS[i]
		t.check(g.slots[id]=="world" and g.drops[id].position.distance_to(m.bench[i])<.001,"place original "+id)
	g.running_tests=false;g.field_test=true

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --motor with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	t.check(g.motor_test and g.field_test and g.region.stop==10 and m.body!=null,"service start")
	t.check(not m.goals().has(true),"cold checklist")
	t.press_key(KEY_TAB);g.ui.show_tasks(true)
	t.check(g.ui.flags[6].text.contains("100"),"motor objectives")
	t.press_key(KEY_TAB)
	visitor()
	if m.seat==0:
		travelling()
		saved()
	t.check(m.seat==-1,"test finished on foot")
	if m.seat<0:
		t.press_key(KEY_F4)
		t.check(g.region.stop==11,"patrol tour available")
		for i in 6:t.press_key(KEY_F4)
		t.check(g.region.stop==10 and m.body!=null,"stream back to station")
		approach(-14.,10.77);approach(-14.,7.1)
		use("motor:wreck",b+Vector3(-14.,.84,4.))
		t.check(m.seat==-1 and g.note.contains("烧毁"),"black wreck remains inert")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
