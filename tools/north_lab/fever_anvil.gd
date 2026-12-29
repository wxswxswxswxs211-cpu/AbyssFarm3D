extends RefCounted
# The large left arm belongs to this carrier, not to a coat. Keep its
# appearance and wound boundary when a survivor takes the jacket away.
const POSTS=["anvil_outlet","anvil_works","anvil_apron",
	"west_anvil_bend","west_anvil_yard","west_anvil_ward"]
const DRIVE="左臂重摆"
const DROP="左臂劈砸"
const PACE=.804
const STRENGTH=48
const DEFLECT=57.

static func armed(z):
	return not z.low and not (z.cuts&2)

static func heavy(attack):
	return attack in [DRIVE,DROP]

static func wind(p):
	return smoothstep(.024,.386,p)*(1.-smoothstep(.402,.58,p))

static func force(p):
	return smoothstep(.385,.6,p)*(1.-smoothstep(.64,.954,p))

static func prepare(c,z,standing):
	if not armed(z):
		c.hand=-1.
		z.attack="横挠" if standing else "俯抓"
		c.span=1.32
		return
	c.hand=1.
	z.attack=DROP if not standing or c.turn%2==1 else DRIVE
	c.height=.0 if z.attack==DROP else 1.08
	c.span=(1.784 if z.attack==DROP else 1.595)+(.275 if z.arm else .0)

static func hurt_left(z,cut,point):
	if cut:return bool(cut&2)
	if not point.is_finite():return true
	if z.cuts&1:return true
	if z.cuts&2:return false
	var dist=[]
	for s in ["_r","_l"]:
		var elbow=z.model.joint("lowerarm"+s)
		var a=Geometry3D.get_closest_point_to_segment(point,z.model.joint("upperarm"+s),elbow)
		var b=Geometry3D.get_closest_point_to_segment(point,elbow,z.model.joint("hand"+s))
		dist.append(minf(a.distance_squared_to(point),b.distance_squared_to(point)))
	return dist[1]<=dist[0]

static func contact(z,dir):
	if not armed(z) or z.g.motor.seat>=0:return
	var low=z.attack==DROP
	if not low and z.g.play.stance==2:return
	if dir.dot(z.strike_dir)<(.786 if low else .61):return
	# Evaluate the contact pose, even if one physics frame passed right
	# over its peak. The hit needs a clear fist and a clear forearm.
	z.model.pose("strike",.6,.0,.0)
	var hand=z.model.joint("hand_l")
	var knuckle=z.model.joint("ring_01_l")
	var elbow=z.model.joint("lowerarm_l")
	var feet=z.g.pawn.position
	var victim=Geometry3D.get_closest_point_to_segment(knuckle,feet+Vector3.UP*.17,z.g.eye())
	var near=Geometry3D.get_closest_point_to_segment(victim,elbow,hand)
	if minf(victim.distance_squared_to(near),victim.distance_squared_to(knuckle))>.499*.499:return
	if z.g.cast(elbow,knuckle) or z.g.cast(near,victim):return
	var damage=STRENGTH+(5 if low else 0)
	var cost=DEFLECT+(6. if low else .0)
	var before=z.arena.incoming
	z.arena.hurt(z.position,roundi(damage*.611) if z.arm else damage,cost*.69 if z.arm else cost,
		"巨臂者 · "+z.attack,"head" if low and z.g.play.stance!=2 else "chest",z.attack)
	if before!=z.arena.incoming:z.combat.impact=.124

# Bend only the enlarged hand around the knuckle row. All three
# distances use the same palm frame and the same hand-l bind point.
# The four hooked fingers are one smooth target. Keep the thumb outside.
static func grip(a):
	var f=Vector3(.835,-.508,.211).normalized()
	var up=Vector3(.520,.854,-.002).normalized()
	var axis=Basis(up.cross(f),up,f).orthonormalized()
	var wrist=Vector3(.581,1.0412,.0011)
	var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
	var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate()
	var color=a[Mesh.ARRAY_COLOR]
	var hinge=Vector3(.0,-.028,.095)
	for i in pts.size():
		if pts[i].x<.47 or roundi(color[i].r*63.)!=16:continue
		var q=axis.transposed()*(pts[i]-wrist)
		var thumb=(1.-smoothstep(-.066,-.048,q.x))*(1.-smoothstep(.098,.123,q.z))
		var u=smoothstep(.077,.141,q.z)*(1.-thumb)
		var curl=Basis(Vector3.RIGHT,u*1.518)
		var v=hinge+curl*(q-hinge)
		v.x=lerpf(v.x,-.018,u*.143)
		v.y+=u*.014
		v+=Vector3(.024,-.018,.013)*thumb*smoothstep(.027,.084,q.z)
		pts[i]=wrist+axis*v
		ns[i]=axis*curl*axis.transposed()*ns[i]
	var target=[]
	target.resize(Mesh.ARRAY_MAX)
	target[Mesh.ARRAY_VERTEX]=pts
	target[Mesh.ARRAY_NORMAL]=ns
	target[Mesh.ARRAY_TANGENT]=a[Mesh.ARRAY_TANGENT]
	return target

static func fist(b,state,p):
	var weight=.0
	if not b.low and not b.cuts&2:
		weight=.28+.041*sin(b.clock*4.)
		if state=="strike" and heavy(b.attack):
			weight=lerpf(weight,1.,smoothstep(.03,.255,p)*(1.-smoothstep(.76,.995,p)))
		elif state in ["dead","down","stagger"]:weight*=1.-smoothstep(.0,.31,p)
	b.fit.frames[0].set_blend_shape_value(0,weight)

# Load the trailing foot and plant the leading boot before the hand
# arrives. The root shifts over the planted foot, not through the floor.
static func feet(b,state,p,low):
	var g=b.gait
	var weight=1.-smoothstep(.0,.94,b.blend)
	if weight<=.0:return
	var active=state=="strike" and heavy(b.attack)
	var recoil=sin(PI*p) if state=="stagger" else .0
	var hit=force(p) if active else .0
	var load_arm=wind(p) if active else .0
	var advance=smoothstep(.24,.504,p) if active else .0
	var recover=smoothstep(.756,.982,p) if active else .0
	var step=advance-recover
	var lift=sin(PI*advance)*.079+sin(PI*recover)*.044
	var hip=g.pose("pelvis")
	var target=Vector3(.008-.059*load_arm+.061*hit+.006*sin(b.clock*2.6),
		.896-.024*load_arm-(.091 if low else .051)*hit-.039*recoil,
		-.063-.079*load_arm+.128*hit-.044*recoil)
	hip.origin=hip.origin.lerp(target,weight)
	b.sk.set_bone_global_pose(g.bones.pelvis,hip)
	for side in [-1.,1.]:
		var s="_r" if side<0. else "_l"
		var boot="foot"+s
		var base=g.pose(boot)
		var landing=Vector3(-.222,.092,-.194) if side<0. else Vector3(.206+.031*step,.092+lift,.052+.197*step)
		var pole=Vector3(side*.284,.08,1.)
		var pivot=Basis(Vector3.UP,-.318 if side<0. else .186-.111*step)
		var tr=base.basis*g.rest[boot].basis.inverse()
		var toe=g.pose("ball"+s).basis*g.rest["ball"+s].basis.inverse()
		b.two_bones("thigh"+s,"calf"+s,boot,base.origin.lerp(landing,weight),pole)
		g.place(boot,tr.orthonormalized().slerp(pivot,weight))
		g.place("ball"+s,toe.orthonormalized().slerp(pivot,weight))

# Targets are in unscaled rig metres. The back and shoulder wind first,
# then the elbow straightens. The arm stays on the anatomical left even
# when a player circles around the attacker during its wind-up.
static func arm(b,state,p):
	if b.cuts&2:return
	var g=b.gait
	var is_strike=state=="strike" and heavy(b.attack)
	var load_arm=wind(p) if is_strike else .0
	var hit=force(p) if is_strike else .0
	var low=b.attack==DROP
	var swing=sin(b.cycle*TAU+.26)*b.blend
	var fall=sin(PI*p) if state=="stagger" else .0
	feet(b,state,p,low)
	var start=g.pose("upperarm_l").origin
	var hang=start+Vector3(.202+.032*swing,-.483,.159-.142*swing)
	hang+=Vector3(.098,.11,-.062)*fall
	var wind_target=Vector3(.403,1.846,-.131) if low else Vector3(.714,1.265,-.276)
	var aim=Vector3(.048,.422,.805) if low else Vector3(.017,1.186,1.056)
	# Interpolate from the loaded point through impact, then release
	# into a short follow-through. No straight cut through the ribs.
	var p1=smoothstep(.025,.377,p) if is_strike else .0
	var p2=smoothstep(.391,.60,p) if is_strike else .0
	var p3=smoothstep(.675,.993,p) if is_strike else .0
	var arc=sin(PI*p2)
	var target=hang.lerp(wind_target,p1).lerp(aim,p2)
	target+=Vector3(.062,.234,.42)*arc if low else Vector3(.445,.169,.126)*arc
	var through=sin(PI*smoothstep(.6,.914,p)) if is_strike else .0
	target+=Vector3(-.077,-.15,-.03)*through
	target=target.lerp(hang,p3)
	var pole=Vector3(.96,-.315,-.709).lerp(Vector3(.89,.465,-.197),load_arm if low else hit*.44)
	b.two_bones("upperarm_l","lowerarm_l","hand_l",target,pole)
	var forward=Vector3(-.127,-.81,.458).lerp(Vector3(.014,.417,-.22) if low else Vector3(.404,.344,-.885),load_arm)
	forward=forward.lerp(Vector3(-.17,-.58,.53) if low else Vector3(-.41,-.19,.85),hit)
	var forearm=g.pose("lowerarm_l").origin.direction_to(g.pose("hand_l").origin)
	var align=smoothstep(.074,.34,p)*(1.-smoothstep(.71,.971,p)) if is_strike else .0
	g.point("hand_l","ring_01_l",forward.normalized().lerp(forearm,.77*align))
