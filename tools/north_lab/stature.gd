extends SkeletonModifier3D
# One height and one joint layout. Preserve the swing trajectory of both
# feet. A planted shoe can tilt below the ankle, especially at heel strike.
static var profiles={}
@export var left_sole:PackedVector3Array
@export var right_sole:PackedVector3Array
var left=-1
var right=-1
var pelvis=-1

func footwear(pairs,female):
	if not profiles.has(female):
		var hulls=[{},{}]
		var sk=get_parent()
		for kind in ["boots","sneakers"]:
			for item in pairs[kind]:
				var name_=item.get_parent().bone_name
				var rest=sk.get_bone_global_rest(sk.find_bone(name_))
				var part=item.get_node("Body")
				var local=item.transform*part.transform
				var points=hulls[int(name_=="foot_r")]
				for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					var foot=local*v
					var p=rest*foot
					if p.y>.039:continue
					var cell=Vector2i(floori(p.x*47.),floori(p.z*53.))
					if not points.has(cell) or (rest*points[cell]).y>p.y:points[cell]=foot
		profiles[female]=[PackedVector3Array(hulls[0].values()),PackedVector3Array(hulls[1].values())]
	left_sole=profiles[female][0]
	right_sole=profiles[female][1]

func contact(foot,probes):
	var min_y=.08
	var vertical=foot.basis.transposed().y
	for v in probes:min_y=minf(min_y,vertical.dot(v)+foot.origin.y)
	return min_y

func _process_modification():
	var sk=get_skeleton()
	if not sk:return
	if left<0:
		left=sk.find_bone("foot_l")
		right=sk.find_bone("foot_r")
		pelvis=sk.find_bone("pelvis")
	var hip=sk.get_bone_pose_position(pelvis)
	if hip.y<=.39:return
	var a=sk.get_bone_global_pose(left)
	var b=sk.get_bone_global_pose(right)
	var low=minf(a.origin.y,b.origin.y)
	if low>.169:return
	var high=maxf(a.origin.y,b.origin.y)
	var settle=.0
	if hip.y>.905 and high<.13 and low>.061:
		var height=sk.get_bone_global_rest(left).origin.y
		settle=clampf(height-low,-.016,.004)*(1.-smoothstep(.108,.13,high))
	var limit=minf(contact(a,left_sole),contact(b,right_sole))
	if limit+settle<-.0006:
		settle=maxf(settle,minf(.013,-limit-.0006))
	if absf(settle)>.0001:
		hip.y+=settle
		sk.set_bone_pose_position(pelvis,hip)
