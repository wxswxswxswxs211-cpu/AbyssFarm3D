extends RefCounted
# Instantiated on the main thread. The worker holds only read-only
# references to height samples, static planning data and the noise field.
const Beds=preload("res://meadow_beds.gd")
const Land=preload("res://coast_plan.gd")
const Ridge=preload("res://quay_ridge.gd")
const GRID=20.
const MEADOW=0
const REED=1
const HEATH=2
const SURGE=3

var key:Vector2i
var fields={}
var contours={}
var shade:FastNoiseLite
var task=-1
var rows=PackedFloat32Array()
var low=PackedFloat32Array()
var mask=PackedByteArray()
var district

func _init(region,address:Vector2i,distribution:FastNoiseLite):
	key=address
	shade=distribution
	if Beds.sector(key)==Beds.YARD:mask=region.herbs.courts
	else:
		for scene in region.boroughs.places.values():
			if scene.beds.meets(Vector2(key)*GRID,GRID):
				district=scene.beds;break
	for x in [-1.,GRID+1.]:
		for z in [-1.,GRID+1.]:
			var tile=Land.cell_at(key.x*GRID+x,key.y*GRID+z)
			if region.cells.has(tile):
				fields[tile]=region.cells[tile].heights
				var ridge=region.cells[tile].get("ridge")
				if ridge:contours[tile]=ridge
			else:fields[tile]=PackedFloat32Array()

func ground_at(x:float,z:float)->float:
	var tile=Land.cell_at(x,z)
	if contours.has(tile) and contours[tile].area.has_point(Vector2(x,z)):return contours[tile].floor_at(x,z)
	var v:PackedFloat32Array=fields[tile]
	if v.is_empty():return Land.height(x,z)
	return Land.plane(v,tile,x,z)

static func sheltered(p:Vector2,extent:float):
	for plot in Land.plots.get(Land.cell_at(p.x,p.y),[]):
		var edge=(p-plot[0]).abs()-plot[1]
		if maxf(edge.x,edge.y)< -extent:return true
	return false

static func packed(field:Array)->PackedFloat32Array:
	# MultiMesh stores three rows of the 3x4 transform and custom RGBA.
	# Assemble these rows in the survey so loading a tile only needs one
	# upload per layer, even for a quick change of direction on the road.
	var v=PackedFloat32Array()
	v.resize(field.size()*16)
	var k=0
	for entry in field:
		var m:Transform3D=entry[0]
		var s:Color=entry[1]
		var b=m.basis
		v[k]=b.x.x;v[k+1]=b.y.x;v[k+2]=b.z.x;v[k+3]=m.origin.x
		v[k+4]=b.x.y;v[k+5]=b.y.y;v[k+6]=b.z.y;v[k+7]=m.origin.y
		v[k+8]=b.x.z;v[k+9]=b.y.z;v[k+10]=b.z.z;v[k+11]=m.origin.z
		v[k+12]=s.r;v[k+13]=s.g;v[k+14]=s.b;v[k+15]=s.a
		k+=16
	return v

func run():
	rows=packed(scatter())
	low=packed(Beds.plant(self,mask))

func start():
	task=WorkerThreadPool.add_task(run,false,"North low plants")

func done()->bool:
	return WorkerThreadPool.is_task_completed(task)

func finish()->PackedFloat32Array:
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	return rows

static func excluded(world:Vector2)->bool:
	# Room floors, fuel stops, harbour work surfaces, the original street,
	# the hospital trail and the first open metre beyond either hard shoulder.
	if world.x> -308. and world.x<136. and world.y> -355. and world.y<301.:return true
	if Land.ROCK.reserve(world.x,world.y):return true
	if Land.PORT.clear(world.x,world.y):return true
	if Land.FLOW.AREA.has_point(world) and Land.FLOW.margin(world.x,world.y)<6.2:return true
	if Land.FLOW.RIDGE.BOUNDS.has_point(world):
		var a=world-Land.FLOW.RIDGE.EAST
		if Land.FLOW.RIDGE.SHELF.has_point(a) or Land.FLOW.RIDGE.path(a).x<1.28:return true
	if Ridge.AREA.has_point(world) and Ridge.clearance(world):return true
	if Land.road_sample(world).x<5.97:return true
	# Leave room for the wind bend of the tallest seed heads on the toe.
	if Land.RAIL.locate(world).x<2.396:return true
	for plot in Land.plots.get(Land.cell_at(world.x,world.y),[]):
		var edge=(world-plot[0]).abs()-plot[1]
		if maxf(edge.x,edge.y)<2.4:return true
	return false

func scatter()->Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(key.x,key.y,374842))
	var start=Vector2(key)*GRID
	var field=[]
	# A block in the home street has bespoke plants and clearance.
	if start.x>=-305. and start.x+GRID<134. and start.y>=-353. and start.y+GRID<299.:return field
	for i in 186:
		var center=start+Vector2(rng.randf(),rng.randf())*GRID
		var cut=district.cut(center) if district else 0
		if not cut and excluded(center):continue
		if cut and cut<district.VERGE:continue
		var hill=ground_at(center.x,center.y)
		if hill>399. or hill<Land.SEA+.37:continue
		var alpine=smoothstep(228.,381.,hill)
		var grassland=shade.get_noise_2dv(center)
		var warmth=shade.get_noise_2dv(center*.18+Vector2(137.,-57.))
		var border=clampf(.621+grassland*.91+warmth*.274,.031,1.)
		if cut==2:border*=.425
		if rng.randf()>border*(1.-alpine*.69):continue
		var toward=Land.road_sample(center).x
		var habitat=MEADOW
		if hill<Land.SEA+1.93:habitat=SURGE
		elif hill>238. or grassland>.26 and warmth<.071:habitat=HEATH
		elif (toward<9.7 or warmth>.2) and grassland>-.16:habitat=REED
		var height=clampf(.741+.741*grassland+.42*warmth,.54,1.47)
		height*=[1.,1.3,.754,1.16][habitat]*(1.-.31*alpine)
		if cut==2:height*=.643
		var color=clampf(.49+.51*warmth+.391*grassland,.0,1.)
		var heading=rng.randf_range(-PI,PI)
		var n=rng.randi_range(2,6)
		for j in n:
			var angle=heading+2.4*j
			var w=center+Vector2.from_angle(angle)*rng.randf_range(.036,.73)
			if cut:
				if district.cut(w)!=cut:continue
			elif excluded(w):continue
			var foot=ground_at(w.x,w.y)
			if foot<Land.SEA+.263 or foot>400. or absf(foot-hill)>.268:continue
			var size=Vector3(rng.randf_range(.97,1.72),height*rng.randf_range(.71,1.42),rng.randf_range(.79,1.43))
			var pose=Transform3D(Basis(Vector3.UP,angle).scaled_local(size),Vector3(w.x-start.x,foot-.046,w.y-start.y))
			var tint=Color(color,rng.randf(),rng.randf(),float(habitat)/3.)
			field.append([pose,tint])
	return field
