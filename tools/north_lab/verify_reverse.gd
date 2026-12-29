extends "res://verify_variants.gd"
const B=Fight.Bridge
const Post="bridge_mall"

func run():
	await start("reverse","reverse");e=g.encounter
	g.field_test=true
	await calendar(16,820.)
	g.zone.shift.fog=.0
	for hz in [30.,60.,120.]:
		var dt=1./hz
		for crouch in 3:
			var z=begin(5,Post,crouch,0,crouch==0)
			t.check(z.attack==(B.ATTACK if crouch==0 else B.SWEEP) and z.model.attack==z.attack,"leg strike "+str(crouch))
			at_phase(z,.532,dt)
			t.check(e.incoming==0,"windup "+str(hz))
			advance(z,dt);at_phase(z,.62,dt)
			t.check(e.incoming==1 and g.hp<100 and z.model.head_point().is_finite(),"contact "+str(hz))
			at_phase(z,.993,dt)
			t.check(e.incoming==1,"one strike "+str(hz))
		for bits in [1,2,3,4,8,6,9,12,15]:
			var z=begin(5,Post,0,bits)
			t.check(z.low and z.pace_limit()<=.86,"loss of support "+str(bits))
			if (bits&12)==12:
				t.check(z.attack=="咬踝","no phantom boots")
			else:
				var mask=4 if z.combat.hand<0. else 8
				t.check(not (bits&mask) and z.attack==B.ATTACK,"functional boot "+str(bits))
			at_phase(z,.71,dt)
			t.check(e.incoming==1 and g.hp>=89,"injured hit "+str(bits))
		var z=begin(5,Post)
		g.pawn.position=P+Vector3.BACK*1.72
		at_phase(z,.72,dt)
		t.check(e.incoming==0,"evade commitment")
		z=begin(5,Post)
		g.motor.seat=1
		at_phase(z,.72,dt);g.motor.seat=-1
		t.check(g.hp==100,"passenger safe")
		z=begin(5,Post)
		at_phase(z,.47,dt)
		z.damage("leg",10,false,4)
		for i in ceili(.57/dt):advance(z,dt)
		t.check(z.state=="stagger" and e.incoming==0,"cut breaks extension")
	var z=begin(5,Post)
	t.check(z.pace_limit()>z.SPEED[5] and z.reach()<z.REACH[5],"fast pursuit with short range")
	for name_ in ["outstep0","outstep1","outstep2","outstep3"]:
		var sample=z.voice.fetch("fever."+name_)
		t.check(sample and sample.get_length()>.1 and sample.get_length()<.29,"scrape "+name_)
	trace_checks()
	real_cut()
	await barrier()
	clean()
	z=add(5,Post,P+Vector3.BACK*6.25)
	z.investigate(P)
	for i in 190:
		advance(z)
		if e.incoming>0:break
	t.check(z.combat.scuff>=3 and z.combat.skid and z.combat.skid.bus==z.voice.channel.bus,"separate floor sounds "+str(z.combat.scuff))
	t.check(e.incoming==1 and z.position.distance_to(P)<1.23,"pursuit and kick "+z.state)
	await show_at("rush",z.position+Vector3(-2.336,.738,-1.293),z.position+U*.369,30.)
	z.damage("head",10,true)
	for i in 90:advance(z)
	t.check(z.state=="dead" and z.phase==1. and z.model.at_rest,"dead rests on back")
	t.check(e.remains.marks.has(Post) and e.remains.goods[Post].size()>0,"persistent loot")
	clean();end()

func trace_checks():
	var z=begin(5,Post)
	for sample in [.18,.39,.60,.83]:
		z.model.pose("strike",sample,.0,.053)
		for key in ["head","ball_r","calf_l","hand_l"]:
			var center=z.model.head_point() if key=="head" else z.model.joint(key)
			# Start inside the bone, testing the exact live mask through
			# the normal projectile and melee picking implementation.
			var hit=e.trace(center,center+Vector3.RIGHT*.013)
			var expected="head" if key=="head" else "arm" if key=="hand_l" else "leg"
			t.check(hit.get("target")==z and hit.get("zone")==expected,"articulated "+key+" "+str(sample)+" "+str(hit.get("zone")))
	z.rotation.y=1.14
	var foot=z.model.joint("ball_r")
	var hit=e.trace(foot-z.basis.z*.15,foot+z.basis.z*.11)
	t.check(hit.get("target")==z and hit.get("zone")=="leg","boot hit after turning")
	z.set_cuts(4)
	var gone=e.targets(z).filter(func(v):return v[3]==4)
	t.check(gone.is_empty(),"no detached leg collision")
	var gap=e.trace(z.position+U*1.45-Vector3.RIGHT,z.position+U*1.45+Vector3.RIGHT)
	t.check(not gap,"shot over reverse runner")

func real_cut():
	var z=begin(5,Post)
	var held=g.active
	g.active="hatchet"
	var last_position=z.model.head_point()
	for mask in [8,4]:
		var point=e.targets(z).filter(func(row):return row[3]==mask)[0][1]
		last_position=z.model.head_point()
		e.apply_hit(z,point,Vector3.DOWN,"leg",7,false)
		t.check(z.hp>0 and (z.cuts&mask) and z.state=="stagger","register cut "+str(mask))
		if mask==4:
			t.check(z.model.fold!=null and last_position.distance_to(z.model.head_point())<.01,"preserve spine at impact")
			var jump=.0
			for i in 46:
				advance(z)
				var next=z.model.head_point()
				jump=maxf(jump,last_position.distance_to(next))
				last_position=next
			t.check(z.model.fold==null and jump<.12 and z.attack=="咬踝","complete rollover "+str(jump))
	g.active=held

func barrier():
	var block=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.3,.44,.076)
	block.add_child(shape);g.add_child(block)
	block.position=P+Vector3(0.,.22,.454)
	await physics_frame;await physics_frame
	var z=begin(5,Post)
	at_phase(z,.71)
	t.check(e.incoming==0,"no heel through low parapet")
	block.free();await physics_frame
