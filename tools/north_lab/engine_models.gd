extends RefCounted
const Store=preload("res://service_stock.gd")
const Fitted=preload("res://motor_parts.gd")

# A wheel on the left faces outwards. All genuine parts share one
# cached mesh with the display stand and their installed counterpart.
static func piece(z,key)->MeshInstance3D:
	if key in ["motor_block","motor_rad","motor_wheel"]:
		return Fitted.model(z,["motor_block","motor_rad","motor_wheel"].find(key))
	return Store.unit(z,key)
