extends RefCounted
# An undirected street graph. No navigation meshes cached across streamed
# scenes. Only the requested route is tested with the real shoulder capsule.
const M=preload("res://port_layout.gd")
const CITY=Rect2(72.,-44.7,42.,28.6)
const NODES=[
	# 0–5 Main pavement, kept on the street side of seats and planters.
	Vector2(68.,-13.),Vector2(78.53,-13.),Vector2(84.,-13.),Vector2(95.4,-13.),
	Vector2(103.03,-13.),Vector2(119.,-13.),
	# 6–8 Coffee bar
	Vector2(78.53,-19.56),Vector2(78.53,-23.67),Vector2(81.37,-23.81),
	# 9–13 Through passage.
	Vector2(84.,-20.09),Vector2(84.,-26.22),Vector2(84.,-31.25),
	Vector2(84.,-36.75),Vector2(84.,-40.07),
	# 14–19 Family unit. Turn beyond the handle of the open door.
	Vector2(87.536,-26.22),Vector2(87.17,-31.56),Vector2(87.17,-34.42),
	Vector2(90.42,-34.42),Vector2(86.55,-24.35),Vector2(89.6,-31.53),
	# 20–22 Studio
	Vector2(78.81,-31.24),Vector2(78.81,-34.34),Vector2(80.92,-34.34),
	# 23–30 Outfitter and goods door
	Vector2(103.03,-20.38),Vector2(103.03,-23.57),Vector2(103.03,-26.56),
	Vector2(110.29,-23.06),Vector2(110.29,-26.54),Vector2(110.29,-30.92),
	Vector2(110.29,-33.82),Vector2(110.29,-40.12),
	# 31–34 Rear lane with access past the parked estate
	Vector2(95.44,-40.1),Vector2(97.48,-33.79),Vector2(97.48,-26.44),Vector2(96.66,-17.38)
]
const RUNS=[
	[0,1,2,3,4,5],[1,6],[7,8],[2,9,10,11,12,13,31,30,29],
	[18,14,15,16,17],[15,19],[20,21,22],[4,23],[24,25,27,28],
	[24,26,27],[3,34,33,32,31],[32,29]
]
const DOORS=[[6,7],[11,20],[10,14],[23,24],[28,29]]
const START=100
const END=101

static func close_by(a,b):
	return CITY.intersects(Rect2(a,Vector2.ZERO).expand(b).grow(.95))

static func entry(actor,space,net,idx,point):
	var xy=Vector2(point.x,point.z)-M.CENTER
	var candidates=[]
	for i in NODES.size():
		candidates.append([xy.distance_squared_to(NODES[i]),i])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	net.add_point(idx,point)
	var attached=0
	for pair in candidates:
		if attached>0 and pair[0]>64.:break
		var i=pair[1]
		if not actor.line(space,point,net.get_point_position(i)):continue
		net.connect_points(idx,i)
		attached+=1
		if attached>=2:break
	return attached>0

static func route(actor,space,a,b,mask):
	var net=AStar3D.new()
	net.reserve_space(NODES.size()+2)
	for i in NODES.size():
		var v=NODES[i]
		net.add_point(i,M.ORIGIN+Vector3(v.x,.028,v.y))
	for run in RUNS:
		for i in range(1,run.size()):net.connect_points(run[i-1],run[i])
	for i in DOORS.size():
		if mask&(1<<i):net.connect_points(DOORS[i][0],DOORS[i][1])
	if not entry(actor,space,net,START,a) or not entry(actor,space,net,END,b):return false
	# A moved box or a half-open leaf can invalidate a proposed segment.
	# Remove only that link and look for a route through the other door.
	for attempt in 5:
		var path=net.get_id_path(START,END)
		if path.size()<2:break
		var clear=true
		for j in range(2,path.size()-1):
			var u=path[j-1]
			var v=path[j]
			if actor.line(space,net.get_point_position(u),net.get_point_position(v)):continue
			clear=false
			net.disconnect_points(u,v)
			break
		if not clear:continue
		for j in range(1,path.size()-1):
			actor.search_path.append(net.get_point_position(path[j]))
		return true
	return false
