extends "res://verify_fleet.gd"
const Book=Sites.Extra

func see(car,what):
	var d=car.layout
	var tr=fleet.matrix(car)
	var latch=what in ["front","back"]
	var end=car.engine_end if what in ["front","fix"] else 1-car.engine_end
	var action=fleet.key(car.slot,end) if latch else fleet.road.service.key(car.slot,what)
	var side=1. if what in ["door1","seat1","door3","seat3"] else -1.
	var centre=d.dz+(.824 if what in ["door2","seat2","door3","seat3"] else -.16)
	if what=="fuel":centre=d.fuel.z
	for dist in [.874,1.17,.616,1.54,.426]:
		for offset in [0.,-.34,.4,-.72,.75]:
			var p=Vector3(side*(d.size.x*.5+dist),0.,centre+offset)
			if (latch or what=="fix") and not d.doors.is_empty():
				p=Vector3(offset,0.,(d.size.z*.5+dist)*(1. if end else -1.))
			if (latch or what=="fix") and d.doors.is_empty():
				p.z=(d.back.z if what=="back" else d.front.z)+offset
			if d.category=="boat":p.z=(-1.5 if what=="back" else .9)+offset
			var where=footprint(tr*p)
			if d.category=="boat":
				var water=tr*p
				var ground_=g.cast(water+Vector3.UP*2.,water-Vector3.UP*1.4)
				where=ground_.position if ground_ else water-Vector3.UP*1.09
			if where==null:continue
			var target=null
			if latch:target=fleet.center(car,end)
			else:
				for opt in fleet.road.service.points(car,p,true,fleet.doors):
					if opt[0]==what:target=tr*opt[1]
			if target==null:continue
			look_at_(where,target)
			if g.focused()==action:return true
	print("MISS ",car.slot," ",what," saw ",g.focused())
	return false

func engage(car,key):
	var ok=see(car,key)
	t.check(ok,"%d touch %s"%[car.slot,key])
	if ok:press()
	return ok

func storefront(tag,at,to):
	if not proof or DisplayServer.get_name()=="headless":return
	var old=g.cam.fov
	g.cam.fov=69.
	g.ui.hide()
	g.cam.look_at_from_position(at,to)
	for j in 5:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join(tag+".jpg"),.971)==OK,tag)
	g.cam.fov=old
	g.ui.show()

func audit_slot(slot):
	var tag=" car "+str(slot)
	var car=fleet.live[slot]
	var d=car.layout
	var tank=fleet.road.status(slot).fuel
	if slot==120:
		await storefront("tide",Vector3(5639.,-12.78,1498.),Vector3(5646.,-13.7,1474.))
		await storefront("trail",Vector3(5653.,-12.85,1501.),Vector3(5646.,-13.74,1527.))
		await storefront("inside",Vector3(5632.4,-13.8,1477.),Vector3(5645.,-14.6,1472.))
		await storefront("moto",Vector3(5632.,-14.,1523.),Vector3(5641.,-15.,1528.))
	t.check(car.detail.loaded and car.detail.wheels.size()==Book.wheels(slot),"chassis"+tag)
	t.check(m.garage.yard.config(slot).size()==5+Book.wheels(slot),"wheel set"+tag)
	t.check(see(car,"fuel"),"fuel"+tag)
	if engage(car,"front"):
		t.check(fleet.opened(car,car.engine_end),"service open"+tag)
		if fleet.road.status(slot).fault:engage(car,"fix")
		engage(car,"front")
	if engage(car,"back"):
		t.check(fleet.opened(car,1-car.engine_end),"boot open"+tag)
		t.check(m.storage.hold(g)==slot,"boot accessible"+tag)
		engage(car,"back")
	for i in d.doors.size():
		if not engage(car,"door"+str(i)):continue
		t.check(see(car,"seat"+str(i)),"reach seat %d"%i+tag)
	if not engage(car,"seat0") or m.site!=slot:
		t.check(false,"driver"+tag)
		return
	t.check(m.ready_to_move() and m.garage.tune(m)==Sites.tuning(slot),"ignition"+tag)
	t.check(m.storage.hold(g)==slot and m.storage.owner_of(m.storage.cell(slot,m.storage.capacity(slot)-1))==slot,"cargo"+tag)
	t.check(m.ride.axles.foot.size()==maxi(4,Book.wheels(slot)),"contact count"+tag)
	t.check(m.sheltered_cabin()==(not d.doors.is_empty()),"rain canopy"+tag)
	if slot in [100,104,106,108,111,112,113,114,124]:await driver_photo(car.model)
	var before=e.noise.count
	var smash=slot in [120,124]
	var n=0
	if smash:
		while n<160 and m.distance<7.65:
			m.drive(g,1./60.,Vector2.UP,false)
			if slot==124 and m.distance>6.07 and n<110 and not witness.has("crash"):
				witness.crash=true
				await storefront("crossing",Vector3(5631.9,-14.41,1517.3),m.position+Vector3.UP*.95)
			n+=1
		t.check(m.distance>7.25 and m.dealer.record().size()==(1 if slot==120 else 2),"clear the glass bay"+tag)
		t.check(e.noise.count>before,"alarm on impact"+tag)
	else:
		for i in 48:m.drive(g,1./60.,Vector2(.05,-1.),false)
	for i in 90:m.drive(g,1./60.,Vector2.ZERO,true)
	print("MOVED ",slot," ",car.model," ",m.distance," walls ",m.contacts.walls)
	if m.distance<.18 and d.category!="boat":
		for x in range(-4,5):
			for z in range(-2,3):
				var p=m.position+Vector3(x,0.,z)
				var floor_=g.cast(p+Vector3.UP*1.21,p-Vector3.UP*1.33,[car.body])
				if not floor_ or absf(floor_.position.y-m.position.y)>.12:print("SCAN ",slot," ",p," ",floor_.get("position"))
	t.check(m.distance>.17 and m.fuel<tank and absf(m.speed)<.08,"roll then brake"+tag)
	if slot in [100,106,111,112,114,124]:
		g.store_game(TRIP_FILE)
		var save=JSON.parse_string(FileAccess.get_file_as_string(TRIP_FILE))
		t.check(save is Dictionary and g.street.valid(save.duplicate(true)),"seated archive"+tag)
	exit_car()
	t.check(m.seat==-1 and m.site==-1,"exit"+tag)
	if m.seat>=0:m.release(g)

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
	for slot in Book.STOPS:
		if slot>=120 and not OS.get_cmdline_user_args().has("--dealer"):continue
		await relocate(Sites.spawn(slot)+Vector3(-2.25,.135,3.1))
		t.check(fleet.live.has(slot),"spawn "+str(slot))
		if fleet.live.has(slot):await audit_slot(slot)
	var log_=m.record()
	if OS.get_cmdline_user_args().has("--dealer"):
		t.check(log_.panes.size()==2 and not m.dealer.valid([1,1]) and not m.dealer.valid([20]),"glass save ids")
		m.dealer.restore([])
		t.check(not m.dealer.broken,"original panes")
		m.dealer.restore(log_.panes)
		t.check(m.dealer.record()==log_.panes,"restore both panes")
	t.check(fleet.valid(log_.street_cars),"access records")
	t.check(m.storage.owner_of("boot099_1")==-2 and not fleet.valid([[95,1]]),"ignore unknown sites")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
