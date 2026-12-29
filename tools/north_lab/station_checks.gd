extends RefCounted

func run(t):
	var g=t.g
	var stock=g.stockroom
	var gate=preload("res://boiler_room.gd").GATE
	var door=g.street.boiler
	g.cancel();g.first=true;g.portrait=false;g.active="";g.play.clear();g.play.posture(0,true)
	g.frozen=false;g.inspection=false;g.play.atlas=false;g.guns.stop()
	g.slots=g.play.defaults.items.duplicate();g.quick=["","","","",""];g.guns.restore({});g.refresh()
	for id in stock.nodes:
		var point=stock.nodes[id]
		g.drops[id].position=point;g.drops[id].show()
		var dir=Vector3.BACK
		if id in stock.POINTS:
			var room=g.street.doors[stock.POINTS[id][0]].body.get_parent()
			dir=room.basis.x if id!="double12" else room.basis.z
		elif id=="lug_service" or id=="cleaver_port":dir=Vector3.FORWARD
		elif id=="paring_port":dir=Vector3.LEFT
		elif id.ends_with("works"):
			dir=Vector3.FORWARD if id in ["pole_works","log_works"] else Vector3.BACK
		var feet=point+dir*.82
		feet.y=(-15.8 if point.x>1000. else 0.)+.011
		t.head(feet,0.,-.65)
		await t.wait_frames(2)
		t.check(g.near(id),"reachable by hand "+id)
	t.head(gate+Vector3(0,.01,-1.34),PI,-.2)
	door.open=false;door.body.rotation.y=0.
	await t.wait_frames(2)
	t.check(g.focused()=="home:12" and not g.life.enclosed(),"boiler entrance faces service road")
	g.street.turn_door("home:12");g.street.tick_doors(1.)
	await t.wait_frames(2)
	t.check(door.open and g.cast(g.eye(),gate+Vector3(0,1.2,1.)).is_empty(),"boiler door clears threshold")
	t.head(g.life.stoves[11].p+Vector3(0,.015,-.91),PI,-.54)
	await t.wait_frames(2)
	t.check(g.life.enclosed() and g.kit.covered_pixel(g.pawn.position) and g.life.nearby()==11,"boiler station shields snow and reaches furnace")
	g.slots.merge({"log_works":"p0","lighter_works":"p1","pistol":"p2","mag9":"p3","ammo9":"p4"},true)
	g.wild.twigs=2
	var stove=g.life.stoves[11]
	stove.f=0.;stove.loaded=false;stove.kind=false;stove.on=false
	g.life.fire_action("tinder");g.life.fire_action("log");g.life.fire_action("light")
	t.check(stove.on and stove.f==200. and g.slots.log_works=="used","local wood and lighter fuel the boiler stove")
	g.kit.select("pistol");g.guns.stop();g.guns.reload(false);g.guns.tick(3.)
	t.check(g.guns.in_use("mag9") and g.guns.stock("ammo9")==9,"pistol retains physical magazine and 9 loose rounds")
	g.slots.slug12="used"
	var here=g.pawn.position
	g.pawn.position=stock.nodes.slug12
	stock.tick(g,700.)
	t.check(g.slots.slug12=="used" and stock.delay.slug12==0.,"no supply pop in at player feet")
	g.pawn.position=here;stock.tick(g,193.)
	var path="user://station_test.json"
	g.store_game(path)
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	door.open=false;stove.f=0.;stove.on=false;stock.delay.slug12=0.
	g.restore(path)
	t.check(stove.on and stove.f==200. and door.open and stock.delay.slug12==193. and g.guns.in_use("mag9") and g.guns.stock("ammo9")==9,"station door, fire, ammo and timers reload")
	stock.tick(g,409.)
	t.check(g.slots.slug12=="world" and g.guns.stock("slug12")==6 and g.slots.mag9=="used","spent box refilled offsite, inserted mag remains unique")
	d.stockroom.slug12=99999.
	t.check(not stock.adapt(d),"invalid supply clock rejected")
	d.erase("stockroom");d.street.erase("boiler")
	d.scene.fires.resize(11);d.scene.warmth.resize(11)
	# No airfield record or typed magazines existed in this historical build.
	for id in g.guns.rack.spots:
		d.items.erase(id);d.scene.drops.erase(id)
	d.erase("fireline")
	for id in g.guns.Line.ART.STOCK:
		d.items.erase(id);d.scene.drops.erase(id);d.quiet.left.erase(id)
	d.guns=[d.guns[0],{"rounds":1,"reserve":12}];d.active="";d.street.weapon=""
	for id in stock.nodes:
		d.items.erase(id);d.scene.drops.erase(id)
	var old=FileAccess.open(path,FileAccess.WRITE);old.store_string(JSON.stringify(d));old.close()
	var raw=FileAccess.get_file_as_bytes(path)
	g.restore(path)
	t.check(raw==FileAccess.get_file_as_bytes(path) and not stove.on and not door.open and g.slots.pistol=="world" and g.guns.ammo[2].rounds==0,"P3N adds one cold hearth and civilian supplies without rewriting")
	var calls=preload("res://fever_voice.gd").new()
	g.add_child(calls)
	for cue in ["idle","alert","strike"]:
		calls.last_ms=-10000
		calls.play(3,cue)
		t.check(calls.channel!=null and calls.channel.stream.get_length()>.1,"loaded 3D infected cue "+cue)
	calls.free()
	var choices=[]
	for id in ["can_a","can_b","can_c"]:
		g.life.sound(id);choices.append(g.life.bite.stream)
	t.check(choices[0]!=choices[1] and choices[0]!=choices[2] and choices[1]!=choices[2],"three can recipes use distinct eating clips")
