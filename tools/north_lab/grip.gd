extends SkeletonModifier3D
const Sleeve=preload("res://sleeve_clearance.gd")
const BowLine=preload("res://bow_line.gd")
const Tools=preload("res://hand_tools.gd")
const AXE_FORM=preload("res://axe_form.gd")
const KNIFE_FORM=preload("res://knife_form.gd")
# Both cameras and the inventory figure share the same arm and finger solve.
var digits=preload("res://finger_pose.gd").new()
var open_hand=.0
const Route=preload("res://magazine_route.gd")
var change=Route.new()
const Fit=preload("res://hand_contacts.gd")
const Shapes=preload("res://grasp_shapes.gd")
var game
var cargo=preload("res://pack_grip.gd").new()
var first_person=false
var support_error=0.
var primary_error=0.
var missing_chains=PackedStringArray()
var checked_skeleton=0
var checked_version=-1
var rig_valid=false

# Calibrate once per skeleton revision, including the private equipment preview.
# A missing digit should not invalidate the other hand or the main arm solver.
const GRIP_DIGITS=["ring","pinky","thumb","middle","index"]
func descends_from(sk,child,ancestor):
	if child<0 or ancestor<0:return false
	var parent=sk.get_bone_parent(child)
	while parent>=0:
		if parent==ancestor:return true
		parent=sk.get_bone_parent(parent)
	return false

func chain_ok(sk,root,mid,tip):
	if mini(root,mini(mid,tip))<0:return false
	if not descends_from(sk,mid,root) or not descends_from(sk,tip,mid):return false
	var a:Vector3=sk.get_bone_global_rest(root).origin
	var b:Vector3=sk.get_bone_global_rest(mid).origin
	var c:Vector3=sk.get_bone_global_rest(tip).origin
	return a.is_finite() and b.is_finite() and c.is_finite() and a.distance_squared_to(b)>0.00000001 and b.distance_squared_to(c)>0.00000001

func supports_grip(sk):
	if checked_skeleton==sk.get_instance_id() and checked_version==sk.get_version():
		return rig_valid
	checked_skeleton=sk.get_instance_id()
	checked_version=sk.get_version()
	missing_chains.clear()
	rig_valid=true
	for side in ["_r","_l"]:
		var hand=sk.find_bone("hand"+side)
		if not chain_ok(sk,sk.find_bone("upperarm"+side),sk.find_bone("lowerarm"+side),hand):
			missing_chains.append("arm"+side)
			rig_valid=false
		for digit in GRIP_DIGITS:
			var root=sk.find_bone(digit+"_01"+side)
			if hand<0 or not chain_ok(sk,root,sk.find_bone(digit+"_02"+side),sk.find_bone(digit+"_03"+side)) or not descends_from(sk,root,hand):
				missing_chains.append(digit+side)
	return rig_valid

func palm_reference(sk,suffix):
	var roots=[]
	for digit in ["index","middle","ring","pinky"]:
		if not missing_chains.has(digit+suffix):
			roots.append(sk.find_bone(digit+"_01"+suffix))
	if roots.size()<2:return []
	# Keep the P3D rest calibration on full rigs. Fall back to adjacent fingers.
	return [roots[-2],roots[-1]]

func perpendicular(axis:Vector3) -> Vector3:
	return (Vector3.RIGHT if absf(axis.x)<.8 else Vector3.UP).slide(axis).normalized()

func bind(g,sk,fp):
	game=g
	first_person=fp
	sk.add_child(self)

func point(sk,bone,next,direction):
	if bone<0 or next<0 or not direction.is_finite() or direction.length_squared()<.00000001:return
	var pose=sk.get_bone_global_pose(bone)
	var previous=sk.get_bone_global_pose(next).origin-pose.origin
	if not previous.is_finite() or previous.length_squared()<.00000001:return
	pose.basis=Basis(Quaternion(previous.normalized(),direction.normalized()))*pose.basis
	sk.set_bone_global_pose(bone,pose)

func wrist(sk,side,goal,palm_line=Vector3.ZERO):
	posed=true
	var suffix="_r" if side<0 else "_l"
	var u=sk.find_bone("upperarm"+suffix)
	var f=sk.find_bone("lowerarm"+suffix)
	var h=sk.find_bone("hand"+suffix)
	var origin=sk.get_bone_global_pose(u).origin
	var joint=sk.get_bone_global_pose(f).origin
	var a=origin.distance_to(joint)
	var b=joint.distance_to(sk.get_bone_global_pose(h).origin)
	if minf(a,b)<=.003 or not goal.is_finite():return sk.get_bone_global_pose(h)
	var forward=origin.direction_to(goal)
	if forward.is_zero_approx():forward=origin.direction_to(joint)
	var reach=clampf(origin.distance_to(goal),absf(a-b)+.003,a+b-.002)
	var bend=Vector3((.37 if first_person else .69)*side,-.94,-.19).slide(forward)
	if bend.length_squared()<.00001:bend=perpendicular(forward)
	else:bend=bend.normalized()
	# Swivel around the shoulder-to-wrist ray. The hand stays on the
	# prop and the elbow chooses the closest reachable palm direction.
	var guided=palm_line.length_squared()>.9
	if guided and not first_person and change.active:
		# Swing an elbow plane with the reaching arm. A projection of a
		# fixed pole becomes singular when the wrist passes under it.
		var swing=Quaternion(Vector3.BACK,forward)
		var plane=swing*Vector3(.524*side,-.852,.0).normalized()
		var blend=smoothstep(.0,.094,change.stage)-smoothstep(.904,1.,change.stage)
		bend=bend.rotated(forward,bend.signed_angle_to(plane,forward)*blend)
	if guided and not first_person:
		var best=-palm_line.slide(forward)
		if best.length_squared()>.002:
			var swivel=bend.signed_angle_to(best.normalized(),forward)
			var load=smoothstep(.07,.51,best.length())*(1.-smoothstep(1.9,2.94,absf(swivel)))
			var steer=clampf(swivel,-.99,.99)*load*.89
			if change.active:
				# Use the tangential component while crossing the palm line,
				# instead of snapping between two opposite swivel limits.
				var sweep=smoothstep(.0,.093,change.stage)-smoothstep(.904,1.,change.stage)
				steer=lerpf(steer,forward.cross(bend).dot(best)*.932,sweep)
			bend=bend.rotated(forward,steer)
	var along=(a*a-b*b+reach*reach)/(2.*reach)
	var hub=origin+forward*along
	var radius=sqrt(maxf(0.,a*a-along*along))
	var reached=origin+forward*reach
	if guided and not first_person and not display and game.guns.equipped>=0:
		bend=Sleeve.swivel(sk,side,forward,bend,origin,hub,radius,reached,game.play.stance==2)
	var elbow=hub+bend*radius
	if first_person:
		# The camera uses a detached pair of arms. Give their upper arms
		# room below the image and keep the elbows pointing down and out.
		# The lengths of both segments and the active contact are fixed.
		if game.guns.equipped>=0 or game.toss.bearing():reached=goal
		var surround=game.hand_view.get_child(0).transform.affine_inverse()
		var width=.56 if cargo.in_use(game) else .396
		var guide=surround*Vector3(-side*width,-.711,-.035)
		if side<0 and game.guns.equipped in [1,3]:
			# Hold the wrist on the camera side of the wooden stock while
			# the hinge rises. A fixed elbow guide swept through the stock.
			guide=reached-last_model.basis.x*.344-Vector3.UP*.393-last_model.basis.y*.21
		var path=guide.direction_to(reached)
		if guided:
			# A fixed pole forced a right-angle bend at the wrist on short
			# stocks. Let the elbow follow the palm through aim and recoil.
			var angle=path.angle_to(palm_line)
			var soft=.39 if side<0 else .55
			if side>0 and change.active:
				soft+=.275*maxf(change.transfer,change.handling)
			if angle>soft:
				var weight=clampf(1.-soft/angle,0.,.72)
				path=path.slerp(palm_line,weight*(1.-smoothstep(2.18,3.07,angle))).normalized()
		elbow=reached-path*b
		var shoulder=sk.get_bone_global_pose(u)
		shoulder.origin=elbow+elbow.direction_to(guide+Vector3(side*.1,-.082,-.15))*a
		sk.set_bone_global_pose(u,shoulder)
		origin=shoulder.origin
	point(sk,u,f,elbow-origin)
	point(sk,f,h,reached-elbow)
	return sk.get_bone_global_pose(h)

func axes(a,b):
	var n=a.normalized() if a.length_squared()>.00000001 else Vector3.FORWARD
	var across=b.slide(n)
	if across.length_squared()<.00000001:across=perpendicular(n)
	else:across=across.normalized()
	return Basis(n,across,n.cross(across))

# Pointing the elbow and aligning a grip solve different constraints. Share
# the remaining axial roll with the forearm without changing either endpoint.
func sleeve_roll(sk,side):
	var suffix="_r" if side<0 else "_l"
	var f=sk.find_bone("lowerarm"+suffix)
	var h=sk.find_bone("hand"+suffix)
	var arm=sk.get_bone_global_pose(f)
	var palm=sk.get_bone_global_pose(h)
	var axis=arm.origin.direction_to(palm.origin)
	var relative=palm.basis*sk.get_bone_global_rest(h).basis.inverse()*sk.get_bone_global_rest(f).basis*arm.basis.inverse()
	var q=relative.orthonormalized().get_rotation_quaternion()
	# Keep the guard on the same side of the 180 degree seam as the swing.
	var twist=wrapf(2.*atan2(Vector3(q.x,q.y,q.z).dot(axis),q.w),-4.08,TAU-4.08)
	var roll=clampf(twist*.54,-1.53,1.53)
	arm.basis=Basis(axis,roll)*arm.basis
	sk.set_bone_global_pose(f,arm)
	sk.set_bone_global_pose(h,palm)

func reach_shift(sk,side,goal):
	var suffix="_r" if side<0 else "_l"
	var a=sk.get_bone_global_pose(sk.find_bone("upperarm"+suffix)).origin
	var b=sk.get_bone_global_pose(sk.find_bone("lowerarm"+suffix)).origin
	var c=sk.get_bone_global_pose(sk.find_bone("hand"+suffix)).origin
	return goal.direction_to(a)*maxf(0.,goal.distance_to(a)-a.distance_to(b)-b.distance_to(c)+.006)

# Both wrists follow the same cylindrical frame, including during
# a swing. The digit solver closes each chain after arm placement.
func close_palm(sk,side,_goal,axis,across,_object_grip:=false,_wide:=false):
	if axis.length_squared()<.000001:return
	PistolFit.orient(sk,side,PistolFit.aim_axes(axis,across))

var display=false
var display_prop:Node3D
var last_right=Vector3.ZERO
var last_left=Vector3.ZERO
var last_model=Transform3D.IDENTITY
var pull=0.
var joint_open=0.
func preview(g,prop):
	game=g
	display=true
	display_prop=prop

var mirrored=preload("res://handed_pose.gd").new()
var posed=false

func _process_modification():
	posed=false;open_hand=0.
	change.clear()
	digits.reset()
	place_hands()
	if is_instance_valid(game) and (display or not first_person or game.hand_view.visible):
		digits.drive(self,get_skeleton())
	if not posed or not game.left_hand or (not game.active and not game.held):return
	var transient=is_instance_valid(game.held) and not display
	var item=display_prop if display else game.pov_prop if first_person else game.hand_prop
	if transient:item=game.view_item if first_person else game.held
	mirrored.place(self,item,transient)

func follow_throw(sk,g):
	var f=g.toss
	var time=1.-f.follow/f.RECOVER
	var swing=smoothstep(0.,.24,time)
	var drop=smoothstep(.105,1.,time)
	var hand=1 if f.offhand else -1
	var s=hand
	for j in (2 if f.two_hands else 1):
		var suffix="_r" if s<0 else "_l"
		var h=sk.find_bone("hand"+suffix)
		var refs=palm_reference(sk,suffix)
		if h<0 or refs.size()!=2:return
		var from=sk.get_bone_global_pose(h)
		var point_=Vector3(s*(.166-.057*swing),1.349+.026*swing,.461+.115*swing)
		if j==1:point_+=Vector3(.028*s,-.084,-.088)
		if first_person:point_=point_.lerp(Vector3(.402*s,.901,.261),drop)
		else:
			point_+=sk.get_bone_global_pose(sk.find_bone("upperarm"+suffix)).origin-Vector3(.153*s,1.41,0.)
			point_=point_.lerp(from.origin,drop)
		var pose=wrist(sk,s,point_)
		var a=sk.get_bone_global_rest(refs[0]).origin
		var b=sk.get_bone_global_rest(refs[1]).origin
		var rest=sk.get_bone_global_rest(h)
		var line=Vector3(-.17*s,-.05-.8*drop,1.)
		pose.basis=axes(line,Vector3.DOWN)*axes((a+b)*.5-rest.origin,b-a).inverse()*rest.basis
		if not first_person:pose.basis=pose.basis.slerp(from.basis,drop)
		sk.set_bone_global_pose(h,pose)
		sleeve_roll(sk,s)
		s=-s
	if not f.two_hands and first_person:wrist(sk,s,Vector3(s*.38,.854,.072))

func place_hands():
	var g=game
	if not is_instance_valid(g):return
	if not display and g.toss.returning(g):
		var skeleton=get_skeleton()
		if skeleton and supports_grip(skeleton):follow_throw(skeleton,g)
		return
	if cargo.in_use(g):
		var armature=get_skeleton()
		if not armature or not armature.is_inside_tree() or not supports_grip(armature):return
		if first_person and not g.hand_view.visible:return
		var transient=is_instance_valid(g.held) and not display
		var model_=display_prop if display else g.pov_prop if first_person else g.hand_prop
		if transient:model_=g.view_item if first_person else g.held
		if is_instance_valid(model_):cargo.solve(self,armature,model_,transient)
		return
	var empty=not g.active and (g.lock=="punch" or g.play.guarding or g.play.knife_guard>0.)
	if not g.active and not empty:return
	var sk=get_skeleton()
	if not sk or not sk.is_inside_tree():return
	if not supports_grip(sk):return
	var prop=display_prop if display else g.pov_prop if first_person else g.hand_prop
	if not empty and not is_instance_valid(prop):return
	var gun=g.guns.equipped>=0
	var inspect=g.lock=="present" and not g.held
	var knife=g.play.blade() or empty
	if gun:
		if g.lock!="":return
	elif knife:
		if g.lock not in ["","punch"] and not inspect:return
	elif not g.play.long_item() or (g.lock not in ["","swing"] and not inspect):return
	if first_person and not g.hand_view.visible:return
	var look=display or g.portrait
	var t=clampf(g.elapsed/g.anim.get_animation(g.lock).length,0.,1.) if g.lock else 0.
	# Rotate about the spine instead of pulling one wrist across the body.
	var high=smoothstep(0.,.29,t)
	var cut=smoothstep(.307,.626,t)
	var settle=smoothstep(.61,.984,t)
	if (g.play.fire_axe() or g.play.club()) and g.lock=="swing":
		var phases=AXE_FORM.swing(t)
		high=phases.x;cut=phases.y;settle=phases.z
	# Bring the support shoulder forward to leave room for the stock.
	var rifle=gun and not first_person and g.guns.equipped==0
	var torque=-.57 if rifle else 0.
	if knife and g.lock=="punch" and not first_person:
		var phase=KNIFE_FORM.phases(g.elapsed)
		torque=-.21*phase.x+.57*phase.y-.36*phase.z
		if g.play.sword():torque*=(-1. if g.play.reverse_cut else 1.)*1.26
	if g.lock=="swing" and not first_person:torque=-.36*high+.67*cut-.31*settle
	if not display and g.play.stance==2:torque*=.28
	if gun and g.guns.mode in ["reload","unload","inspect"]:
		torque=lerpf(torque,.15,sin(PI*g.guns.progress()))
	if gun and g.guns.mode=="bash" and not first_person and not look:
		torque+=g.guns.bash.twist(g.guns.progress())*(.43 if g.play.stance==2 else 1.)
	if look:torque=.15
	if absf(torque)>.0001 and sk.find_bone("spine_03")>=0 and sk.find_bone("head")>=0:
		var bone=sk.find_bone("spine_03")
		var torso=sk.get_bone_global_pose(bone)
		torso.basis=Basis(Vector3.UP,torque)*torso.basis
		sk.set_bone_global_pose(bone,torso)
		var head=sk.find_bone("head")
		var pose=sk.get_bone_global_pose(head)
		var tilt=.20 if look else .16 if gun else .065
		if rifle and not look:tilt*=smoothstep(-.57,.14,torque)
		pose.basis=Basis(Vector3.UP,-torque*(.94 if rifle and not look else .71))*Basis(Vector3.RIGHT,tilt*minf(1.,absf(torque)*7.))*pose.basis
		sk.set_bone_global_pose(head,pose)
	var shoulders=(sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin+sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin)*.5
	if knife:
		short_grip(sk,prop,shoulders,empty,t if inspect else 0.)
		return
	if gun and g.guns.equipped==2:
		pistol_grip(sk,prop,shoulders,look)
		return
	var shift=shoulders-Vector3.UP*1.41
	var right:Vector3
	var left:Vector3
	var model:Transform3D
	var r_axis:Vector3
	var l_axis:Vector3
	var roff=Vector3(-.01,-.014,-.068)
	var loff=Vector3(.02,-.018,-.066)
	pull=0.;joint_open=0.
	var forward_r=Vector3.BACK
	var forward_l=Vector3.BACK
	var grip_axis=Basis.IDENTITY
	var carrier_axis=Basis.IDENTITY
	var relax=0.
	if gun:
		var fx=g.guns
		var shotgun=fx.equipped in [1,3]
		t=fx.progress()
		var reload=not display and fx.mode in ["reload","unload"]
		var u=fx.load_phase() if reload else 0.
		var code=Route.gun(fx.weapon_id)
		var feed=reload and code in Route.Fit.LAYOUT
		var examine=not display and fx.mode=="inspect"
		var check=smoothstep(0.,.30,t)-smoothstep(.74,1.,t) if examine else 0.
		var angle=smoothstep(.0,.23,u)-smoothstep(.69,.99,u)
		var draw=(1.-smoothstep(0.,.94,t)) if not display and fx.mode=="draw" else 0.
		var rise=-.26 if look else lerpf(clampf(g.pitch*.76,-.62,.53)+fx.kick,-.067,maxf(angle,check))-.62*draw
		if first_person:rise=.036+.115*angle
		var yaw=1.168 if look else .25+.56*angle+.84*check
		if not look and not first_person and not fx.ads and not fx.mode:
			rise-=.26*g.gait.carry
			yaw+=.18*g.gait.carry
		var tuck=0. if look else fx.clearance.tuck
		rise=lerpf(rise,-1.475,tuck)
		yaw=lerpf(yaw,.72,tuck)
		var roll=.12 if look else -.42*angle+.43*check*cos((t-.29)*PI*2.)
		if feed:
			rise+=.138*angle
			roll+=.54*angle
			if code=="sling1":yaw-=.268*angle
			if code in Route.REAR:
				roll-=.37*angle
				yaw-=.168*angle
				# Stand the receiver back up before taking the rear lever.
				var free=smoothstep(.61,.755,u)-smoothstep(.868,.977,u)
				yaw-=.194*free
				roll+=.235*free
		var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
		var muzzle=rot.y
		var up=-rot.z
		right=shift+Vector3(-.12,1.294-.112*draw,.197-fx.kick*.71)
		if look:right=shift+Vector3(-.128,1.235,.258)
		right+=Vector3(-.012,.046,.057)*check+Vector3(-.016,-.008,.109 if rifle else .057)*angle
		if feed:
			if code in Route.REAR:right+=Vector3(.034,.021,.184)*angle
			# Bring the well out in front of the chest on the receiving
			# side. The elbow can stay outside the coat as the palm cups it.
			var reach_out=smoothstep(.021,.145,u)-smoothstep(.553,.708,u)
			if code not in Route.REAR:right+=Vector3(.061,.047,.073)*reach_out
			if not first_person and g.play.stance==2:
				# Lift the well clear of the ground and push it forward just
				# past the elbow. A rear well is already close to the chest.
				var raised=smoothstep(.016,.14,u)-smoothstep(.601,.745,u)
				right.y+=.151*raised
				if code not in Route.REAR:
					right+=Vector3(.055,.0,.083)*(smoothstep(.057,.179,u)-smoothstep(.622,.712,u))
		if first_person:
			if shotgun:
				# Keep the same stock, palms and shoulder frame through
				# ready, raise, recoil, break, loading and return.
				var aim=fx.sight_weight*(1.-tuck)
				var run=g.gait.carry*(1.-maxf(aim,maxf(check,angle)))
				var recoil=fx.kick
				rise=lerpf(.043+.108*angle-.38*draw-.045*check-.23*run,.02,aim)+recoil
				yaw=lerpf(.145+.967*angle+.925*check+.26*run+.31*draw,0.,aim)
				roll=-.194*angle+.49*check*cos((t-.29)*TAU)-.16*draw-.104*run
				rot=Basis(Vector3.UP,lerpf(yaw,.72,tuck))*Basis(Vector3.RIGHT,PI*.5-lerpf(rise,-1.23,tuck))*Basis(Vector3.UP,roll)
				right=shift+Vector3(-.107,1.325,.177)+Vector3(-.012,.073,.09)*angle
				right+=Vector3(-.009,-.14,-.041)*draw+Vector3(-.039,.071,.136)*check
				right+=Vector3(-.026,-.058,-.041)*run
				# Aim from the actual camera root. The two rib heights
				# differ, as do the eye-to-bead lengths.
				var bead=Vector3(0.,.803,-.0933) if fx.equipped==3 else Vector3(0.,.591,-.0922)
				var lens=Vector3(0.,1.517,-.164)
				var hold=Vector3(0.,.144,-.012)
				var sight=Basis(Vector3.RIGHT,PI*.5-.02)
				right=right.lerp(lens+Vector3(0.,-.002,bead.y+.223)-sight*(bead-hold),aim)
				right.z-=recoil*.65
			if fx.custom() or fx.equipped==0:
				# Stock moves under the eye instead of through it. Inspect
				# around the grip with a momentary roll towards the light.
				var cycle=fx.bolt_phase(t)
				right=shift+Vector3(-.157,1.241,.209)
				right+=Vector3(-.014,.049,.077)*angle+Vector3(-.037,.039,.109)*check
				right+=Vector3(.009,-.142,-.097)*draw+Vector3(-.007,-.023,-.012)*cycle
				right.z-=fx.kick*.36
				rise=lerpf(.057+fx.kick+.035*angle-.085*check-.39*draw,-1.04,tuck)
				yaw=lerpf(.137+.776*angle+.702*check+.063*cycle,.67,tuck)
				roll=-.336*angle+.54*check*cos((t-.29)*TAU)-.125*cycle
				if feed:
					# Keep the magazine well above the near plane and in
					# sight. Bullpup stocks have their well behind the wrist.
					right+=Vector3(.043,.116,.102 if code in Route.REAR else .045)*angle
					yaw-=(.452 if code=="sling1" else .195)*angle
					roll+=.604*angle
					rise+=.157*angle
					# A short stock hides its well at the bottom of the frame.
					var show_well=smoothstep(.041,.165,u)-smoothstep(.559,.733,u)
					if code in Route.REAR or code in ["ns_uzi","ns_rak"]:
						right+=Vector3(-.017,.044,.081)*show_well
					elif code in Route.HEAVY:right.y+=.024*show_well
				if fx.weapon_id in fx.Book.GUNS or fx.weapon_id=="sling1":
					var align=fx.sight_weight*(1.-tuck)
					var stride=g.gait.carry*(1.-maxf(align,maxf(check,angle)))
					yaw=lerpf(yaw+.16*stride,.0,align)
					rise=lerpf(rise-.2*stride,fx.kick,align)
					roll*=1.-align
					var sight_y=1.517-.056-(.084 if fx.weapon_id=="sling1" else fx.Book.sight_mm(fx.weapon_id)*.001)-.002
					right=right.lerp(Vector3(.003,sight_y,.268)-Vector3(0.,.003,.024)*cycle,align)
				rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
			muzzle=rot.y;up=-rot.z
		var handle=Vector3(0.,.144,-.012) if shotgun else Vector3(.003,.291,.056)
		if rifle and not look:
			var shoulder=sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
			var seat=shoulder+Vector3(.034,-.046,.112)-muzzle*fx.kick*.36
			var heel=Vector3(0.,.016,-.026)
			right=right.lerp(seat+rot*(handle-heel),1.-maxf(maxf(draw,angle),check))
		if not look:
			var retreat=.074
			if first_person:retreat=.161 if shotgun else .229
			right=right.lerp(shift+Vector3(-.176,1.214,retreat),tuck)
		if not look and fx.mode=="bash":
			var check_pose=fx.bash.pose(fx,rot,right,shoulders,first_person)
			right=check_pose.origin;rot=check_pose.basis
			muzzle=rot.y;up=-rot.z
		var front=Vector3(0.,.376,-.034) if shotgun else Vector3(0.,.526,-.009)
		if fx.weapon_id=="sling1":front=Vector3(.001,.542,-.068)
		if fx.weapon_id in fx.Book.GUNS:
			front.y=minf(.545,fx.Book.span(fx.weapon_id)-.089)
			var shape=fx.Book.action(fx.weapon_id)
			front.z=Shapes.fore_height(fx.weapon_id,shape)
			if shape=="bull":front.y=.465
			if shape=="pump":front.y-=.104*fx.bolt_phase(t)
			if shape in ["single","twin"]:joint_open=.52*angle
		model=Transform3D(rot,right-rot*handle)
		left=model*(hinge(front) if joint_open>0. else front)
		if shotgun:
			# Keep the gripping hand on the stock instead of on the bore.
			# Both offsets follow the receiver through the entire hinge turn.
			right+=rot*Vector3(0.,-.012,-.006)
		forward_r=muzzle
		r_axis=up
		var release=0.
		var lift_grip=.0
		var rake=Shapes.rake(fx.weapon_id)
		if not shotgun and rake!=0.:
			r_axis=muzzle*sin(rake)+up*cos(rake)
			forward_r=muzzle*cos(rake)-up*sin(rake)
			right=model*Shapes.trigger_hold(fx.weapon_id)
		if shotgun:
			rake=.90
			# Open the thumb first. Reach around the hinge with a flat
			# pad, cup the cartridge, then wrap the wood after seating.
			var away=smoothstep(.078,.128,u)-smoothstep(.168,.268,u)
			var back=smoothstep(.516,.664,u)-smoothstep(.731,.789,u)
			r_axis=muzzle*sin(rake)+up*cos(rake)
			forward_r=muzzle*cos(rake)-up*sin(rake)
			joint_open=.87*(smoothstep(.096,.247,u)-smoothstep(.568,.68,u))
			release=smoothstep(.125,.26,u)-smoothstep(.54,.736,u)
			relax=maxf(away,back)
			pull=smoothstep(.21,.316,u)-smoothstep(.322,.452,u)
			var chamber=model*hinge(Vector3(.032,.216,-.060))
			var guide=model*hinge(Vector3(-.002,.456,-.054))
			var barrel=muzzle.rotated(rot.x,joint_open)
			var below=rot.x.cross(barrel)
			var shells=moving_parts(prop,fx,model,shift,u)
			# Keep the wrist on the open side of the hinge. A live shell
			# travels with the hand from the pocket up to its actual rim.
			var pocket=shift+Vector3(.215,1.135,.234)
			var nest=chamber.lerp(pocket,pull)
			if fx.mode=="reload" and fx.incoming>0:
				var rim_feed=smoothstep(.245,.34,u)-smoothstep(.456,.53,u)
				var centre=pocket if shells==null else model*shells
				var pad=centre-barrel*.029+rot.x*(.012 if fx.incoming==1 else .0)+below*.0007
				nest=nest.lerp(pad,rim_feed)
			# Lift off briskly at the two ends instead of dragging the
			# curved pad down the wooden fore-end as the action swings.
			var clear=sqrt(maxf(.0,sin(PI*release)))
			left=guide.lerp(nest,release)+(rot.x*.131+below*.105)*clear
		elif feed:
			change.begin(fx,model,shift,u,first_person)
			pull=change.lift
		elif not look and fx.mode=="fire" and (fx.Book.bolt(code) or code=="awm"):
			change.take_action(fx)
		else:
			release=smoothstep(.035,.178,u)-smoothstep(.603,.787,u)
			pull=smoothstep(.211,.325,u)-smoothstep(.359,.564,u)
			var magazine=model*Vector3(.003,.431,.088)
			var path=magazine.lerp(shift+Vector3(.179,1.057,.218),pull)
			left=left.lerp(path,release)
			if not look and (fx.weapon_id in fx.Line.AIM or fx.Book.bolt(fx.weapon_id)):
				# The left hand supports the fore-end during the returning
				# bolt. Release the right grip, track the knob and reseat.
				var cycle=fx.bolt_phase(t)
				var lift=fx.bolt_lift(t)
				var rack=lift if (fx.weapon_id=="awm" or fx.Book.bolt(fx.weapon_id)) and fx.mode=="fire" else 0.
				if reload and fx.mode=="reload":
					rack=smoothstep(.54,.605,u)-smoothstep(.736,.85,u)
					cycle=smoothstep(.615,.672,u)-smoothstep(.675,.734,u)
				var knob=Vector3(-.054,.326-.093*cycle,-.011-.024*lift)
				lift_grip=rack
				right=right.lerp(model*knob,rack)-rot.x*.043*sin(PI*rack)
				forward_r=forward_r.slerp(rot.x,rack)
		var shooting=Fit.section(Fit.TRIGGER,code,Shapes.shooting(code))
		# A wrist can roll under a raised knob. The shooting grip is
		# measured in receiver space, independently of the shoulder pose.
		grip_axis=Fit.settle(Basis(rot.x,up,muzzle),shooting,-1)
		if lift_grip>0.:grip_axis=grip_axis.slerp(PistolFit.aim_axes(r_axis,forward_r),lift_grip)
		# Wrap the forestock with the supporting palm facing up. As the
		# magazine clears, roll the wrist to present the opposite pad.
		var stock_axis=muzzle.rotated(rot.x,joint_open)
		var wrap=.269 if shotgun else .39
		var bed=PistolFit.aim_axes(stock_axis,(-rot.x+stock_axis.cross(rot.x)*wrap).normalized())
		var hold=PistolFit.aim_axes(up,Vector3.BACK-rot.x*.163)
		if shotgun:hold=PistolFit.aim_axes(stock_axis,-rot.x)
		var carry=Fit.section(Fit.BRACE,code,Shapes.support(code))
		carrier_axis=Fit.settle(bed,carry,1).slerp(hold,release)
		var forms=Shapes.SHAPES
		var lever=forms.thin if shotgun else forms.mag
		var resting=Shapes.tween(carry,lever,release)
		if change.active:
			var palm=change.drive_left(model,left,carrier_axis,resting)
			left=palm[0];carrier_axis=palm[1];resting=palm[2];relax=change.relax
		if change.claw>0.:
			var knuckles=change.drive_right(model,right,grip_axis,shooting)
			right=knuckles[0];grip_axis=knuckles[1];shooting=knuckles[2]
		roff=-(grip_axis*digits.select(-1,shooting))
		loff=-(carrier_axis*digits.select(1,resting))
		if not shotgun:moving_parts(prop,fx,model,shift,u)
	else:
		var fp=first_person
		var dir=Vector3(.74,.51,.438).normalized()
		var edge=Vector3(.33,-.84,.34)
		var spacing=.313
		right=Vector3(-.206,1.31 if fp else 1.162,.315)
		var tool_key=Tools.model(g,g.active)
		if g.play.club() and not inspect:
			var form=Tools.club_pose(tool_key,t,fp,g.play.axe_guard,g.lock=="swing",g.pitch)
			dir=form[0];edge=form[1];right=form[2];spacing=form[3]
		elif g.play.fire_axe() and not inspect:
			var form=AXE_FORM.pose(t,fp,g.play.axe_guard,g.lock=="swing",g.pitch)
			dir=form[0];edge=form[1];right=form[2];spacing=form[3]
		elif g.play.guarding:
			dir=Vector3(.99,.136,.025).normalized()
			right=Vector3(-.206,1.467 if fp else 1.39,.385)
			spacing=.388
		elif g.lock=="swing":
			# Pull back over the right shoulder, lead with the broad edge,
			# slide the support palm down the handle and follow through.
			var travel=Vector3(.116+.48*smoothstep(.459,.605,t),0.,.96).normalized()
			var lift=.24+cut*1.51
			var sweep=travel*sin(lift)+Vector3.UP*cos(lift)
			var weight=high-settle
			dir=dir.slerp(sweep,weight).normalized()
			edge=edge.lerp(travel*cos(lift)-Vector3.UP*sin(lift),weight)
			var back=Vector3(-.093,1.37 if fp else 1.50,.324)
			var impact=Vector3(-.087,1.345 if fp else 1.254,.356)
			var trough=Vector3(.024,1.203 if fp else 1.131,.298)
			var lunge=smoothstep(.27,.486,t)
			right=right.lerp(back,high).lerp(impact,lunge).lerp(trough,smoothstep(.485,.649,t)).lerp(right,settle)
			spacing-=.092*high+.044*lunge-.136*settle
		elif inspect:
			var lift=smoothstep(.0,.28,t)-smoothstep(.725,.995,t)
			right=right.lerp(Vector3(-.193,1.368 if fp else 1.298,.328),lift)
			dir=dir.slerp(Vector3(.91,.299,.29).normalized(),lift)
			edge=edge.rotated(dir,(.29-.94*smoothstep(.33,.694,t))*lift)
		var blade=-edge.slide(dir).normalized()
		var turn=high-settle if g.lock=="swing" else 0.
		forward_r=Vector3.BACK.slerp(-blade,turn)
		forward_l=forward_r
		var tool_section=Shapes.SHAPES.rod if g.play.club() else Shapes.SHAPES.blade
		roff=-(PistolFit.aim_axes(dir,forward_r)*digits.select(-1,tool_section))
		loff=-(PistolFit.aim_axes(dir,forward_l)*digits.select(1,tool_section))
		if (not fp or g.play.fire_axe() or g.play.club()) and turn>0.:
			var follow=turn*smoothstep(.36,.54,t)
			roff=roff.lerp(-dir*.047-forward_r*.04-dir.cross(forward_r).normalized()*.021,follow)
			loff=loff.lerp(-dir*.05-forward_l*.035+dir.cross(forward_l).normalized()*.03,follow)
		right+=shift
		left=right+dir*spacing
		r_axis=dir;l_axis=dir
		var handle=Vector3(-.021,.118,0.) if g.play.fire_axe() else Vector3(0.,.298,0.)
		if g.play.club():
			handle=Tools.TOOLS[tool_key][5]
			if inspect:
				spacing=.228 if tool_key=="lug" else .261
				left=right+dir*spacing
		var rotation=Basis(blade,dir,blade.cross(dir))
		model=Transform3D(rotation,right-rotation*handle)
	if not display and g.toss.bearing():
		var lift=g.toss.gesture()*.57
		right+=lift;left+=lift;model.origin+=lift
	if not first_person or g.play.fire_axe() or g.play.club() or (gun and g.guns.custom() and g.guns.weapon_id not in g.guns.Book.GUNS):
		# Keep hands on the same rigid prop through the follow-through.
		var nudge=reach_shift(sk,1,left+loff)
		nudge+=reach_shift(sk,-1,right+roff+nudge)
		right+=nudge;left+=nudge;model.origin+=nudge
	last_right=right;last_left=left;last_model=model
	var rpose=wrist(sk,-1,right+roff,grip_axis.z if gun else Vector3.ZERO)
	var lpose=wrist(sk,1,left+loff,carrier_axis.z if gun else Vector3.ZERO)
	primary_error=rpose.origin.distance_to(right+roff)
	support_error=lpose.origin.distance_to(left+loff)
	if gun:
		PistolFit.orient(sk,-1,grip_axis)
		PistolFit.orient(sk,1,carrier_axis)
		open_hand=relax
	else:
		close_palm(sk,-1,right,r_axis,forward_r)
		close_palm(sk,1,left,l_axis,forward_l)
	rpose=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=model if first_person else rpose.affine_inverse()*model

func short_grip(sk,prop,shoulders,empty,inspect):
	var g=game
	var stance=0 if display else g.play.stance
	var sword=g.play.sword()
	var guard=.0 if display else g.play.knife_guard
	var attack=not display and g.lock=="punch"
	var form=Tools.Sword.pose(first_person,stance,g.pitch,guard,attack,g.elapsed,inspect,g.play.reverse_cut) if sword else KNIFE_FORM.pose(first_person,stance,g.pitch,guard,attack,g.elapsed,inspect,empty)
	var axis:Vector3=form[1]
	var edge:Vector3=form[2]
	var across:Vector3=edge.rotated(axis,-.165) if sword else Vector3.BACK.slide(axis).normalized().slerp(edge,.36)
	var right:Vector3=shoulders+form[0]
	if not display and g.toss.bearing():right+=g.toss.gesture()*.83
	var roff=-(PistolFit.aim_axes(axis,across)*digits.select(-1,Shapes.SHAPES.blade))
	right+=reach_shift(sk,-1,right+roff)
	var palm=wrist(sk,-1,right+roff)
	primary_error=palm.origin.distance_to(right+roff)
	close_palm(sk,-1,right,axis,across)
	last_right=right
	var rotation=Basis(edge,axis,edge.cross(axis))
	var key=Tools.model(g,g.active)
	var grip=Tools.TOOLS[key][5] if key in Tools.TOOLS else KNIFE_FORM.HANDLE
	last_model=Transform3D(rotation,right-rotation*grip)
	if not empty:
		var hand=sk.get_bone_global_pose(sk.find_bone("hand_r"))
		prop.transform=last_model if first_person else hand.affine_inverse()*last_model
	# In prone the free forearm supports the body on the ground.
	support_error=0.
	if not first_person and stance==2 and not g.play.guarding:
		last_left=sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
		return
	var left:Vector3=shoulders+form[3]
	var loff=Vector3(.031,-.01,-.061)
	left+=reach_shift(sk,1,left+loff)
	support_error=wrist(sk,1,left+loff).origin.distance_to(left+loff)
	close_palm(sk,1,left,Vector3.UP,Vector3.BACK)
	last_left=left

const PistolFit=preload("res://sidearm_fit.gd")

func pistol_grip(sk,prop,shoulders,look):
	var fx=game.guns
	var t=fx.progress()
	var u=fx.load_phase() if not display and fx.mode in ["reload","unload"] else 0.
	var code=Route.gun(fx.weapon_id)
	var feed=not display and fx.mode in ["reload","unload"] and code in Route.Fit.LAYOUT
	var inspect=smoothstep(0.,.29,t)-smoothstep(.7,1.,t) if not display and fx.mode=="inspect" else 0.
	var angle=smoothstep(.0,.23,u)-smoothstep(.69,.99,u)
	var draw=1.-smoothstep(0.,.92,t) if not display and fx.mode=="draw" else 0.
	var aim=0. if look else fx.sight_weight
	var tuck=0. if look else fx.clearance.tuck
	var rise=0. if first_person else clampf(game.pitch,-.87,.74)
	if look:rise=-.19
	rise=lerpf(rise+fx.kick-.68*draw,-1.26,tuck)
	var yaw=.92 if look else lerpf(.099+1.14*inspect+.42*angle,0.,aim)
	var roll=-.38*angle+.53*inspect*cos((t-.29)*TAU)
	if feed:
		var empty=fx.supply.state(game,fx.ammo,fx.equipped).rounds==0
		var cross=smoothstep(Route.SEAT,Route.CLAMP,u)-smoothstep(.794,.99,u) if fx.mode=="reload" and empty else .0
		roll+=(-.27+.83*cross)*angle
		yaw-=.074*angle
		rise+=.096*angle
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
	var muzzle=rot.y
	var up=-rot.z
	var handle=Vector3(0.,.042,.015)
	# Let both elbows extend as the pistol comes up. The support hand
	# wraps around the first three knuckles rather than crossing the guard.
	var right=shoulders+Vector3(-.078,-.110,.513)+Vector3(-.063,.092,-.163)*angle
	if first_person:
		var line_y=1.54-handle.z-fx.Book.sight_mm(fx.weapon_id)*.001-.0018
		var run=game.gait.carry*(1.-maxf(inspect,angle))
		right=Vector3(-.142,1.284,.235)+Vector3(-.022,.082,-.026)*angle+Vector3(-.025,-.09,-.062)*run
		if feed:right+=Vector3(.064,.036,.039)*angle
		right=right.lerp(Vector3(0.,line_y,.239),aim)
	else:
		if feed:
			right+=Vector3(.084,-.011,.107)*angle
			if game.play.stance==2:right.y+=.106*(smoothstep(.016,.14,u)-smoothstep(.553,.74,u))
		right=right.lerp(shoulders+Vector3(-.028,.072,.636).rotated(Vector3.RIGHT,-rise),aim)
	if look:right=shoulders+Vector3(-.101,-.173,.34)
	right+=Vector3(.051,.144,-.107)*inspect+Vector3(-.053,-.129,-.088)*draw-muzzle*fx.kick*.44
	right=right.lerp(shoulders+Vector3(-.16,-.139,.233),tuck)
	if not look and fx.mode=="bash":
		var check_pose=fx.bash.pose(fx,rot,right,shoulders,first_person)
		right=check_pose.origin;rot=check_pose.basis
		muzzle=rot.y;up=-rot.z
	if not display and game.toss.bearing():right+=game.toss.gesture()*.73
	var release=.0 if feed else smoothstep(.033,.19,u)-smoothstep(.62,.81,u)
	pull=smoothstep(.196,.319,u)-smoothstep(.359,.562,u)
	var magazine=right-up*(.033+.11*pull)+rot.x*(.082*pull)
	# Palm over the gripping knuckles. The support hand leaves along the
	# side of the frame, and follows the magazine until it is seated.
	var left=(right+rot.x*.018+muzzle*.024-up*.019).lerp(magazine,release)
	left+=rot.x*.036*sin(PI*release)
	left=left.lerp(shoulders+Vector3(.169,-.305 if first_person else -.191,.276),inspect)
	var palm_frame=Basis(rot.x,up,muzzle)
	var support=(palm_frame*Basis(Vector3.UP,-.116*(1.-release))).slerp(Basis(Vector3.RIGHT,.644)*Basis(Vector3.UP,-.57),inspect)
	var shape=Fit.section(Fit.TRIGGER,code,Shapes.shooting(code))
	var cup=Fit.section(Fit.BRACE,code,Shapes.SHAPES.square)
	palm_frame=Fit.settle(palm_frame,shape,-1)
	support=Fit.settle(support,cup,1).slerp(support,release)
	var roff=-(palm_frame*digits.select(-1,shape))
	var holding=Shapes.tween(cup,Shapes.SHAPES.slim,release)
	if feed:
		var model=Transform3D(rot,right-rot*handle)
		change.begin(fx,model,shoulders-Vector3.UP*1.41,u,first_person)
		pull=change.lift
		var touch=change.drive_left(model,left,support,holding)
		left=touch[0];support=touch[1];holding=touch[2]
		open_hand=change.relax
	var loff=-(support*digits.select(1,holding))
	if not first_person:
		var delta=reach_shift(sk,1,left+loff)
		delta+=reach_shift(sk,-1,right+roff+delta)
		right+=delta;left+=delta
	last_right=right;last_left=left
	last_model=Transform3D(rot,right-rot*handle)
	primary_error=wrist(sk,-1,right+roff,palm_frame.z).origin.distance_to(right+roff)
	support_error=wrist(sk,1,left+loff,support.z).origin.distance_to(left+loff)
	PistolFit.orient(sk,-1,palm_frame)
	PistolFit.orient(sk,1,support)
	var hand=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=last_model if first_person else hand.affine_inverse()*last_model
	var core=prop.get_child(0)
	for part in core.get_children():
		if part.name not in ["Slide","Mag1","Spur","Cylinder"]:continue
		if not part.has_meta("seated"):part.set_meta("seated",part.transform)
		var tr=core.transform*part.get_meta("seated")
		if part.name=="Mag1":
			part.visible=fx.part_visible()
			if change.active:tr=change.carried(game.left_hand)*tr
		elif part.name=="Spur":
			var axis=Vector3(0.,.016,-.039)
			tr=Transform3D(Basis(Vector3.RIGHT,-.695*clampf(fx.kick*13.,0.,1.)),axis)*Transform3D(Basis.IDENTITY,-axis)*tr
		elif part.name=="Cylinder":
			var axis=Vector3(.0,.055,-.049)
			var twirl=(smoothstep(.05,.33,t) if fx.mode=="fire" else 0.)*PI/3.
			tr=Transform3D(Basis(Vector3.UP,twirl),axis+Vector3(.046,.0,.005)*angle)*Transform3D(Basis.IDENTITY,-axis)*tr
		else:
			tr.origin.y-=.031*fx.slide_phase(u)
		part.transform=core.transform.affine_inverse()*tr

func hinge(p):
	const PIN=Vector3(0.,.338,-.046)
	return PIN+Basis(Vector3.RIGHT,joint_open)*(p-PIN)

func moving_parts(prop,fx,model,shift,u):
	var average=Vector3.ZERO
	var carried=0
	var core=prop.get_child(0)
	for part in core.get_children():
		if not part is MeshInstance3D:continue
		if not part.has_meta("seated"):part.set_meta("seated",part.transform)
		var rest:Transform3D=part.get_meta("seated")
		var tr=core.transform*rest
		var center=tr*part.get_aabb().get_center()
		var pivot=Vector3(0,.338,-.046)
		if part.name=="Mag1":
			part.visible=fx.part_visible()
			if change.active:tr=change.carried(game.left_hand)*tr
		elif part.name=="BoltCatch":
			if change.active:tr=change.control*tr
		elif part.name=="Bolt":
			if fx.weapon_id=="sling1":
				tr.origin.y-=.062*fx.carbine_bolt(u)
			elif change.active or (fx.mode=="fire" and (fx.weapon_id=="awm" or fx.Book.bolt(fx.weapon_id))):
				tr=change.control*tr
			elif fx.custom():
				var bolt=smoothstep(.615,.672,u)-smoothstep(.675,.734,u)
				var t=fx.progress()
				tr=Route.racking(bolt if fx.mode=="reload" else fx.bolt_phase(t),fx.bolt_lift(t))*tr
		elif part.name=="Pump":
			tr.origin.y-=.104*fx.bolt_phase(fx.progress())
		elif part.name=="Lever":
			var fulcrum=Vector3(0.,.376,.023)
			var cycle=fx.bolt_phase(fx.progress())
			tr=Transform3D(Basis(Vector3.RIGHT,-.97*cycle),fulcrum)*Transform3D(Basis.IDENTITY,-fulcrum)*tr
		elif part.name in BowLine.NAMES:
			var live=fx.supply.state(game,fx.ammo,fx.equipped).rounds>0
			var slack=BowLine.release(live,fx.mode,fx.progress(),u)
			part.transform=BowLine.pose(fx.weapon_id,part.name,slack)*rest
			continue
		elif part.name=="Quarrel":
			part.visible=fx.supply.state(game,fx.ammo,fx.equipped).rounds>0 or fx.mode=="reload" and u>=.42
			tr.origin+=(model.affine_inverse()*(shift+Vector3(.179,1.10,.218))-center)*pull
		elif part.name=="Barrel":
			tr=Transform3D(Basis(Vector3.RIGHT,joint_open),pivot)*Transform3D(Basis.IDENTITY,-pivot)*tr
		elif "sosgStock" in part.name or "Shells" in part.name:
			tr=Transform3D(Basis(Vector3.RIGHT,joint_open),pivot)*Transform3D(Basis.IDENTITY,-pivot)*tr
			if "Shells" in part.name:
				var which=1 if part.name=="##Shells_1" else 0
				var action=fx.shell_action(which)
				part.visible=action!=fx.Shell.ABSENT
				var axis=Basis(Vector3.RIGHT,joint_open)*Vector3.UP
				if action==fx.Shell.OUT:
					tr.origin-=axis*.154*smoothstep(.215,.335,u)
				elif action==fx.Shell.IN:
					var palm=model.affine_inverse()*(shift+Vector3(.215,1.135,.234))
					# Preserve lateral separation when carrying two rounds.
					palm.x+=center.x
					# Clear the rim sideways before the final straight push.
					var clearance=.084 if fx.equipped==3 else .042
					tr.origin+=(palm-hinge(center))*pull-axis*clearance*(smoothstep(.341,.409,u)-smoothstep(.409,.478,u))
					average+=tr*part.get_aabb().get_center()
					carried+=1
		else:continue
		part.transform=fx.mount_part(core,part.name,tr)
	return average/carried if carried else null
