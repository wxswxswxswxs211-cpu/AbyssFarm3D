extends RefCounted

# The planner's immutable roads and noise are initialized before the first
# request. Only the worker touches samples until wait_for_task_completion.
# No scene nodes, physics or rendering objects leave the main thread.
const PLAN=preload("res://coast_plan.gd")
var key:Vector2i
var width:int
var step:float
var samples=PackedFloat32Array()
var normals=PackedVector3Array()
const Ridge=preload("res://ridge_cell.gd")
var ridge
var task=-1

func _init(cell:Vector2i,points:int,spacing:float):
	key=cell
	width=points
	step=spacing

func compute():
	var points=PackedFloat32Array()
	points.resize(width*width)
	var start=key*PLAN.CELL
	for z in width:
		var pz=start.y+z*step
		for x in width:points[z*width+x]=PLAN.height(start.x+x*step,pz)
	# The two samples outside a shared edge come from the same immutable
	# terrain field as its neighbour, regardless of worker completion order.
	normals.resize(points.size())
	for z in width:
		var world_z=start.y+z*step
		for x in width:
			var world_x=start.x+x*step
			var i=z*width+x
			var west=points[i-1] if x else PLAN.height(world_x-step,world_z)
			var east=points[i+1] if x+1<width else PLAN.height(world_x+step,world_z)
			var north=points[i-width] if z else PLAN.height(world_x,world_z-step)
			var south=points[i+width] if z+1<width else PLAN.height(world_x,world_z+step)
			normals[i]=Vector3(west-east,step*2.,north-south).normalized()
	samples=points
	var sector=Rect2(Vector2(start),Vector2.ONE*PLAN.CELL)
	if PLAN.FLOW.RIDGE.BOUNDS.intersects(sector):
		ridge=Ridge.new()
		ridge.measure(sector,points,key,normals)

func start():
	task=WorkerThreadPool.add_task(compute,false,"North coast elevations")

func done()->bool:
	return WorkerThreadPool.is_task_completed(task)

func finish()->PackedFloat32Array:
	WorkerThreadPool.wait_for_task_completion(task)
	task=-1
	return samples
