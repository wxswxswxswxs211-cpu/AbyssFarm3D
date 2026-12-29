extends RefCounted
# Survivor's +Z is forward. Angles below are absolute, measured forward
# from vertical down, except for the shoe which is relative to level.
# The eight beats run from right contact to the next right contact.
# Timing study: Quaternius UAL1 Sprint_Loop / Jog_Fwd_Loop (CC0).
const SPRINT={
	"time":.62, "lean":14., "turn":7., "roll":2.45, "width":.042,
	"hip":[.889,.865,.891,.918], "shoe":[0,-5,-46,-78,-84,-66,-30,-6],
	"travel":[.195,.017,-.174,-.354,-.486,-.545,-.551,-.485,-.374,-.259,-.138,.016,.143,.214,.242,.254],
	"sole":[.003,.003,.003,.003,.016,.079,.21,.289,.30,.254,.186,.12,.067,.039,.021,.008],
	"arm":[-52,-37,-9,9,20,2,-34,-54], "elbow":[81,77,79,87,97,94,91,86]}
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
var libraries={}
var sk:Skeleton3D
var bones={}
var rest={}
var tracks=[]
var last_beat=-1
var next_contact=0.
var guard_metres=0.
var guard_side=0
var reverse=false
var carry=0.
var sway=Vector3.ZERO

func install(skeleton,player):
	last_beat=-1;reverse=false;next_contact=0.;guard_metres=0.
	carry=0.;sway=Vector3.ZERO
	# The aim axes are common, but the leg solver bakes poses from
	# each fitted skeleton's thigh and shin lengths.
	var key_hip=skeleton.get_bone_global_rest(skeleton.find_bone("thigh_l")).origin
	library=libraries.get(key_hip)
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
		bake("paddle",{"time":1.48})
		bake("tread",{"time":2.15})
		bake("air",{"time":1.16})
		bake("land",{"time":.23})
		bake("prone",{"time":2.55},player)
		bake("crawl",{"time":1.49},player)
		sk.reset_bone_poses()
		sk=null
		libraries[key_hip]=library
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

func sole_height(s):
	var foot=pose("foot"+s)
	var floor_y=pose("ball"+s).origin.y-.022
	var rotation=foot.basis*rest["foot"+s].basis.inverse()
	# Convex support points measured on the two lasts, relative to the
	# ankle. A pivot at the ball alone lets the toe sink on toe-off.
	for pad in [Vector3(0,-.076,-.065),Vector3(0,-.082,-.035),Vector3(0,-.088,.13),
				Vector3(0,-.087,.181),Vector3(0,-.085,.195),Vector3(0,-.082,.206),
				Vector3(0,-.073,.212),Vector3(0,-.066,.217),Vector3(0,-.044,.21)]:
		floor_y=minf(floor_y,(foot.origin+rotation*pad).y)
	return floor_y

func adjust_sole(gap,planted=true):
	var floor_y=minf(sole_height("_r"),sole_height("_l"))
	var tr=pose("pelvis")
	tr.origin.y+=(gap-floor_y if planted else maxf(0.,gap-floor_y))
	sk.set_bone_global_pose(bones.pelvis,tr)

# Put the foot on its support curve without displacing the entire torso.
# Restrict reach before the leg straightens to avoid a knee pop on toe-off.
func running_leg(s,a):
	var foot="foot"+s
	var thigh="thigh"+s
	var calf="calf"+s
	var root=pose(thigh).origin
	var ankle=pose(foot)
	var toe=pose("ball"+s)
	var u=rest[thigh].origin.distance_to(rest[calf].origin)
	var v=rest[calf].origin.distance_to(rest[foot].origin)
	var drop=root.y-ankle.origin.y+sole_height(s)-maxf(.003,sample(SPRINT.sole,a))
	var lateral=.021 if s=="_r" else -.021
	var span=sqrt(maxf(0.,pow((u+v)*.991,2.)-drop*drop-lateral*lateral))
	var forward=clampf(sample(SPRINT.travel,a)-root.z,-span,span)
	var delta=Vector3(lateral,-drop,forward)
	var direction=delta.normalized()
	var bend=Vector3.BACK.slide(direction).normalized()
	var along=(u*u-v*v+delta.length_squared())/(2.*delta.length())
	var knee=direction*along+bend*sqrt(maxf(0.,u*u-along*along))
	point(thigh,calf,knee)
	point(calf,foot,delta-knee)
	var foot_pose=pose(foot)
	foot_pose.basis=ankle.basis
	sk.set_bone_global_pose(bones[foot],foot_pose)
	var ball=pose("ball"+s)
	ball.basis=toe.basis
	sk.set_bone_global_pose(bones["ball"+s],ball)

func stride(d,p):
	var swing=cos(TAU*p)
	body(sample(d.hip,p*2.),d.lean+sin(TAU*2.*p)*1.45,d.turn*swing,d.roll*sin(TAU*p))
	for s in ["_r","_l"]:
		var a=p if s=="_r" else p+.5
		if d==SPRINT:
			limb(s,0.,0.,sample(d.shoe,a),sample(d.arm,a),sample(d.elbow,a),d.width)
			running_leg(s,a)
		else:
			limb(s,sample(d.thigh,a),sample(d.knee,a),sample(d.shoe,a),sample(d.arm,a),sample(d.elbow,a),d.width)
	if d!=SPRINT:
		var flight=maxf(0.,sin(TAU*(2*p-.5)))
		adjust_sole(.002+flight*flight*(.036 if d==JOG else 0.),d==WALK)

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
	# Delayed tuck rolls off the longer toe before the knees lift.
	# Avoid pushing the hips above the jump arc at both ends.
	adjust_sole(.002+.152*tuck*tuck*(2.-tuck))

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
	var short_shin=rest.calf_l.origin.distance_to(rest.foot_l.origin)<.41
	var tr=pose("pelvis")
	tr.origin.y=.160+.003*sin(TAU*p*2.)
	sk.set_bone_global_pose(bones.pelvis,tr)
	for s in ["_r","_l"]:
		var side=-1. if s=="_r" else 1.
		var phase=p+(.5 if side>0. else 0.)
		var reach=sin(TAU*phase) if moving else -.23
		var lift=maxf(0.,cos(TAU*phase)) if moving else 0.
		# Pin the knee and the toe independently. The previous aim ray
		# positioned neither joint once limb lengths were regraded.
		var knee=Vector3(side*(.209+.084*reach),.093+.033*lift,-.46)
		contact("thigh"+s,"calf"+s,knee)
		var leg=pose("calf"+s).origin
		contact("calf"+s,"foot"+s,leg+Vector3(side*(.034-.044*reach),.123+.063*lift-leg.y,-.4))
		var roll=Basis(Vector3.UP,-side*.285)*Basis(Vector3.RIGHT,(2.33 if short_shin else 2.269)+.18*lift)
		place("foot"+s,roll)
		place("ball"+s,roll*Basis(Vector3.RIGHT,.09))
		var shoulder=pose("upperarm"+s).origin
		var elbow=Vector3(side*.316,.045+.045*lift,shoulder.z+.129+.063*reach)
		contact("upperarm"+s,"lowerarm"+s,elbow)
		var hand=Vector3(side*.172,.066+.063*lift,.82+.088*reach)
		contact("lowerarm"+s,"hand"+s,hand)

func contact(parent,child,target):
	var link=target-pose(parent).origin
	var length_=rest[parent].origin.distance_to(rest[child].origin)
	var h=clampf(link.y,-length_*.995,length_*.995)
	var flat=Vector3(link.x,0.,link.z).normalized()
	point(parent,child,flat*sqrt(maxf(.0,length_*length_-h*h))+Vector3.UP*h)

func swim(p,moving):
	# Lift and scull while stationary. During the glide the torso pitches
	# forward, with a short outward leg kick following each arm pull.
	var reach=.5+.5*cos(p*TAU)
	var pull=sin(p*TAU)
	var knee=.5-.5*cos((p-.14)*TAU)
	body(.877+.035*pull if moving else .935+.028*pull,34.+12.*reach if moving else 7.,pull*3.,-2.*pull)
	for s in ["_r","_l"]:
		var side=-1. if s=="_r" else 1.
		var beat=sin(p*TAU+(PI if side>0. else 0.))
		var spread=.36+.66*knee if moving else .51
		var foot=Vector3(side*.22,-.6+.29*knee,-.82) if moving else Vector3(side*.14,-.84,-.43+.26*beat)
		var thigh=Vector3(side*spread,-.57,-.82+1.24*knee) if moving else Vector3(side*.27,-.81,.41+.36*beat)
		point("thigh"+s,"calf"+s,thigh)
		point("calf"+s,"foot"+s,foot)
		place("foot"+s,Basis(Vector3.RIGHT,.7+.46*(1.-knee)))
		var arm=Vector3(side*(.25+1.18*(1.-reach)),-.38,.94*reach-.1) if moving else Vector3(side*(.87+.35*beat),-.71,.18)
		var forearm=Vector3(-side*.41,-.1-.41*pull,1.1) if moving else Vector3(-side*(.65+.32*beat),-.23*pull,.71)
		point("upperarm"+s,"lowerarm"+s,arm)
		point("lowerarm"+s,"hand"+s,forearm)

func bake(name,d,player=null):
	var a=Animation.new()
	a.length=d.time
	var cycle=name not in ["air","land"]
	if cycle:a.loop_mode=Animation.LOOP_LINEAR
	for key in tracks+["pelvis"]:
		var type=Animation.TYPE_POSITION_3D if a.get_track_count()==tracks.size() else Animation.TYPE_ROTATION_3D
		var index=a.add_track(type)
		a.track_set_path(index,NodePath("Survivor/Skeleton3D:"+key))
	var steps=64 if name=="sprint" else 32 if cycle else 20 if name=="air" else 10
	if player:
		player.play(name,0.);player.advance(0.);player.pause()
	for frame in steps+1:
		var p=float(frame)/steps
		sk.reset_bone_poses()
		if player:
			player.seek(player.current_animation_length*p,true)
			prone(p,name=="crawl")
		elif name in ["crouch","low"]:crouch(p,name=="crouch")
		elif name in ["paddle","tread"]:swim(p,name=="paddle")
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
	next_contact=maxf(0.,next_contact-dt)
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
		if not g.play.stance:nominal=g.play.SPRINT_SPEED if g.run else 1.6 if g.play.slow else 3.4
		player.speed_scale=clampf(actual.length()/nominal/g.identity.factor(),.35,1.3)
	elif clip=="stride/air":
		player.speed_scale=1.
	if not step:last_beat=-1
	var sound=landed
	if step:
		var beat=int(player.current_animation_position*2./player.current_animation_length)%2
		if beat!=last_beat and (not backwards or not changed):sound=true
		last_beat=beat
	# Guarding uses a hold animation, but legs still move underneath it.
	# Integrate measured travel only. Holding a key against a wall is silent.
	var shuffle=moving and g.pawn.is_on_floor() and g.play.guarding and not g.jumped
	if shuffle and not landed:
		guard_metres+=actual.length()*dt
		if guard_metres>=.54 and next_contact<=0.:
			guard_side=1-guard_side
			guard_metres=fmod(guard_metres,.54)
			sound=true
	else:guard_metres=0.
	if sound and (landed or next_contact<=0.):
		# Re-starting a different movement clip must not double-trigger a foot.
		next_contact=.145
		var p=g.pawn.position
		var ground=surface(g,p)
		var sound_clip="stride/land" if landed else "stride/walk" if shuffle and g.play.stance==0 else clip
		g.zone.steps.touch(g,ground,sound_clip,guard_side if shuffle else last_beat)

const PLOTS=preload("res://valley_plan.gd")
const RIDGE=preload("res://quay_ridge.gd")

# Paint on the coast heightfield has no separate physics body. Use
# metres from the crossroads as in the pedestrian mask in coast_ground.
static func port_step(q:Vector2,gap:float):
	if q.x>565. and q.x<614. and q.y>=84. and q.y<194.:
		if absf(q.x-RIDGE.path_x(q.y))<=1.02 or q.distance_to(RIDGE.VIEW)<3.38:return "Dirt"
	if q.x<=-222. or q.x>=1007. or absf(q.y)>=152.:return ""
	if gap<8.56 or minf(absf(q.x+110.),absf(q.x-165.))<6.:return "Concrete"
	if q.y<0.:
		if q.y> -44.95 and q.x>28. and q.x<151.:return "Concrete"
		if q.y>=-24. and absf(q.x-364.)<17.9:return "Concrete"
		if q.y> -68. and q.x>375. and q.x<514.:return "Concrete"
	elif q.y<42.:
		if (q.x> -99. and q.x< -33.) or (q.y<=20. and absf(q.x-51.)<2.1):return "Concrete"
	if absf(q.y)<12. and q.x>330.:return "Concrete"
	if q.y>0. and q.y<68. and q.x>717. and q.x<925.:return "Concrete"
	return ""

func surface(g,p):
	if g.foot_step.on_stairs:return "Stairs"
	# A single short floor probe on contact, never on an idle UI redraw.
	var foot=g.cast(p+Vector3.UP*.15,p-Vector3.UP*.215)
	if foot and foot.normal.y>.48:
		match foot.collider.get_meta("surface",""):
			"metal","steel":return "Metal"
			"wood","plank":return "Wood"
			"concrete","tile","asphalt":return "Concrete"
			"stone","brick":return "Stone"
			"soil","mud","sand":return "Dirt"
			"ballast","gravel":return "Gravel"
			"sod","grass":return "Grass"
	if g.inside():return "Wood"
	var town=g.region.plan.PORT.indoor(p)
	if town>=0:return "Wood" if town==g.region.plan.PORT.FLAT else "Concrete"
	if g.region.west.inside(p) or g.region.works.inside(p) or g.region.railway.terminal.indoors(p):return "Stone"
	if g.life.enclosed():return "Wood"
	if g.terrain.road(p):return "Concrete"
	if g.region.HOME.has_point(Vector2(p.x,p.z)):
		if p.z>=145. and p.z<169.:return "Concrete"
		return "Gravel" if p.z>=169. or absf(p.x)<=5. else "Grass"
	var plan=g.region.plan
	var gap=plan.road_gap(p.x,p.z)
	if g.region.works.paved(p) or g.region.west.layout.paved(p) or g.region.boroughs.paved(p) or g.region.railway.terminal.paved(p) or g.region.port.square.PAVED.has_point(Vector2(p.x,p.z)) or plan.PORT.side_road(p) or gap<=plan.HALF_ROAD:return "Concrete"
	if g.region.airport.paved(p):return "Concrete"
	var paint=port_step(Vector2(p.x,p.z)-plan.PORT.CENTER,gap)
	if paint:return paint
	if plan.RAIL.locate(Vector2(p.x,p.z)).x<1.88:return "Gravel"
	# The coast heightfield is a single body including the road, so
	# defer natural soil until after the hard features above.
	if PLOTS.FARM.has_point(Vector2(p.x,p.z)):
		var rel=Vector2(p.x-PLOTS.CENTRE.x,p.z-PLOTS.CENTRE.z)
		if PLOTS.RICE.has_point(rel) or PLOTS.FLOWER.has_point(rel):return "Dirt"
		if PLOTS.ORCHARD.has_point(rel):
			var grove=(rel+Vector2(13.68,-21.48))
			if absf(wrapf(grove.x+4.175,0.,8.35)-4.175)<1.57:return "Dirt"
	if p.x>3100. and p.y<plan.SEA+1.12:return "Dirt"
	if gap<5.49:return "Gravel"
	var street=p-plan.PORT.ORIGIN
	if street.x>300. and street.x<1020. and absf(street.z)<14.:return "Concrete"
	return "Gravel" if g.region.covered(p) else "Grass"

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
