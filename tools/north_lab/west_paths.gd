extends RefCounted
# One shared street plan. Footprints are frozen while a cell is resident.
# Only the rectangle around a detour is rasterised. Parked traffic and
# other pedestrians are still resolved by the capsule's local sweep.
const W=preload("res://west_layout.gd")
const CELL=.5
const BIN=32.
const ENTRY=Rect2(63.89,-62.12,13.22,3.892)
const HOUSE=Rect2(61.02,-82.2,18.96,20.5)
const LEDGE=Rect2(60.77,-82.3,19.46,20.6)
var bins={}
var grid=AStarGrid2D.new()
var ready=false
var plans=0
var builds=0
var stamp=-1
var budget=0

func index_rect(rect):
	var a=Vector2i((rect.position/BIN).floor())
	var b=Vector2i((rect.end/BIN).floor())
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var k=Vector2i(x,z)
			if not bins.has(k):bins[k]=[]
			bins[k].append(rect)

func obstacles(root,hall=false,shop_floor=null):
	for body in root.find_children("*","StaticBody3D",true,false):
		if body.has_meta("stairs") or not body.collision_layer&1:continue
		for id in body.get_shape_owners():
			if body.is_shape_owner_disabled(id):continue
			var pose=body.global_transform*body.shape_owner_get_transform(id)
			pose.origin-=W.A
			for i in body.shape_owner_get_shape_count(id):
				var s=body.shape_owner_get_shape(id,i)
				var size
				if s is BoxShape3D:size=s.size
				elif s is CylinderShape3D or s is CapsuleShape3D:size=Vector3(s.radius*2.,s.height,s.radius*2.)
				else:continue
				var box=pose*AABB(-size*.5,size)
				var mid=Vector2(pose.origin.x,pose.origin.z)
				var ground=1.036 if hall and LEDGE.has_point(mid) else W.elevation(mid)
				if shop_floor!=null:ground=shop_floor
				if box.end.y<=ground+.1 or box.position.y>ground+1.56:continue
				index_rect(Rect2(box.position.x,box.position.z,box.size.x,box.size.z).grow(.483))

func build(g):
	var city=g.region.west
	# Shop walls, shelving and counters belong in the raster, not the
	# entire plot. Sample heights against the raised floor on slopes.
	var enterable={}
	var v=W.neighbourhood
	var ward=g.region.boroughs.places.get(v.index)
	if ward:
		for lot in v.stores:
			if ward.rooms.has(lot.type):
				enterable[lot.rect]=true
				obstacles(ward.rooms[lot.type],false,lot.floor-W.A.y)
	for r in W.pads:
		if not enterable.has(r):index_rect(r.grow(.517))
	for forrest in [W.trees,W.poles]:
		for row in forrest:index_rect(Rect2(row[0],Vector2.ZERO).grow(.703 if forrest==W.trees else .533))
	obstacles(city.hall.p,true)
	# Keep feet on the steps. The approach to either side of the
	# portico is a metre below the landing.
	index_rect(Rect2(60.31,-82.78,20.38,1.063))
	for x in [60.32,79.42]:index_rect(Rect2(x,-82.67,1.245,21.406))
	for x in [60.32,76.82]:index_rect(Rect2(x,-62.309,3.925,1.052))
	for i in [1,2]:
		if g.region.ash.districts.has(i):obstacles(g.region.ash.districts[i].root)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	ready=true;builds+=1

func draw(dest):
	grid.region=dest
	grid.update()
	# Same start and end can be requested after local avoidance.
	grid.fill_solid_region(dest,false)
	var a=Vector2i((Vector2(dest.position)*CELL/BIN).floor())
	var b=Vector2i((Vector2(dest.end)*CELL/BIN).floor())
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			for box in bins.get(Vector2i(x,z),[]):
				var lo=Vector2i((box.position/CELL).ceil())
				var hi=Vector2i((box.end/CELL).floor())
				var rect=Rect2i(lo,hi-lo+Vector2i.ONE).intersection(dest)
				if rect.has_area():grid.fill_solid_region(rect,true)

func edge(source,goal):
	if not grid.is_point_solid(source):return source
	var best=INF
	var result=source
	for x in range(-4,5):
		for z in range(-4,5):
			var cell=source+Vector2i(x,z)
			var score=source.distance_squared_to(cell)+.001*cell.distance_to(goal)
			if score<best and not grid.is_point_solid(cell):
				best=score;result=cell
	return result

func clear(a,b):
	var delta=b-a
	var steps=maxi(absi(delta.x),absi(delta.y))*2
	var prev=a
	for i in range(1,steps+1):
		var q=Vector2i(Vector2(a).lerp(Vector2(b),float(i)/steps).round())
		if prev==q:continue
		if grid.is_point_solid(q):return false
		if prev.x!=q.x and prev.y!=q.y and (grid.is_point_solid(Vector2i(prev.x,q.y)) or grid.is_point_solid(Vector2i(q.x,prev.y))):return false
		prev=q
	return true

func waypoint(cell):
	var q=Vector2(cell)*CELL
	for lot in W.neighbourhood.stores:
		if lot.rect.has_point(q):return W.A+Vector3(q.x,lot.floor-W.A.y,q.y)
	return W.A+Vector3(q.x,1.036 if HOUSE.has_point(q) else W.elevation(q),q.y)

func path(g,origin,target):
	var now=Engine.get_physics_frames()
	if now!=stamp:stamp=now;budget=0
	if budget>=2:return null
	budget+=1
	if not ready:build(g)
	plans+=1
	var a=Vector2i((W.here(origin)/CELL).round())
	var b=Vector2i((W.here(target)/CELL).round())
	if a.distance_squared_to(b)>211600.:return []
	for margin in [14,66]:
		draw(Rect2i(a.min(b),abs(b-a)+Vector2i.ONE).grow(margin))
		var start=edge(a,b)
		var end=edge(b,a)
		if grid.is_point_solid(start) or grid.is_point_solid(end):return []
		if clear(start,end) and a==start and b==end:return []
		var course=grid.get_id_path(start,end)
		if course.is_empty():continue
		var result=[]
		var j=0
		if start!=a:result.append(waypoint(start))
		while j<course.size()-1:
			var k=j+1
			while k+1<course.size() and clear(course[j],course[k+1]):k+=1
			if k<course.size()-1 or end!=b:result.append(waypoint(course[k]))
			j=k
		return result
	return []
