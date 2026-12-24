extends RefCounted
# Survivor's +Z is forward. Angles below are absolute, measured forward
# from vertical down, except for the shoe which is relative to level.
# The eight beats run from right contact to the next right contact.
# Timing study: Quaternius UAL1 Sprint_Loop / Jog_Fwd_Loop (CC0).
const SPRINT={
	"time":.62, "lean":17., "turn":8., "roll":3., "width":.042,
	"hip":[.891,.846,.904,.954], "thigh":[34,12,-33,-17,17,52,67,49],
	"knee":[27,56,27,63,101,118,90,39], "shoe":[-22,-40,-77,-98,-94,-71,-35,-9],
	"arm":[-58,-42,-11,4,15,-2,-37,-56], "elbow":[87,82,76,81,88,92,100,95]}
const JOG={
	"time":.714, "lean":9., "turn":6., "roll":2., "width":.033,
	"hip":[.906,.864,.903,.94], "thigh":[27,16,-6,-23,0,37,48,39],
	"knee":[17,44,39,29,81,95,69,37], "shoe":[-3,-6,-31,-58,-76,-59,-25,-6],
	"arm":[-44,-32,-13,4,11,-1,-21,-42], "elbow":[76,72,69,74,81,86,91,85]}
const WALK={
	"time":1., "lean":4., "turn":5., "roll":2., "width":.017,
	"hip":[.904,.917,.939,.923], "thigh":[26,19,5,-8,-19,-10,20,31],
	"knee":[9,18,12,9,15,52,65,41], "shoe":[12,0,0,0,-18,-55,-39,-6],
	"arm":[-21,-15,-3,6,12,9,-4,-16], "elbow":[15,16,19,20,24,19,17,16]}

var library:AnimationLibrary
var sk:Skeleton3D
var bones={}
var rest={}
var tracks=[]
var last_beat=-1
var reverse=false
var carry=0.
var sway=Vector3.ZERO

func install(skeleton,player):
	last_beat=-1;reverse=false
	carry=0.;sway=Vector3.ZERO
	if not library:
		library=AnimationLibrary.new()
		sk=skeleton
		for i in sk.get_bone_count():
			var key=sk.get_bone_name(i)
			bones[key]=i
			rest[key]=sk.get_bone_global_rest(i)
		tracks=["pelvis","spine_01","spine_02","spine_03","neck_01","head"]
		for suffix in ["_r","_l"]:
			for bone in ["thigh","calf","foot","ball","upperarm","lowerarm","hand"]:tracks.append(bone+suffix)
		bake("sprint",SPRINT)
		bake("jog",JOG)
		bake("walk",WALK)
		bake("crouch",{"time":1.08})
		bake("low",{"time":2.6})
		bake("air",{"time":1.16})
		bake("land",{"time":.23})
		bake("prone",{"time":2.55},player)
		bake("crawl",{"time":1.49},player)
		sk.reset_bone_poses()
		sk=null
	player.add_animation_library("stride",library)

func sample(row,p):
	var n=row.size()
	var t=p*n
	var i=floori(t)
	return cubic_interpolate(row[i%n],row[(i+1)%n],row[posmod(i-1,n)],row[(i+2)%n],t-i)

func pose(name):
	return sk.get_bone_global_pose(bones[name])

func place(name,basis,offset=Vector3.ZERO):
	var tr=pose(name)
	tr.basis=basis*rest[name].basis
	tr.origin+=offset
	sk.set_bone_global_pose(bones[name],tr)

func point(name,child,direction):
	var tr=pose(name)
	var axis=tr.origin.direction_to(pose(child).origin)
	tr.basis=Basis(Quaternion(axis,direction.normalized()))*tr.basis
	sk.set_bone_global_pose(bones[name],tr)

func axis(angle,width):
	var a=deg_to_rad(angle)
	return Vector3(width,-cos(a),sin(a))

func body(y,lean,turn,roll):
	var tilt=Basis(Vector3.RIGHT,deg_to_rad(lean))
	var swivel=Basis(Vector3.UP,deg_to_rad(turn))
	var bank=Basis(Vector3.BACK,deg_to_rad(roll))
	place("pelvis",swivel*bank,Vector3(roll*.005,y-rest.pelvis.origin.y,0))
	place("spine_01",tilt*bank)
	place("spine_02",tilt*swivel.inverse())
	place("spine_03",tilt*swivel.inverse()*bank.inverse())
	place("neck_01",Basis(Vector3.RIGHT,deg_to_rad(lean*.43)))
	place("head",Basis(Vector3.RIGHT,deg_to_rad(lean*.19)))

func limb(s,thigh,knee,shoe,arm,elbow,width):
	var side=-1. if s=="_r" else 1.
	point("thigh"+s,"calf"+s,axis(thigh,-side*width))
	point("calf"+s,"foot"+s,axis(thigh-knee,side*.013))
	place("foot"+s,Basis(Vector3.RIGHT,-deg_to_rad(shoe)))
	place("ball"+s,Basis(Vector3.RIGHT,-deg_to_rad(shoe*.74)))
	point("upperarm"+s,"lowerarm"+s,axis(arm,side*.19))
	point("lowerarm"+s,"hand"+s,axis(arm+elbow,-side*(.15+.15*maxf(0.,arm/15.))))

func adjust_sole(gap,planted=true):
	var floor_y=INF
	for s in ["_r","_l"]:
		var foot=pose("foot"+s)
		floor_y=minf(floor_y,pose("ball"+s).origin.y-.022)
		var rotation=foot.basis*rest["foot"+s].basis.inverse()
		# Measure both ends of the shoe. A lifted heel must not raise the toes.
		for pad in [Vector3(0,-.086,-.038),Vector3(0,-.039,.142),Vector3(0,-.084,.072)]:
			floor_y=minf(floor_y,(foot.origin+rotation*pad).y)
	var tr=pose("pelvis")
	tr.origin.y+=(gap-floor_y if planted else maxf(0.,gap-floor_y))
	sk.set_bone_global_pose(bones.pelvis,tr)

func stride(d,p):
	var swing=cos(TAU*p)
	body(sample(d.hip,p*2.),d.lean+sin(TAU*2.*p)*1.45,d.turn*swing,d.roll*sin(TAU*p))
	for s in ["_r","_l"]:
		var a=p if s=="_r" else p+.5
		limb(s,sample(d.thigh,a),sample(d.knee,a),sample(d.shoe,a),sample(d.arm,a),sample(d.elbow,a),d.width)
	var flight=maxf(0.,sin(TAU*(2*p-.5)))
	adjust_sole(.002+flight*flight*(.075 if d==SPRINT else .036 if d==JOG else 0.),d==WALK)

# Keep the planted leg underneath the bent torso. Solve hip and knee from
# the desired ankle rather than sinking the foot through the pavement.
func crouch(p,moving):
	var swing=cos(TAU*p) if moving else .48
	body(.593+(.018*cos(TAU*2.*p) if moving else .005*sin(TAU*p)),21.,4.*swing,1.5*swing)
	for s in ["_r","_l"]:
		var a=fposmod(p+(.5 if s=="_l" else 0.),1.)
		var side=1. if s=="_r" else -1.
		var z=side*.14
		var lift=0.
		if moving:
			lift=.095*pow(sin(PI*maxf(0.,(a-.54)/.46)),2.)
			z=.312-1.156*a if a<=.54 else lerpf(-.312,.312,smoothstep(.54,1.,a))
		var root=pose("thigh"+s).origin
		var delta=Vector2(root.y-.088-lift,z-.01-root.z)
		var u=rest["thigh"+s].origin.distance_to(rest["calf"+s].origin)
		var v=rest["calf"+s].origin.distance_to(rest["foot"+s].origin)
		var r=delta.length()
		var hip=delta.angle()+acos(clampf((u*u+r*r-v*v)/(2.*r*u),-1.,1.))
		var knee=acos(clampf((r*r-u*u-v*v)/(2.*u*v),-1.,1.))
		limb(s,rad_to_deg(hip),rad_to_deg(knee),-lift*132.,-7.-20.*side*swing,73.,-.094)
	adjust_sole(.002)

func leap(p):
	var tuck=sin(PI*p)
	body(.912+.035*tuck,6.+9.*tuck,-5.*tuck,1.)
	limb("_r",15.+53.*tuck,26.+51.*tuck,-20.*tuck,-18.-25.*tuck,36.+37.*tuck,.02)
	limb("_l",-10.+9.*tuck,10.+63.*tuck,-26.-39.*tuck,13.+29.*tuck,45.+21.*tuck,.02)
	adjust_sole(.002+.152*tuck)

func land(p):
	var bend=sin(PI*p)
	body(.93-.102*bend,5.+14.*bend,0.,0.)
	limb("_r",14.+27.*bend,22.+42.*bend,-2.,-12.-16.*bend,28.+13.*bend,.01)
	limb("_l",-3.+30.*bend,7.+47.*bend,-12.*(1.-p),10.+8.*bend,28.+21.*bend,.01)
	adjust_sole(.002)

func prone(p,moving):
	# The original clip was authored above the old collision floor.
	# Keep its spine and head rotation, then solve for a supported elbow
	# and knee on each side instead of lowering the entire body uniformly.
	var tr=pose("pelvis")
	tr.origin.y=.146+.006*sin(TAU*p*2.)
	sk.set_bone_global_pose(bones.pelvis,tr)
	for s in ["_r","_l"]:
		var side=-1. if s=="_r" else 1.
		var phase=p+(.5 if side>0. else 0.)
		var reach=sin(TAU*phase) if moving else -.23
		var lift=maxf(0.,cos(TAU*phase)) if moving else 0.
		var hip=pose("thigh"+s).origin
		var knee=Vector3(side*(.213+.092*reach),.075+.032*lift,-.46)
		point("thigh"+s,"calf"+s,knee-hip)
		point("calf"+s,"foot"+s,Vector3(-side*.018,.064+.053*lift,-.4))
		place("foot"+s,Basis(Vector3.RIGHT,1.32+.18*lift))
		var shoulder=pose("upperarm"+s).origin
		var elbow=Vector3(side*.334,.059+.046*lift,shoulder.z+.088+.085*reach)
		point("upperarm"+s,"lowerarm"+s,elbow-shoulder)
		var lower=pose("lowerarm"+s).origin
		var hand=Vector3(side*.172,.072+.064*lift,.79+.088*reach)
		point("lowerarm"+s,"hand"+s,hand-lower)

func bake(name,d,player=null):
	var a=Animation.new()
	a.length=d.time
	var cycle=name not in ["air","land"]
	if cycle:a.loop_mode=Animation.LOOP_LINEAR
	for key in tracks+["pelvis"]:
		var type=Animation.TYPE_POSITION_3D if a.get_track_count()==tracks.size() else Animation.TYPE_ROTATION_3D
		var index=a.add_track(type)
		a.track_set_path(index,NodePath("Survivor/Skeleton3D:"+key))
	var steps=32 if cycle else 20 if name=="air" else 10
	if player:
		player.play(name,0.);player.advance(0.);player.pause()
	for frame in steps+1:
		var p=float(frame)/steps
		sk.reset_bone_poses()
		if player:
			player.seek(player.current_animation_length*p,true)
			prone(p,name=="crawl")
		elif name in ["crouch","low"]:crouch(p,name=="crouch")
		elif cycle:stride(d,p)
		elif name=="air":leap(p)
		else:land(p)
		for i in tracks.size():
			a.rotation_track_insert_key(i,a.length*p,sk.get_bone_pose_rotation(bones[tracks[i]]).normalized())
		a.position_track_insert_key(tracks.size(),a.length*p,sk.get_bone_pose_position(bones.pelvis))
	if player:player.stop()
	library.add_animation(name,a)

func drive(g,clip,actual,speed,moving,landed,dt):
	var player=g.anim
	var step=moving and g.pawn.is_on_floor() and not g.play.guarding and not g.jumped
	var local=actual.rotated(Vector3.UP,-g.yaw)
	var backwards=step and local.z>.12
	var angle=0.
	if step and g.play.stance!=2:
		if backwards:local=-local
		angle=clampf(atan2(-local.x,-local.z),-1.20,1.20)
	g.legs.angle=move_toward(g.legs.angle,angle,dt*9.)
	if clip=="stride/air" and player.assigned_animation==clip and not player.is_playing():return
	var changed=player.current_animation!=clip or reverse!=backwards
	if changed:
		var fade=.09 if g.jumped or landed else .175 if g.play.stance or player.current_animation in ["stride/crawl","stride/prone","stride/low","stride/crouch"] else .13
		player.play(clip,fade,-1. if backwards else 1.,backwards)
		reverse=backwards
		last_beat=-1
	if step and speed>.01:
		# Keep travel per footfall consistent with the authored stride lengths.
		var nominal=speed/g.burden.pace_ratio
		if not g.play.stance:nominal=6.2 if g.run else 1.6 if g.play.slow else 3.4
		player.speed_scale=clampf(actual.length()/nominal/g.identity.factor(),.35,1.3)
	elif clip=="stride/air":
		player.speed_scale=1.
	if not step:last_beat=-1
	var sound=landed
	if step:
		var beat=int(player.current_animation_position*2./player.current_animation_length)%2
		if beat!=last_beat and (not backwards or not changed):sound=true
		last_beat=beat
	if sound:
		var p=g.pawn.position
		var south_road=p.z>15.7 and p.z<168. and absf(p.x-6.5)<(2. if p.z<31.8 else 3.59)
		var paved=south_road or absf(p.z-12.15)<3.8 or (p.z>=145. and p.z<169.)
		g.zone.step("Stairs" if g.foot_step.on_stairs else "Wood" if g.inside() or g.life.enclosed() else "Concrete" if paved else "Gravel" if p.z>=169. or abs(p.x)<=5 else "Grass",g.run or landed)

func carry_motion(g,dt):
	# Apply to the held rig, never to camera aim or a projectile.
	var anim=g.anim
	var name=anim.current_animation
	var ready=not (g.guns.ads or g.guns.mode or g.portrait or g.lock or g.play.guarding or g.inspection)
	var cycle=ready and name in ["stride/sprint","stride/jog","stride/walk","stride/crouch","stride/crawl"]
	if not ready:
		carry=0.;sway=Vector3.ZERO
		return
	carry=move_toward(carry,1. if name=="stride/sprint" else 0.,dt*6.)
	var shift=Vector3.ZERO
	if cycle:
		var phase=TAU*anim.current_animation_position/anim.current_animation_length
		var size=1. if name=="stride/sprint" else .58 if name=="stride/jog" else .3
		shift=Vector3(.017*sin(phase),-.011*sin(2.*phase),.008*cos(phase))*size
	sway=sway.lerp(shift,minf(1.,dt*18.))

func carry_view(root):
	var pivot=Vector3(.11,-.16,-.30)
	var rot=Basis(Vector3.RIGHT,-.13*carry)*Basis(Vector3.UP,.18*carry)
	root.position=pivot+rot*(root.position-pivot)+sway+Vector3(-.012,-.025,.028)*carry
	root.basis=rot*root.basis
