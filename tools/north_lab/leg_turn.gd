extends SkeletonModifier3D

# Aiming stays on the upper body. Point the legs along the actual ground
# track so a sidestep does not play a straight-ahead run.
var angle=0.

func _process_modification():
	if absf(angle)<.001:return
	var sk=get_skeleton()
	var pivot=Basis(Vector3.UP,angle)
	for suffix in ["_l","_r"]:
		var i=sk.find_bone("thigh"+suffix)
		var tr=sk.get_bone_global_pose(i)
		tr.basis=pivot*tr.basis
		sk.set_bone_global_pose(i,tr)
