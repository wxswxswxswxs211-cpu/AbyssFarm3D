extends "res://verify_motor.gd"
# A real delivery trip in an isolated --ward profile. Drive the same estate
# used by the repair suite, then enter on foot. No F4 after collecting cargo.
const H=M.HOSPITAL
const CASE=M.DISPATCH
const FILE="user://ward_trip.json"
var service

func snapshot():
	g.running_tests=true;g.field_test=false
	g.store_game(FILE)
	g.running_tests=false;g.field_test=true
	return JSON.parse_string(FileAccess.get_file_as_string(FILE))

func load_snapshot():
	g.running_tests=true;g.field_test=false
	g.restore(FILE)
	g.running_tests=false;g.field_test=true

func case_file():
	var d=snapshot()
	t.check(d.port.dispatch=="cargo" and g.street.valid(d.duplicate(true)),"serialise medical cargo")
	for k in ["door","receipt","copy","active","partial","missing","teleport","quick"]:
		var bad=d.duplicate(true)
		match k:
			"door":bad.port.angles[H]=-1.
			"receipt":bad.port.dispatch="used"
			"copy":bad.scene.drops[CASE]=[1.,1.,1.]
			"active":bad.active=CASE
			"partial":bad.items.erase("gauze_ward")
			"missing":bad.port.erase("dispatch")
			"teleport":bad.port.open.pop_back();bad.port.angles.pop_back()
			"quick":bad.quick[3]=CASE
		t.check(not g.street.valid(bad),"reject invalid dispatch "+k)
	var original=g.slots.duplicate()
	for id in g.slots:
		if g.slots[id]!="world":continue
		var space=g.bag_slot()
		if not space:break
		g.slots[id]=space
	var container=service.cargo
	service.move_case(g)
	t.check(g.bag_slot()=="" and g.slots[CASE]=="cargo" and service.cargo==container,"full pack leaves single case in luggage bay")
	g.slots.assign(original)
	action("package",service.HOLD+Vector3.UP*.135)
	t.check(g.owns(CASE) and not is_instance_valid(service.cargo),"unload from parked wagon")
	load_snapshot()
	t.check(g.slots[CASE]=="cargo" and is_instance_valid(service.cargo) and not g.drops[CASE].visible,"restore exactly one cargo case")
	check_seal(service.cargo,"trunk after reload")

func check_seal(p,description):
	var body=p.get_node("Body")
	var shape=g.zone.bounds(p)
	var size=shape.size
	t.check(p.get_meta("placement_bounds").is_equal_approx(shape) and absf(shape.position.y-.0055)<.0005 and size.distance_to(Vector3(.45,.2875,.3185))<.002,"preserved consignment supports "+description+" "+str(shape))
	t.check(body.mesh.get_meta("counts").size()==5 and body.get_active_material(0).get_shader_parameter("cavities").resource_name=="Cabinet_dispatch_11","sealed case finish "+description)
	t.check(g.ui.icon_for(CASE)==g.ui.tex("item_"+CASE) and g.ui.icon_for(CASE)!=g.ui.icon_for("kit_ward"),"distinct case and kit "+description)

func station():
	check_seal(g.drops[CASE],"station")
	t.press_key(KEY_F4)
	t.check(g.region.stop==10,"station preview")
	t.check(approach(19.55,12.99),"approach marked distribution stand")
	var mass=g.burden.update(g)
	use(CASE,M.ORIGIN+M.DOCK+Vector3.UP*.14)
	t.check(g.owns(CASE) and not g.drops[CASE].visible and service.goals(g)[0],"take sealed parcel")
	t.check(is_equal_approx(g.burden.update(g)-mass,6.8),"delivery increases carried weight")
	var hp=g.hp
	g.use(CASE)
	t.check(g.active==CASE and g.hp==hp and not g.lock,"cannot consume sealed kit")
	g.move_item(CASE,"q4")
	t.check(approach(17.27,13.) and approach(17.27,3.49) and approach(14.,3.49),"carry box to back of estate")
	action("1",Vector3(0,.91,2.13))
	action("package",service.HOLD+Vector3.UP*.135)
	t.check(g.slots[CASE]=="cargo" and g.active=="" and CASE not in g.quick,"cargo releases hands and hotbar")
	t.check(is_equal_approx(g.burden.update(g),mass),"stowing case removes weight")
	t.check(not g.move_item(CASE,"grip") and not g.owns(CASE),"no remote access to parcel")
	case_file()
	action("1",Vector3(0,1.68,2.87))
	if not approach(17.,3.49) or not approach(17.,10.38):return false
	visitor()
	t.check(m.seat==0 and g.slots[CASE]=="cargo" and not m.rack,"fuel jug and case coexist independently")
	return m.seat==0

func drive_to_hospital():
	var start=m.position
	for i in 170:
		m.drive(g,DT,Vector2.UP,false)
		if m.position.z-b.z>=22.:break
	for i in 94:
		m.drive(g,DT,Vector2(1.,-.23),false)
		if absf(wrapf(m.heading-PI*.5,-PI,PI))<.065:break
	for i in 1000:
		m.drive(g,DT,Vector2(clampf((m.heading-PI*.5)*3.,-1.,1.),-1.),false)
		if i%20==0:g.region.tick(g,.32)
		if m.position.x-M.ORIGIN.x<381. or m.speed==0.:break
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	print("ARRIVAL ",m.position-M.ORIGIN," distance ",m.distance," fuel ",m.fuel)
	t.check(m.distance>244. and start.distance_to(m.position)>240. and absf(m.position.x-M.ORIGIN.x-364.)<10.,"continuous station to emergency drive")
	t.check(m.fuel>0. and m.fuel<.77 and m.speed==0.,"consume fuel and stop")
	snapshot()
	braking()
	load_snapshot()
	t.check(m.seat==0 and m.speed==0. and g.slots[CASE]=="cargo","resume parked before braking trials")
	exit_car()
	t.check(m.seat==-1,"safe exit by hospital")
	if m.seat>=0:return false
	g.first=true
	var back=m.matrix()*Vector3(0.,0.,3.52)-M.ORIGIN
	if not walk(back.x,back.z+1.95) or not walk(back.x,back.z):return false
	action("1",Vector3(0,.91,2.13))
	action("package",service.HOLD+Vector3.UP*.135)
	action("1",Vector3(0,1.68,2.87))
	t.check(g.owns(CASE) and not is_instance_valid(service.cargo),"retrieve delivery after drive")
	return walk(back.x,-8.) and walk(364.,-11.) and walk(364.,-22.52)

func braking():
	# Compare four identical rolling stops at the ambulance access turn.
	var station=m.position
	var lengths=[]
	for day in [1,9,17,25]:
		var shift=g.zone.shift
		shift.set_day(day)
		shift.set_time(540.)
		shift.set_weather(g,shift.Weather.PRECIPITATION,true)
		m.position=station;m.speed=10.;m.steer=0.;m.heading=PI*.5
		m.drive(g,0.,Vector2.ZERO,true)
		for n in 160:
			m.drive(g,DT,Vector2.ZERO,true)
			if m.speed==0.:break
		var length=station.distance_to(m.position)
		lengths.append(length)
		t.check(m.speed==0. and length>3.5 and shift.season==lengths.size()-1,"stop safely day "+str(day))
	print("BRAKING metres spring/summer/autumn/winter ",lengths)
	t.check(lengths[3]>lengths[1]*1.3,"winter ice increases stopping distance at emergency")

func approach_desk(pt):
	var foot=pt-M.ORIGIN
	return walk(364.,foot.z) and walk(364.+signf(foot.x-364.)*maxf(0.,absf(foot.x-364.)-1.12),foot.z)

func treatment():
	var key="port:"+str(H)
	t.check(g.owns(CASE) and not service.target(g),"cannot sign outside")
	await toggle(H)
	t.check(port.angles[H]>1.5,"open ward")
	t.check(walk(364.,-26.17) and M.indoor(g.pawn.position)==H,"walk into emergency")
	var shift=g.zone.shift
	g.kit.weather(true)
	for day in [1,9,17,25]:
		shift.set_day(day)
		shift.set_time(540.)
		shift.set_weather(g,3,true)
		g.kit.weather(true);g.kit.tick(.25)
		t.check(g.life.enclosed() and g.region.covered(g.pawn.position) and not g.kit.outdoors,"ward weather protection day "+str(day))
	shift.air=-12.
	var open_temp=g.kit.ambient(true)
	await toggle(H)
	t.check(port.angles[H]<.01 and g.kit.ambient(true)>open_temp+3.,"closed door reduces heat loss")
	if not approach_desk(service.destination):return false
	use("port:delivery",service.destination+Vector3.UP*.12)
	check_seal(service.received,"hospital")
	t.check(g.slots[CASE]=="used" and service.received.visible and not service.target(g),"case moves to receiving desk only once")
	for id in M.STOCK[H].slice(0,3):
		var at=port.goods[id]
		if not approach_desk(at):return false
		use(id,at+Vector3.UP*g.WORLD[id][3]*.54)
		t.check(g.owns(id),"collect "+id)
	t.check(not service.goals(g).has(false),"medical checklist complete")
	g.hp=48;g.use("gauze_ward")
	t.check(g.hp==63 and g.slots.gauze_ward=="used","bandage heals once")
	g.use("kit_ward");g.timeline(2.)
	t.check(g.hp>63 and g.slots.kit_ward=="used","emergency kit usable")
	var snap=snapshot()
	t.check(snap.port.dispatch=="used","delivered save")
	service.received.hide()
	load_snapshot()
	t.check(service.received.visible and g.slots[CASE]=="used" and g.slots.kit_ward=="used" and not g.drops[CASE].visible,"no duplicates on reload")
	return true

func old_apron():
	var d=snapshot()
	d.port.open.resize(H);d.port.angles.resize(H)
	d.port.erase("dispatch")
	for id in M.STOCK[H]:
		d.items.erase(id);d.scene.drops.erase(id)
	d.quick=["","","","",""];d.active=""
	var at=M.ORIGIN+M.DOORS[H]+Vector3(6.,.008,0.)
	d.motor.xyz=[at.x,at.y,at.z];d.motor.yaw=0.;d.motor.seat=0
	var driver=at+m.SEATS[0]
	d.p=[driver.x,driver.y,driver.z]
	var text=JSON.stringify(d)
	var f=FileAccess.open(FILE,FileAccess.WRITE);f.store_string(text);f.close()
	load_snapshot()
	t.check(FileAccess.get_file_as_string(FILE)==text and m.seat==0,"P3T parked driver migrates without file writes")
	t.check(not service.new_footprint(m.position) and (m.matrix()*m.SEATS[0]).distance_to(g.pawn.position)<.01,"keep rider with relocated car")
	t.check(g.slots[CASE]=="world" and not service.received.visible and not port.opened[H],"new case and closed emergency on P3T")
	for id in M.STOCK[H]:
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.distance_to(port.goods[id])<.01,"correct legacy stock "+id)
	if m.seat>=0:m.leave(g)
	var next=snapshot()
	t.check(g.street.valid(next),"can save migrated car again")
	for point in [Vector3(378.,.036,33.),Vector3(348.,.036,-74.),Vector3(M.DOCK.x,.036,M.DOCK.z)]:
		var old=d.duplicate(true)
		var parked=M.ORIGIN+point
		old.motor.xyz=[parked.x,parked.y,parked.z]
		old.motor.metres=420.;old.motor.seat=-1
		old.p=old.motor.xyz.duplicate()
		var json=JSON.stringify(old)
		f=FileAccess.open(FILE,FileAccess.WRITE);f.store_string(json);f.close()
		load_snapshot()
		t.check(g.pawn.position.distance_to(parked)>.5 and g.pawn.position.distance_to(parked)<20.,"clear former building lot "+str(point))
		t.check(m.position.distance_to(parked)>2.5 and not service.new_footprint(m.position) and FileAccess.get_file_as_string(FILE)==json,"clear occupied car site without modifying old file")
		t.check(g.street.valid(snapshot()),"resave cleared site")

func trip():
	if not OS.get_cmdline_user_args().has("--ward") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --ward with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;service=port.dispatch
	t.check(g.field_test and g.ward_test and g.region.stop==14 and is_instance_valid(service.received),"ward preview")
	# In the old interface this was a blip. Check all eight compass sectors,
	# a different floor, and the close-up action without moving the player.
	var dock=g.drops[CASE].position
	for k in 8:
		g.drops[CASE].position=g.pawn.position+Vector3.FORWARD.rotated(Vector3.UP,-k*PI*.25)*25.
		var guide=service.guide(g)
		t.check(guide.contains(["北","东北","东","东南","南","西南","西","西北"][k]+"  %03d°"%(k*45)) and guide.contains("25 米"),"dropped case bearing "+str(k))
	g.drops[CASE].position=g.pawn.position+Vector3.UP*3.
	t.check("上方" in service.guide(g),"case on upper floor")
	g.drops[CASE].position=g.pawn.position+Vector3.RIGHT
	t.check("按 F" in service.guide(g),"case nearby")
	g.drops[CASE].position=dock
	t.press_key(KEY_F6)
	t.check(g.encounter.active and g.encounter.outposts.has("port_ward") and g.encounter.outposts.has("port_triage"),"F6 starts both hospital patrols")
	t.press_key(KEY_F6)
	t.check(not g.encounter.active and g.encounter.mob.is_empty(),"F6 clears preview actors")
	t.press_key(KEY_TAB);g.ui.show_tasks(true)
	t.check(g.ui.flags[0].text.contains("医疗箱") and not service.goals(g).has(true),"seven emergency tasks")
	t.press_key(KEY_TAB)
	var ok=station()
	if ok:ok=drive_to_hospital()
	if ok:ok=await treatment()
	t.check(ok,"complete resupply trip")
	if ok:old_apron()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
