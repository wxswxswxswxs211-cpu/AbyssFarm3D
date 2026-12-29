extends SceneTree
const PLAN=preload("res://coast_plan.gd")
const Water=preload("res://launch_water.gd")
const Shape=preload("res://marina_shapes.gd")
const Stops=preload("res://coast_sites.gd")
const starts=[Vector3(5823.65,-18.,1522.23),Vector3(6483.65,-18.,-3267.2)]
class Ride:
	var curve=.0
	var slip=.0
	var locking=0.
	var sideways=0.
	var axles={"fuel_factor":.78,"bumper_y":.31,"half_width":.925,"half_length":2.13}
	var supported=false
	func support(_m,_a,_y,_p):supported=true
class Store:
	const BURN=[.00014]
	func tune(_m):return 0
class Helm extends Node3D:
	var position_m=Vector3.ZERO
	var shell={"entry":{"layout":Shape.MODELS.tender}}
	var slope=Vector2.ZERO
	var heading=-PI*.5
	var speed=3.
	var fuel=8.
	var seat=0
	var distance=0.
	var roll=.0
	var ride=Ride.new()
	var water={"stopped":false}
	var engine={"cut":false}
	var garage=Store.new()
	var encounter={"mob":[]}
	var passenger=CapsuleShape3D.new()
	var pawn=CharacterBody3D.new()
	var body=StaticBody3D.new()
	var contacts=preload("res://motor_contacts.gd").new()
	var obstacle=BoxShape3D.new()
	var shift={"daylight":1.,"snow_depth":0.}
	var identity=self
	var region=self
	func factor():return 1.
	func matrix():return Transform3D(Basis.from_euler(Vector3(slope.x,heading,slope.y)),position)
	func ground_at(x,z):return PLAN.unbuilt(x,z)
	func surf(_a,_b="",_c=false):return StandardMaterial3D.new()
	func cast(a,b,avoid):
		var ex:Array[RID]=[pawn.get_rid()]
		for item in avoid:ex.append(item.get_rid())
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,3,ex))
	func blocked(_g,shape,tr):
		var q=PhysicsShapeQueryParameters3D.new()
		q.shape=shape;q.transform=tr
		q.collision_mask=3
		q.exclude=[body.get_rid(),pawn.get_rid()]
		return not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
	func collide(parent,at,size):
		var b=StaticBody3D.new()
		b.position=at
		var c=CollisionShape3D.new()
		c.shape=BoxShape3D.new();c.shape.size=size
		b.add_child(c);parent.add_child(b)
		return b

var bad=0
var total=0
func verify(item,msg):
	total+=1
	if item:print("PASS ",msg)
	else:print("FAIL ",msg);bad+=1
func _initialize():call_deferred("run")
func run():
	var m=Helm.new()
	root.add_child(m)
	root.add_child(m.body);root.add_child(m.pawn)
	m.obstacle.size=Shape.MODELS.tender.size
	m.passenger.height=1.9;m.passenger.radius=.345
	m.contacts.wall_wait=999.
	var shape=CollisionShape3D.new();shape.shape=m.obstacle
	m.body.add_child(shape);shape.position.y=.31
	for i in [16,17]:
		var s=Stops.new()
		s.p=Stops.Props.new();root.add_child(s.p)
		s.p.position=Vector3(PLAN.SITES[i][2],-15.8,PLAN.SITES[i][3])
		s.p.setup(m);s.palette(m,i)
		s.ramp(i)
	await physics_frame
	await physics_frame
	for spawn in starts:
		m.heading=-PI*.5;m.position=spawn;m.slope=Vector2.ZERO
		m.body.transform=m.matrix()
		var bed=m.cast(spawn+Vector3.UP,spawn-Vector3.UP*4.,[m.body])
		print("Boat mooring ",spawn," seabed ",m.ground_at(spawn.x,spawn.z)," ramp ",bed.get("position"))
		verify(bed and bed.position.y< -18.7,"keel water depth")
		verify(Water.clear_bottom(m,m,m.matrix()),"prop clearance")
		verify(m.contacts.static_hit(m,m,m.matrix())==Vector3.ZERO,"floating clear")
		var dry=Water.exit_point(m,m,-1.,0,1.9)
		print("Shore point ",dry)
		verify(dry!=null and dry.y> -18.91,"wading exit")
		var moved=0
		for j in 310:
			if not Water.advance(m,m,.14):break
			moved+=1
		print("Movement ",moved," ",m.position," ",m.fuel)
		verify(moved==310 and m.ride.supported and m.fuel<8.,"open water")
		var wet=Water.exit_point(m,m,-1.,0,1.9)
		verify(wet!=null and absf(wet.y+19.09)<.001,"swimming exit")
		m.speed=-3.
		for j in 400:
			if not Water.advance(m,m,-.14):break
		print("Reverse stop ",m.position)
		verify(m.position.x>spawn.x-1.7 and m.position.x<spawn.x,"reverse motor clearance")
		m.speed=3.
		verify(Water.advance(m,m,.14),"relaunch")
		m.position=spawn+Vector3(38.,0.,.0);m.ride.curve=.12
		for j in 34:Water.advance(m,m,.14)
		verify(m.heading<-PI*.5-.15 and m.slope.y<0. and m.position.z>spawn.z,"starboard bank")
		m.ride.curve=0.
		m.position=spawn+Vector3(30.,0.,-41.);m.heading=PI*.5
		for j in 440:
			if not Water.advance(m,m,.14):break
		print("Natural shore ",m.position)
		verify(m.position.x>spawn.x-23. and m.position.x<spawn.x,"terrain stop")
	m.position=Vector3(7997.47,-18.,.0);m.heading=-PI*.5
	verify(not Water.advance(m,m,.14),"region edge")
	print("RESULT ",total," checks, ",bad," failures")
	quit(1 if bad else 0)
