extends RefCounted

const DT=1./60.
const LEGACY={"infected":{"street":[[0.,true,false],[65.,false,true],[166.,false,false]],"crow":true,"yard":[82.,true,false]}}
const PATROL=preload("res://estate_patrol.gd")
const ROAD=Vector3(-181.5,.004,-219.85)
var t
var g
var e

func run(suite):
	t=suite;g=t.g;e=g.encounter
	var original=FileAccess.get_file_as_bytes(g.auto_path())
	g.cancel();g.play.clear();g.first=true;g.play.posture(0,true)
	g.run=false;g.hp=100;g.field_test=false
	var clock=g.zone.shift
	var climate=[clock.season,clock.fog,clock.snow_depth]
	clock.season=3;clock.fog=0.;clock.snow_depth=0.
	g.street.restore({})
	e.restore(LEGACY)
	g.pawn.position=g.START
	e.populate()
	t.check(e.valid(LEGACY) and not e.estate and snapshot()==LEGACY,"load street and rail yard wounds without a north actor")
	g.pawn.position=ROAD;e.breathing_room=0.;e.tick(DT)
	await t.wait_frames(2)
	var z=e.estate
	t.check(z and e.mob.size()==4+e.outposts.size() and z.hp==100,"one garage walker on approach")
	var visited={}
	for i in 3100:
		z.tick(DT)
		for j in PATROL.LOOP.size():
			if z.position.distance_to(PATROL.LOOP[j])<.21:visited[j]=true
	t.check(visited.size()==4 and z.memory==0. and z.state=="idle","watch one full circuit from the road without alert "+str(visited)+" "+str(z.position))
	await pump()
	await shelter()
	await seasons()
	await continuity()
	clock.season=climate[0];clock.fog=climate[1];clock.snow_depth=climate[2]
	e.restore({});g.pawn.position=g.START;g.hp=100;g.field_test=false
	t.check(original==FileAccess.get_file_as_bytes(g.auto_path()),"patrol regression leaves autosave untouched")

func pump():
	var z=e.estate
	g.pawn.position=g.zone.pumps[1].spot
	g.slots.pet_flat="p1";g.loads.pet_flat=false
	g.active="pet_flat";g.refresh()
	z.position=PATROL.LOOP[0]
	e.tick(DT)
	t.check(g.refill() and not z.memory,"approach quietly and hold an empty bottle")
	g.timeline(.42);e.tick(DT);g.cancel()
	t.check(not z.memory and not g.loads.pet_flat,"cancel before the first stroke is silent")
	g.refill();g.timeline(.74);e.tick(DT)
	t.check(z.state=="chase" and z.memory>0. and z.last_seen==g.zone.pumps[1].spot,"first pump stroke draws the walker")
	g.cancel();e.tick(DT)
	t.check(z.memory>0. and not g.loads.pet_flat,"stopping early keeps the bottle empty but cannot recall noise")
	z.position=PATROL.LOOP[3];z.velocity=Vector3.ZERO;z.memory=0.;z.enter("idle")
	g.refill()
	for i in 159:
		g.timeline(DT);e.tick(DT)
		if e.incoming:break
	t.check(e.incoming==1 and g.lock=="" and not g.loads.pet_flat and not g.zone.water.visible and is_zero_approx(g.zone.handle.rotation.x),"a nearby walker interrupts pumping before the fill event")
	for point in PATROL.LOOP:
		z.position=point;z.velocity=Vector3.ZERO;z.memory=0.;z.enter("idle")
		e.incoming=0;e.recovery=0.;g.hp=100
		z.investigate(g.pawn.position)
		var ticks=0
		while not e.incoming and ticks<1000:
			z.tick(DT);ticks+=1
		t.check(e.incoming==1 and g.hp==83,"round the swings from "+str(point)+" to the pump "+str(z.position)+" ticks "+str(ticks))

func shelter():
	var z=e.estate
	g.hp=100;e.recovery=0.
	var p=PATROL.PORTICO
	z.position=PATROL.LOOP[1];z.velocity=Vector3.ZERO;z.memory=0.;z.enter("idle")
	g.pawn.position=p+Vector3(0,.004,-.47)
	await t.wait_frames(2)
	e.alert()
	t.check(z.memory>0. and z.last_seen.z>p.z and e.mob[1].memory==0.,"an indoor shot attracts only the local patrol to the porch")
	var approach=false
	for i in 1700:
		z.tick(DT)
		if z.position.z<p.z+3.5:approach=true
	t.check(approach and z.memory==0. and z.position.z>p.z+5. and g.hp==100,"leave the closed entrance after investigating gunfire "+str(z.position))
	z.position=p+Vector3(0,.004,.48);z.rotation.y=0.;z.enter("strike");z.phase=.59
	z.tick(.04)
	t.check(g.hp==100 and z.phase>.6,"closed front door blocks a committed strike")
	g.pawn.position.y=3.25
	z.enter("strike");z.phase=.59;z.tick(.04)
	t.check(g.hp==100 and z.phase>.6,"an upper floor occupant is out of melee reach")
	for dx in [-.445,.445]:
		z.position=p+Vector3(6.84+dx,.004,.46)
		g.pawn.position=p+Vector3(6.84+dx,.004,-.66)
		var occluded=not g.cast(z.position+Vector3.UP*1.24,g.pawn.position+Vector3.UP*1.21).is_empty()
		z.rotation.y=0.;z.enter("strike");z.phase=.59;z.tick(.04)
		t.check(occluded==(dx>0.) and g.hp==100,"sill prevents melee through a "+("broken" if dx<0. else "glazed")+" window")
	z.position=p+Vector3(0,.004,.48)
	g.pawn.position=p+Vector3(0,.004,-.47)
	g.street.flat.open=true;g.street.flat.body.rotation.y=1.54
	await t.wait_frames(2)
	z.enter("strike");z.phase=.59;z.tick(.04)
	t.check(g.hp==83,"the same swing connects in an open unobstructed doorway")
	g.street.restore({})

func seasons():
	var clock=g.zone.shift
	g.pawn.position=ROAD;g.run=false
	g.hp=100;e.recovery=0.
	# Measure all three types on the unobstructed road. Starting the runner
	# beyond dash distance makes the base gait comparable across seasons.
	for kind in 3:
		var z=e.mob[kind]
		var old=[z.position,z.hp,z.arm,z.leg,z.state,z.collision_layer,z.collision_mask]
		var rates=[]
		for season in [0,1,2,3,3]:
			clock.season=season
			clock.snow_depth=.36 if rates.size()==4 else 0.
			z.position=ROAD+Vector3.RIGHT*7.
			z.hp=z.VITALS[kind];z.arm=false;z.leg=false;z.velocity=Vector3.ZERO
			z.collision_layer=2;z.collision_mask=3
			z.enter("idle");z.notice(ROAD);z.tick(DT)
			rates.append(z.velocity.slide(Vector3.UP).length())
		t.check(rates[1]>rates[0] and is_equal_approx(rates[0],rates[2]) and rates[2]>rates[3] and is_equal_approx(rates[3],z.SPEED[kind]) and is_equal_approx(rates[4],rates[3]*.94),"seasonal pursuit and deep snow for "+str(kind)+" "+str(rates))
		z.leg=true;z.tick(DT)
		t.check(is_equal_approx(z.velocity.slide(Vector3.UP).length(),rates[4]*.46),"limp stacks independently with snow for "+str(kind))
		z.position=old[0];z.arm=old[2];z.leg=old[3];z.memory=0.;z.enter(old[4]);z.hp=old[1]
		z.collision_layer=old[5];z.collision_mask=old[6]
	var walker=e.estate
	walker.position=ROAD+Vector3.RIGHT*4.
	walker.rotation.y=PI*.5
	walker.velocity=Vector3.ZERO;walker.memory=0.;walker.enter("idle")
	clock.fog=1.
	walker.tick(DT)
	t.check(walker.memory==0.,"thick fog hides a quiet survivor four metres away")
	clock.fog=0.;walker.tick(DT)
	t.check(walker.memory>0.,"clear weather exposes the same survivor")
	clock.fog=1.
	walker.position=ROAD+Vector3.RIGHT*11.
	var memory=walker.memory
	walker.tick(DT)
	t.check(walker.memory<memory and walker.memory>0.,"fog prevents long-range tracking without clearing memory")
	walker.memory=0.;walker.enter("idle");e.alert()
	t.check(walker.state=="chase" and walker.memory>0. and walker.last_seen==ROAD,"gunshot remains audible in thick fog")
	clock.fog=0.;clock.snow_depth=0.
	await t.wait_frames(2)

func snapshot():
	var record={}
	e.save_into(record)
	return JSON.parse_string(JSON.stringify(record))

func continuity():
	var z=e.estate
	z.damage("arm",25,true);z.damage("leg",30,true)
	var saved=snapshot()
	t.check(e.valid(saved) and saved.infected.estate==[float(z.hp),true,true] and saved.infected.yard==LEGACY.infected.yard,"record courtyard wounds separately from the south yard")
	var safe=true
	for bad in [null,"",[],[101,true,false],[.5,true,false],[1,false,1]]:
		var copy=saved.duplicate(true)
		copy.infected.estate=bad
		if e.valid(copy):safe=false
	t.check(safe,"reject invalid health and wounds in residential save data")
	g.pawn.position=g.START;e.restore(saved);e.populate()
	t.check(not e.estate and snapshot()==saved,"keep distant courtyard injuries across a re-save")
	g.pawn.position=ROAD;e.tick(DT)
	z=e.estate
	t.check(z.hp==saved.infected.estate[0] and z.arm and z.leg,"restore the injured walker on approach")
	z.damage("head",30,true)
	e.restore(snapshot());e.populate();e.alert()
	t.check(e.estate.hp==0 and e.estate.memory==0. and not e.estate.visible and not e.estate.collision_layer,"no respawn or collision on revisiting a cleared courtyard")
	g.field_test=true;e.drill(4)
	g.pawn.position=ROAD;e.tick(DT)
	t.check(not e.estate and e.mob.size()==3,"patrol is not spawned in mixed training")
	e.reset();g.field_test=false
