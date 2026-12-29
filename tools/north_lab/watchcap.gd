extends RefCounted
const HairStyles=preload("res://hair_styles.gd")
# The two worn patterns are in bind space, independent of the folded
# pickup. Keep the pose in the socket, without rescaling its knit loops.
var origin:Vector3
var size:Vector3

func attach(g,index):
	var rest=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
	var box=g.zone.bounds(g.cap)
	origin=Vector3(box.get_center().x,box.position.y,box.get_center().z)
	size=box.size
	g.cap.transform=rest.affine_inverse()
	# Centre each optional hairstyle on the same skull, inside the growth rig.
	var inside=g.looks.under
	inside.position=inside.basis*(-rest.origin)
	g.looks.hem.position=inside.position
	inside.set_blend_shape_value(0,float(index))
	var second=g.identity.portrait_key()==1
	HairStyles.fit_scalp(inside,bool(index),second)
	for part in g.looks.hair.get_children():
		part.position=-rest.origin
		part.set_blend_shape_value(0,float(index))
		HairStyles.fit_scalp(part,bool(index),second)
