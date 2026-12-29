extends "res://infected.gd"
const W=preload("res://west_layout.gd")
const Walk=preload("res://west_paths.gd")
const Steps=preload("res://foot_step.gd")
const AUDIBLE=72.
var station=""
var limits=[]
var corner=0
var pause=.0
var steps
var blocked=.0
var detour=false
var trail=Vector3.INF

func enter(next):
	if next=="idle" and state!="idle":
		pause=1.61
		detour=true
		trail=Vector3.INF
	super.enter(next)

func can_shortcut(_point):
	# Hearing is not a line of sight. In particular do not replace a
	# working doorway route every time the player makes a footstep.
	return false

func notice(point):
	if state=="idle":
		search_path.clear()
		detour=true
		trail=Vector3.INF
	super.notice(point)

func plan(to,dt):
	route_clock=maxf(.0,route_clock-dt)
	blocked=blocked+dt if pace<.073 else .0
	if blocked>.88:
		blocked=0.
		trail=Vector3.INF
	if trail.distance_squared_to(to)<2.16 or route_clock>0.:return
	if not g.region.west.paths:return
	var way=g.region.west.paths.path(g,position,to)
	if way==null:return
	route_clock=.48
	trail=to
	search_path=way
	if search_path and state=="chase":
		var distance=.0
		var p=position
		for q in search_path:
			distance+=q.distance_to(p);p=q
		memory=maxf(memory,(distance+p.distance_to(to))/(pace_limit()*travel_scale())+1.35)

func guide(dt:float):
	plan(last_seen,dt)

func idle_step(dt:float)->Vector3:
	if pause>0.:
		pause-=dt
		return Vector3.ZERO
	var end=limits[corner]
	if detour:plan(end,dt)
	while search_path and (search_path[0]-position).slide(Vector3.UP).length()<.21:search_path.pop_front()
	var goal=end if not search_path else search_path[0]
	var delta=(goal-position).slide(Vector3.UP)
	if delta.length()<.21:
		if goal==end:
			detour=false;trail=Vector3.INF
			corner=1-corner;pause=.84+fposmod(end.x+end.z,2.35)
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.44 if low or leg else .78)*maxf(.0,(-basis.z).dot(dir))

func steer(toward,dt):
	# The base steer sweep is for obstacles higher than a step. Let the
	# tested tread lift perform its own full capsule check at the stairs.
	if Walk.ENTRY.grow(.82).has_point(W.here(position)):return toward
	return super.steer(toward,dt)

func stride_body(dt):
	var delta=velocity.slide(Vector3.UP)*dt
	if not Walk.ENTRY.has_point(W.here(position)) or not is_on_floor() or delta.length_squared()<.000001:
		move_and_slide()
		return
	if not steps:steps=Steps.new()
	var rise=steps._rise(self,delta,.156)
	if rise>0.:global_position+=Vector3.UP*rise
	var before=floor_max_angle
	floor_max_angle=deg_to_rad(88.)
	move_and_slide()
	floor_max_angle=before
