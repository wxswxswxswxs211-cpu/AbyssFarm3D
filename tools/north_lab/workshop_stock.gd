extends RefCounted
const Repair=preload("res://bay_carts.gd")
const Tables=preload("res://bay_benches.gd")
const Hardware=preload("res://bay_hardware.gd")
const PARTS=["bay_cart","bay_electric","bay_spares","bay_jib","bay_vice","bay_bench","bay_aid","bay_spanners","bay_rack","bay_cases","bay_chests","bay_barrel","bay_coils","bay_lift"]
static func provide(z,id,bake=true):
	if z.cache.has(id):return
	assert(id in PARTS)
	var model=Hardware.new() if id in ["bay_rack","bay_cases","bay_chests","bay_barrel","bay_coils","bay_lift"] else Tables.new() if id in ["bay_vice","bay_bench","bay_aid","bay_spanners"] else Repair.new()
	model.factory(z)
	model.model(id)
	model.file(z,id,bake)

static func place(parent,z,id,at,yaw=.0,batch=.0):
	provide(z,id)
	var tool=z.make_asset(id)
	tool.name=id
	parent.add_child(tool,true)
	tool.position=at
	tool.rotation.y=yaw
	var m=tool.get_node("Body")
	m.lod_bias=1.41
	m.set_instance_shader_parameter("batch_colour",batch)
	return m
