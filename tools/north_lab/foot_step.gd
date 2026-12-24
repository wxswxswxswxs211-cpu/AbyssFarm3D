extends RefCounted

# Stepping is separate from climbing. Probe ahead with the live collision
# shape, so crouching, strafing and changes to player height work identically.
const MAX_RISE=.30
const PAD=.004
const UP=Vector3.UP
var on_stairs=false
var _tread_time=0.
var _floor=KinematicCollision3D.new()
var _lip_position=Vector3.INF

func _surface(body:CharacterBody3D,p:Vector3,limit:float):
	var ray=PhysicsRayQueryParameters3D.create(p+UP*(limit+PAD),p-UP*(limit+PAD),body.collision_mask,[body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(ray)

func _rise(body:CharacterBody3D,delta:Vector3,limit:float)->float:
	var start=body.global_transform
	start.origin.y+=PAD
	if not body.test_move(start,delta,null,.0002):return 0.
	var probe=start
	probe.origin+=delta+UP*limit
	if not body.test_move(probe,-UP*(limit+PAD),_floor,.0002):return 0.
	if not _floor.get_collider() is StaticBody3D:return 0.
	var normal=_floor.get_normal()
	var lift=limit+PAD+_floor.get_travel().y
	if lift<PAD*.5 or lift>limit+PAD or normal.y<.035:return 0.
	# A capsule initially contacts the upper edge, not the flat tread. Check
	# a point just beyond the lip so a tall edge cannot be climbed in slices.
	var lip:Vector3=_floor.get_position()
	lip.y=body.global_position.y
	var over=lip-normal.slide(UP).normalized()*.025
	var top=_surface(body,over,limit)
	if top.is_empty() or top.collider!=_floor.get_collider() or top.normal.y<.95:return 0.
	if top.position.y-body.global_position.y>limit:return 0.
	var raise=UP*(lift+PAD)
	if body.test_move(body.global_transform,raise,null,.0002):return 0.
	start.origin.y+=lift
	if body.test_move(start,delta,null,.0002):return 0.
	return raise.y

func move(g,dt):
	var body:CharacterBody3D=g.pawn
	var start=body.global_position
	var old_snap=body.floor_snap_length
	var old_angle=body.floor_max_angle
	var delta=body.velocity.slide(UP)*dt
	var stepping=body.is_on_floor() and not g.jumped and body.velocity.y<=0. and g.lock==""
	var resting=false
	var limit=.095 if g.play.stance==2 else MAX_RISE
	if stepping and delta.length_squared()>.000001:
		var lift=_rise(body,delta,limit)
		if lift>0.:
			body.global_position+=UP*lift
			# The lip of a legal tread can have a steep contact normal for
			# a single frame. Never relax floor detection at a wall or ledge.
			body.floor_max_angle=deg_to_rad(88.)
			body.floor_snap_length=limit+PAD
		else:
			var below=_surface(body,start+delta,limit)
			if not below.is_empty() and below.normal.y>.95 and below.position.y<start.y-PAD:
				body.floor_snap_length=limit+PAD
				body.floor_max_angle=deg_to_rad(88.)
	# On release, preserve a validated edge contact while the player is
	# stationary there. Moving away, jumping or teleporting invalidates it.
	elif stepping and delta.length_squared()<=.000001 and start.distance_squared_to(_lip_position)<.000001:
		body.floor_max_angle=deg_to_rad(88.)
		resting=body.get_floor_normal().y<.71
	body.move_and_slide()
	# Gravity projects a small horizontal correction onto the rounded edge
	# of the capsule. Only cancel that drift while the same step still
	# supports the idle body. Input, a jump or losing contact releases it.
	if resting and body.is_on_floor() and body.get_floor_normal().y<.71 and body.global_position.distance_squared_to(start)<.0001:
		if body.get_slide_collision_count()>0 and body.get_slide_collision(0).get_collider() is StaticBody3D:
			body.global_position=start
			body.velocity=Vector3.ZERO
	_lip_position=body.global_position if body.is_on_floor() and body.floor_max_angle>old_angle else Vector3.INF
	body.floor_snap_length=old_snap
	body.floor_max_angle=old_angle
	var dy=body.global_position.y-start.y
	_tread_time=maxf(0.,_tread_time-dt)
	if stepping and body.is_on_floor() and absf(dy)>.005 and absf(dy)<limit+2.*PAD:
		g.orbit.tread(dy)
		_tread_time=.23
	on_stairs=body.is_on_floor() and _tread_time>0.
	if body.is_on_floor() and not on_stairs and delta.length_squared()>.000001:
		var floor_hit=_surface(body,body.global_position,.035)
		on_stairs=not floor_hit.is_empty() and floor_hit.collider.get_meta("stairs",false)==true
