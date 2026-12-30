extends RefCounted

# The night-shift runners are a subset of the four-limbed population.
# Local forward on the rig is +Z. They face feet first, keeping the neck
# and upper spine in flexion while the back stays over the pavement.
const SITES=["bridge_mall","bridge_arcade","bridge_transit",
	"west_bridge_tunnel","west_bridge_music","west_bridge_hill"]
const STEP=1.38
const STANCE=.402
const CRUISE=3.94
const ATTACK="蹬踹"
const SWEEP="扫腿"

# Foot output = fore-aft offset, clearance, swing fraction. During stance
# d(offset)/dt is -speed. The lifted return is C1 at both toe-offs.
static func track(phase:float,stride:float):
	var u=fposmod(phase,1.)
	var lift=clampf((u-STANCE)/(1.-STANCE),0.,1.)
	return Vector3((STANCE*.5-u+smoothstep(.0,1.,lift))*stride,sin(PI*lift)**2,lift)

static func pose(b,state:String,p:float,speed:float,dt:float):
	b.clock+=dt
	var lost=b.cuts
	var fall=smoothstep(.035,.74,p) if state=="dead" else .0
	var shock=sin(p*PI) if state=="stagger" else .0
	var attacking=state=="strike"
	var prep=smoothstep(.0,.30,p)*(1.-smoothstep(.315,.54,p)) if attacking else .0
	var push=smoothstep(.31,.59,p)*(1.-smoothstep(.616,.965,p)) if attacking else .0
	var reverse=b.attack==SWEEP
	var lead=b.combat.hand
	var reach=push if attacking else .0
	var stride=.81 if lost else STEP
	b.blend=move_toward(b.blend,clampf(speed/.86,.0,1.) if not attacking else .0,dt*7.5)
	b.cycle=fposmod(b.cycle+speed*dt/(stride*.92),1.)
	var drive=b.blend*(1.-fall)*(1.-shock)
	var swing=sin(TAU*b.cycle)*drive
	var bounce=cos(2.*TAU*b.cycle)*drive
	var breath=sin(b.clock*3.66)*.007
	var down=.133 if lost else .0
	var y=.328+breath-.019*bounce-.078*shock-.085*prep+.043*reach-down
	y=lerpf(y,.184,fall)
	var g=b.gait
	var lean=lerpf(-76.-1.82*bounce-3.*reach+5.*prep,-94.5,fall)
	var roll=(4.3*swing+lead*(8.*push-5.*prep)+8.*shock)*(1.-fall)
	g.body(y,lean,4.1*swing,roll)
	var pelvis=g.pose("pelvis")
	# Lying the pelvis back turns the femur sockets with the legs. Keep
	# the three vertebral frames separate to avoid folding at the waist.
	pelvis.basis=Basis(Vector3.RIGHT,deg_to_rad(lerpf(-61.,-85.,fall)))*pelvis.basis
	pelvis.origin.z+=-.026-.045*prep+.096*reach-.066*shock
	b.sk.set_bone_global_pose(g.bones.pelvis,pelvis)
	for bone in ["spine_01","spine_02","spine_03"]:
		var amount=1. if bone=="spine_01" else -.49 if bone=="spine_02" else -.9
		g.place(bone,Basis(Vector3.RIGHT,deg_to_rad(lean))*Basis(Vector3.UP,deg_to_rad(-3.7*swing*amount))*Basis(Vector3.BACK,deg_to_rad(amount*roll)))
	g.place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(lerpf(-29.+6.*prep,-102.,fall))))
	g.place("head",Basis(Vector3.RIGHT,deg_to_rad(lerpf(-14.+2.1*swing-14.*shock+7.*push,-83.,fall)))*Basis(Vector3.UP,lerpf(.068*sin(b.clock*2.2),1.21,fall)))
	for s in ["_r","_l"]:
		var side=1. if s=="_l" else -1.
		var hip=g.pose("thigh"+s).origin
		var phase=b.cycle+(.5 if side>0. else .0)
		var foot=track(phase,stride)*drive
		var palm=track(phase+.5,stride)*drive
		var active=lead==side and attacking
		var strike=push if active else .0
		var fold=prep if active else .0
		var yaw=side*(.134+.38*fall+.27*strike)
		var slip=side*.039*foot.y
		var slide=sin(p*TAU+.68)*.29*push*side if active and reverse else .0
		var goal=Vector3(side*.194+slip+slide,.087+.12*foot.y,hip.z+.488+foot.x)
		goal.x=lerpf(goal.x,side*(.222+.15*maxf(.0,side)),fall)
		goal.z=lerpf(goal.z,hip.z+(.758 if side>0 else .817),fall)
		goal+=Vector3(-side*.098*strike,fold*.106+strike*(.112 if reverse else .303),-.192*fold+.343*strike)
		var toe=-.36*foot.y-.56*strike
		var rotation=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lerpf(toe,-1.336,fall))
		b.two_bones("thigh"+s,"calf"+s,"foot"+s,goal,Vector3(side*(.43+fall*.43),1.,.39))
		g.place("foot"+s,rotation);g.place("ball"+s,rotation)
		var shoulder=g.pose("upperarm"+s).origin
		var support=preload("res://fever_hands.gd").support(b,side)
		var wrist=Vector3(side*(.262+.029*palm.y),support+.121*palm.y,-.473+palm.x)
		wrist=wrist.lerp(Vector3(side*.405,.054,-.122+side*.126),fall)
		var pole=Vector3(side*.86,-.04,-1.)
		b.two_bones("upperarm"+s,"lowerarm"+s,"hand"+s,wrist,pole)
		b.palm(s,side,-.34*palm.y,side*(.24+.095*swing+.48*fall))

# Use actual diagonals crossing their planting time. Starting a new
# pursuit or a teleport cannot queue a burst of missed steps.
static func ground_sound(z,last:float,now:float):
	if z.state not in ["idle","chase"] or z.low or z.pace<.62 or not z.is_on_floor():return
	if floori(last*2.)==floori(now*2.):return
	if z.g.frozen or z.position.distance_squared_to(z.g.pawn.position)>16.*16.:return
	var c=z.combat
	var i=c.scuff%4
	var clip=z.voice.fetch("fever.outstep"+str(i))
	if not clip:return
	if not c.skid:
		c.skid=AudioStreamPlayer3D.new()
		c.skid.name="Ground scrape"
		c.skid.max_distance=16.
		c.skid.max_db=-8.
		c.skid.unit_size=2.85
		c.skid.bus=preload("res://north_options.gd").AUDIO.voices
		z.add_child(c.skid)
	c.skid.position=Vector3(-.136 if now<.5 else .136,.065,-.252)
	c.skid.stream=clip
	c.skid.volume_db=lerpf(-16.,-6.,clampf(z.pace/CRUISE,.0,1.))+z.voice.motor_db
	c.skid.pitch_scale=z.voice.timbre*lerpf(.83,1.08,clampf(z.pace/CRUISE,.0,1.))
	c.skid.play()
	c.scuff+=1

# A real hit can take away the last working leg during a sprint. Curl
# forward from the *current* pose over the stagger, using planted hands.
# Restoring an already-damaged resident doesn't replay this transition.
class Curl:
	const LENGTH=.684
	const CORE=["pelvis","spine_01","spine_02","spine_03","neck_01","head"]
	var from_pose=[]
	var palms=[]
	var elapsed=.0

	func _init(b):
		for bone in CORE:from_pose.append(b.sk.get_bone_pose(b.gait.bones[bone]))
		for side in ["_r","_l"]:palms.append(b.gait.pose("hand"+side))

	func bend(b,dt):
		elapsed+=dt
		if elapsed>=LENGTH:return true
		var k=smoothstep(.0,LENGTH,elapsed)
		var weight=sin(k*PI)
		var g=b.gait
		var goals=[g.pose("hand_r"),g.pose("hand_l")]
		for i in CORE.size():
			var index=g.bones[CORE[i]]
			var tr=from_pose[i].interpolate_with(b.sk.get_bone_pose(index),k)
			if i==0:tr.origin.y+=.013*weight
			b.sk.set_bone_pose(index,tr)
		for i in 2:
			var s="_l" if i else "_r"
			var side=1. if i else -1.
			var u=smoothstep(.024+.21*i,.798+.2*i,k)
			var to=palms[i].interpolate_with(goals[i],u)
			to.origin+=Vector3(side*.085,.062,.0)*sin(PI*u)
			b.two_bones("upperarm"+s,"lowerarm"+s,"hand"+s,to.origin,Vector3(side*.86,.09,-1.))
			g.place("hand"+s,to.basis*g.rest["hand"+s].basis.inverse())
		return false
