extends "res://verify_rafter.gd"
const POST="span_dispensary"

func place(id=POST):
	if id in e.outposts:e.archive(id)
	for key in ["released","roam","cuts"]:
		if e.saved.has(key):e.saved[key].erase(id)
	loot.marks.erase(id)
	var row=Site.POSTS[id]
	var z=e.spawn(5,Site.point(row),e.Rafter)
	z.station=id;z.track=row
	e.outposts[id]=z
	z.safe_ground=Site.point(row,false,true)
	z.limits=[z.safe_ground,Site.point(row,true,true)]
	e.register(z,id)
	z.attach();z.model.approach(2.)
	ready_player(victim(z))
	return z

func launch(z,dt):
	var sec=.0
	while sec<1.1 and z.state!="leap":
		z.tick(dt);sec+=dt
	t.check(z.aloft and z.state=="leap" and sec>=Site.WARNING-.0001 and sec<=Site.WARNING+dt,"duration "+str(sec))
	return z.state=="leap"

func finish(z,dt):
	var wait=0
	while wait<320 and z.aloft:
		z.tick(dt);wait+=1
	t.check(not z.aloft and absf(z.position.y-Site.Map.ORIGIN.y)<.125 and z.time_air<1.62,"fall "+z.station+" "+str(z.position)+" "+str(z.time_air))

func barrier(z):
	var obstacle=StaticBody3D.new()
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3(3.,6.1,.162)
	obstacle.add_child(collider)
	obstacle.position=z.position+z.outward()*2.36-U*1.45
	g.add_child(obstacle)
	await physics_frame;await physics_frame
	return obstacle

func flights():
	var ref=null
	for hz in [30,60,120]:
		var dt=1./hz
		var z=place()
		await physics_frame
		var start_count=e.incoming
		if not launch(z,dt):continue
		finish(z,dt)
		t.check(e.incoming==start_count+1 and z.made_contact and not z.wall_strike and g.hp==76,"same harm "+str(hz))
		if ref==null:ref=z.position
		t.check(z.position.distance_to(ref)<.078,"same landing "+str(hz))
	var z=place()
	g.motor.seat=0
	for i in 54:z.tick(1./60.)
	t.check(z.state=="cling" and not z.target.is_finite(),"no ambush of driver")
	z=place()
	var wall=await barrier(z)
	for i in 55:z.tick(1./60.)
	t.check(z.state=="cling" and not z.target.is_finite(),"hidden behind parapet")
	wall.free()
	await physics_frame
	z=place()
	z.tick(.12)
	t.check(z.state=="rasp" and z.voice.previous=="rafter","interruptible warning")
	wall=await barrier(z)
	z.tick(.12)
	t.check(z.state=="cling" and z.rest>1. and not z.voice.audible(),"break sight cancels")
	wall.free()
	await physics_frame
	for change in ["swerve","board","cover","stun","sever"]:
		z=place()
		var start_count=e.incoming
		if not launch(z,1./60.):continue
		z.tick(.042)
		match change:
			"swerve":g.pawn.position.x+=1.786
			"board":g.motor.seat=0
			"cover":wall=await barrier(z)
			"stun":z.damage("torso",6,true)
			"sever":z.damage("leg",6,false,4)
		finish(z,1./60.)
		t.check(e.incoming==start_count and not z.made_contact and g.hp==100,"miss "+change)
		if change=="cover":
			t.check(z.wall_strike and z.cancelled and z.position.z<wall.position.z,"block during flight")
			wall.free()
			await physics_frame
		if change=="sever":t.check(z.cuts==4 and z.low and z.capsule.shape.height<.7,"low after leg wound")
		if change=="stun":t.check(z.cancelled and z.state=="stagger","interrupted in flight")
	z=place()
	z.tick(.17)
	z.damage("arm",3,true)
	finish(z,1./60.)
	t.check(z.cancelled and z.arm and z.hp>0 and not z.made_contact and g.hp==100,"warning interrupted by hit")
	for i in 280:z.tick(1./60.)
	t.check(not z.aloft and z.state not in ["cling","rasp","leap"],"no teleport back up")

func vertical():
	var id="span_market"
	await load_site(id)
	for stance in 3:
		var z=place(id)
		ready_player(victim(z,.0))
		g.play.stance=stance
		await physics_frame;await physics_frame
		if not launch(z,1./60.):continue
		finish(z,1./60.)
		var distance=z.position.distance_to(g.pawn.position)
		t.check(z.made_contact and distance>.60 and distance<1.2,"separate "+str(stance)+" "+str(distance))
		g.play.stance=0
		var impact=z.position
		z.tick(1./60.)
		t.check(impact.distance_to(z.position)<.037,"no sudden push "+str(stance))
	await load_site(POST)

func persistent():
	var z=place()
	var normal=save_state()
	for value in [false,[],{"span_market":false},{"span_market":1},{"missing":true}]:
		var d=normal.duplicate(true);d.infected.released=value
		t.check(not e.valid(d),"bad release "+str(value))
	var d=normal.duplicate(true);d.pockets=4;d.infected.released={POST:true}
	t.check(not loot.adapt(d),"edition 4 has no rafters")
	if not launch(z,1./60.):return
	z.tick(.19)
	var data=save_state()
	t.check(data.infected.released.has(POST) and g.street.valid(data.duplicate(true)),"healthy jumper persisted")
	t.check(load_copy(data),"load leap")
	e.populate()
	z=await load_site(POST)
	if z:t.check(not z.aloft and z.state=="idle" and z.hp==z.VITALS[5] and absf(z.position.y-Site.Map.ORIGIN.y)<.103,"healthy body returns to street")
	for airborne in [true,false]:
		z=place()
		if airborne:
			if not launch(z,1./60.):continue
			z.tick(.059)
		else:z.tick(.09)
		var aim=z.model.head_point()
		var shot=e.trace(aim+z.outward()*.27,aim)
		t.check(shot.get("target")==z and shot.get("zone")=="head","moving cranial volume "+str(airborne))
		z.damage("head",42,true,0,false,aim,"side")
		t.check(z.aloft and z.hp==0 and not loot.subject(POST),"no searching a falling body")
		if airborne:
			var snapshot=save_state()
			t.check(g.street.valid(snapshot.duplicate(true)) and absf(snapshot.infected.fallen[POST][1]-Site.Map.ORIGIN.y)<.107,"safe place on midair death save")
		finish(z,1./60.)
		for i in 68:z.tick(1./60.)
		t.check(loot.place(POST).distance_to(z.position)<.01 and z.state=="dead" and loot.subject(POST)==z.model,"record ground not eaves")
	var chest=loot.subject(POST).joint("spine_02")
	ready_player(Vector3(chest.x,Site.Map.ORIGIN.y+.021,chest.z+1.26))
	g.first=true;g.cam.look_at_from_position(g.eye(),chest)
	g.yaw=g.cam.rotation.y;g.pitch=g.cam.rotation.x;g.pawn.rotation.y=g.yaw
	g.ui.status()
	g.toggle_bag()
	t.check(g.inspection and g.ui.pockets_on and loot.selected==POST,"open after landing")
	if not g.inspection:return
	var coat=closet.sets[POST].keys_by_bit[Gear.COAT]
	t.check(loot.take(coat),"remove coat")
	g.toggle_bag()
	data=save_state()
	t.check(load_copy(data) and g.slots[coat]!="used","collected once")
	e.populate()
	await warp(Site.point(Site.POSTS[POST],false,true)+Vector3.BACK*11.)
	e.near_outposts();loot.tick(e,.31)
	t.check(POST not in e.outposts and loot.subject(POST)!=null and int(closet.stripped.get(POST,0))&Gear.COAT,"no second ambush or duplicate")

func run():
	await init_site("swoop")
	await load_site(POST)
	await flights()
	await vertical()
	await persistent()
	end()
