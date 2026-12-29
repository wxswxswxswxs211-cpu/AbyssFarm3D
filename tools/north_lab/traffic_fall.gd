extends RefCounted
# Per actor. The contact latch survives substeps and is released by clearance,
# not by elapsed time. Reversing a metre may bring another axle into play.
var touching=false
var wheel_mask=0
var elapsed=0.
var hold=0.
var standing=0.
var push=Vector3.ZERO
var origin=Vector3.ZERO
var impacts=0
var rolls=0
var drift=0.
var fall_time=0.
var retard=14.
const RISE=.77

func clear():
	touching=false
	wheel_mask=0

func clear_after_move(z):
	if not touching and not wheel_mask:return
	var car=z.g.motor
	if not is_instance_valid(car.body):
		clear()
		return
	if z.position.distance_squared_to(car.position)>14.:clear()

func fall(z,dir,pace):
	origin=z.position;elapsed=0.;standing=0.
	hold=1.56+minf(2.,pace*.092)
	z.rotation.y=atan2(dir.x,dir.z)
	z.enter("down")
	z.collision_layer=0
	z.collision_mask=1
	z.velocity=Vector3.ZERO
	z.windup=0.;z.tracking=false
	z.model.at_rest=false
	# Match the collapse to the passing bonnet. At high speed an injured
	# actor cannot spend a full second upright inside the engine bay.
	fall_time=clampf(1.46/pace,.09,.31)
	push=dir*clampf(pace*.78,1.9,12.8)
	retard=maxf(13.8,push.length()/.27)
	drift=0.
	z.model.pose("dead",0.,0.,0.)

func interrupt(z):
	z.collision_layer=2
	z.collision_mask=3
	z.model.at_rest=false
	z.velocity=Vector3.ZERO
	clear()

func clear_above(z):
	# No standing up between a stopped car's axles or inside another actor.
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=z.capsule.shape
	q.transform=z.capsule.global_transform.translated(Vector3.UP*.034)
	q.collision_mask=3
	q.exclude=[z.get_rid()]
	return z.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func tick(z,dt):
	elapsed+=dt
	var car=z.g.motor
	if push.length_squared()>.001:
		var move=push*dt
		var motion=move.limit_length(.226)
		# Do not propel an actor off a quay, through a closed door or into
		# a retaining wall. Floor queries exclude the vehicle that hit it.
		var dest=z.position+motion
		var ignore=[car.body] if is_instance_valid(car.body) else []
		var floor_hit=z.g.cast(dest+Vector3.UP*.33,dest-Vector3.UP*.34,ignore)
		if not floor_hit or floor_hit.normal.y<.71 or z.g.cast(z.position+Vector3.UP*.32,dest+Vector3.UP*.32,ignore):
			push=Vector3.ZERO
		else:
			if is_instance_valid(car.body):z.add_collision_exception_with(car.body)
			var actual=z.move_and_collide(motion)
			if is_instance_valid(car.body):z.remove_collision_exception_with(car.body)
			if actual:push=Vector3.ZERO
			z.position.y=move_toward(z.position.y,floor_hit.position.y+.006,.06)
			drift=z.position.distance_to(origin)
			push=push.move_toward(Vector3.ZERO,dt*retard)
	if z.hp>0 and elapsed>=hold:
		if clear_above(z):standing+=dt
		else:standing=0.
		if standing>=RISE:
			z.enter("chase")
			z.cooldown=.49;z.stagger_lock=.64
			z.notice(z.g.pawn.position)
			return
	z.phase=minf(1.,elapsed/fall_time)*(1.-smoothstep(0.,RISE,standing))
	z.model.pose("dead",z.phase,0.,dt)
