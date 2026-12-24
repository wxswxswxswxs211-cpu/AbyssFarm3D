extends "res://infected.gd"

# The street is outside visual range. Passing the garages or taking water
# requires watching the slow loop around the broken swings.
const KIND=0
const PORTICO=preload("res://housing_block.gd").ENTRY
const LOOP=[
	Vector3(-181.8,.03,-202.7),Vector3(-174.7,.03,-202.7),
	Vector3(-174.7,.03,-210.4),Vector3(-181.8,.03,-210.4),
]
var corner=1
var pause=0.

func can_follow(point:Vector3)->bool:
	# Keep the courtyard actor outside the swinging door and off the
	# upper storey. A shot indoors sends it to the porch instead.
	return point.y<.8 and point.z>PORTICO.z+.72

func clear_leg(a:Vector3,b:Vector3,stop:float)->bool:
	var dir=(b-a).slide(Vector3.UP)
	var at=global_transform
	at.origin=Vector3(a.x,.06,a.z)
	return dir.length()<=stop or not test_move(at,dir.limit_length(dir.length()-stop))

func investigate(point:Vector3):
	if hp<=0:return
	var target=point if can_follow(point) else PORTICO+Vector3.BACK*2.35
	search_path.clear()
	super.notice(target)
	# A single bend suffices to round the swing uprights from either side.
	# Check a whole capsule, since there can be a sightline over the seat.
	if not clear_leg(position,target,.78):
		var best=INF
		for via in LOOP:
			var length=position.distance_to(via)+via.distance_to(target)
			if length>=best or not clear_leg(position,via,0.) or not clear_leg(via,target,.78):continue
			best=length
			search_path=[via]
	memory=23. if not leg else 42.

func notice(point):
	if can_follow(point):super.notice(point)
	else:investigate(point)

func enter(next):
	if next=="idle" and state!="idle":
		# After losing a target, rejoin the nearest reachable segment instead
		# of trying to walk through the swings toward the old destination.
		var best=INF
		for i in LOOP.size():
			var dist=position.distance_squared_to(LOOP[i])
			if dist<best and clear_leg(position,LOOP[i],0.):
				best=dist;corner=i
		pause=1.35
	super.enter(next)

func idle_step(dt:float)->Vector3:
	if pause>0.:
		pause-=dt
		return Vector3.ZERO
	var delta=(LOOP[corner]-position).slide(Vector3.UP)
	if delta.length()<.16:
		pause=1.2
		corner=(corner+1)%LOOP.size()
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.39 if leg else .78)*maxf(0.,(-basis.z).dot(dir))

func tick(dt:float):
	# Give up at the sound's origin unless a fresh sighting renews pursuit.
	if state=="chase" and search_path.is_empty() and position.distance_to(last_seen)<1.1:
		memory=minf(memory,1.25)
	super.tick(dt)
