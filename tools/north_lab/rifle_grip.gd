extends SkeletonModifier3D
# Only the M4's hands are siblings of its weapon. The GLB rig works in cm.
# Apply corrections after animation, in receiver space. Leave Main_j,
# Trigger_j and the magazines exactly where the clip put them.
var receiver:int
var primary:int
var support:int
var trigger:int
var ring:int
var index_tip:int
var middle_tip:int
var thumb:int

func attach(rig:Skeleton3D):
	receiver=rig.find_bone("Main_j")
	primary=rig.find_bone("RightHand")
	support=rig.find_bone("LeftHand")
	trigger=rig.find_bone("RightHandIndex3")
	ring=rig.find_bone("RightHandRing2")
	index_tip=rig.find_bone("LeftHandIndex3")
	middle_tip=rig.find_bone("LeftHandMiddle2")
	thumb=rig.find_bone("LeftHandThumb2")
	if -1 in [receiver,primary,support,trigger,ring,index_tip,middle_tip,thumb]:
		queue_free()
		return
	rig.add_child(self)

func _process_modification():
	var rig=get_skeleton()
	var gun=rig.get_bone_global_pose(receiver)
	# The original right index is 4.4 cm below the trigger pad. The same
	# offset brings the middle and ring fingers onto the pistol grip.
	_align(rig,primary,gun.basis*Vector3(.22,4.32,-1.45))
	_move(rig,trigger,gun.basis*Vector3(0,0,-.37))
	_move(rig,ring,gun.basis*Vector3(0,0,.21))
	# Fade out when the support hand leaves the handguard for the magazine.
	var local=gun.affine_inverse()*rig.get_bone_global_pose(support).origin
	var distance=local.distance_to(Vector3(6.79,-8.15,15.87))
	var grip=1.-smoothstep(1.4,6.,distance)
	if grip<=0.:return
	_align(rig,support,gun.basis*Vector3(-.32,1.75,0.)*grip)
	# Leave clearance for the ribs along the support rail.
	_move(rig,index_tip,gun.basis*Vector3(-.28,-.16,0.)*grip)
	_move(rig,middle_tip,gun.basis*Vector3(-.78,-.30,0.)*grip)
	_move(rig,thumb,gun.basis*Vector3(-.28,.32,0.)*grip)

func _move(rig:Skeleton3D,joint:int,shift:Vector3):
	var pose=rig.get_bone_global_pose(joint)
	pose.origin+=shift
	rig.set_bone_global_pose(joint,pose)

func _align(rig:Skeleton3D,wrist:int,shift:Vector3):
	var forearm=rig.get_bone_parent(wrist)
	var base=rig.get_bone_global_pose(forearm)
	# Keep the hand and forearm together through their weighted cuff.
	base.origin+=shift
	rig.set_bone_global_pose(forearm,base)
