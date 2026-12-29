extends "res://port_patrol.gd"

# These four pedestrians can cross the avenue. A shop window is not a
# warehouse shutter. Test the actual capsule against the current openings,
# parked vehicles, display cases and customers' lounge when a chase bends.
const AXIS=Vector3(5646.,-15.772,1500.)
const MAX_RANGE=82.

func can_follow(point:Vector3)->bool:
	return super.can_follow(point) and point.distance_squared_to(AXIS)<MAX_RANGE*MAX_RANGE

func can_shortcut(point):
	return line(g.get_world_3d().direct_space_state,position,point)

func bends(points:Array,side:float):
	# Side yard, forecourt, then sales floor and the return behind the cars.
	for x in [-16.21,-11.5,-5.5,0.,5.5,11.5,16.21]:
		for d in [17.4,23.76]:
			points.append(AXIS+Vector3(x,0.,d*side))
	for x in [-16.21,-8.5,0.,8.5,16.21]:
		points.append(AXIS+Vector3(x,0.,31.54*side))
	for x in [-16.21,-4.55,4.55,16.21]:
		points.append(AXIS+Vector3(x,0.,35.7*side))

func plan(goal:Vector3):
	# A new pane opening invalidates a detour even when the destination
	# has not moved. The parent refreshes pursuit memory on a route change.
	var code=g.motor.dealer.broken.size()
	if route_code==code and route_target.distance_squared_to(goal)<1.21:return
	route_code=code
	route_target=goal
	last_seen=goal
	search_path.clear()
	var space=g.get_world_3d().direct_space_state
	if line(space,position,goal):return
	var points=[position,goal]
	for side in [-1.,1.]:
		if maxf((goal.z-AXIS.z)*side,(position.z-AXIS.z)*side)>16.:bends(points,side)
	var route=AStar3D.new()
	for i in points.size():
		var a=points[i]
		route.add_point(i,a)
		for j in i:
			if i==1:continue
			var b=points[j]
			if j>=2 and a.distance_squared_to(b)>9.5*9.5:continue
			if line(space,b,a):route.connect_points(j,i)
	var path=route.get_point_path(0,1,true)
	if path.size()<2:return
	last_seen=path[-1]
	for i in range(1,path.size()-1):search_path.append(path[i])
