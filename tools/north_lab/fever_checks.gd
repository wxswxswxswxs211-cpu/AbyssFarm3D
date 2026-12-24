extends RefCounted

const DT=1./60.

func run(t):
	var g=t.g
	var e=g.encounter
	var clock=g.zone.shift
	var before=[clock.minute,clock.fog,g.field_test,g.burden.factor,g.run]
	g.field_test=true;g.run=false;g.burden.factor=0.
	clock.set_time(840.);clock.fog=0.
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=CapsuleShape3D.new()
	query.shape.radius=.32
	query.shape.height=1.77
	query.collision_mask=1
	var space=g.get_world_3d().direct_space_state
	for id in e.OUTPOSTS:
		var point=e.OUTPOSTS[id][1]
		query.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.93)
		t.check(space.intersect_shape(query,1).is_empty() and not g.cast(point+Vector3.UP*.25,point+Vector3.DOWN*.15).is_empty(),"supported and clear spawn "+id)
	for k in [3,4,5]:
		e.drill(k+2)
		await t.wait_frames(2)
		var enemy=e.mob[0]
		var h=enemy.model.head_point()
		var ray=e.trace(h+Vector3.RIGHT,h+Vector3.LEFT)
		t.check(enemy.kind==k and ray.get("zone")=="head","animated head "+str(k)+" "+str(h))
		if k==3:t.check(enemy.cuts==1 and enemy.attack=="抓挠","one surviving arm can swipe")
		else:t.check(h.y<1.15 and h.y>.18 and enemy.capsule.shape.height<1.1,"low stance and collider "+str(k))
		if k==4:t.check(e.targets(enemy).all(func(row):return row[0]!="leg"),"no leg hits on a crawling torso")
		e.delay=0.;enemy.investigate(g.pawn.position)
		for i in 720:
			e.tick(DT)
			if e.incoming:break
		t.check(e.incoming==1 and g.hp==100-enemy.DAMAGE[k],"ground attack "+str(k)+" "+str(enemy.position))
	e.drill(0);e.delay=0.
	var z=e.mob[0]
	var p=g.pawn.position
	z.position=p+Vector3.LEFT*4.
	var toward=z.position.direction_to(p).slide(Vector3.UP).normalized()
	z.rotation.y=atan2(-toward.x,-toward.z)+deg_to_rad(81.)
	z.tick(DT)
	t.check(not z.tracking and z.memory==0.,"81 degrees outside field of view")
	z.rotation.y=atan2(-toward.x,-toward.z)-deg_to_rad(79.)
	z.tick(DT)
	t.check(z.tracking,"79 degrees inside field of view")
	z.enter("idle");z.position=p+Vector3.LEFT*6.;z.rotation.y=-PI*.5
	var metres=e.foot_radius()
	clock.set_time(1320.);z.tick(DT)
	t.check(not z.tracking and e.foot_radius()>metres,"darkness reduces vision but extends hearing")
	clock.set_time(840.);z.tick(DT)
	t.check(z.tracking,"same target visible by day")
	g.play.slow=true
	var slow=e.foot_radius()
	g.play.slow=false;g.play.stance=1
	var crouch=e.foot_radius()
	g.play.stance=2
	t.check(metres>slow and slow>crouch and crouch>e.foot_radius(),"slow, crouch and prone sound radii")
	g.play.stance=0
	g.active="axe";z.position=p+Vector3.LEFT*1.1
	for part in ["arm","leg"]:
		var target=e.targets(z).filter(func(row):return row[0]==part)[0]
		var aim=g.eye().direction_to(target[1])
		g.yaw=atan2(-aim.x,-aim.z);g.pitch=asin(aim.y)
		t.check(e.melee(INF) and (z.cuts & target[3])!=0 and z.state=="stagger","aimed axe removes "+part+" "+str(z.cuts))
		if part=="arm":
			for i in 30:e.tick(DT)
			t.check(z.state=="stagger" and not e.incoming,"arm loss interrupts attack")
			for i in 165:
				e.tick(DT)
				if e.incoming:break
			t.check(e.incoming==1,"arm loss followed by another attack")
	t.check(z.low and z.hp>0 and z.model.pieces.size()==2,"missing leg forces a crawl")
	for weapon in ["","knife","axe","spear1","pole1"]:
		e.drill(2);e.delay=0.
		z=e.mob[0];g.active=weapon;z.position=p+Vector3.LEFT*1.08
		var aim=g.eye().direction_to(z.model.head_point())
		g.yaw=atan2(-aim.x,-aim.z);g.pitch=asin(aim.y)
		var base={"":17,"knife":34,"axe":61,"spear1":40,"pole1":24}
		t.check(e.melee(INF) and z.hp==z.VITALS[z.kind]-base[weapon]*2,"head multiplier "+weapon)
	g.active=""
	e.restore({});g.field_test=false;g.pawn.position=g.START
	e.populate()
	t.check(e.mob.size()>=7 and e.outposts.has("stop"),"street reinforcements")
	var other=e.outposts.stop
	other.damage("arm",25,false,2)
	e.mob[0].damage("leg",30,false,4)
	var d={}
	e.save_into(d);d=JSON.parse_string(JSON.stringify(d))
	t.check(e.valid(d),"limb snapshot valid after JSON roundtrip")
	e.restore(d);e.populate()
	t.check(e.outposts.stop.cuts==3 and e.mob[0].low,"lost limbs survive reload")
	d.infected.cuts.stop=16
	t.check(not e.valid(d),"reject invalid limb masks")
	await boiler(t)
	e.restore({});g.active="";g.hp=100
	g.pawn.position=g.START
	clock.set_time(before[0]);clock.fog=before[1]
	g.field_test=before[2];g.burden.factor=before[3];g.run=before[4]

func boiler(t):
	var g=t.g
	var e=g.encounter
	var gate=preload("res://boiler_room.gd").GATE
	var door=g.street.boiler
	var original=[door.open,door.body.rotation.y]
	g.pawn.position=gate+Vector3.BACK*2.34
	door.open=false;door.body.rotation.y=0.
	e.restore({});e.populate();e.breathing_room=0.
	await t.wait_frames(2)
	var z=e.outposts.boiler
	z.tick(DT)
	t.check(not z.tracking and z.memory==0.,"closed boiler door blocks sight")
	g.pawn.position=gate+Vector3.BACK*.52
	z.position=gate+Vector3.FORWARD*.47
	z.enter("strike");z.phase=.59
	z.tick(.04)
	t.check(not e.incoming,"closed boiler door blocks a committed swipe")
	g.pawn.position=gate+Vector3.BACK*2.34
	z.position=z.home;z.enter("idle")
	door.open=true;door.body.rotation.y=1.54
	await t.wait_frames(2)
	z.tick(DT)
	t.check(z.tracking,"open boiler door exposes the player")
	for i in 360:
		z.tick(DT)
		if e.incoming:break
	t.check(e.incoming==1 and z.position.z>gate.z+.5,"boiler pursuit crosses threshold "+str(z.position))
	door.open=original[0];door.body.rotation.y=original[1]
