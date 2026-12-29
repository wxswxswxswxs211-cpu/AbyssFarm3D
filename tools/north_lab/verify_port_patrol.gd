extends SceneTree
# Isolated combat pass. No saves are read or written. Invoke with -- --coast.
const P=preload("res://port_patrol.gd")
const DT=1./60.
var t=preload("res://checks.gd").new()
var g
var e

func _initialize():call_deferred("run")

func at(x,z):
	return P.world(Vector2(x,z))

func toggle(index):
	g.region.port.toggle(index)
	g.region.port.tick(g,.85)
	await t.wait_frames(3)

func run():
	if not OS.get_cmdline_user_args().has("--coast"):
		push_error("Use -- --coast");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	e=g.encounter
	g.pawn.position=at(93.,-8.)
	g.region.ensure(g)
	await t.wait_frames(3)
	e.tick(DT)
	t.check(g.field_test and not e.active,"quiet coast preview")
	g.port_test=true
	e.toggle_port_trial()
	t.check(e.active and e.outposts.has("port_grocery") and not e.bird,"quiet tour opts in to east patrols")
	g.pawn.position=at(254.,0.)
	e.near_outposts()
	t.check(e.mob.is_empty() and e.active,"preview unload without a crow or legacy street actors")
	g.pawn.position=at(-66.,7.)
	e.near_outposts()
	t.check(e.outposts.has("port_fire") and e.outposts.has("port_duty"),"preview loads western responders")
	e.toggle_port_trial()
	t.check(not e.active and e.mob.is_empty(),"preview opts out in the west")
	g.pawn.position=at(93.,-8.)
	g.port_test=false
	g.running_tests=true;g.field_test=false
	g.zone.shift.set_time(840.)
	g.zone.shift.set_weather(g,0,true)
	e.restore({});e.populate();e.breathing_room=0.
	await t.wait_frames(3)
	t.check(e.outposts.has("port_clinic") and not e.outposts.has("port_fire"),"east district streams on approach")
	g.pawn.position=at(-65.,3.)
	e.near_outposts()
	t.check(e.outposts.has("port_fire") and e.outposts.has("port_police"),"west district streams on approach")
	g.pawn.position=at(364.,-9.)
	g.region.ensure(g)
	await t.wait_frames(3)
	e.near_outposts()
	t.check(e.outposts.has("port_ward") and e.outposts.has("port_triage"),"emergency department spawns inside and outside")
	for id in P.WATCH:
		var z=e.outposts.get(id)
		t.check(z!=null and z.hp>0,"spawn "+id)
		if not z:await t.finish();return
		g.pawn.position=z.home+Vector3.BACK*15.
		for i in 10:z.tick(DT)
		t.check(z.is_on_floor() and absf(z.position.y-P.CENTRE.y)<.05 and z.position.distance_to(z.home)<.35,"supported spawn "+id+" "+str(z.position))
	for id in ["port_ambulance","port_bus","port_duty","port_court","port_fire","port_triage"]:
		var walk=e.outposts[id]
		var m=(P.WATCH[id][1]+P.WATCH[id][2])*.5
		g.pawn.position=at(m.x,m.y-19.)
		var reached=false
		for i in 5000:
			walk.tick(DT)
			if walk.corner==0:reached=true
			if reached and walk.corner==1:break
		t.check(reached and walk.corner==1 and walk.state=="idle","patrol circuit "+id+" "+str(walk.position))
	g.pawn.position=at(95.,-11.)
	e.service_noise(P.CENTRE+P.MAP.DOORS[0]+Vector3.LEFT*.825,7.)
	t.check(e.outposts.port_clinic.memory>0. and is_equal_approx(e.outposts.port_clinic.last_seen.y,P.CENTRE.y+.028) and e.outposts.port_grocery.memory==0.,"hinge alerts clinic at correct elevation only")
	e.alert()
	t.check(e.outposts.port_clinic.memory>0. and e.outposts.port_grocery.memory>0. and e.outposts.port_ambulance.memory>0.,"street shot alerts nearby rooms and pavement")
	g.pawn.position=at(-68.,5.)
	e.alert()
	t.check(e.outposts.port_fire.memory>0. and e.outposts.port_police.memory>0.,"shots alert both service buildings")
	for z in e.outposts.values():z.enter("idle")
	var sentry=e.outposts.port_police
	sentry.investigate(sentry.home+Vector3.UP*3.2)
	t.check(sentry.memory==0. and sentry.state=="idle","disregard sound from another elevation")
	await obstacles()
	for i in P.MAP.DOORS.size():
		await passage(i)
	await garage()
	var patient=e.outposts.port_clinic
	patient.damage("head",100,true)
	e.outposts.port_market.damage("arm",20,true,1)
	e.outposts.port_bus.damage("leg",20,true,4)
	var first={}
	e.save_into(first)
	var snapshot=JSON.parse_string(JSON.stringify(first))
	t.check(e.valid(snapshot) and snapshot.infected.street.size()==3 and snapshot.infected.roam.port_clinic[0]==0,"stable local rows and original three street rows")
	var bad=snapshot.duplicate(true)
	bad.infected.roam.port_clinic[0]=9999
	t.check(not e.valid(bad),"reject impossible resident health")
	var old=snapshot.duplicate(true)
	old.infected.erase("roam");old.infected.erase("cuts")
	t.check(not e.valid(old),"a death site must have a corresponding resident row")
	old.infected.erase("fallen")
	t.check(e.valid(old),"legacy save without port residents")
	g.pawn.position=g.START;g.region.ensure(g)
	e.near_outposts()
	t.check(not e.outposts.has("port_market") and not is_instance_valid(patient),"no live actors over unloaded terrain")
	var away={}
	e.save_into(away)
	t.check(e.valid(away) and away.infected.roam.port_clinic[0]==0 and away.infected.cuts.port_market==1,"distant resident snapshot")
	g.pawn.position=at(93.,-8.);g.region.ensure(g)
	e.restore(away);e.populate()
	t.check(e.outposts.port_clinic.hp==0 and not e.outposts.port_clinic.visible and e.outposts.port_market.cuts==1,"resident death and wound survive departure and reload")
	g.pawn.position=at(-65.,7.)
	e.near_outposts()
	t.check(e.outposts.port_bus.cuts==5 and e.outposts.port_fire.hp==0,"western wounds and death persist")
	e.restore(old)
	g.pawn.position=at(66.,-27.7)
	e.populate()
	var other=e.outposts.get("port_clinic")
	t.check(not other or other.position.distance_to(g.pawn.position)>2.,"no overlapping resident on legacy load")
	e.reset();g.field_test=true
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()

func trial(z,origin:Vector3,goal:Vector3):
	z.position=origin;z.enter("idle")
	z.velocity=Vector3.ZERO;z.path_age=0.;z.cooldown=0.
	g.pawn.position=goal
	g.hp=100;e.recovery=0.
	z.investigate(goal)

func approach(z,frames:=1700):
	var previous=e.incoming
	for k in frames:
		z.tick(DT)
		if e.incoming>previous:return true
	return false

func obstacles():
	var z=e.outposts.port_duty
	for row in [[at(-66.,16.),at(-64.,7.),"shelter"],[at(-56.,16.),at(-56.,6.),"phone"],[at(43.,9.),at(43.,19.),"planter"],[at(85.,19.),at(85.,11.),"post"],[at(50.,-13.),at(50.,-20.),"birch"]]:
		trial(z,row[0],row[1])
		t.check(approach(z),"walk around "+row[2]+" "+str(z.position))
	z.enter("idle");z.position=z.home

func passage(i):
	var name=["clinic","grocery","police","fire","flat","ward"][i]
	var z=e.outposts["port_"+name]
	var guard=e.outposts[["port_ambulance","port_market","port_duty","port_bus","port_court","port_triage"][i]]
	g.pawn.position=P.apron(i,0.,.52)
	z.position=P.apron(i,0.,-.59);z.rotation.y=PI if i<2 or i==P.MAP.HOSPITAL else 0.;z.enter("idle")
	z.enter("strike");z.phase=.59
	var previous=e.incoming
	e.recovery=0.;g.hp=100
	z.tick(.04)
	t.check(e.incoming==previous and not z.tracking,"wall blocks strike "+name)
	trial(z,z.home,P.apron(i,5.,9.))
	for k in 42:z.tick(DT)
	t.check(P.MAP.indoor(z.position)==i and not z.tracking,"closed "+name+" blocks pursuit")
	await toggle(i)
	t.check(g.region.port.opened[i],"open "+name)
	t.check(approach(z) and P.MAP.indoor(z.position)<0,"leave room along open doorway "+name+" "+str(z.position))
	z.enter("dead")
	trial(guard,P.apron(i,-10.,9.),P.apron(i,0.,-6.))
	t.check(approach(guard) and P.MAP.indoor(guard.position)==i,"turn into room from street "+name+" "+str(guard.position))
	trial(guard,P.apron(i,-4.,4.),P.apron(i,2.4,-3.71))
	guard.rotation.y=.0 if i<2 or i==P.MAP.HOSPITAL else PI
	for k in 15:guard.tick(DT)
	await toggle(i)
	t.check(not g.region.port.opened[i],"shut "+name)
	t.check(not approach(guard,250) and P.MAP.indoor(guard.position)<0,"shutting door denies pursuit "+name)
	await toggle(i)
	guard.investigate(g.pawn.position)
	t.check(approach(guard) and P.MAP.indoor(guard.position)==i,"follow around open hinge to side counter "+name+" "+str(guard.position))
	if i==P.MAP.HOSPITAL:
		trial(guard,P.apron(i,6.1,-10.96),P.apron(i,0.,-2.14))
		t.check(approach(guard),"follow around ward divider to lobby "+str(guard.position))
	guard.enter("idle");guard.position=guard.home
	await toggle(i)

func gate(up):
	g.region.port.gate_open=up
	g.region.port.tick(g,2.8)
	await t.wait_frames(3)

func garage():
	var z=e.outposts.port_bus
	var i=P.MAP.FIRE
	var inside=P.apron(i,P.MAP.GARAGE_X,-7.)
	var outside=P.apron(i,P.MAP.GARAGE_X,6.)
	trial(z,outside,inside)
	t.check(not approach(z,420) and P.MAP.indoor(z.position)<0,"shutter blocks entrance")
	g.region.port.gate_open=true
	g.region.port.tick(g,.8)
	await t.wait_frames(3)
	t.check(g.region.port.gate_height<2. and not z.raised(),"partially raised shutter still blocked")
	await gate(true)
	z.position=P.apron(i,P.MAP.GARAGE_X,0.)
	await gate(false)
	t.check(g.region.port.gate_open and z.raised(),"shutter reverses above a live occupant")
	z.position=outside
	z.investigate(inside)
	t.check(approach(z) and P.MAP.indoor(z.position)==i,"enter through raised shutter "+str(z.position))
	trial(z,P.apron(i,0.,-4.),outside)
	t.check(approach(z) and P.MAP.indoor(z.position)<0,"lobby to engine bay and street "+str(z.position))
	await gate(false)
	trial(z,inside,outside)
	t.check(not approach(z,460) and P.MAP.indoor(z.position)==i,"lowered shutter blocks exit")
	z.position=z.home;z.enter("idle")
	await toggle(P.MAP.POLICE)
	await toggle(i)
	trial(z,P.apron(P.MAP.POLICE,0.,-5.),inside)
	t.check(approach(z,3000) and P.MAP.indoor(z.position)==i,"precinct to firehouse across both thresholds "+str(z.position))
	z.position=z.home;z.enter("idle")
	await toggle(i)
	await toggle(P.MAP.POLICE)
	g.pawn.position=at(-66.,0.)
	z.position=P.apron(P.MAP.POLICE,0.,-4.)
	for k in 500:z.tick(DT)
	t.check(P.MAP.indoor(z.position)==P.MAP.POLICE,"idle patrol waits inside a locked route")
	await toggle(P.MAP.POLICE)
	for k in 2200:
		z.tick(DT)
		if P.MAP.indoor(z.position)<0:break
	t.check(P.MAP.indoor(z.position)<0,"lost patrol walks back after reopening")
	z.position=z.home;z.enter("idle")
	await toggle(P.MAP.POLICE)
