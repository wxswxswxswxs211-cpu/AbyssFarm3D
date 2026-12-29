extends RefCounted
# The atlas measures the route via the nearest road. No fast travel, player
# steering or path through uncharted land is inferred from the line on paper.
const PLAN=preload("res://coast_plan.gd")
const THROUGH_TOWN=[
	[[-41.55,12.15],[6.5,12.15],[32.,12.15],[41.55,12.15]],
	[[-181.5,-219.85],[6.5,-219.85],[6.5,12.15]]
]
var graph=AStar2D.new()
var ids={}
var edges=[]

func node(p:Vector2):
	if not ids.has(p):
		var id=ids.size()
		ids[p]=id
		graph.add_point(id,p)
	return ids[p]

func _init():
	for line in PLAN.LINES+THROUGH_TOWN:
		var prev=-1
		for pair in line:
			var pt=Vector2(pair[0],pair[1])
			var id=node(pt)
			if prev>=0:
				graph.connect_points(prev,id)
				edges.append([prev,id,graph.get_point_position(prev),pt])
			prev=id

func project(at:Vector2):
	var best=INF
	var found=[]
	for e in edges:
		var p=Geometry2D.get_closest_point_to_segment(at,e[2],e[3])
		var d=p.distance_squared_to(at)
		if d<best:
			found=[e,p]
			best=d
	return found

func route(at:Vector2,to:Vector2)->PackedVector2Array:
	var a=project(at)
	var b=project(to)
	if at.distance_to(a[1])>160. or to.distance_to(b[1])>160.:return PackedVector2Array()
	var start=ids.size()
	for j in 2:
		var snap=a if j==0 else b
		graph.add_point(start+j,snap[1])
		for k in 2:graph.connect_points(start+j,snap[0][k])
	if a[0]==b[0]:graph.connect_points(start,start+1)
	var path=graph.get_point_path(start,start+1)
	graph.remove_point(start)
	graph.remove_point(start+1)
	return path

static func length(path:PackedVector2Array):
	var total=0.
	for i in range(1,path.size()):total+=path[i].distance_to(path[i-1])
	return total
