extends "res://infected.gd"

# Permanent beats tied to the *same* streamed buildings as the evidence lockers,
# not a radius-based skin change. X/Z in the local frame of the armoury floor.
const POSTS={
	"camp_watch":[2,0,Vector2(-3.12,0.),Vector2(2.9,0.)],
	"camp_radio":[0,0,Vector2(13.,-2.38),Vector2(13.,1.87)],
	"camp_orderly":[1,0,Vector2(21.,-.45),Vector2(21.,3.17)],
	"camp_perimeter":[3,0,Vector2(18.,6.),Vector2(6.48,6.)],
	"camp_apron":[0,0,Vector2(-6.63,1.74),Vector2(-6.63,-7.4)],
	"camp_rover":[2,0,Vector2(9.5,-8.3),Vector2(22.,-8.3)],
	"camp_barrier":[0,0,Vector2(-2.43,9.),Vector2(5.31,9.)],
	"camp_store":[0,3,Vector2(2.91,0.),Vector2(-2.32,0.)],
	"camp_quay":[2,3,Vector2(-4.2,6.43),Vector2(4.7,6.43)],
	"camp_supply":[1,3,Vector2(6.91,2.71),Vector2(6.91,-4.82)],
	"camp_west":[0,9,Vector2(2.98,0.),Vector2(-2.64,0.)],
	"camp_gate":[3,9,Vector2(2.86,6.3),Vector2(-5.3,6.3)],
	"camp_driver":[2,9,Vector2(-7.5,-2.64),Vector2(-7.5,5.06)],
	"guard_depot":[0,1,Vector2(-2.53,0.),Vector2(2.67,0.)],
	"guard_train":[1,1,Vector2(3.34,5.19),Vector2(-4.1,5.19)],
	"guard_evidence":[2,2,Vector2(2.6,0.),Vector2(-2.8,0.)],
	"guard_seizure":[3,2,Vector2(-4.1,5.91),Vector2(4.1,5.91)],
	"guard_mine":[1,7,Vector2(-2.82,0.),Vector2(2.78,0.)],
	"guard_pass":[0,7,Vector2(4.2,6.),Vector2(-4.1,6.)]
}
var anchor:Vector3
var corner=1
var sector=-1
var rest=0.
var routed_to=Vector3.INF
var budget=0.

static func near_site(game):
	var rack=game.guns.rack
	for i in rack.nodes:
		if i in [0,1,2,3,7,9] and game.pawn.position.distance_squared_to(rack.anchors[i])<75.*75.:return true
	return false

static func floor_at(game,base,p):
	var at=base+Vector3(p.x,.0,p.y)
	var h=game.cast(at+Vector3.UP*.69,at-Vector3.UP*.62)
	if h and h.normal.y>.91 and absf(h.position.y-at.y)<.31:return h.position+Vector3.UP*.023
	return Vector3.INF

static func sync(e):
	var game=e.g
	var rack=game.guns.rack
	var at=game.pawn.position
	for key in POSTS:
		var spec=POSTS[key]
		var i=spec[1]
		var base=rack.anchors[i]
		var d2=base.distance_squared_to(at)
		if key in e.outposts:
			if i not in rack.nodes or d2>130.*130. and not e.retain(e.outposts[key]):e.archive(key)
			continue
		if i not in rack.nodes or d2>95.*95.:continue
		var entry=e.saved.get("roam",{}).get(key)
		# A fallen resident streams through fallen_pockets, never a hidden
		# duplicate that can push the player away from the real body.
		if entry and entry[0]==0:continue
		for n in 2:
			var start=floor_at(game,base,spec[2+n])
			if not start.is_finite() or not e.blocks.possible(e,start):continue
			var z=e.spawn(spec[0],start,e.DETAIL)
			z.anchor=base;z.sector=i;z.corner=1-n
			var aim=spec[3-n]-spec[2+n]
			z.rotation.y=atan2(-aim.x,-aim.y)
			e.outposts[key]=z
			e.register(z,key)
			if entry:e.restore_row(z,entry)
			break

func can_follow(point:Vector3)->bool:
	return absf(point.y-position.y)<2.35

func investigate(point:Vector3):
	if can_follow(point):super.investigate(point)

func room(p:Vector3):
	if absf(p.x)<5.08 and absf(p.z)<3.44:return 0
	if sector==0 and p.z> -5.1 and p.z<1.16:
		for x in [13,21]:
			if absf(p.x-x)<2.5:return x
	return -1

func aisle(points:Array,p:Vector3,x:int):
	if x==0:
		# Stay in the cross aisle until opposite the south-facing door.
		if absf(p.x)>.28 and p.z<1.12:
			if absf(p.z)>.4:points.append(Vector3(p.x,0.,0.))
			points.append(Vector3.ZERO)
		points.append(Vector3(0.,0.,2.7))
		points.append(Vector3(0.,0.,4.68))
	elif x>0:
		if absf(p.x-x)>.38 and p.z<.48:points.append(Vector3(x,0.,p.z))
		points.append(Vector3(x,0.,.42))
		points.append(Vector3(x,0.,2.64))
	elif p.z<1.9 and p.z> -11.:
		# A wall at the rear has to be walked around, not through.
		if p.z>1. and sector==0 and p.x>8.4:return
		if sector==0 and p.x>8.4:
			var lane=9. if p.x<13. else 25. if p.x>21. else 15.98
			points.append(Vector3(lane,0.,p.z))
			points.append(Vector3(lane,0.,4.7))
		else:
			var lane=6.42 if p.x>=0. else -6.42
			points.append(Vector3(lane,0.,p.z))
			points.append(Vector3(lane,0.,4.7))

func route(goal:Vector3,dt:float):
	budget-=dt
	if routed_to.distance_squared_to(goal)<1.44 and (not search_path.is_empty() or budget>0.):return
	routed_to=goal
	budget=.52
	search_path.clear()
	var a=position-anchor
	var b=goal-anchor
	var start=room(a)
	var finish=room(b)
	if finish<0 and start>0 and absf(a.x-start)<.46 and a.z>.42 and b.z>=1. and absf(b.x-start)<.45:return
	if finish>0 and start<0 and absf(a.x-finish)<.43 and a.z>1. and a.z<2.82:return
	if start==finish:
		if start==0 and not can_shortcut(goal):
			search_path=[anchor+Vector3(a.x,0.,0.),anchor+Vector3(b.x,0.,0.)]
		elif start<0 and not can_shortcut(goal):
			if a.z< -5.8 and b.z< -5.8:return
		else:return
		if start>=0:return
	var path=[]
	var end=[]
	aisle(path,a,start)
	aisle(end,b,finish)
	end.reverse()
	for q in path+end:
		var p=anchor+q
		if (p-position).slide(Vector3.UP).length()>.16:search_path.append(p)

func steer(toward,dt):
	# Look only as far as the bend. Looking beyond it caused a shoulder
	# to dodge the doorway before the turn through the jamb was made.
	if not search_path.is_empty():
		var from=global_transform
		from.origin.y+=.09
		if not test_move(from,toward*minf(.48,(search_path[0]-position).slide(Vector3.UP).length())):
			sidestep=0.;path_age=.0
			return toward
	return super.steer(toward,dt)

func guide(dt:float):
	var previous=routed_to
	route(last_seen,dt)
	if previous.is_finite() or search_path.is_empty():return
	var p=position
	var distance=0.
	for goal in search_path+[last_seen]:
		distance+=p.distance_to(goal)
		p=goal
	memory=maxf(memory,distance/maxf(.22,pace_limit()*travel_scale())+1.52)

func enter(next):
	if next=="idle":
		rest=1.53
		routed_to=Vector3.INF
	super.enter(next)

func idle_step(dt:float)->Vector3:
	if rest>0.:
		rest-=dt
		return Vector3.ZERO
	var stop=POSTS[resident_id][corner+2]
	var target=anchor+Vector3(stop.x,.0,stop.y)
	route(target,dt)
	while not search_path.is_empty() and (search_path[0]-position).slide(Vector3.UP).length()<.21:search_path.pop_front()
	var delta=((target if search_path.is_empty() else search_path[0])-position).slide(Vector3.UP)
	if delta.length()<.19:
		rest=1.15+float(resident_id.hash()%8)*.13
		corner=1-corner
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.39 if low or leg else .78)*maxf(0.,(-basis.z).dot(dir))
