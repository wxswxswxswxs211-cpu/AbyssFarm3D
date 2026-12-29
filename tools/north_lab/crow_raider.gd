extends Node3D

# Centred on the body so that the projectile test and the visible bird agree.
const TERRITORY=8.5
const WARNING=1.18
const ORBIT=2.25
const STRIKE_RADIUS=.51
const RADIUS=.135
var encounter
var g
var home:Vector3
var forced=false
var state="circle"
var dead=false
var paused=false
var ap:AnimationPlayer
var sweep=PhysicsShapeQueryParameters3D.new()
var clock=0.
var angle=0.
var turn=1.
var timer=0.
var velocity=Vector3.ZERO
var target=Vector3.ZERO
var exit_dir=Vector3.FORWARD
var last_warning=-10.

func setup(owner_fight,centre:Vector3,training:bool):
	encounter=owner_fight
	g=encounter.g
	home=centre
	forced=training
	global_position=home
	var model=g.zone.fit("Animal_Crow",self,Vector3.DOWN*.197,.394)
	ap=model.find_children("*","AnimationPlayer",true,false)[0]
	ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	g.zone.act(ap,"Fly")
	sweep.shape=SphereShape3D.new()
	sweep.shape.radius=RADIUS
	sweep.exclude=[g.pawn.get_rid()]
	sweep.collision_mask=1

func sleeping(value:bool):
	paused=value

func _change(next:String):
	state=next
	timer=0.

func _in_range():
	return forced or (g.pawn.global_position-home).slide(Vector3.UP).length()<=TERRITORY

func _visible(point:Vector3):
	return g.cast(global_position,point).is_empty()

# Cast the whole displacement, including during a fast dive or a long frame.
func _move(delta:Vector3):
	if delta.length_squared()<.00000001:return true
	sweep.transform=Transform3D(Basis.IDENTITY,global_position)
	sweep.motion=delta
	var space=get_world_3d().direct_space_state
	var fraction=space.cast_motion(sweep)[0]
	if fraction>=1. and not _visible(global_position+delta):return false
	global_position+=delta*fraction
	return fraction>=1.

func _face(dt:float,bank:float):
	var flat=velocity.slide(Vector3.UP)
	if flat.length_squared()>.01:
		rotation.y=lerp_angle(rotation.y,atan2(-flat.x,-flat.z),minf(dt*11.,1.))
	rotation.x=lerpf(rotation.x,clampf(atan2(velocity.y,flat.length()),-1.13,.88),minf(dt*10.,1.))
	rotation.z=lerpf(rotation.z,bank,minf(dt*7.,1.))

func _climb():
	exit_dir=velocity.slide(Vector3.UP).normalized()
	velocity=exit_dir*2.7+Vector3.UP*3.65
	_change("climb")

func _circle(dt:float):
	angle+=turn*dt*(1.46 if state=="warn" else .91)
	var point=home+Vector3(cos(angle)*ORBIT,sin(clock*1.4)*.23,sin(angle)*ORBIT)
	velocity=(point-global_position).limit_length(1.)*3.65
	if not _move(velocity*dt):
		turn=-turn
		angle+=PI*.7
		_move(Vector3.UP*dt*1.6)
	_face(dt,-turn*(.45 if state=="warn" else .24))
	if state=="rest":
		if timer>=3.25:_change("circle")
		return
	var eye:Vector3=g.eye()
	if not _in_range() or not _visible(eye):
		if state=="warn":_change("circle")
		return
	if state=="circle":
		_change("warn")
		if clock-last_warning>4.:
			g.notify("乌鸦正在盘旋   ·   注意头顶",1.15)
			last_warning=clock
	elif state=="warn" and timer>=WARNING:
		# Commit to one line. A sidestep or a late duck can make it miss.
		target=eye-Vector3.UP*.045
		velocity=global_position.direction_to(target)*8.4
		_change("dive")

func _dive(dt:float):
	var start=global_position
	var clear=_move(start.move_toward(target,velocity.length()*dt)-start)
	_face(dt,0.)
	var eye:Vector3=g.eye()
	var nearest=Geometry3D.get_closest_point_to_segment(eye,start,global_position)
	if nearest.distance_to(eye)<=STRIKE_RADIUS and _visible(eye):
		encounter.hurt(global_position,9,11.,"鸦袭","head")
		_climb()
	elif not clear or global_position.distance_squared_to(target)<.0001 or timer>2.5:
		_climb()

func tick(dt:float):
	if paused or dt<=0. or state=="down":return
	clock+=dt
	timer+=dt
	if dead:
		velocity.y-=dt*9.8
		rotation.z=move_toward(rotation.z,1.46,dt*4.8)
		rotation.x=move_toward(rotation.x,-.32,dt*3.)
		if not _move(velocity*dt):
			velocity=Vector3.DOWN*absf(velocity.y)
			if not _move(Vector3.DOWN*.018):_change("down")
		if timer>5.:hide();_change("down")
		return
	match state:
		"circle","warn","rest":_circle(dt)
		"dive":_dive(dt)
		"climb":
			if not _move(velocity*dt):
				velocity=Vector3.UP*3.65
			_face(dt,.33*turn)
			if timer>=1.1 or global_position.y>home.y+.24:_change("rest")
	g.zone.act(ap,"Glide" if state=="dive" or (state in ["circle","rest"] and sin(clock*2.)>.25) else "Fly")
	ap.advance(dt)

func fall():
	if dead:return
	dead=true
	velocity=velocity.slide(Vector3.UP).limit_length(2.)+Vector3.DOWN*.35
	_change("fall")
	ap.pause()
