extends RefCounted

# The field rig faces +Z. The same single, full-size crate stays in the zone
# when the camera switches to the separate first-person sleeve rig.
const ARM_ROOT=Vector3(0,-1.706,-.395)
var facing=Basis(Vector3.UP,PI)
var body
var view
var arms:Node3D
var previous_position:Vector3

func tick(g,box:Node3D,carrying:bool):
	if not carrying or not is_instance_valid(box):
		if body or view:release(g)
		return
	if not is_instance_valid(body) or body.get_parent()!=g.rig or not is_instance_valid(view):
		release(g)
		arms=g.hand_view.get_child(0)
		previous_position=arms.position
		body=CarryIK.new()
		body.name="FreightCarryIK"
		body.bind(g,g.rig,false)
		view=CarryIK.new()
		view.name="FreightCarryIK"
		view.bind(g,arms.find_children("*","Skeleton3D",true,false)[0],true)
		# The last interaction may have left the view rig bent over a pump.
		var anim=arms.find_children("*","AnimationPlayer",true,false)[0]
		anim.play("idle",0.)
		anim.advance(0.)
		anim.pause()
	var sway:Vector3=g.gait.sway
	var height:float=g.eye().y-g.pawn.position.y-.60
	body.load_pose=g.pawn.global_transform*Transform3D(facing,Vector3(0,height,-.35)+sway)
	view.active=g.first
	g.hand_view.visible=g.first
	if g.first:
		arms.position=ARM_ROOT
		view.load_pose=g.cam.global_transform*Transform3D(facing,Vector3(0,-.546,-.73)+sway)
	box.global_transform=view.load_pose if g.first else body.load_pose

func release(g):
	for modifier in [body,view]:
		if is_instance_valid(modifier):
			modifier.active=false
			modifier.game=null
			modifier.queue_free()
	if is_instance_valid(arms) and arms.position.is_equal_approx(ARM_ROOT):
		arms.position=previous_position
	if not g.active and not g.lock and not g.play.guarding:g.hand_view.hide()
	arms=null
	body=null
	view=null

class CarryIK:
	extends "res://grip.gd"
	const SLOT_Z=preload("res://crate_art.gd").GRIP_Z
	var load_pose=Transform3D.IDENTITY

	func _process_modification():
		var sk=get_skeleton()
		if not sk or not is_instance_valid(game) or not supports_grip(sk):return
		last_model=sk.global_transform.affine_inverse()*load_pose
		last_right=last_model*Vector3(-.316,.292,SLOT_Z)
		last_left=last_model*Vector3(.316,.292,SLOT_Z)
		primary_error=lift(sk,-1.,"_r")
		support_error=lift(sk,1.,"_l")

	func lift(sk,side,suffix):
		var target=last_model*Vector3(side*.386,.244,SLOT_Z-.073)
		# Let a short avatar bring the collarbone forward when the far
		# shoulder rolls back during a stride. Keep the arm lengths intact.
		var shift=reach_shift(sk,side,target)
		var collar=sk.find_bone("clavicle"+suffix)
		if collar>=0 and not shift.is_zero_approx():
			var upper=sk.find_bone("upperarm"+suffix)
			var axis=sk.get_bone_global_pose(upper).origin-sk.get_bone_global_pose(collar).origin
			point(sk,collar,upper,axis-shift*1.4)
		var pose=wrist(sk,side,target)
		var refs=palm_reference(sk,suffix)
		if refs.size()!=2:return pose.origin.distance_to(target)
		var hand=sk.find_bone("hand"+suffix)
		var rest=sk.get_bone_global_rest(hand)
		var a=sk.get_bone_global_rest(refs[0]).origin
		var b=sk.get_bone_global_rest(refs[1]).origin
		var up=last_model.basis.y.normalized()
		var front=last_model.basis.z.normalized()
		var inward=-side*last_model.basis.x.normalized()
		var palm=last_model*Vector3(side*.352,.279,SLOT_Z-.013)
		pose.basis=axes(palm-pose.origin,up-.58*front)*axes((a+b)*.5-rest.origin,b-a).inverse()*rest.basis
		sk.set_bone_global_pose(hand,pose)
		# Reach through each cut-out at Y=.258–.300, then curl up behind
		# the worn lip. The thumb braces the outside of the side plank.
		for digit in ["ring","pinky","index","middle"]:
			if missing_chains.has(digit+suffix):continue
			var joint=sk.find_bone(digit+"_01"+suffix)
			var mid=sk.find_bone(digit+"_02"+suffix)
			var tip=sk.find_bone(digit+"_03"+suffix)
			var delta=palm-sk.get_bone_global_pose(joint).origin
			point(sk,joint,mid,.035*inward+up*delta.dot(up))
			point(sk,mid,tip,inward+.23*up)
			var curl=sk.get_bone_global_pose(tip)
			curl.basis=Basis(Quaternion((side*curl.basis.x).normalized(),up))*curl.basis
			sk.set_bone_global_pose(tip,curl)
		if not missing_chains.has("thumb"+suffix):
			var thumb=sk.find_bone("thumb_01"+suffix)
			var knuckle=sk.find_bone("thumb_02"+suffix)
			point(sk,thumb,knuckle,up+.2*front)
			point(sk,knuckle,sk.find_bone("thumb_03"+suffix),front+.4*up)
		sleeve_roll(sk,side)
		return pose.origin.distance_to(target)
