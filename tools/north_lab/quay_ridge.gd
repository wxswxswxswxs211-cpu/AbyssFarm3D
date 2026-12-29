extends RefCounted
# Forest margin south of the hospital road. Detail changes the undergrowth,
# never the seed, skyline, clearings or location of a trunk.
const Land=preload("res://coast_plan.gd")
const Map=preload("res://port_layout.gd")
const Props=preload("res://coast_props.gd")
const AREA=Rect2(5030.,1584.,592.,214.)
const VIEW=Vector2(602.6,188.)
static var groves={}

# The worn path is painted in coast_ground.gdshader, over the actual slopes.
static func path_x(z:float)->float:
	var t=z-84.
	return 578.+8.*sin(t*.062)+.224*t

static func clearance(world:Vector2)->bool:
	var pt=world-Map.CENTER
	if pt.y<83. or pt.y>201.:return false
	if absf(pt.x-path_x(pt.y))<3.1:return true
	if (pt-VIEW).length_squared()<100.:return true
	# Frame the port and the hospital from the hill. The clumps either
	# side of the clearing should not obscure the view below the crest.
	return pt.y<188. and absf(pt.x-VIEW.x)<5.+.39*(188.-pt.y)

static func touches(cell:Vector2i)->bool:
	return AREA.intersects(Rect2(Vector2(cell*Land.CELL),Vector2.ONE*Land.CELL))

static func positions(cell:Vector2i):
	if groves.has(cell):return groves[cell]
	var list=[]
	if not touches(cell):return list
	var origin=Vector2(cell*Land.CELL)
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(cell.x,cell.y,77333))
	var shape=FastNoiseLite.new()
	shape.seed=336027
	shape.frequency=.016
	shape.fractal_octaves=2
	var stride=Land.CELL/32.
	for z in 32:
		for x in 32:
			var pt=origin+(Vector2(x,z)+Vector2(rng.randf_range(.14,.86),rng.randf_range(.14,.86)))*stride
			if not AREA.has_point(pt) or clearance(pt) or Land.clear_land(pt.x,pt.y):continue
			var margin=minf(minf(pt.x-AREA.position.x,AREA.end.x-pt.x),minf(pt.y-AREA.position.y,AREA.end.y-pt.y))
			var f=shape.get_noise_2d(pt.x,pt.y)
			var canopy=smoothstep(-.37,.37,f+.09)*smoothstep(.0,34.,margin)
			if rng.randf()>.08+.87*canopy:continue
			var pine=rng.randf()<.33+canopy*.62
			var h=(9.4+canopy*8.5 if pine else 8.+canopy*4.5)*rng.randf_range(.67,1.27)
			list.append([pt,pine,h,rng.randf_range(0.,TAU)])
	list.make_read_only()
	groves[cell]=list
	return list

static func blocked(pt:Vector2,pad:float)->bool:
	if not AREA.grow(pad).has_point(pt):return false
	var radius2=(pad+.205)*(pad+.205)
	for y in range(floori((pt.y-pad-.21)/Land.CELL),floori((pt.y+pad+.21)/Land.CELL)+1):
		for x in range(floori((pt.x-pad-.21)/Land.CELL),floori((pt.x+pad+.21)/Land.CELL)+1):
			for row in positions(Vector2i(x,y)):
				if pt.distance_squared_to(row[0])<radius2:return true
	return false

static func add(grove,ground,origin:Vector2,cell,detail,trees,crowns,wood,brush,stones,grass):
	# Filter the existing rolls afterwards to avoid changing the random
	# sequence and displacing old trees outside this corridor.
	for poses in [trees,wood,crowns]:
		for i in range(poses.size()-1,-1,-1):
			var at=poses[i].origin
			if clearance(origin+Vector2(at.x,at.z)):poses.remove_at(i)
	for row in positions(cell):
		var pt=row[0]
		var h=ground.ground_at(pt.x,pt.y)
		if h<Land.SEA+1.:continue
		var point=Vector3(pt.x-origin.x,h-.046*row[2],pt.y-origin.y)
		grove.add_pose(trees if row[1] else crowns,point,row[3],row[2])
		if detail or not row[1]:grove.add_pose(wood,point,row[3],row[2]*(.71 if row[1] else 1.))
		if not detail:continue
		var a=row[3]
		for k in 3:
			var offset=Vector2.from_angle(a+k*2.39)*(.76+.48*k)
			var p=pt+offset
			var at=Vector3(p.x-origin.x,ground.ground_at(p.x,p.y)-.106,p.y-origin.y)
			if k==0 and a<2.:grove.add_pose(brush,at,a,.86+.45*a)
			elif k==1 and a>4.3:grove.add_pose(stones,at-Vector3.UP*.144,a,.49+.27*sin(a*9.))
			else:grove.add_pose(grass,at,a+k,1.03+.29*sin(a))
	if not detail:return
	# Leave a low meadow below the viewpoint. Loose clumps grow across the
	# open slope without adding collision or changing the tree seed.
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(cell.x,cell.y,17947))
	for j in 180:
		var p=Map.CENTER+Vector2(rng.randf_range(558.,648.),rng.randf_range(87.,185.))
		if Land.cell_at(p.x,p.y)!=cell or not clearance(p):continue
		for k in 6:
			var yaw=rng.randf_range(0.,TAU)
			var q=p+Vector2.from_angle(yaw)*rng.randf_range(.16,3.25)
			var local=q-Map.CENTER
			if absf(local.x-path_x(local.y))<2.46:continue
			var foot=Vector3(q.x-origin.x,ground.ground_at(q.x,q.y),q.y-origin.y)
			if k==0 and yaw<1.7:
				grove.add_pose(stones,foot-Vector3.UP*.24,yaw,.72+.26*yaw)
			elif k<2:
				grove.add_pose(brush,foot-Vector3.UP*.134,yaw,rng.randf_range(.8,1.68))
			else:
				grove.add_pose(grass,foot-Vector3.UP*.104,yaw,rng.randf_range(.82,1.36))
	# Scatter granite and tufts along the worn edges, not on the walking line.
	for z in range(88,188,3):
		for s in [-1.,1.]:
			var p=Map.CENTER+Vector2(path_x(z)+s*(1.96+.54*sin(z*1.07)),z)
			if Land.cell_at(p.x,p.y)!=cell:continue
			var at=Vector3(p.x-origin.x,ground.ground_at(p.x,p.y)-.088,p.y-origin.y)
			grove.add_pose(grass,at,z,.93+.22*s)
			if z%2==0:grove.add_pose(stones,at,z,.26+.114*s)

static func markers(g,parent,cell):
	var origin=Vector2(cell*Land.CELL)
	var ridge=Props.new()
	parent.add_child(ridge)
	ridge.name="RidgeTrail"
	ridge.setup(g.zone)
	var timber=g.zone.surf("76624c","wood")
	var paint=g.zone.surf("306158","steel")
	var ivory=g.zone.surf("d4c59f","plaster")
	var rust=g.zone.surf("af542f","steel")
	for i in 6:
		var z=86.+19.73*i
		var p=Map.CENTER+Vector2(path_x(z)-2.1,z)
		if Land.cell_at(p.x,p.y)!=cell:continue
		var root=Vector3(p.x-origin.x,g.region.ground_at(p.x,p.y),p.y-origin.y)
		ridge.box(root+Vector3.UP*.46,Vector3(.116,1.27,.116),timber)
		ridge.box(root+Vector3.UP*.97,Vector3(.128,.19,.128),ivory)
		ridge.box(root+Vector3.UP*.97,Vector3(.13,.086,.13),rust)
		if i in [0,5]:
			ridge.box(root+Vector3.UP*1.35,Vector3(.122,.884,.122),timber)
			ridge.box(root+Vector3.UP*1.51,Vector3(1.96,.453,.083),paint)
			ridge.sign_text("ВИДОВАЯ  110 м" if i==0 else "ЗАЛИВ",root+Vector3(0.,1.51,-.084),.219,"f3dfb8",PI)
			ridge.sign_text("ПОРТОВАЯ",root+Vector3(0.,1.51,.084),.22)
	ridge.finish()
	ridge.set_process(false)
