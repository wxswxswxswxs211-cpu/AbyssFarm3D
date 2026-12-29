extends "res://verify_variants.gd"

const Anvil=Fight.Anvil
const HEAVY="anvil_outlet"

func front(stance=0,range_m=.845):
	var z=begin(2,HEAVY,stance)
	z.position.z=P.z+range_m
	return z

func poses():
	for hz in [20.,37.,60.,120.]:
		for stance in 3:
			var z=front(stance)
			t.check(z.attack==(Anvil.DRIVE if stance==0 else Anvil.DROP),"aim "+str(stance))
			t.check(z.voice.last_clip=="fever.hammer","audible wind-up")
			t.check(z.combat.hand==1. and z.combat.span>1.57,"commits the correct arm")
			at_phase(z,.531,1./hz)
			t.check(e.incoming==0,"hold until contact")
			at_phase(z,.994,1./hz)
			t.check(e.incoming==1 and g.hp==(52 if stance==0 else 47),"one crushing contact "+str([hz,stance,g.hp,e.incoming]))
			t.check(not z.combat.haste,"no homing lunge")
			if stance==0:
				z.enter("chase");z.enter("strike")
				t.check(z.attack==Anvil.DROP and z.combat.hand==1.,"follow with overhead")
				at_phase(z,.725,1./hz)
				t.check(e.incoming==2 and g.hp==0,"overhead follow up "+str([hz,g.hp]))
	for stance in 3:
		for d in [.68,.92,1.027,1.161]:
			var z=front(stance,d)
			at_phase(z,.82)
			t.check(e.incoming==1,"within reach "+str([stance,d,g.hp]))
	var near=front(0,1.402)
	at_phase(near,.71)
	t.check(e.incoming==0,"no invisible extension")
	for evade in ["dive","side","vehicle","rear"]:
		var z=front()
		at_phase(z,.423)
		match evade:
			"dive":g.play.stance=2
			"side":g.pawn.position.x+=.894
			"vehicle":g.motor.seat=1
			"rear":g.pawn.position=z.position+Vector3.BACK*.89
		at_phase(z,.942)
		t.check(e.incoming==0 and g.hp==100,evade+" during windup")
	var wall=g.zone.collide(g.zone,P+Vector3(.0,.91,.496),Vector3(3.1,2.,.16))
	await t.wait_frames(3)
	var z=front(0,1.04)
	at_phase(z,.711)
	t.check(e.incoming==0,"masonry stops a heavy arm")
	wall.queue_free()
	await t.wait_frames(3)
	for stamina in [86.,56.]:
		z=front()
		g.yaw=PI
		g.active=""
		g.energy=stamina
		g.play.guarding=true
		at_phase(z,.774)
		t.check(g.hp==(78 if stamina>=Anvil.DEFLECT else 52) and is_equal_approx(g.energy,maxf(.0,stamina-Anvil.DEFLECT)),"guard "+str([g.hp,g.energy]))
	g.play.clear()
	g.energy=100.

func limbs():
	var z=front()
	var forearm=z.model.joint("lowerarm_l").lerp(z.model.joint("hand_l"),.42)
	var hit=e.trace(forearm+Vector3.LEFT*.66,forearm)
	t.check(hit and hit.target==z and hit.zone=="arm","hit outer forearm")
	t.check(Anvil.hurt_left(z,0,hit.point),"left wound follows animated hand")
	z.damage("arm",27,true,0,false,hit.point)
	t.check(z.state=="stagger" and z.arm,"interrupt on heavy limb")
	for i in 62:advance(z)
	t.check(g.hp==100,"no residual contact after a flinch")
	z.enter("strike")
	var attack=z.attack
	t.check(z.combat.span>2.,"slower overhead from wound")
	z.damage("arm",23,true,0,false,z.model.joint("hand_r"))
	t.check(z.state=="strike" and z.attack==attack,"old wound cannot transfer interrupt to right")
	at_phase(z,.722)
	t.check(g.hp==68,"reduced power after injury "+str(g.hp))
	z=front()
	at_phase(z,.42)
	z.damage("arm",24,true,0,false,z.model.joint("lowerarm_r"))
	t.check(not z.arm and z.state=="strike","right injury does not cancel the left wind-up")
	at_phase(z,.727)
	t.check(g.hp==52,"power retained")
	z=front()
	at_phase(z,.49)
	z.damage("arm",6,false,2)
	t.check(z.state=="stagger" and z.cuts==2 and z.attack=="横挠","interrupted by axe")
	for volume in e.targets(z):t.check(volume[3]!=2,"removed target not hittable")
	for i in 48:advance(z)
	t.check(g.hp==100,"stagger before fallback")
	z.enter("strike")
	t.check(z.attack=="横挠" and z.combat.hand==-1. and z.voice.clip_for(2,"strike")!="fever.hammer","falls back to right")
	at_phase(z,.75)
	t.check(g.hp==86,"weaker fallback "+str(g.hp))
	z=begin(2,HEAVY,0,1)
	t.check(z.attack==Anvil.DRIVE,"dominant side remains if right severed")
	at_phase(z,.75)
	t.check(g.hp==52,"left still intact")
	z=begin(2,HEAVY,0,3)
	t.check(z.attack=="撕咬" and not Anvil.heavy(z.attack),"both arms lost")
	z=begin(2,HEAVY,0,4)
	t.check(z.low and not Anvil.heavy(z.attack),"a missing leg prevents overhead")
	z=begin(2,"port_fire")
	t.check(not z.combat.anvil() and z.attack=="重击","ordinary bruiser remains unchanged")

func run():
	await start("anvil","weight")
	e=g.encounter
	g.field_test=true
	await calendar(16,820.)
	g.zone.shift.fog=.0
	await poses()
	limbs()
	clean()
	end()
