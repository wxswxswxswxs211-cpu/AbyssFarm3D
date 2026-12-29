extends RefCounted
const Stock=preload("res://service_fittings.gd")
const Motors=preload("res://service_drive.gd")
const DRIVES=["motor_block","v6","v8","v12"]
const PARTS=["jug_1","jug_2","motor_block","motor_rad","motor_wheel","v6","v8","v12","carrier","battery","reservoir","plugs","hoses"]

static func provide(z,id,bake=true):
	if z.cache.has(id):return
	var maker=Motors.new() if id in DRIVES else Stock.new()
	maker.metalwork(z)
	maker.model(id)
	maker.file(z,id,bake)

static func sample(z,id):
	provide(z,id)
	return z.make_asset(id)

static func unit(z,id)->MeshInstance3D:
	var root=sample(z,id)
	var m=root.get_node("Body")
	root.remove_child(m)
	m.name="Service_"+id
	root.free()
	return m
