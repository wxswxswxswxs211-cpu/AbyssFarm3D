extends RefCounted
# Static base of the paper atlas. No canvas, location tracker, relief tile
# or independently refreshed street view. The stove is a live reference.
const Route=preload("res://south_chart.gd")
const North=preload("res://housing_chart.gd")
var blocks=[]
var north=[]
var freight=[]
var trees=[]
var hut_stove={"on":false}

func survey(g):
	blocks.clear();north.clear();freight.clear();trees.clear()
	hut_stove={"on":false}
	# Keep the live stove dictionary. Its position is the firebox front.
	for stove in g.life.stoves:
		if North.Hut.BOUNDS.has_point(xz(stove.p)):
			hut_stove=stove
			break
	for node in g.zone.get_children():
		if not node is Node3D:continue
		var id=String(node.get_meta("street_asset",""))
		if id.begins_with("Building") or id.begins_with("Cargo") or id.begins_with("busstop") or id=="car" or id.begins_with("car_"):
			var footprint=node.transform*g.zone.bounds(node)
			var plots=freight if node.position.z>31. else blocks
			if node.position.z < -21.:plots=north
			plots.append(Rect2(xz(footprint.position),xz(footprint.size)))
		elif id.begins_with("tree") or id.begins_with("pine"):
			trees.append(xz(node.position))

func xz(point:Vector3)->Vector2:
	return Vector2(point.x,point.z)

static func outside(p:Vector2):
	return not (Route.BOUNDS.grow(10.).has_point(p) or North.NORTH.grow(10.).has_point(p) or North.WEST.grow(10.).has_point(p))
