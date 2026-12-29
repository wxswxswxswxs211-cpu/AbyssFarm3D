extends RefCounted
# A transient post-animation modifier keeps gameplay and save poses intact.
# Runs after stature, normal hand IK and leg yaw on the current avatar only.
var seated

func apply(g,seat:int,steer:float):
	if seat<0 or seat>3 or not is_instance_valid(g.rig):
		release(g)
		return
	if not is_instance_valid(seated) or seated.get_parent()!=g.rig:
		release(g)
		seated=RiderIK.new()
		seated.name="WagonRiderIK"
		seated.bind(g,g.rig,false)
		# Settle the upper body even when boarding mid-stride. A stale
		# sprint or crouch would otherwise blend into the new pose.
		if is_instance_valid(g.anim) and g.anim.assigned_animation!="idle":
			g.anim.play("idle",0.)
			g.anim.advance(0.)
	seated.seat=seat
	seated.steer=steer
	seated.handles={}
	if g.motor.site>=0 and g.motor.shell.entry.has("layout"):
		var d=g.motor.shell.entry.layout
		if d.has("grips"):seated.handles=d

func release(_g):
	if is_instance_valid(seated):
		seated.active=false
		seated.game=null
		seated.queue_free()
	seated=null

class RiderIK:
	extends "res://grip.gd"
	var handles={}
	var seat=0
	var steer=0.
	var on_bench=false
	var soles={}
	var duck=0.
	var sill=0.
	var latch_arm=0.
	var key_arm=0.

	# Pawn faces -Z, the imported rig faces +Z. Offsets are measured in
	# metres relative to each cushion centre, in the rig's forward frame.
	func _process_modification():
		var sk=get_skeleton()
		if not sk or not is_instance_valid(game) or not supports_grip(sk):return
		var pelvis=sk.find_bone("pelvis")
		var head=sk.find_bone("head")
		if pelvis<0 or head<0:return
		var unit=1./maxf(.5,absf(game.actor.scale.y))
		var hip=sk.get_bone_global_pose(pelvis)
		var torso=sk.get_bone_global_pose(head).origin.y-hip.origin.y
		var height=clampf(1.387*unit-torso-.222,.504*unit,.582*unit)
		if on_bench:height=.57*unit
		hip.origin=Vector3(0.,height+duck*.051*unit,-.038*unit)
		hip.basis=sk.get_bone_global_rest(pelvis).basis
		sk.set_bone_global_pose(pelvis,hip)
		var bend=clampf((torso+.235)/unit-.84,0.,.09)
		var travel=smoothstep(.03,.39,absf(steer))
		var lean=(.184+.21*travel if seat==0 else .082)+bend*1.85
		tilt(sk,"spine_01",lean+duck*.53)
		tilt(sk,"neck_01",-lean*.84-duck*.18)
		for side in [-1.,1.]:
			leg(sk,side,unit)
			if seat==0:drive(sk,side,unit)
			else:rest_arm(sk,side,unit)
			# Reach for the pull on the door side, brace the opposite
			# arm toward the wheel, and settle as the knees clear the rim.
			if not on_bench:
				if side*sill>0.:contact(sk,side,unit,Vector3(side*.396,.914,-.044),absf(sill))
				if side*latch_arm>0.:contact(sk,side,unit,Vector3(side*.43,.769,.18),absf(latch_arm))
				if side<0. and key_arm>0.:contact(sk,side,unit,Vector3(-.134,.731,.411),key_arm)

	func contact(sk,side,unit,p,weight):
		var hand=sk.find_bone("hand_l" if side>0. else "hand_r")
		if hand<0:return
		var end=sk.get_bone_global_pose(hand).origin.lerp(p*unit,weight)
		wrist(sk,side,end)
		sleeve_roll(sk,side)

	func tilt(sk,bone,angle):
		var i=sk.find_bone(bone)
		if i<0:return
		var pose=sk.get_bone_global_pose(i)
		pose.basis=Basis(Vector3.RIGHT,angle)*pose.basis
		sk.set_bone_global_pose(i,pose)

	func leg(sk,side,unit):
		var suffix="_l" if side>0. else "_r"
		var u=sk.find_bone("thigh"+suffix)
		var v=sk.find_bone("calf"+suffix)
		var w=sk.find_bone("foot"+suffix)
		if mini(u,mini(v,w))<0:return
		var hip=sk.get_bone_global_pose(u).origin
		var knee=sk.get_bone_global_pose(v).origin
		var upper=hip.distance_to(knee)
		var lower=knee.distance_to(sk.get_bone_global_pose(w).origin)
		var toe_z=.594 if seat<2 else .528
		var target=Vector3(side*.143,.451,toe_z)*unit
		if not handles.is_empty():
			var peg=handles.pegs[0 if side>0. else 1]
			target=((peg-handles.seat)*Vector3(-1.,1.,-1.)+Vector3.UP*.512)*unit
		if side*sill>0.:target=target.lerp(Vector3(side*.285,.117,.253)*unit,absf(sill))
		if on_bench:
			target=Vector3(side*.153,.094,.492)*unit
			if soles.has(side):
				var ankle=sk.get_bone_global_rest(w).origin.y
				target=Vector3(side*.153,soles[side]+ankle+.002,.463)*unit
		var axis=hip.direction_to(target)
		var reach=clampf(hip.distance_to(target),absf(upper-lower)+.001,upper+lower-.001)
		var along=(upper*upper-lower*lower+reach*reach)/(2.*reach)
		var out=Vector3(side*.15,1.,.25).slide(axis).normalized()
		var mid=hip+axis*along+out*sqrt(maxf(0.,upper*upper-along*along))
		point(sk,u,v,mid-hip)
		point(sk,v,w,hip+axis*reach-mid)
		var foot=sk.get_bone_global_pose(w)
		foot.basis=Basis(Vector3.UP,side*.095)*sk.get_bone_global_rest(w).basis
		sk.set_bone_global_pose(w,foot)

	func drive(sk,side,unit):
		# Same hub, rake and travel as WagonBody.wheel / pose.
		# Beyond the natural arc, feed the rim through both palms.
		# Keep the outside hand within reach for the shortest avatars.
		var turn=.86*tanh(steer*3.24/.86)
		var rotation=Basis(Vector3.RIGHT,-preload("res://coach_detail.gd").RAKE)*Basis(Vector3.BACK,-turn)
		var hub=Vector3(0.,.865,.375)
		var grip=(hub+rotation*Vector3(side*.166,.055,0.))*unit
		var tangent=rotation*Vector3(-side*.055,.166,0.)
		if not handles.is_empty():
			var arm=handles.grips[0 if side>0. else 1]-handles.steering
			var bike=handles.category=="bike"
			var steer_axis=Basis(Vector3.UP,-steer) if bike else Basis(Vector3.BACK,turn)
			var point_=handles.steering+steer_axis*arm-handles.seat
			grip=(point_*Vector3(-1.,1.,-1.)+Vector3.UP*.43)*unit
			if bike:tangent=steer_axis*Vector3.RIGHT*side
		var suffix="_l" if side>0. else "_r"
		var shoulder=sk.get_bone_global_pose(sk.find_bone("upperarm"+suffix)).origin
		var approach=shoulder.direction_to(grip)
		wrist(sk,side,grip-approach*.067*unit)
		close_palm(sk,side,grip,tangent,approach)
		sleeve_roll(sk,side)

	func rest_arm(sk,side,unit):
		var suffix="_l" if side>0. else "_r"
		var hand=sk.find_bone("hand"+suffix)
		var knuckle=sk.find_bone("middle_01"+suffix)
		if on_bench and not soles.is_empty():
			# Rest just above the thighs. The simplified hands can have no
			# knuckle chain, so use the forearm in bind pose as a guide.
			var u=sk.find_bone("thigh"+suffix)
			var v=sk.find_bone("calf"+suffix)
			var fore=sk.find_bone("lowerarm"+suffix)
			if mini(u,mini(v,fore))>=0:
				var pad=sk.get_bone_global_pose(u).origin.lerp(sk.get_bone_global_pose(v).origin,.712 if side>0. else .663)
				var palm=wrist(sk,side,pad+Vector3(.043*side,.134,.0)*unit)
				var ref=sk.get_bone_global_rest(hand)
				var axis=sk.get_bone_global_rest(fore).origin.direction_to(ref.origin)
				if knuckle>=0:axis=ref.origin.direction_to(sk.get_bone_global_rest(knuckle).origin)
				var tangent=Vector3(-.29*side,-.191,1.).normalized()
				if not axis.is_zero_approx():
					palm.basis=Basis(Quaternion(axis,tangent))*ref.basis
					sk.set_bone_global_pose(hand,palm)
					sleeve_roll(sk,side)
				return
		wrist(sk,side,Vector3(side*.17,.773,.159)*unit)
		if knuckle<0:return
		point(sk,hand,knuckle,Vector3(-.21*side,-.15,1.))
		sleeve_roll(sk,side)
