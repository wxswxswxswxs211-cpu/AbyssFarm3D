extends "res://port_patrol.gd"

# Use the same hearing, sight, injury, strike and weather rules as the quay.
# Beat coordinates are metres from each building's threshold, +Z outside.
const POSTS={
	"cedar_clinic":[0,Vector2(0.,-6.3),Vector2(0.,-2.85)],
	"cedar_road":[1,Vector2(-8.,8.),Vector2(9.,8.)],
	"cedar_home":[0,Vector2(0.,-8.3),Vector2(0.,-3.35)],
	"cedar_gate":[1,Vector2(-4.8,7.5),Vector2(4.8,7.5)]
}
const CLINIC_IDS=["cedar_clinic","cedar_road"]
const HOME_IDS=["cedar_home","cedar_gate"]
var site

static func spot(building,p:Vector2)->Vector3:
	return building.DOOR+Vector3(p.x,.028,p.y)

static func nearby(town,player:Vector3):
	if not is_instance_valid(town.root):return false
	for building in [town,town.home]:
		if is_instance_valid(building.leaf) and player.distance_squared_to(building.DOOR)<=55.*55.:return true
	return false

static func stream(e):
	var town=e.g.region.cedar
	var player=e.g.pawn.position
	var building=null
	var ids=[]
	if is_instance_valid(town.root):
		# Keep the current group through the gap between the two activation
		# circles until the player reaches the next beat.
		var a=player.distance_squared_to(town.DOOR)
		var b=player.distance_squared_to(town.home.DOOR)
		var use_home=b<a
		if minf(a,b)>55.*55.:
			for id in POSTS:
				if id in e.outposts:
					use_home=id in HOME_IDS
					break
		building=town.home if use_home else town
		if is_instance_valid(building.leaf) and player.distance_squared_to(building.DOOR)<=108.*108.:
			ids=HOME_IDS if use_home else CLINIC_IDS
	stream_building(e,building,POSTS,ids,e.CEDAR)

# Only retire the actors belonging to this district, even during an F6 trip.
static func stream_building(e,building,posts,ids,actor_type):
	var player=e.g.pawn.position
	if not e.outposts.is_empty():
		for id in posts:
			if id in ids or not e.outposts.has(id):continue
			var current=e.outposts[id]
			var valid=is_instance_valid(e.g.region.port.road) if actor_type==e.QUAY else is_instance_valid(current.site.leaf)
			if valid and e.retain(current):continue
			e.archive(id)
	if ids.is_empty() or player.distance_squared_to(building.DOOR)>96.*96.:return
	for id in ids:
		if e.outposts.has(id):continue
		var row=posts[id]
		var a=spot(building,row[1])
		var b=spot(building,row[2])
		# On reload use the opposite end rather than spawning on the
		# player. If both ends are blocked, wait until the player moves.
		var flip=player.distance_squared_to(a)<3.5*3.5
		var start=b if flip else a
		if player.distance_squared_to(start)<2.1*2.1 or e.blocks.guarded(e.g,start):continue
		var z=e.spawn(row[0],start,actor_type)
		z.station=id
		z.site=building
		z.corner=0 if flip else 1
		var forward=(a if flip else b)-start
		z.rotation.y=atan2(-forward.x,-forward.z)
		e.outposts[id]=z
		e.register(z,id)
		if e.saved.get("roam",{}).has(id):e.restore_row(z,e.saved.roam[id])

func can_follow(point:Vector3)->bool:
	return absf(point.y-site.DOOR.y)<1.8 and point.distance_squared_to(site.DOOR)<60.*60.

func side_room(p:Vector3)->Vector2:
	if absf(p.x)<1.82 or p.z< -12.46:return Vector2.ZERO
	return Vector2(signf(p.x)*2.57,-4. if p.z> -7.39 else -9.)

func corridor(start:Vector3,end:Vector3):
	if not station in HOME_IDS:return
	var a=side_room(start-site.DOOR)
	var b=side_room(end-site.DOOR)
	if a==b:return
	# Pass between the two jambs before turning along the central runner.
	if a!=Vector2.ZERO:
		search_path.append(spot(site,a))
		search_path.append(spot(site,Vector2(.085,a.y)))
	if b!=Vector2.ZERO:
		if a.y!=b.y:search_path.append(spot(site,Vector2(.085,b.y)))
		search_path.append(spot(site,b))

func plan(goal:Vector3):
	var here=site.inside(position)
	var there=site.inside(goal)
	# A requested opening alone does not clear the hinge or door jamb.
	var passable=site.opened and site.angle>=1.12
	var code=int(here)*4+int(there)*2+int(passable)
	if code==route_code and route_target.distance_squared_to(goal)<.64:return
	route_code=code;route_target=goal;last_seen=goal
	search_path.clear()
	var porch=spot(site,Vector2(.085,1.65))
	var hall=spot(site,Vector2(.085,-2.08))
	var near_side=hall if here else porch
	var local=position-site.DOOR
	if here==there:
		# Finish crossing the sill before turning to the side counter.
		if absf(local.x)<.82 and absf(local.z)<.65 and absf(goal.z-position.z)>1.:
			search_path.append(near_side)
		if here:corridor(position,goal)
		return
	if here:corridor(position,hall)
	if not passable:
		last_seen=near_side
		return
	if absf(position.x-near_side.x)>.26 or absf(local.z)>2.2:
		search_path.append(near_side)
	search_path.append(porch if here else hall)
	if there:corridor(hall,goal)

func beat_endpoint()->Vector3:
	return spot(site,POSTS[station][corner+1])

func idle_step(dt:float)->Vector3:
	if pause>0.:
		pause-=dt
		return Vector3.ZERO
	var endpoint=limits[corner] if limits else beat_endpoint()
	plan(endpoint)
	while not search_path.is_empty() and (search_path[0]-position).slide(Vector3.UP).length()<.2:
		search_path.pop_front()
	var aim=last_seen if search_path.is_empty() else search_path[0]
	var delta=(aim-position).slide(Vector3.UP)
	if delta.length()<.18:
		if aim==endpoint:
			corner=1-corner;route_code=-1
			pause=1.32 if not corner else .74
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.41 if low or leg else .81)*maxf(0.,(-basis.z).dot(dir))
