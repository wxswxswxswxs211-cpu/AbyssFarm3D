extends SkeletonModifier3D

# The imports have a 1.790 m crown in bind pose. Change joint spacing in
# the animated local axes, before weapon IK. The original inverse binds
# distribute the offsets through the existing skin and twist weights.
@export var centimetres:int=179
var chain={}
var pelvis=-1

func setup(sk):
	pelvis=sk.find_bone("pelvis")
	# Total growth: 58% below the pelvis, 42% along the spine and neck.
	for part in ["spine_01","spine_02","spine_03","neck_01"]:
		segment(sk,part,{"spine_01":.113,"spine_02":.148,"spine_03":.129,"neck_01":.03}[part])
	for side in ["_l","_r"]:
		for part in ["calf","foot","lowerarm","hand"]:
			var amount={"calf":.294,"foot":.286,"lowerarm":.126,"hand":.118}[part]
			segment(sk,part+side,amount)
			var twist={"calf":"thigh","foot":"calf","lowerarm":"upperarm","hand":"lowerarm"}[part]
			segment(sk,twist+"_twist_01"+side,amount*.5)

func segment(sk,part,amount):
	var i=sk.find_bone(part)
	if i<0:return
	var p=sk.get_bone_rest(i).origin
	var direction=p.normalized()
	# The length of a sloping leg bone exceeds its vertical projection.
	if part.begins_with("calf_") or part.begins_with("foot_") or part.begins_with("thigh_") or part.begins_with("spine_") or part=="neck_01":
		var basis=sk.get_bone_global_rest(sk.get_bone_parent(i)).basis
		amount/=maxf(.8,absf((basis*direction).y))
	chain[i]=direction*amount

func _process_modification():
	if centimetres==179:return
	var sk=get_skeleton()
	if not sk:return
	if pelvis<0:setup(sk)
	var delta_m=(centimetres-179)*.01
	var hip=sk.get_bone_pose_position(pelvis)
	# A prone hip is already at ground level. Do not lift it like a
	# standing hip when interpolating out of a crawl or a crouch.
	hip.y+=.58*delta_m*clampf((hip.y-.18)/.764055,0.,1.08)
	sk.set_bone_pose_position(pelvis,hip)
	for bone in chain:
		sk.set_bone_pose_position(bone,sk.get_bone_pose_position(bone)+chain[bone]*delta_m)
