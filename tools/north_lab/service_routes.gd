extends RefCounted
# Shared, local visibility graph for the service yard. Nodes are clearance
# samples, not teleport destinations. Every link is a full body sweep.
const PLAN=preload("res://service_plan.gd")
const REGION=Rect2(-162.5,-225.,54.3,30.)
const FROM=1000
const TO=1001
const ANCHORS=[
	# The outside shoulder, free west exit and approaches to both leaves.
	Vector2(-155.3,-214.1),Vector2(-147.,-214.5),Vector2(-141.,-215.45),
	Vector2(-135.,-215.57),Vector2(-128.1,-216.59),Vector2(-120.7,-215.3),
	Vector2(-111.2,-214.74),Vector2(-110.38,-207.68),
	Vector2(-155.26,-208.),Vector2(-155.19,-203.45),
	Vector2(-152.38,-203.45),Vector2(-152.38,-205.69),
	Vector2(-152.39,-209.97),Vector2(-144.88,-210.28),
	# Inside the north lane. The fork to the road is left of the post.
	Vector2(-138.,-210.11),Vector2(-132.,-210.1),
	Vector2(-128.2,-210.),Vector2(-128.22,-213.54),
	Vector2(-125.42,-209.),Vector2(-122.98,-208.96),
	Vector2(-116.48,-208.89),Vector2(-113.82,-207.77),
	# The east service lane and the bypass behind the long rack.
	Vector2(-114.49,-203.02),Vector2(-119.4,-202.93),
	Vector2(-122.99,-202.79),Vector2(-122.99,-205.85),
	Vector2(-125.45,-205.63),Vector2(-126.46,-201.76),
	Vector2(-126.72,-198.11),Vector2(-128.02,-206.05),
	# Around the low barriers, the sling load and the rear of the shed.
	Vector2(-129.67,-208.81),Vector2(-136.95,-209.06),
	Vector2(-136.99,-206.09),Vector2(-141.14,-206.06),
	Vector2(-141.38,-203.42),Vector2(-145.14,-205.86),
	Vector2(-145.12,-202.17),Vector2(-144.96,-199.7),
	Vector2(-150.6,-201.11),Vector2(-138.15,-202.99),
	Vector2(-135.43,-203.83),Vector2(-134.37,-206.12),
	Vector2(-130.31,-206.28),Vector2(-129.48,-203.52),
	Vector2(-135.42,-201.15),Vector2(-138.88,-201.21),
	Vector2(-130.99,-201.23),Vector2(-138.81,-198.85),
	Vector2(-135.42,-199.01),Vector2(-132.01,-199.54)
]
var layout=AStar3D.new()
var query=PhysicsShapeQueryParameters3D.new()
var door_code=-1
var generation=0
var last_build_us=0

func configure(g):
	query.shape=CapsuleShape3D.new()
	query.shape.radius=.392
	query.shape.height=1.721
	query.collision_mask=1
	var omit:Array[RID]=[g.pawn.get_rid()]
	query.exclude=omit

func clear(space,origin:Vector3,end:Vector3,shorten:=0.):
	var motion=(end-origin).slide(Vector3.UP)
	if motion.length()<=shorten+.01:return true
	query.transform=Transform3D(Basis.IDENTITY,Vector3(origin.x,.952,origin.z))
	query.motion=motion.limit_length(motion.length()-shorten)
	var result=space.cast_motion(query)
	return result.size()==2 and result[0]>=.9999

func signature(g):
	var code=0
	for gate in g.street.gates:
		var yaw=gate.body.rotation.y
		code=code*4+(0 if yaw<.13 else 1 if yaw<.84 else 2 if yaw<1.38 else 3)
	return code

func build(g,space):
	var start=Time.get_ticks_usec()
	if not query.shape:configure(g)
	layout.clear()
	for i in ANCHORS.size():
		var current=PLAN.ground(ANCHORS[i],.03)
		query.transform=Transform3D(Basis.IDENTITY,current+Vector3.UP*.92)
		query.motion=Vector3.ZERO
		if not space.intersect_shape(query,1).is_empty():continue
		layout.add_point(i,current)
		for j in i:
			if not layout.has_point(j):continue
			var prev=layout.get_point_position(j)
			if current.distance_squared_to(prev)>106.:continue
			if clear(space,current,prev):layout.connect_points(i,j)
	door_code=signature(g)
	generation+=1
	last_build_us=Time.get_ticks_usec()-start

func connect_endpoint(space,index,at):
	layout.add_point(index,at)
	for i in ANCHORS.size():
		if not layout.has_point(i):continue
		var corner=layout.get_point_position(i)
		if corner.distance_squared_to(at)>137.:continue
		if index==FROM:
			if clear(space,at,corner):layout.connect_points(i,index)
		elif clear(space,corner,at,.47):layout.connect_points(i,index)

func solve(g,origin:Vector3,goal:Vector3):
	var space=g.get_world_3d().direct_space_state
	if not query.shape:configure(g)
	if clear(space,origin,goal,.55):return []
	if signature(g)!=door_code:build(g,space)
	connect_endpoint(space,FROM,origin)
	connect_endpoint(space,TO,goal)
	var path=layout.get_point_path(FROM,TO)
	layout.remove_point(FROM)
	layout.remove_point(TO)
	if path.size()<3:return []
	var distance=0.
	var bends=[]
	for i in range(1,path.size()):
		distance+=path[i].distance_to(path[i-1])
		if i<path.size()-1:bends.append(path[i])
	# A faint sound by a closed door is not a licence to track a player
	# around half a block. Search locally, then give up.
	if distance>1.9*origin.distance_to(goal)+9.:return []
	return bends

func in_bounds(at:Vector3):
	return at.y<1.2 and REGION.has_point(Vector2(at.x,at.z))

func guide(actor,dt):
	if not in_bounds(actor.position) or not in_bounds(actor.last_seen):return
	actor.route_clock-=dt
	var code=signature(actor.g)
	if actor.route_clock>0. and actor.route_code==code:return
	actor.route_clock=.39
	var goal=actor.last_seen
	if actor.route_code==code and not actor.search_path.is_empty() and actor.route_target.distance_squared_to(goal)<1.69:return
	actor.route_code=code
	actor.route_target=goal
	actor.search_path=solve(actor.g,actor.position,goal)
	if not actor.search_path.is_empty():
		# Give a detour one travel budget. Never extend it each frame.
		var path_length=0.
		var prev=actor.position
		for corner in actor.search_path+[goal]:
			path_length+=prev.distance_to(corner)
			prev=corner
		actor.memory=maxf(actor.memory,path_length/maxf(.3,actor.pace_limit()*actor.travel_scale())+1.2)
