extends RefCounted
const PLAN=preload("res://service_plan.gd")
const RECORDS=preload("res://service_records.gd")

func run(t):
	var g=t.g
	var e=g.encounter
	e.reset()
	g.cancel();g.first=true;g.active="";g.play.clear();g.play.posture(0,true);g.guns.stop()
	g.pawn.velocity=Vector3.ZERO
	g.slots=g.play.defaults.items.duplicate();g.quick=["","","","",""];g.guns.restore({})
	g.refresh()
	var aid=g.street.aid
	aid.restore(g,false)
	var gates=g.street.gates
	for i in 2:
		var gate=gates[i]
		gate.open=false;gate.body.rotation.y=0.
		var dir=Vector3.RIGHT if i==0 else Vector3.FORWARD
		var hinge=PLAN.ground(PLAN.EXITS[i],.023)
		t.head(hinge+dir*1.85,PI*.5 if i==0 else PI,-.124)
		await t.wait_frames(2)
		t.check(g.focused()=="home:"+str(13+i) and not g.cast(g.eye(),hinge-dir+Vector3.UP).is_empty(),"service gate faces approach "+str(i))
		t.press_key(KEY_F);g.timeline(.96)
		g.pawn.position=gate.body.to_global(Vector3(.81,.03,-.61))
		g.street.tick_doors(1.)
		t.check(gate.open and gate.body.rotation.y<1.4,"gate stops at standing capsule "+str(i))
		g.pawn.position=hinge+dir*1.85;g.street.tick_doors(1.)
		await t.wait_frames(2)
		t.check(gate.body.rotation.y>1.5 and g.cast(g.eye(),hinge-dir+Vector3.UP).is_empty(),"gate fully clears crossing "+str(i))
	for i in range(1,PLAN.TRAIL.size()):
		var a=PLAN.ground(PLAN.TRAIL[i-1],.072)
		var b=PLAN.ground(PLAN.TRAIL[i],.072)
		t.check(not g.pawn.test_move(Transform3D(Basis.IDENTITY,a),b-a),"paper yard path fits capsule "+str(i))
	t.head(aid.SHELF+Vector3(0,-1.14,-1.44),PI,-.19)
	await t.wait_frames(2)
	t.check(g.focused()=="aid" and not g.near("gauze_service") and not g.drops.kit_service.visible and not g.take("kit_service"),"closed first aid box blocks direct pickup and bag")
	t.check(g.kit.covered_pixel(g.pawn.position) and not g.kit.covered_pixel(Vector3(-129.,.03,-209.)),"shed vs open yard precipitation")
	t.press_key(KEY_F);g.timeline(.96);g.street.tick_doors(.12)
	t.check(aid.opened and not g.drops.kit_service.visible,"partial slide keeps loot hidden")
	g.street.tick_doors(.6)
	for id in RECORDS.STOCK:
		var p=RECORDS.STOCK[id][1]
		t.head(Vector3(p.x,.03,p.z-1.04),PI,-.25)
		t.aim(g.eye(),p+Vector3.UP*g.WORLD[id][3]*.5)
		await t.wait_frames(2)
		t.check(g.near(id) and g.focused()==id and g.drops[id].visible,"line of sight to "+id)
	t.head(aid.SHELF+Vector3(0,-1.14,-1.44),PI,-.19)
	t.check(g.take("gauze_service"),"medical gauze available after opening")
	var path="user://yard_street_test.json"
	g.store_game(path)
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	aid.restore(g,false);gates[0].open=false;g.slots.gauze_service="world"
	g.restore(path)
	t.check(g.owns("gauze_service") and aid.opened and not g.drops.gauze_service.visible and gates[0].open,"medical cabinet, unique loot and gate persist")
	var broken=d.duplicate(true)
	broken.service.gates[0][1]=-12.
	t.check(not RECORDS.adapt(g,broken),"reject corrupt swing")
	broken=d.duplicate(true);broken.erase("service")
	t.check(not RECORDS.adapt(g,broken),"never regenerate a partially erased cabinet")
	d.erase("service");d.opened.erase("can_service")
	for id in RECORDS.STOCK:
		d.items.erase(id);d.scene.drops.erase(id)
	d.p=[-120.,.032,-205.4]
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
	var old_bytes=FileAccess.get_file_as_bytes(path)
	g.restore(path)
	t.check(g.slots.gauze_service=="world" and not aid.opened and not gates[0].open and old_bytes==FileAccess.get_file_as_bytes(path),"P3O saves get fresh yard without rewriting")
	t.check(g.pawn.position.distance_to(Vector3(-120.,.032,-205.4))>1.1,"move a prior forest spawn out of a new pipe rack")
	g.pawn.position=Vector3(-158.,.03,-219.)
	g.zone.daylight(false);g.zone.shift.set_weather(g,0,true)
	e.preview_service()
	var guard=e.mob[0]
	await t.wait_frames(2)
	var visited={}
	for i in 5100:
		guard.tick(1./60.)
		visited[guard.corner]=true
		if visited.size()==preload("res://service_patrol.gd").LOOP.size():break
	t.check(visited.size()==preload("res://service_patrol.gd").LOOP.size(),"patrol sweeps the complete gantry loop")
	var want=Vector3(-122.,.03,-203.2)
	guard.position=Vector3(-114.,.03,-207.5);guard.enter("idle");guard.investigate(want)
	for i in 1100:
		guard.tick(1./60.)
		if guard.state=="idle":break
	t.check(guard.position.distance_to(want)<.87,"reaches sound around the long pipe rack before memory expires")
	e.reset()
