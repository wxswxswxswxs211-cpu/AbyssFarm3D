extends RefCounted
# Physical condition (kind, cuts) overrides behaviour. The role only
# changes the choices an otherwise capable body can make.
const Mirth=preload("res://fever_mirth.gd")
const Bridge=preload("res://fever_bridge.gd")
const Span=preload("res://fever_span.gd")
const Anvil=preload("res://fever_anvil.gd")
enum Role {ORDINARY, CALLER, BREAKER, RUSHER, ANGLER, LEAPER, MIRTH, BRIDGE, RAFTER, ANVIL}
const NAMES=["","引群者","破门者","掠袭者","攫足者","伏扑者","狂笑者","仰行者","攀顶者","巨臂者"]
const TARGETS={
	"watch_pharmacy":Role.CALLER,"watch_queue":Role.CALLER,
	"port_ward":Role.CALLER,"watch_bay":Role.BREAKER,
	"port_duty":Role.BREAKER,"port_police":Role.RUSHER,
	"lorry":Role.ANGLER,"rail":Role.LEAPER
}
const HOWL=1.57
const BASH=1.36
const SECOND=.881
var role=Role.ORDINARY
var turn=0
var hand=-1.
var span=1.
var trail=Vector3.INF
var silence=.0
var answer=.0
var scuff=0
var skid:AudioStreamPlayer3D
var shoulder=preload("res://fever_door.gd").new()
var forward=.0
var haste=false
var combination=false
var height=.0
var chained=false
var impact=.0

static func job(id:String,k:int):
	if not id or id in ["0","1","estate","works","gantry","yard"]:return Role.ORDINARY
	if k==2 and id in Anvil.POSTS:return Role.ANVIL
	if k==5 and id in Span.POSTS:return Role.RAFTER
	if k==5 and id in Bridge.SITES:return Role.BRIDGE
	if id in Mirth.COSTUMES and k==Mirth.COSTUMES[id]-Mirth.BANDLEADER:return Role.MIRTH
	if id in TARGETS:return TARGETS[id]
	var roll=hash("quay/instinct/"+id)%100
	match k:
		0,3:
			if roll<13:return Role.CALLER
			if k==0 and roll>90:return Role.BREAKER
		1:if roll<65:return Role.RUSHER
		2:return Role.BREAKER
		4:if roll<56:return Role.ANGLER
		5:if roll<52:return Role.LEAPER
	return Role.ORDINARY

static func caption(id:String,k:int,basic:String):
	var n=NAMES[job(id,k)]
	if job(id,k)==Role.MIRTH:return Mirth.STYLE[k]
	return n if n else basic

func anvil():
	return role==Role.ANVIL

func base(z):
	if anvil() and not z.low and z.cuts&3!=3:return Anvil.DRIVE if Anvil.armed(z) else "横挠"
	if bridging() and (z.cuts&12)!=12:return Bridge.ATTACK
	return "咬踝" if z.low else "撕咬" if (z.cuts&3)==3 else z.ATTACK[z.kind]

func restore(z):
	z.attack=base(z)
	z.model.attack=z.attack
	haste=false
	combination=false
	chained=false
	forward=.0
	height=.0
	impact=.0

func prepare(z,sprinted):
	restore(z)
	span=z.SWING[z.kind]
	var k=z.kind
	var both=(z.cuts&3)==0
	hand=1. if z.cuts&1 else -1. if z.cuts&2 else -1. if turn%2==0 else 1.
	var close=z.position.distance_squared_to(z.g.pawn.position)<.92*.92
	var standing=z.g.play.stance==0
	var tired=z.arm or z.leg
	# Neither a lost arm nor a fall can be repaired by queuing an attack.
	if bridging() and (z.cuts&12)!=12:
		# Foot forward. A lost arm compromises propulsion, but the
		# remaining boot, not an invisible severed one, stays dangerous.
		hand=1. if z.cuts&4 else -1. if z.cuts&8 else -1. if turn%2==0 else 1.
		var sweep=not standing or turn%2==1
		z.attack=Bridge.SWEEP if sweep else Bridge.ATTACK
		span=(1.074 if sweep else .841)+(.224 if z.low else .0)
		haste=sprinted and not z.low
	elif z.low:
		span=z.SWING[4]
		if (z.cuts&3)!=3 and (role==Role.ANGLER or turn%2==1):
			z.attack="攫踝"
			span=1.04
	elif (z.cuts&3)==3:
		span=z.SWING[0]
	elif anvil():
		Anvil.prepare(self,z,standing)
	elif k==5:
		if not tired and (sprinted or role==Role.LEAPER):
			z.attack="腾扑";haste=true;span=1.02
	elif not standing:
		z.attack="下砸" if k==2 else "俯抓"
		span*=1.11
	elif not tired and k==1 and sprinted:
		z.attack="冲抓";haste=true;span=.76
	elif k==1 and both and not tired and (role==Role.RUSHER or turn%2==1):
		z.attack="连挠";combination=true;span=1.45
	elif k==2 and not both:
		z.attack="侧抡";span=1.27
	elif k==2 and turn%2==1:
		z.attack="推撞";span=1.19
	elif close and k in [0,1,3] and turn%3==1 and (both or k!=1):
		z.attack="撕咬";span=1.12
	elif k==0 and (not close or turn%3==2):
		z.attack="横挠";span=1.03
	if z.attack in ["冲抓","横挠","连挠","侧抡","推撞","抓挠"]:height=1.02
	if z.attack=="撕咬":height=1.22
	z.model.attack=z.attack
	turn+=1
	z.cooldown=span+[.75,.62,1.25,.66,.82,1.14][4 if z.low else k]+(.25 if combination else .0)

func tick(z,dt):
	silence=maxf(.0,silence-dt)
	if answer>.0:
		answer=maxf(.0,answer-dt) if z.state=="chase" else .0
		if answer==.0 and z.state=="chase" and z.memory>0.:z.call_out("alert")
	if role==Role.BREAKER:shoulder.advance(dt)
	if impact>0.:impact=maxf(.0,impact-dt)

func bridging():
	return role==Role.BRIDGE

func laughing():
	return role==Role.MIRTH

func call_time(z):
	return Mirth.DURATION[z.kind] if laughing() else HOWL

func calls():
	return role==Role.CALLER or laughing()

func opportunity(z,dist,dir):
	return calls() and z.tracking and not z.low and z.cooldown<=0. and silence<=0. and dist>2.1 and dist<(14.5 if laughing() else 10.) and (-z.basis.z).dot(dir)>.57 and z.g.motor.seat<0

func warning(z,dt):
	var before=z.phase
	var duration=call_time(z)
	z.phase=minf(1.,z.phase+dt/duration)
	var onset=Mirth.PRELUDE[z.kind]/duration if laughing() else .36
	if before<onset and z.phase>=onset:
		# Do not call a crowd to an empty silhouette behind a closed door.
		# Once a sound is emitted, turning a corner can't recall that sound.
		if laughing() and (not z.tracking or z.g.motor.seat>=0 or z.low):
			z.enter("chase")
			return
		var cue=Mirth.CUE[z.kind] if laughing() else "howl"
		z.call_out(cue)
		summon(z,z.position,Mirth.RADIUS[z.kind] if laughing() else 28.,cue)
		silence=29. if laughing() else 23.
	if z.phase>=1.:z.enter("chase")

func summon(z,source:Vector3,radius:float,event:String):
	var reached=0
	var e=z.arena
	var centre=source if event=="batter" else source+Vector3.UP*z.voice.position.y
	var scale=radius*e.hearing()
	var cast=event in Mirth.CUE
	var answers=[]
	for other in e.mob:
		if other==z or other.hp<=0 or other.tracking or other.state not in ["idle","chase"]:continue
		var range2=source.distance_squared_to(other.position)
		if range2>=scale*scale:continue
		var ear=other.position+Vector3.UP*other.voice.position.y
		if range2>(scale*.48)**2 and not z.g.cast(centre,ear).is_empty():continue
		# Pass on a reachable noise source, never a hidden player's position.
		# Do not start a dozen identical alert samples in the same frame.
		# Movement is immediate. Only the closest two voices reply.
		var listen=cast and other.state=="idle"
		if listen:other.combat.answer=-1.
		other.investigate(z.position)
		if listen:
			other.combat.answer=.0
			var d2=other.position.distance_squared_to(z.g.pawn.position)
			if other.memory>0. and d2<24.*24.:answers.append([d2,other])
		if other.memory>0.:
			if other.combat.calls():other.combat.silence=maxf(other.combat.silence,10.)
			reached+=1
	if answers:
		answers.sort_custom(func(a,b):return a[0]<b[0])
		for i in mini(2,answers.size()):
			answers[i][1].combat.answer=.39+.66*i+sqrt(answers[i][0])*.018
	e.noise.mark(event,source,reached)

func batter(z,dt):
	var before=z.phase
	z.phase=minf(1.,z.phase+dt/BASH)
	if before<.61 and z.phase>=.61:shoulder.impact(z)
	if z.phase>=1.:z.enter("chase")

func contact(z,dir:Vector3,second:bool):
	# Facing was locked at commitment. A player dropping flat can duck
	# the high attack but not a downward swing or an ankle attack.
	if anvil() and Anvil.heavy(z.attack):
		Anvil.contact(z,dir)
		return
	if height>0. and z.g.play.stance==2:return
	var dot=dir.dot(z.strike_dir)
	var threshold=.8 if z.attack in ["撕咬","咬踝","扑咬","腾扑","冲抓"] else .45 if z.attack in ["侧抡","横挠"] else .54
	if bridging() and z.attack in [Bridge.ATTACK,Bridge.SWEEP]:
		threshold=.47 if z.attack==Bridge.SWEEP else .773
		var aim=z.position+Vector3.UP*(.22 if z.attack==Bridge.SWEEP else .38)
		if not z.g.cast(aim,aim+dir*z.position.distance_to(z.g.pawn.position)).is_empty():return
	if dot<threshold:return
	var k=4 if z.low else z.kind
	var mult=1.
	if combination:mult=.85 if second else .76
	if haste and role in [Role.LEAPER,Role.RUSHER]:mult=1.22
	if z.attack=="推撞":mult=.73
	if z.attack=="攫踝":mult=.86
	if z.attack==Bridge.ATTACK:mult=1.21 if haste else 1.
	if z.attack==Bridge.SWEEP:mult=.84
	if z.arm and z.attack not in [Bridge.ATTACK,Bridge.SWEEP,"咬踝","撕咬","腾扑","扑咬"]:mult*=.56
	if k==2 and z.cuts&3:mult*=.76
	var cost=z.GUARD_COST[k]*(.72 if combination else 1.17 if z.attack=="推撞" else 1.)
	var count=z.arena.incoming
	var title=caption(z.resident_id,z.kind,z.LABEL[z.kind])
	var zone="chest"
	if z.attack in [Bridge.ATTACK,Bridge.SWEEP,"攫踝","咬踝"] or (z.low and z.g.play.stance!=2):zone="leg"
	elif z.attack in ["下砸","重砸","重击","俯抓","腾扑"]:zone="head"
	elif z.attack in ["撕咬","扑咬"] or z.attack=="连挠" and second:zone="face"
	elif z.attack in ["侧抡","横挠"] and z.g.play.stance==1:zone="head"
	z.arena.hurt(z.position,maxi(1,roundi(z.DAMAGE[k]*mult)),cost,title+" · "+z.attack,zone,z.attack)
	if count!=z.arena.incoming:impact=.09

func strike(z,dt,dist,dir,in_reach):
	var old=z.phase
	var now=minf(old+dt/span,1.)
	z.phase=now
	if old<.6 and now>=.6 and in_reach:contact(z,dir,false)
	if combination and old<SECOND and now>=SECOND and (z.cuts&3)==0:
		chained=true
		if in_reach:contact(z,dir,true)
	if now>=1.:
		z.enter("chase")
		return Vector3.ZERO
	if not haste or now<.27 or now>.615 or dist<.81 or dir.dot(z.strike_dir)<.52:return Vector3.ZERO
	var step=minf(.42-forward,minf(dt*1.91,dist-.71))
	if step<=0.:return Vector3.ZERO
	var ground=z.position+z.strike_dir*(step+z.personal_space)
	if z.g.cast(ground+Vector3.UP*.21,ground-Vector3.UP*.31).is_empty():return Vector3.ZERO
	forward+=step
	return z.strike_dir*(step/maxf(.0001,dt))
