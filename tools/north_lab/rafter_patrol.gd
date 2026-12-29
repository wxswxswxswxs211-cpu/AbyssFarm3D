extends "res://port_patrol.gd"
# One real actor per address, from the first foot placed on a roof through
# the warning, ballistic movement, landing, ordinary chase and remains.
const Site=preload("res://fever_span.gd")
var track=[]
var aloft=false
var suspended=false
var cancelled=false
var made_contact=false
var target=Vector3.INF
var direction=Vector3.ZERO
var time_air=.0
var intercept=.0
var rest=.0
var safe_ground=Vector3.ZERO
var wall_strike=false

static func patrol(e):
	var g0=e.g
	var at=g0.pawn.position
	var built=is_instance_valid(g0.region.port.root)
	for id in Site.POSTS:
		var spec=Site.POSTS[id]
		var home_pos=Site.point(spec)
		var d2=at.distance_squared_to(home_pos)
		if id in e.outposts:
			if not built or d2>124.*124. and not e.retain(e.outposts[id]):e.archive(id)
			continue
		if not built or d2>87.*87.:continue
		if e.saved.get("roam",{}).get(id,[1])[0]<=0:continue
		var left=Site.released(id,e)
		var pos=Site.point(spec,false,left)
		var other=Site.point(spec,true,left)
		var flip=not e.blocks.possible(e,pos)
		if flip and not e.blocks.possible(e,other):continue
		if flip:pos=other
		if not left:
			# Do not hang an actor in empty air when a scene changes.
			var sign_y=1. if spec[2] else -1.
			var ray=g0.cast(pos,pos+Vector3.UP*sign_y*.81)
			if not ray or absf(absf(ray.position.y-pos.y)-Site.CENTER)>.05:continue
		var z=e.spawn(5,pos,e.Rafter)
		e.outposts[id]=z
		z.station=id
		z.corner=0 if flip else 1
		z.track=spec
		z.safe_ground=Site.point(spec,flip,true)
		z.limits=[Site.point(spec,false,true),Site.point(spec,true,true)]
		e.register(z,id)
		if left:
			if id in e.saved.get("roam",{}):e.restore_row(z,e.saved.roam[id])
		else:z.attach()

func outward():
	return MAP.orient(track[1],Vector3.BACK)

func attach():
	aloft=true
	suspended=track[2]
	# The pawn also collides on the world layer. Resolve this one pair
	# by a swept chest test, keeping roofs and cover solid in both modes.
	add_collision_exception_with(g.pawn)
	state="cling"
	phase=.0
	capsule.shape.height=.643
	capsule.position.y=.0
	collision_mask=1
	home=position
	voice.position.y=-.11 if suspended else .11
	rotation.y=atan2(-outward().x,-outward().z)
	orientation(.0)
	model.span_gaze=Vector2(-14. if suspended else 18.,.0)
	model.pose(state,.0,.0,.0)

func orientation(mix):
	model.rotation.z=PI*(1.-mix) if suspended else .0
	model.position=model.basis*Vector3.DOWN*(Site.CENTER/scale_factor)

func investigate(point:Vector3):
	if not aloft:super.investigate(point)
	# Hearing through the floor alone must never start a pounce.

func observe():
	var victim=g.pawn.position
	var line=(victim-position).slide(Vector3.UP)
	var dist=line.length()
	if dist>minf(9.15,visual_range()) or victim.y>CENTRE.y+1.3 or victim.y<CENTRE.y-.77:return false
	if not suspended and (outward().dot(line)<3.1 or outward().dot(line.normalized())<.57):return false
	if dist>.72 and (-basis.z).dot(line.normalized())<CONE_COS:return false
	if g.motor.seat>=0 or g.hp<=0:return false
	var eye=model.head_point()
	return g.cast(eye,victim.lerp(g.eye(),.86)).is_empty()

func gaze(dt):
	var pitch=-14. if suspended else 18.
	var yaw=.0
	if state in ["rasp","leap"] and not cancelled:
		var aim=target+Vector3.UP*1.34-model.head_point()
		var v=model.sk.global_basis.orthonormalized().transposed()*aim
		pitch=clampf(rad_to_deg(atan2(-v.y,Vector2(v.x,v.z).length())),-38.,48.)
		yaw=clampf(atan2(v.x,maxf(.08,v.z)),-.6,.6)
	model.span_gaze.x=move_toward(model.span_gaze.x,pitch,dt*211.)
	model.span_gaze.y=move_toward(model.span_gaze.y,yaw,dt*3.6)

func alarm():
	state="rasp"
	phase=.0
	target=g.pawn.position
	pace=.0
	call_out("rafter")

func stick(dt):
	rest=maxf(.0,rest-dt)
	if state=="cling" and rest<=0. and observe():alarm()
	if state=="rasp":
		phase=minf(1.,phase+dt/Site.WARNING)
		var v=(target-position).slide(Vector3.UP)
		if v.length()>.18:rotation.y=rotate_toward(rotation.y,atan2(-v.x,-v.z),dt*4.9)
		if not observe():
			state="cling";rest=1.92;phase=.0
			voice.stop()
		elif phase>=1.:
			# The last half-second is committed. A side step can bait a miss.
			let_go(false)
			return
	elif state=="cling":
		var to=Site.point(track,corner==1)-position
		if to.length()<.027:
			corner=1-corner;pause=.72
		pause=maxf(.0,pause-dt)
		pace=.0 if pause>0. else .414
		var to_face=(outward()+to.normalized()*.63).normalized()
		rotation.y=rotate_toward(rotation.y,atan2(-to_face.x,-to_face.z),dt*1.88)
		if pace>.0:model.span_axis=model.sk.global_basis.inverse()*to.normalized()
		position+=to.limit_length(pace*dt)
	pose_time+=dt
	if state=="cling" and position.distance_squared_to(g.pawn.position)>361. and pose_time<.049:return
	gaze(pose_time)
	model.pose(state,phase,pace,pose_time)
	pose_time=.0

func let_go(hit):
	cancelled=hit
	state="leap"
	made_contact=false
	phase=.0;time_air=.0
	collision_mask=1
	capsule.shape.height=.643;capsule.position.y=.0
	voice.position.y=.0
	if not arena.saved.has("released"):arena.saved.released={}
	arena.saved.released[station]=true
	var lift=-.93 if suspended else 1.95 if hit else 2.77
	var destination=target
	if hit:
		destination=position+outward()*(.02 if suspended else 3.66)
		destination.y=CENTRE.y
	else:
		destination.y+=.052
		if suspended:
			# When the player lies directly underneath, let the shoulders
			# lead. A 32 cm offset leaves space to land beside the body.
			var line=(destination-position).slide(Vector3.UP)
			var away=-line.normalized() if line.length()>.05 else basis.z
			destination+=away*.327*(1.-smoothstep(.05,.78,line.length()))
	var height=maxf(.0,position.y-destination.y-.957)
	intercept=(lift+sqrt(lift*lift+2.*Site.GRAVITY*height))/Site.GRAVITY
	intercept=maxf(intercept,.24)
	direction=((destination-position).slide(Vector3.UP)/intercept).limit_length(13.3)
	velocity=direction+Vector3.UP*lift
	# For a mid-flight save, keep a reachable address, never a socket in
	# midair. The actual grounded position wins as soon as we touch down.
	model.at_rest=false

func damage(zone:String,power:int,bullet:bool,cut:int=0,thrown:=false,point:=Vector3.INF,family:="")->Dictionary:
	if not aloft:return super.damage(zone,power,bullet,cut,thrown,point,family)
	if hp<=0:return {}
	var moving=state=="leap"
	var momentum=velocity
	voice.stop()
	var result=super.damage(zone,power,bullet,cut,thrown,point,family)
	if moving:
		velocity=momentum
		state="leap";cancelled=true
		collision_mask=1
	else:let_go(true)
	capsule.shape.height=.643;capsule.position.y=.0
	voice.position.y=.0
	if hp<=0:arena.remains.record(self)
	return result

func remains_at():
	return safe_ground if aloft else position

func hit_between(a,b):
	if made_contact or cancelled or hp<=0 or time_air<.109 or g.motor.seat>=0:return
	var feet=g.pawn.position
	var high=maxf(.21,g.eye().y-feet.y-.18)
	var u=Geometry3D.get_closest_point_to_segment(feet+Vector3.UP*high,a,b)
	var v=feet+Vector3.UP*clampf(u.y-feet.y,.182,high)
	if u.distance_squared_to(v)>.64*.64 or g.cast(u,v):return
	made_contact=true
	arena.hurt(position,24,29.,"攀顶者 · "+Site.FALL,"chest",Site.FALL)
	# Rebound far enough to separate both collision capsules before the
	# player can stand up. A vertical drop has no horizontal velocity to
	# reverse, so the old per-axis multiplier left two bodies overlapping.
	velocity.y=minf(-1.,velocity.y)
	var remaining=maxf(.0,position.y-feet.y-capsule.shape.height*.5)
	var seconds=(velocity.y+sqrt(velocity.y*velocity.y+2.*Site.GRAVITY*remaining))/Site.GRAVITY
	var away=(position-feet).slide(Vector3.UP)
	var recoil=clampf((.752-away.length())/maxf(.045,seconds),1.05,6.8)
	var dir=away.normalized() if away.length_squared()>.008 else basis.z
	velocity=dir*recoil+Vector3.UP*velocity.y

func land():
	aloft=false
	remove_collision_exception_with(g.pawn)
	model.rotation.z=.0
	model.position=Vector3.ZERO
	position-=Vector3.UP*(capsule.shape.height*.5-.003)
	velocity=Vector3.ZERO
	state="idle";phase=.0
	collision_layer=2;collision_mask=3
	model.fold=Site.Brace.new(model)
	set_cuts(cuts)
	model.at_rest=false
	if hp<=0:
		enter("dead")
		arena.remains.record(self)
		return
	# Ground patrols do not acquire their victim's new position for free.
	# The normal sight, route and attack tests take over here.
	if not cancelled and target.is_finite():super.investigate(target)
	stagger_time=.67 if cancelled or not made_contact else .416
	enter("stagger")
	cooldown=1.24
	next_call=2.

func travel(dt):
	var left=dt
	while left>.000001 and aloft:
		var h=minf(left,1./90.)
		left-=h
		time_air+=h
		phase=clampf(time_air/intercept,.0,1.)
		var was=position
		var step=velocity*h-Vector3.UP*(Site.GRAVITY*h*h*.5)
		velocity.y-=Site.GRAVITY*h
		var contact=move_and_collide(step)
		if contact:
			var normal=contact.get_normal()
			if normal.y>.61 and velocity.y<=0.:
				land();return
			if absf(normal.y)<.61:wall_strike=true
			velocity=velocity.slide(normal)*.69
			cancelled=true
		hit_between(was,position)
		if time_air>2.32 or position.y<CENTRE.y-.55:
			# A terrain tile was lost. Do not continue falling through the map.
			position=safe_ground+Vector3.UP*capsule.shape.height*.5
			land();return
	orientation(smoothstep(.012,.446,time_air))
	gaze(dt)
	model.pose("leap",phase,.0,dt)

func tick(dt:float):
	if not aloft:
		super.tick(dt)
		return
	model.fit.distance_tick(model,dt)
	if model.reveal<1.:model.approach(dt)
	if not model.pieces.is_empty():model.fall_pieces(dt)
	if state=="leap":travel(dt)
	else:stick(dt)
