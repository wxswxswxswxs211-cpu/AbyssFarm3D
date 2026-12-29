extends "res://verify_convoy.gd"
const SHIP="user://vehicle_transfer.json"

func data():
	g.store_game(SHIP)
	return JSON.parse_string(FileAccess.get_file_as_string(SHIP))

func tyre(car,index):
	var k="bay"+str(index)
	var local=car.detail.wheels[index-5][1]
	var tr=fleet.matrix(car)
	var w=car.layout.size.x*.5+.97
	for i in 2:
		var p=Vector3(signf(local.x)*w,0.,local.z+.15*i)
		var at=footprint(tr*p)
		if at==null:continue
		look_at_(at,tr*(local+Vector3.RIGHT*.057*signf(local.x)))
		if g.focused()!=fleet.road.service.key(car.slot,k):continue
		press()
		return true
	return false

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
	var yard=m.garage.yard
	var cases=yard.cases
	await relocate(Sites.spawn(111)+Vector3(-3.,.17,2.))
	g.slots.lug_11=g.bag_slot()
	g.refresh()
	var dump=fleet.live[111]
	g.kit.select("lug_11")
	for i in [9,10]:
		var j=i-5
		var done=tyre(dump,i)
		t.check(done and yard.config(111)[i]=="" and not dump.detail.wheels[j][0].visible,"unbolt axle 3 side "+str(i))
		var loose=""
		for key in yard.spares:
			if g.owns(key) and yard.location(key)==5:loose=key
		if not loose:continue
		g.kit.select(loose)
		t.check(tyre(dump,i) and yard.config(111)[i]==loose and dump.detail.wheels[j][0].visible,"refit "+str(i))
		g.kit.select("lug_11")
	await relocate(Sites.spawn(124)+Vector3(-2.,.17,2.))
	var bike=fleet.live[124]
	engage(bike,"back")
	var loose_id=cases.stock(124)
	t.check(not cases.attached(124) and not bike.detail.panels.Case.visible and g.owns(loose_id),"release empty rack")
	t.check(g.ui.icon_for(loose_id)!=null,"portable case icon")
	var save=data()
	t.check(g.street.valid(save.duplicate(true)),"valid loose case")
	var copy=save.duplicate(true)
	var row=copy.motor.garage.exchange.racks
	row[1][1]=row[0][1]
	t.check(not g.street.valid(copy),"no double installation")
	g.kit.select(loose_id)
	engage(bike,"back")
	t.check(cases.attached(124) and bike.detail.panels.Hatch.visible and not g.owns(loose_id),"refit locked case")
	g.slots.pet=g.bag_slot()
	g.loads.pet=true
	g.refresh()
	engage(bike,"back")
	var cell=m.storage.cell(124,5)
	t.check(m.storage.move(g,"pet",cell),"secure water bottle")
	engage(bike,"back")
	g.kit.select("lug_11")
	engage(bike,"back")
	t.check(cases.attached(124) and not g.owns(loose_id) and g.slots.pet==cell,"no detaching with cargo")
	g.active="";g.refresh()
	engage(bike,"seat0")
	if m.seat==0:
		for i in 73:m.drive(g,1./60.,Vector2.UP,false)
		for i in 100:m.drive(g,1./60.,Vector2.ZERO,true)
		var where=m.position
		var panes=m.dealer.record()
		t.check(panes.size()==1 and g.slots.pet==cell and m.distance>7.3,"leave through glass with cargo")
		save=data()
		t.check(g.street.valid(save.duplicate(true)),"seated save")
		exit_car()
		await relocate(Vector3.ZERO)
		m.dealer.restore([])
		g.restore(SHIP)
		m.tick(1.)
		t.check(m.site==124 and m.position.distance_to(where)<.05 and m.seat==0 and m.storage.hold(g)==124,"seated restore")
		t.check(g.slots.pet==cell and m.dealer.record()==panes and yard.config(111).size()==11,"cargo glass and axles restored")
		t.check(m.storage.take(g,"pet") and g.owns("pet") and g.loads.pet,"retrieve full bottle")
		if m.seat==0:exit_car()
	else:t.check(false,"mount bike")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
