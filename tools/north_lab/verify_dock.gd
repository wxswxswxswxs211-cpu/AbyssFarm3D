extends "res://verify_cedar.gd"
# Start in an empty --dock profile. Only the later weather, chase and legacy
# fixtures place actors explicitly. The provision run never calls F4.
const SAVE="user://south_yard.json"
var dock

func step(x,z):
	var ok=walk(x+dock.ENTRY.x,z+dock.ENTRY.z)
	t.check(ok,"walk to %s %s" % [x,z])
	return ok

func hinge():
	use("port:canteen",dock.leaf.to_global(Vector3(1.04,1.16,0.)))
	dock.tick(g,.8)
	await t.wait_frames(2)

func collect_dock(i):
	var id=dock.STOCK[i]
	var pt=dock.DOOR+dock.ROOM.SUPPLIES[i]
	t.check(g.drops[id].is_visible_in_tree() and g.near(id),"exposed "+id)
	use(id,pt+Vector3.UP*g.drop_height(id)*.5)
	t.check(g.owns(id) and not g.drops[id].visible and g.ui.icon_for(id)!=null,"keep "+id)

func provisions():
	t.check(not dock.goals(g).has(true) and not g.life.has_lighter(),"start without dock supplies")
	t.press_key(KEY_TAB);g.ui.show_tasks(true)
	t.check(g.ui.flags[6].text.contains("码头"),"dedicated checklist")
	t.press_key(KEY_TAB)
	if not step(-204.,13.) or not step(0.,13.) or not step(0.,1.53):return false
	t.check(not g.life.enclosed() and g.cast(g.eye(),dock.DOOR+Vector3(0.,1.47,-1.)).get("collider")==dock.leaf,"closed door blocks entry ray")
	await hinge()
	t.check(dock.opened and dock.angle>1.5,"open from street")
	if not dock.opened or not step(0.,-2.13):return false
	dock.tick(g,.14)
	t.check(g.life.enclosed() and dock.visited and g.region.covered(g.pawn.position),"sheltered at bench district")
	await hinge()
	t.check(not dock.opened and dock.angle<.01,"close from inside")
	if not step(0.,-3.6) or not step(-3.1,-3.6):return false
	collect_dock(0)
	g.use("can_dock")
	t.check(not g.lock and not g.opened.can_dock,"sealed can requires a tool")
	step(-5.05,-3.6)
	collect_dock(1)
	var food=g.food
	g.use("can_dock");g.timeline(.42);g.cancel()
	t.check(not g.opened.can_dock and g.food==food,"interrupted meal gives no calories")
	g.use("can_dock");g.timeline(3.)
	t.check(g.owns("can_dock") and g.opened.can_dock,"open can with found tool")
	g.use("can_dock");g.timeline(3.)
	t.check(g.food==food+26 and g.slots.can_dock=="used","eat once")
	step(3.1,-3.6)
	collect_dock(2)
	var hydration=g.hydration
	g.use("pet_dock");g.timeline(3.)
	t.check(g.hydration==hydration+32 and g.owns("pet_dock") and not g.loads.pet_dock,"retain bottle after drinking")
	step(0.,-3.6);step(0.,-9.1)
	collect_dock(3)
	t.check(g.life.has_lighter(),"local lighter works with fire menu")
	step(0.,-7.5);step(-4.4,-7.5);step(-4.4,-9.62)
	g.energy=41.
	use("bench",dock.DOOR+dock.ROOM.SEAT+Vector3.UP*.15)
	t.check(g.rest_seat.sitting and not g.region.cedar.leaf,"take canteen seat")
	if g.rest_seat.sitting:
		for i in 90:
			g.rest_seat.tick(g,DT);dock.tick(g,DT)
		t.check(dock.rested and g.energy>50.,"recover at long bench")
		t.press_key(KEY_F)
	t.check(not g.rest_seat.sitting,"leave seat")
	if not step(-4.4,-7.5) or not step(0.,-7.5) or not step(0.,-2.13):return false
	await hinge()
	t.check(dock.goals(g).slice(0,6).count(true)==6,"provisions complete before reaching shipyard")
	if not step(0.,11.) or not step(79.,11.) or not step(79.,23.):return false
	if not step(116.,23.) or not step(186.,23.) or not step(216.,23.):return false
	dock.tick(g,.1)
	t.check(not dock.goals(g).has(false) and g.region.landmarks.has(16),"walk through gantry to actual quay")
	print("WALK ",metres," airborne ",misses," g ",g.pawn.position," health ",g.hp)
	return true

func sample():
	g.running_tests=true;g.field_test=false
	g.store_game(SAVE)
	g.running_tests=false;g.field_test=true
	return JSON.parse_string(FileAccess.get_file_as_string(SAVE))

func old_save(old):
	g.running_tests=true;g.field_test=false
	dock.opened=false;dock.tick(g,.22)
	g.store_game(SAVE)
	var full=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var copy=full.duplicate(true)
	t.check(g.street.valid(copy) and g.play.load_state(copy),"new dock record valid")
	for key in ["missing","ghost","angle","shape","flag","tool","bottle","can","extra"]:
		var bad=full.duplicate(true)
		match key:
			"missing":bad.erase("dock")
			"ghost":bad.scene.drops.can_dock=[5.,.0,4.]
			"angle":bad.dock[1]=2.
			"shape":bad.dock.pop_back()
			"flag":bad.dock[0]=1
			"tool":bad.items.erase("opener_dock")
			"bottle":bad.loads.erase("pet_dock")
			"can":bad.opened.erase("can_dock")
			"extra":bad.dock.append(false)
		t.check(not g.street.valid(bad),"reject dock "+key)
	g.pawn.position=g.START;g.region.ensure(g)
	t.check(not dock.root and not dock.leaf and not port.road,"release road and estate")
	dock.angle=0.;g.loads.pet_dock=true
	g.restore(SAVE)
	t.check(dock.leaf and not dock.opened and dock.angle>.4 and absf(dock.angle-full.dock[1])<.001 and not port.root,"shipyard reload without central city")
	t.check(g.slots.can_dock=="used" and not g.loads.pet_dock and g.owns("lighter_dock") and not g.drops.opener_dock.visible,"reload keeps supplies once")
	old.erase("dock");old.opened.erase("can_dock");old.loads.erase("pet_dock")
	for id in dock.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	var clear=old.duplicate(true)
	var spot=dock.DOOR+Vector3(0.,.008,-4.)
	old.p=[spot.x,spot.y,spot.z]
	old.scene.drops.boots_cedar=[spot.x,spot.y,spot.z]
	var legacy=JSON.stringify(old)
	var f=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(legacy);f.close()
	g.restore(SAVE)
	t.check(FileAccess.get_file_as_string(SAVE)==legacy and not dock.opened and dock.angle<.01,"P3W file intact")
	t.check(g.pawn.position.distance_to(dock.shoulder(spot))<.06 and g.drops.boots_cedar.position.distance_to(dock.shoulder(spot))<.06,"move old player and loose footwear outside new walls")
	for i in dock.STOCK.size():
		var id=dock.STOCK[i]
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.distance_to(dock.DOOR+dock.ROOM.SUPPLIES[i])<.01,"legacy stock "+id)
	t.check(g.loads.pet_dock and not g.opened.can_dock,"new fresh provisions")
	var v3={"version":3,"loads":{},"opened":{}}
	t.check(dock.adapt(v3) and v3.loads.pet_dock and not v3.opened.can_dock,"v3 flags")
	var guard=clear.duplicate(true)
	guard.items.lighter_dock="world"
	t.check(not g.street.valid(guard),"reject mixed P3W/P3X record")
	var car=clear.motor.duplicate(true)
	t.check(g.street.valid(clear) and clear.motor==car,"old motor unchanged at workshop")
	var driver=JSON.parse_string(legacy)
	driver.motor.xyz=[spot.x,spot.y,spot.z]
	driver.motor.seat=0;driver.motor.yaw=.7;driver.motor.slope=[.02,.013]
	driver.motor.parts.fill(true);driver.motor.driven=true;driver.motor.metres=300.
	for id in m.IDS:
		driver.items[id]="used";driver.scene.drops.erase(id)
	var occupant=spot+Basis.from_euler(Vector3(.02,.7,.013))*m.SEATS[0]
	driver.p=[occupant.x,occupant.y,occupant.z]
	t.check(g.street.valid(driver) and m.adapt(driver),"move occupied old car and keep seat")
	var shifted=Vector3(driver.motor.xyz[0],driver.motor.xyz[1],driver.motor.xyz[2])
	t.check(not dock.occupied(shifted,3.) and shifted.distance_to(spot)>8.,"vehicle shoulder clear")
	g.field_test=true;g.running_tests=false

func exposure():
	var shift=g.zone.shift
	var spans=[]
	for n in [3,10,17,24]:
		shift.set_day(n);shift.set_time(830.);shift.set_weather(g,3,true)
		g.pawn.position=dock.DOOR+Vector3(-21.,.008,11.)
		g.region.ensure(g);g.kit.clock=0.;g.kit.tick(.28)
		t.check(g.kit.outdoors and g.kit.snowing()==(n==24),"exposed approach day "+str(n))
		g.yaw=-PI*.5;g.pawn.velocity=Vector3.ZERO
		var at=g.pawn.position
		for i in 120:g.travel(DT,Vector2.UP,false,false)
		spans.append(g.pawn.position.x-at.x)
		var outer=g.kit.ambient(false)
		g.pawn.position=dock.DOOR+Vector3(0.,.01,.9)
		g.kit.clock=0.;g.kit.tick(.28)
		t.check(g.region.covered(g.pawn.position) and g.kit.shelter and not g.life.enclosed(),"porch is roofed, not indoors "+str(n))
		g.pawn.position=dock.DOOR+Vector3(.0,.038,-3.6)
		g.kit.clock=0.;g.kit.tick(.28)
		t.check(g.region.covered(g.pawn.position) and not g.kit.outdoors and g.life.enclosed(),"inside dry "+str(n))
		var sealed=g.kit.ambient(true)
		dock.opened=true;dock.tick(g,1.)
		var draft=g.kit.ambient(true)
		t.check(absf(draft-outer)<absf(sealed-outer),"open door admits outdoor air "+str(n))
		dock.opened=false;dock.tick(g,1.)
		print("SEASON ",n," air ",outer," closed ",sealed," open ",draft," walk2s ",spans.back())
	t.check(spans[3]>1. and spans[3]<spans[1],"slower in deep snow")

func pursuit():
	var e=g.encounter
	var d=dock.DOOR
	g.pawn.position=d+Vector3(0.,.028,11.);g.region.ensure(g)
	await t.wait_frames(3)
	t.press_key(KEY_F6)
	t.check(e.active and e.outposts.has("dock_hall") and e.outposts.has("dock_apron"),"dock patrols")
	if not e.outposts.has("dock_hall") or not e.outposts.has("dock_apron"):return
	e.breathing_room=0.
	for outside in [false,true]:
		var z=e.outposts.dock_apron if outside else e.outposts.dock_hall
		var other=e.outposts.dock_hall if outside else e.outposts.dock_apron
		other.position=d+Vector3(16.,.028,6.)
		dock.opened=false;dock.tick(g,1.)
		z.position=d+(Vector3(-8.,.028,8.) if outside else Vector3(-4.,.028,-7.5))
		g.pawn.position=d+(Vector3(4.,.028,-3.6) if outside else Vector3(5.,.028,8.))
		g.hp=100;e.recovery=0.
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(not pursue(z,240) and dock.inside(z.position)!=dock.inside(g.pawn.position),"closed canteen blocks "+str(outside))
		dock.opened=true;dock.tick(g,1.)
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(pursue(z,1700) and dock.inside(z.position)==dock.inside(g.pawn.position),"cross canteen aisle and door "+str(outside))
		print("CHASE ",z.position-d," PLAYER ",g.pawn.position-d)
	t.press_key(KEY_F6)
	t.check(not e.active and e.mob.is_empty(),"end drill")
	g.field_test=false;g.running_tests=true
	g.pawn.position=d+Vector3(0.,.028,9.);e.restore({});e.populate()
	if e.outposts.has("dock_hall") and e.outposts.has("dock_apron"):
		e.outposts.dock_hall.hp=0;e.outposts.dock_apron.set_cuts(5)
		g.pawn.position=M.ORIGIN+M.DOORS[M.HOSPITAL]+Vector3(0.,.028,8.);g.region.ensure(g);e.near_outposts()
		t.check(not e.outposts.has("dock_hall") and e.outposts.has("port_ward"),"switch from canteen to hospital")
		var data={}
		e.save_into(data)
		t.check(e.valid(data),"dock injuries persist in valid record")
		e.restore(data);g.pawn.position=d+Vector3(0.,.028,9.);g.region.ensure(g);e.populate()
		t.check(e.outposts.dock_hall.hp==0 and e.outposts.dock_apron.cuts==5,"dock deaths and injuries restored")
	else:t.check(false,"ordinary residents")
	e.restore({});g.field_test=true;g.running_tests=false

func trip():
	if not OS.get_cmdline_user_args().has("--dock") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json") or FileAccess.file_exists(SAVE):
		push_error("Use -- --dock with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;dock=port.dock
	t.check(g.dock_test and g.field_test and g.region.stop==10 and dock.leaf and g.region.landmarks.has(11),"start at station 11 with canteen ready")
	g.first=true
	var old=sample()
	var complete=await provisions()
	t.check(complete,"station to shipyard on foot")
	if complete:
		old_save(old)
		exposure()
		await pursuit()
		for stop in [19,1,10]:
			t.press_key(KEY_F4)
			t.check(g.region.stop==stop and dock.leaf and not g.encounter.active,"F4 station "+str(stop))
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
