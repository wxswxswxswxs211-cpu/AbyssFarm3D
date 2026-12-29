extends "res://verify_variants.gd"

const Chorus=Fight.Mirth
const PAIR=["mirth_bandstand","mirth_balcony"]

func launch(k):
	clean()
	var z=add(k,PAIR[k],P+Vector3.BACK*4.)
	z.investigate(P);advance(z)
	t.check(z.state=="howl" and z.combat.laughing(),"inhale "+PAIR[k]+" "+z.state)
	return z

func run():
	await start("mirth","laughter");e=g.encounter;g.field_test=true
	await calendar(16,820.)
	g.zone.shift.fog=.0
	for k in 2:
		for hz in [30.,60.,120.]:
			var dt=1./hz
			var z=launch(k)
			var near=add(3,"watch_pharmacy",P+Vector3.RIGHT*5.)
			var far=add(1,"port_police",P+Vector3.RIGHT*51.)
			var occupied=add(5,"rail",P+Vector3.LEFT*4.)
			occupied.tracking=true
			var rival=add(1-k,PAIR[1-k],P+Vector3.LEFT*2.)
			var report=PAIR[k]+" at "+str(hz)
			for i in floori(hz*Chorus.PRELUDE[k]):advance(z,dt)
			t.check(e.noise.count==0 and near.memory==0.,report+" windup")
			if hz==60.:await show_at("brace"+str(k),z.position+Vector3(1.26,1.26,-2.38),z.position+Vector3.UP*1.06)
			advance(z,dt)
			var cue=Chorus.CUE[k]
			t.check(e.noise.count==1 and e.noise.latest==cue and e.noise.recipients==2,report+" one event "+str(e.noise.recipients))
			t.check(z.voice.last_clip=="fever."+cue and z.voice.audible(),report+" distinct spatial call "+z.voice.last_clip)
			if z.voice.channel and z.voice.channel.stream:
				var n=z.voice.channel.stream.get_length()
				t.check(n>1.9 and n<2.14 and z.voice.channel.max_distance==39. and absf(z.voice.channel.pitch_scale-1.)<.026,report+" spatial sample "+str(n))
			t.check(near.memory>0. and near.last_seen.distance_to(z.position)<.12 and rival.last_seen.distance_to(P)>2.,report+" only location of sound")
			t.check(rival.combat.silence>=9.99 and near.combat.silence>=9.99,report+" prevent chorus loop")
			t.check(far.state=="idle" and occupied.state=="idle",report+" exclude busy and distant")
			for i in roundi(hz*.126):advance(z,dt)
			if hz==60.:await show_at("voice"+str(k),z.position+Vector3(.83,1.38,-1.61),z.position+Vector3.UP*1.43,32.)
			for i in roundi(hz*2.36):advance(z,dt)
			t.check(e.noise.count==1 and z.state in ["chase","strike"] and z.combat.silence>25.,report+" pursue after single call "+z.state)
			advance(rival,dt)
			t.check(rival.state!="howl",report+" neighbour kept quiet")
		for action in ["sight","car","impact","leg","dead"]:
			var z=launch(k)
			for i in 13:advance(z)
			match action:
				"sight":g.pawn.position=P+Vector3.BACK*8.
				"car":g.motor.seat=0
				"impact":z.damage("arm",7,true)
				"leg":z.damage("leg",9,true,4)
				"dead":z.damage("head",55,true)
			for i in 46:advance(z)
			t.check(z.state!="howl" and e.noise.count==0 and z.combat.silence>0.,PAIR[k]+" cancel "+action)
		for lethal in [false,true]:
			var z=launch(k)
			for i in 32:advance(z)
			z.damage("head" if lethal else "arm",5,true)
			t.check(z.state==("dead" if lethal else "stagger") and e.noise.count==1 and z.voice.previous==("dead" if lethal else "hurt"),PAIR[k]+" stop voice on "+z.state)
		var close=begin(k,PAIR[k])
		at_phase(close,.81)
		t.check(g.hp<100 and e.noise.count==0,PAIR[k]+" point blank attack")
	await echo_test()
	clean()
	end()

func echo_test():
	# A clear volume above the quay isolates distance and one opaque wall
	# from changes in scenery. The ordinary travel tests use the real quay.
	var here=P+U*54.
	clean(here)
	var z=add(0,PAIR[0],here+Vector3.BACK*3.)
	var choir=[]
	for i in 5:choir.append(add(0,"",here+Vector3.RIGHT*(2+i)))
	var across=add(0,"",z.position+Vector3.RIGHT*24.)
	var distant=add(0,"",z.position+Vector3.RIGHT*42.)
	var barrier=StaticBody3D.new()
	var block=CollisionShape3D.new()
	block.shape=BoxShape3D.new();block.shape.size=Vector3(.37,4.,9.)
	barrier.add_child(block);g.add_child(barrier)
	barrier.position=z.position+Vector3(12.,1.,0.)
	await physics_frame
	await physics_frame
	g.zone.shift.daylight=1.
	z.combat.summon(z,z.position,Chorus.RADIUS[0],Chorus.CUE[0])
	t.check(across.state=="idle" and e.noise.recipients==5,"solid wall attenuates the cry")
	var queued=0;var heard=0
	for actor in choir:
		if actor.combat.answer>0.:queued+=1
		if actor.voice.previous=="alert":heard+=1
	t.check(queued==2 and heard==0 and choir[0].combat.answer<choir[1].combat.answer,"stagger the two nearest answers")
	for actor in choir:actor.combat.tick(actor,.85)
	t.check(choir[0].voice.previous=="alert" and not choir[1].voice.previous,"one neighbour replies first")
	choir[1].damage("arm",3,true)
	for actor in choir:actor.combat.tick(actor,1.4)
	t.check(choir[1].voice.previous=="hurt" and choir[1].combat.answer==.0 and e.noise.count==1,"stagger cancels response and no relay")
	barrier.free()
	await physics_frame
	z.combat.summon(z,z.position,Chorus.RADIUS[0],Chorus.CUE[0])
	t.check(across.memory>0. and distant.memory==0.,"open street by day")
	g.zone.shift.daylight=.0
	z.combat.summon(z,z.position,Chorus.RADIUS[0],Chorus.CUE[0])
	t.check(distant.memory>0. and distant.last_seen.distance_to(z.position)<.01,"night hearing reaches forty-two metres")
