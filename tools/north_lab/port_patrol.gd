extends "res://infected.gd"

# Six occupants and seven patrols along the avenue. Heights and route
# points are local to the quay, not to the street scene at world Y = 0.
const MarketWalk=preload("res://market_walk.gd")
const MAP=preload("res://port_layout.gd")
const CENTRE=MAP.ORIGIN
const GUN_RANGE=43.
# Kind and two ends of an idle beat, in local X/Z metres.
const WATCH={
	"port_clinic":[0,Vector2(66.,-27.7),Vector2(66.,-24.3)],
	"port_grocery":[3,Vector2(123.,-26.9),Vector2(123.,-24.)],
	"port_ambulance":[3,Vector2(53.,-13.),Vector2(76.,-13.)],
	"port_crossing":[1,Vector2(93.,-2.),Vector2(97.,2.)],
	"port_market":[0,Vector2(138.,-12.),Vector2(112.,-12.)],
	"port_police":[1,Vector2(-48.,28.6),Vector2(-48.,24.8)],
	"port_fire":[2,Vector2(-91.5,29.),Vector2(-91.5,25.)],
	"port_flat":[0,Vector2(51.,31.2),Vector2(51.,27.1)],
	"port_bus":[3,Vector2(-80.,7.5),Vector2(-57.,7.5)],
	"port_duty":[0,Vector2(-51.,16.),Vector2(-29.,16.)],
	"port_court":[1,Vector2(46.,10.),Vector2(67.,10.)],
	"port_ward":[0,Vector2(364.,-30.6),Vector2(364.,-27.4)],
	"port_triage":[1,Vector2(353.,-14.),Vector2(374.,-14.)]
}
var station=""
var limits=[]
var corner=1
var pause=.44
var sound=Vector3.ZERO

static func world(p:Vector2):
	return CENTRE+Vector3(p.x,.028,p.y)

static func sync(e):
	var g=e.g
	var p=g.pawn.position
	# Never retain a live body over an unloaded terrain tile. Snapshot only
	# persistent states, not footsteps, chase memory or a moving target.
	var remote=p.distance_squared_to(CENTRE+Vector3.RIGHT*22.)>220.*220.
	var wing=p.distance_squared_to(CENTRE+MAP.DOORS[MAP.HOSPITAL])<=105.*105.
	if not is_instance_valid(g.region.port.root) or (remote and not wing):
		for id in WATCH:
			if not e.outposts.has(id):continue
			if is_instance_valid(g.region.port.root) and e.retain(e.outposts[id]):continue
			e.archive(id)
		return
	for id in WATCH:
		if id in e.outposts:continue
		var spec=WATCH[id]
		var at=world(spec[1])
		if p.distance_squared_to(at)>96.*96.:continue
		# A player loading on the usual spawn point shouldn't block the
		# door or be attacked by a newly spawned overlapping actor.
		var alternate=p.distance_squared_to(at)<3.5*3.5
		if alternate:at=world(spec[2])
		if p.distance_squared_to(at)<2.1*2.1 or e.blocks.guarded(g,at):continue
		var z=e.spawn(spec[0],at,e.PORT)
		z.station=id
		z.corner=0 if alternate else 1
		var f=world(spec[z.corner+1])-at
		z.rotation.y=atan2(-f.x,-f.z)
		e.outposts[id]=z
		e.register(z,id)
		if e.saved.get("roam",{}).has(id):e.restore_row(z,e.saved.roam[id])

func can_follow(point:Vector3)->bool:
	return absf(point.y-CENTRE.y)<1.8

func investigate(point:Vector3):
	if hp<=0 or not can_follow(point):return
	# A burst from one place is one destination. Keep the final reachable
	# point at a closed door, and let guide() react to a real door change.
	if not tracking and state=="chase" and route_code!=-1 and memory>0. and sound.distance_squared_to(point)<.16:
		memory=maxf(memory,5.)
		return
	route_code=-1
	super.investigate(point)

func can_shortcut(point):
	# Do not discard the last turn of a delivery route when the target
	# comes into view over a counter. Include the final 76 cm in the
	# sweep. line() already excludes the target's own collider.
	var row=g.region.port.market
	if MarketWalk.close_by(row.local(position),row.local(point)):
		return line(g.get_world_3d().direct_space_state,position,point)
	return super.can_shortcut(point)

func notice(point):
	if not can_follow(point):return
	if state=="idle":route_code=-1
	sound=point
	super.notice(point)

# Return the centre of a door approach in world metres, including the
# reversed orientation of the south side of the avenue.
static func apron(i:int,x:float,z:float):
	return CENTRE+MAP.local_to_port(i,Vector3(x,.028,z))

func open(i:int):
	var port=g.region.port
	# A requested opening may still be blocked by a body.
	return port.opened[i] and port.angles[i]>=1.12

func raised():
	return g.region.port.gate_height>=2.

func approach(room:int,endpoint:Vector3):
	if room==MAP.FIRE and raised():
		if not open(room) or MAP.port_to_local(room,endpoint-CENTRE).x>3.6:
			return MAP.GARAGE_X
	return .085

# Short, preselected detours around the bus shelter, tree line, planters,
# waiting benches and the open bay. Test actual physical clearance, including
# the racks and the timber poles, only if a straight walk is obstructed.
const BENDS=[
	Vector2(-99.,7.7),Vector2(-98.,17.),Vector2(-91.5,8.),Vector2(-91.5,17.),
	Vector2(-84.,8.),Vector2(-84.,17.),Vector2(-76.,7.6),Vector2(-76.,16.),
	Vector2(-72.,9.),Vector2(-72.,15.),Vector2(-65.,9.),Vector2(-65.,15.),
	Vector2(-60.,9.),Vector2(-60.,14.8),Vector2(-57.4,8.),Vector2(-54.,12.),
	Vector2(-48.,7.7),Vector2(-48.,16.),Vector2(-37.,7.6),Vector2(-37.,17.),
	Vector2(38.,11.),Vector2(38.,17.),Vector2(47.,11.),Vector2(47.,17.),
	Vector2(51.,7.7),Vector2(51.,19.),Vector2(61.,10.),Vector2(61.,18.),
	Vector2(48.,-11.),Vector2(57.,-14.),Vector2(66.,-13.),Vector2(73.,-14.),
	Vector2(80.,-12.),Vector2(90.,-14.),Vector2(98.,-14.),Vector2(106.,-12.),
	Vector2(116.,-14.),Vector2(123.,-13.),Vector2(130.,-14.),Vector2(140.,-12.),
	Vector2(358.,-17.),Vector2(364.,-18.),Vector2(370.,-17.),Vector2(364.,-21.)
]
var probe:PhysicsShapeQueryParameters3D

func line(space,a:Vector3,b:Vector3):
	if not probe:
		probe=PhysicsShapeQueryParameters3D.new()
		probe.shape=CapsuleShape3D.new()
		probe.shape.radius=.4;probe.shape.height=1.73
		probe.collision_mask=1
		probe.exclude=[g.pawn.get_rid()]
	probe.transform=Transform3D(Basis.IDENTITY,Vector3(a.x,CENTRE.y+.96,a.z))
	probe.motion=(b-a).slide(Vector3.UP)
	return space.cast_motion(probe)[0]>=.9999

func sidewalk(a:Vector3,b:Vector3,ward:=false):
	var space=g.get_world_3d().direct_space_state
	if line(space,a,b):return
	var row=g.region.port.market
	if not ward and MarketWalk.close_by(row.local(a),row.local(b)) and MarketWalk.route(self,space,a,b,row.door_code()):return
	var graph=AStar3D.new()
	var points=[a,b]
	if ward:
		# The foot of each bed row leads to the central aisle. No shortcut
		# through privacy curtains or the back of a reception desk.
		for z in [-2.6,-6.45,-10.97,-17.21,-21.9]:
			points.append(apron(MAP.HOSPITAL,0.,z))
			for s in [-1.,1.]:
				points.append(apron(MAP.HOSPITAL,5.76*s,z))
				if z< -8.:points.append(apron(MAP.HOSPITAL,12.04*s,z))
	else:
		for bend in BENDS:
			var p=world(bend)
			if Geometry3D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)>121.:continue
			points.append(p)
	for i in points.size():
		graph.add_point(i,points[i])
		for j in i:
			if j>1 and points[j].distance_squared_to(points[i])>256.:continue
			if line(space,points[j],points[i]):graph.connect_points(i,j)
	var path=graph.get_point_path(0,1)
	for i in range(1,path.size()-1):search_path.append(path[i])

# The firehouse wall divides the lobby and engine bay. The connecting
# passage lies eight metres behind the two doors.
func aisle(room:int,a:Vector3,b:Vector3):
	if room==MAP.HOSPITAL:
		sidewalk(a,b,true)
		return
	if room!=MAP.FIRE:return
	var left=MAP.port_to_local(room,a-CENTRE).x<3.6
	if left==(MAP.port_to_local(room,b-CENTRE).x<3.6):return
	var lobby=apron(room,.085,-8.)
	var bay=apron(room,MAP.GARAGE_X,-8.)
	search_path.append_array([lobby,bay] if left else [bay,lobby])

func plan(goal:Vector3):
	var here=MAP.indoor(position)
	var there=MAP.indoor(goal)
	var code=(here+1)*8+there+1
	for i in [here,there]:
		code=code*2+int(i>=0 and open(i))
	code=code*2+int(raised())
	code=code*32
	if absf(goal.x-CENTRE.x-94.)<82. or absf(position.x-CENTRE.x-94.)<82.:
		code+=g.region.port.market.door_code()
	if route_code==code and route_target.distance_squared_to(goal)<1.69:return
	route_code=code
	route_target=goal
	last_seen=goal
	search_path.clear()
	if here==there:
		# Let the whole torso clear the sill before turning to a side.
		var start=position
		for i in MAP.DOORS.size():
			var local=MAP.port_to_local(i,position-CENTRE)
			if absf(local.z)<.65 and absf(local.x)<.81 and absf(goal.z-position.z)>1.:
				start=apron(i,.085,-.81 if here>=0 else .81)
				search_path.append(start)
				break
		if here<0:sidewalk(start,goal)
		else:aisle(here,start,goal)
		return
	var street=position
	if here>=0:
		var x=approach(here,position)
		var lobby=apron(here,x,-2.05)
		aisle(here,position,lobby)
		if not open(here) and x!=MAP.GARAGE_X:
			last_seen=lobby
			return
		if absf(position.x-lobby.x)>.28 or MAP.port_to_local(here,position-CENTRE).z< -2.2:
			search_path.append(lobby)
		street=apron(here,x,1.58)
		search_path.append(street)
	if there<0:
		sidewalk(street,goal)
		return
	var x=approach(there,goal)
	var porch=apron(there,x,1.58)
	if absf(street.x-porch.x)>.28 or MAP.port_to_local(there,street-CENTRE).z>2.2:
		sidewalk(street,porch)
		search_path.append(porch)
	if not open(there) and x!=MAP.GARAGE_X:
		last_seen=porch
		return
	var lobby=apron(there,x,-2.05)
	search_path.append(lobby)
	aisle(there,lobby,goal)

func steer(toward,dt):
	# A pre-checked bend may be closer than the normal free-roam probe.
	# Stop looking past it into the end of an open door or a cash desk.
	if search_path and MarketWalk.CITY.has_point(g.region.port.market.local(position)):
		var from=global_transform
		from.origin.y+=.055
		var step=minf(.36,position.distance_to(search_path[0]))
		if not test_move(from,toward*step):
			path_age=.0
			sidestep=.0
			return toward
	return super.steer(toward,dt)

func guide(_dt:float):
	var old_code=route_code
	plan(sound)
	if old_code==route_code:return
	# Budget one detour as the door changes. A closed door does not grant
	# knowledge of a target that has since moved out of sight.
	var from=position
	var distance=0.
	for waypoint in search_path+[last_seen]:
		distance+=from.distance_to(waypoint)
		from=waypoint
	memory=maxf(memory,distance/(pace_limit()*travel_scale())+1.8)

func enter(next):
	if next=="idle" and state!="idle":pause=1.74
	super.enter(next)

func idle_step(dt:float)->Vector3:
	if pause>0.:
		pause-=dt
		return Vector3.ZERO
	var home_end=limits[corner] if limits else world(WATCH[station][corner+1])
	plan(home_end)
	while not search_path.is_empty() and (search_path[0]-position).slide(Vector3.UP).length()<.2:
		search_path.pop_front()
	var goal=last_seen if search_path.is_empty() else search_path[0]
	var delta=(goal-position).slide(Vector3.UP)
	if delta.length()<.18:
		if goal==home_end:
			corner=1-corner
			route_code=-1
			pause=1.32 if not corner else .74
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.41 if low or leg else .81)*maxf(0.,(-basis.z).dot(dir))
