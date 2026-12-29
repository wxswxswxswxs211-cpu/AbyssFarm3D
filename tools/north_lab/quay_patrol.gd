extends "res://cedar_patrol.gd"
# The three approaches share the same roster and saved wounds as other
# streamed patrols. Coordinates in BEATS are relative to the front drive bay.
const BEATS={
	"quay_mechanic":[0,Vector2(-12.,-6.),Vector2(-4.,-6.)],
	"quay_watch":[1,Vector2(-6.,9.),Vector2(6.,9.)],
	"quay_loading":[3,Vector2(-9.,-32.),Vector2(4.,-32.)]
}
const Bay=preload("res://quay_shutters.gd")
# Paired outside and inside refuges at each opening, followed by the
# passage east of the building and the aisles around the repair table.
const AISLE=[
	Vector2(422.5,-28.6),Vector2(422.5,-35.2),
	Vector2(433.5,-28.6),Vector2(433.5,-35.2),
	Vector2(433.5,-61.4),Vector2(433.5,-54.7),
	Vector2(444.,-27.),Vector2(444.,-62.),
	Vector2(433.5,-48.8),Vector2(422.5,-48.8),
	Vector2(419.6,-38.5),Vector2(419.6,-53.5),
	Vector2(404.6,-53.5),Vector2(404.6,-35.2)
]
const LINKS=[[0,2],[2,6],[6,7],[7,4],[1,3],[3,8],[8,5],[8,9],[5,11],
	[9,11],[9,1],[1,10],[10,11],[11,12],[12,13],[13,1]]

static func near_shop(g)->bool:
	return is_instance_valid(g.region.port.road) and g.pawn.position.distance_squared_to(Bay.DOOR)<65.*65.

static func sync_shop(e):
	var g0=e.g
	var loaded=is_instance_valid(g0.region.port.road) and g0.pawn.position.distance_squared_to(Bay.DOOR)<108.*108.
	var ids=BEATS.keys() if loaded else []
	# Don't materialize a guard inside a wagon parked on a patrol point.
	# Existing guards keep their state when the vehicle moves past them.
	if loaded:
		var inverse=g0.motor.matrix().affine_inverse()
		for id in BEATS:
			if e.outposts.has(id):continue
			var spec=BEATS[id]
			var threshold=g0.region.port.shutters
			var at=spot(threshold,spec[1])
			if g0.pawn.position.distance_squared_to(at)<3.5*3.5:at=spot(threshold,spec[2])
			var local=inverse*at
			if absf(local.x)<1.35 and absf(local.y)<2.4 and absf(local.z)<2.74:ids.erase(id)
	stream_building(e,g0.region.port.shutters,BEATS,ids,e.QUAY)

func beat_endpoint()->Vector3:
	return spot(site,BEATS[station][corner+1])

func inside_bay(p:Vector3)->bool:
	var q=p-CENTRE
	return q.x>394.16 and q.x<439.84 and q.z< -31.66 and q.z> -58.34

# Avoid selecting a waypoint through a shutter simply because the line at
# chest height has cleared first. Test both shoulders as well as the centre.
func clear_path(a:Vector3,b:Vector3)->bool:
	if a.distance_squared_to(b)<.001:return true
	var across=Vector3.UP.cross(b-a).normalized()*(personal_space+.1)
	for side in [Vector3.ZERO,across,-across]:
		var eye=Vector3.UP*.84+side
		if not g.cast(a+eye,b+eye).is_empty():return false
	return true

func plan(goal:Vector3):
	var mask=site.passages()
	var here=inside_bay(position)
	var there=inside_bay(goal)
	var code=mask*4+int(here)*2+int(there)
	if route_code==code and route_target.distance_squared_to(goal)<.64:return
	route_code=code;route_target=goal;last_seen=goal
	search_path.clear()
	if here==there and clear_path(position,goal):return
	# Each guard plans only on a changed opening or a new sound/sighting.
	# A rear-only route must go around the warehouse, never through its wall.
	var graph=AStar3D.new()
	for i in AISLE.size():graph.add_point(i,world(AISLE[i]))
	var start=AISLE.size()
	var end=start+1
	graph.add_point(start,position)
	graph.add_point(end,goal)
	for edge in LINKS:
		var a=edge[0]
		var b=edge[1]
		if clear_path(graph.get_point_position(a),graph.get_point_position(b)):graph.connect_points(a,b)
	for i in Bay.GAPS.size():
		if (mask & (1<<i)) and clear_path(world(AISLE[i*2]),world(AISLE[i*2+1])):
			graph.connect_points(i*2,i*2+1)
	for i in AISLE.size():
		var p=graph.get_point_position(i)
		var indoor=inside_bay(p)
		if indoor==here and clear_path(position,p):graph.connect_points(start,i)
		if indoor==there and clear_path(p,goal):graph.connect_points(i,end)
	var path=graph.get_point_path(start,end)
	if path.is_empty():
		# A shut door gives away only the last audible approach. Never pass
		# through the obstacle to reach a target in another room.
		var best=INF
		for i in Bay.GAPS.size():
			var j=i*2+int(here)
			var trial=graph.get_point_path(start,j)
			if trial.is_empty():continue
			var cost=trial[-1].distance_to(goal)+position.distance_to(trial[-1])
			if cost<best:
				best=cost;path=trial
		last_seen=path[-1] if not path.is_empty() else position
	for i in range(1,path.size()-1):search_path.append(path[i])
