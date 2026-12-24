extends SkeletonModifier3D
const AXE_FORM=preload("res://axe_form.gd")
const KNIFE_FORM=preload("res://knife_form.gd")
# The imported viewmodel has its own hand rig. World weapons and melee use
# two wrist targets in character space, applied after the locomotion clip.
var game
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

func wrist(sk,side,goal):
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
	var along=(a*a-b*b+reach*reach)/(2.*reach)
	var elbow=origin+forward*along+bend*sqrt(maxf(0.,a*a-along*along))
	point(sk,u,f,elbow-origin)
	point(sk,f,h,origin+forward*reach-elbow)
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

# Align the available finger chains and thumb to a cylinder. The hand keeps a
# consistent side of the handle even as the blade crosses the horizon.
func close_palm(sk,side,goal,axis,across):
	var suffix="_r" if side<0 else "_l"
	var hand=sk.find_bone("hand"+suffix)
	var refs=palm_reference(sk,suffix)
	if refs.size()!=2 or axis.length_squared()<.000001:return
	var ring=refs[0]
	var pinky=refs[1]
	var rest=sk.get_bone_global_rest(hand)
	var a=sk.get_bone_global_rest(ring).origin
	var b=sk.get_bone_global_rest(pinky).origin
	var pose=sk.get_bone_global_pose(hand)
	var rod=axis.normalized()*side
	var forward=across.slide(rod).normalized()
	if forward.is_zero_approx():forward=perpendicular(rod)
	if a.distance_squared_to(b)<.00000001:return
	var inward=forward.cross(rod).normalized()
	var target=goal+forward*.009-inward*.021-pose.origin
	if target.slide(rod).length()<.01:target=forward
	var basis=axes(target.normalized(),rod)
	pose.basis=basis*axes((a+b)*.5-rest.origin,b-a).inverse()*rest.basis
	sk.set_bone_global_pose(hand,pose)
	var digits=["index","middle","ring","pinky"] if game.active in ["axe","knife",""] else ["middle","ring","pinky"]
	var compact=game.active in ["knife","pistol",""]
	for finger in digits:
		if missing_chains.has(finger+suffix):continue
		var joint=sk.find_bone(finger+"_01"+suffix)
		var tip=sk.find_bone(finger+"_02"+suffix)
		var spread=.44 if finger=="index" else .38 if finger=="middle" else (.29 if finger=="ring" else .22)
		point(sk,joint,tip,inward+spread*forward)
		var end=sk.find_bone(finger+"_03"+suffix)
		point(sk,tip,end,-forward+(-.39 if compact else .16+spread)*inward)
		if compact:
			var curl=sk.get_bone_global_pose(end)
			curl.basis=Basis(rod,-.81)*curl.basis
			sk.set_bone_global_pose(end,curl)
	if missing_chains.has("thumb"+suffix):return
	var thumb=sk.find_bone("thumb_01"+suffix)
	var knuckle=sk.find_bone("thumb_02"+suffix)
	if compact and side<0:
		point(sk,thumb,knuckle,inward+.97*forward-.93*rod)
		point(sk,knuckle,sk.find_bone("thumb_03"+suffix),forward+.65*inward-.23*rod)
	else:
		point(sk,thumb,knuckle,inward+.25*forward-.34*rod)
		point(sk,knuckle,sk.find_bone("thumb_03"+suffix),forward+.27*rod)

# One rig for the field character and the independently rotating inventory copy.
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

func _process_modification():
	var g=game
	if not is_instance_valid(g):return
	var empty=not g.active and (g.lock=="punch" or g.play.guarding or g.play.knife_guard>0.)
	if not g.active and not empty:return
	var sk=get_skeleton()
	if not sk or not sk.is_inside_tree():return
	if not supports_grip(sk):return
	var prop=display_prop if display else g.pov_prop if first_person else g.hand_prop
	if not empty and not is_instance_valid(prop):return
	var gun=g.guns.equipped>=0
	var inspect=g.lock=="present" and not g.held
	var knife=g.active=="knife" or empty
	if gun:
		if (first_person and not g.guns.break_action()) or g.lock!="":return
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
	if g.active=="axe" and g.lock=="swing":
		var phases=AXE_FORM.swing(t)
		high=phases.x;cut=phases.y;settle=phases.z
	# Bring the support shoulder forward to leave room for the stock.
	var rifle=gun and not first_person and g.guns.equipped==0
	var torque=-.57 if rifle else 0.
	if knife and g.lock=="punch" and not first_person:
		var phase=KNIFE_FORM.phases(g.elapsed)
		torque=-.21*phase.x+.57*phase.y-.36*phase.z
	if g.lock=="swing" and not first_person:torque=-.36*high+.67*cut-.31*settle
	if not display and g.play.stance==2:torque*=.28
	if gun and g.guns.mode in ["reload","unload","inspect"]:
		torque=lerpf(torque,.15,sin(PI*g.guns.progress()))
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
	if gun and g.active=="pistol":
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
	if gun:
		var fx=g.guns
		var shotgun=fx.equipped in [1,3]
		t=fx.progress()
		var reload=not display and fx.mode in ["reload","unload"]
		var u=fx.load_phase() if reload else 0.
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
		var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
		var muzzle=rot.y
		var up=-rot.z
		right=shift+Vector3(-.12,1.294-.112*draw,.197-fx.kick*.71)
		if look:right=shift+Vector3(-.128,1.235,.258)
		right+=Vector3(-.012,.046,.057)*check+Vector3(-.016,-.008,.109 if rifle else .057)*angle
		if first_person:
			right=shift+Vector3(-.107,1.325,.177)+Vector3(-.012,.073,.09)*angle
			rot=Basis(Vector3.UP,lerpf(.145+.967*angle,.72,tuck))*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,-.194*angle)
			muzzle=rot.y;up=-rot.z
		var handle=Vector3(0.,.144,-.012) if shotgun else Vector3(.003,.291,.056)
		if rifle and not look:
			var shoulder=sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin
			var seat=shoulder+Vector3(.034,-.046,.112)-muzzle*fx.kick*.36
			var heel=Vector3(0.,.016,-.026)
			right=right.lerp(seat+rot*(handle-heel),1.-maxf(maxf(draw,angle),check))
		if not look:right=right.lerp(shift+Vector3(-.176,1.214,.074),tuck)
		var front=Vector3(0.,.376,-.034) if shotgun else Vector3(0.,.526,-.009)
		model=Transform3D(rot,right-rot*handle)
		left=model*front
		roff=-rot.x*.028-muzzle*.066-up*.006
		if shotgun:roff=Vector3(-.045,-.006,-.054)
		forward_r=muzzle
		forward_l=-rot.x
		loff=rot.x*.049-muzzle*.052-up*.045
		r_axis=up
		l_axis=muzzle
		if shotgun:
			joint_open=.87*(smoothstep(.096,.247,u)-smoothstep(.568,.68,u))
			var release=smoothstep(.125,.26,u)-smoothstep(.54,.715,u)
			pull=smoothstep(.21,.316,u)-smoothstep(.322,.452,u)
			var chamber=model*hinge(Vector3(0,.218,-.060))
			left=left.lerp(chamber,release).lerp(shift+Vector3(.215,1.135,.234),pull)
			loff=loff.lerp(Vector3(.068,-.022,-.037),release)
			l_axis=muzzle.slerp(up,release)
			forward_l=forward_l.slerp(Vector3(-.65,0.,.76).normalized(),release)
		else:
			var release=smoothstep(.035,.178,u)-smoothstep(.603,.787,u)
			pull=smoothstep(.211,.325,u)-smoothstep(.359,.564,u)
			var magazine=model*Vector3(.003,.431,.088)
			var path=magazine.lerp(shift+Vector3(.179,1.057,.218),pull)
			left=left.lerp(path,release)
			loff=loff.lerp(Vector3(.048,-.028,-.049),release)
			l_axis=muzzle.slerp(up,release)
			forward_l=forward_l.slerp(Vector3.BACK,release)
		moving_parts(prop,fx,model,shift,u)
	else:
		var fp=first_person
		var dir=Vector3(.74,.51,.438).normalized()
		var edge=Vector3(.33,-.84,.34)
		var spacing=.313
		right=Vector3(-.206,1.31 if fp else 1.162,.315)
		if g.active=="axe" and not inspect:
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
		roff=-forward_r*.059-dir.cross(forward_r).normalized()*.034
		loff=-forward_l*.059+dir.cross(forward_l).normalized()*.034
		if (not fp or g.active=="axe") and turn>0.:
			var follow=turn*smoothstep(.36,.54,t)
			roff=roff.lerp(-dir*.047-forward_r*.04-dir.cross(forward_r).normalized()*.021,follow)
			loff=loff.lerp(-dir*.05-forward_l*.035+dir.cross(forward_l).normalized()*.03,follow)
		right+=shift
		left=right+dir*spacing
		r_axis=dir;l_axis=dir
		model=Transform3D(Basis(blade,dir,blade.cross(dir)),right-dir*(.118 if g.active=="axe" else .298)+blade*(.021 if g.active=="axe" else 0.))
	if not first_person or g.active=="axe":
		# Keep hands on the same rigid prop through the follow-through.
		var nudge=reach_shift(sk,1,left+loff)
		nudge+=reach_shift(sk,-1,right+roff+nudge)
		right+=nudge;left+=nudge;model.origin+=nudge
	last_right=right;last_left=left;last_model=model
	var rpose=wrist(sk,-1,right+roff)
	var lpose=wrist(sk,1,left+loff)
	primary_error=rpose.origin.distance_to(right+roff)
	support_error=lpose.origin.distance_to(left+loff)
	close_palm(sk,-1,right,r_axis,forward_r)
	close_palm(sk,1,left,l_axis,forward_l)
	if not first_person:
		sleeve_roll(sk,-1)
		sleeve_roll(sk,1)
	rpose=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=model if first_person else rpose.affine_inverse()*model

func short_grip(sk,prop,shoulders,empty,inspect):
	var g=game
	var stance=0 if display else g.play.stance
	var form=KNIFE_FORM.pose(first_person,stance,g.pitch,0. if display else g.play.knife_guard,not display and g.lock=="punch",g.elapsed,inspect,empty)
	var axis:Vector3=form[1]
	var edge:Vector3=form[2]
	var across:Vector3=Vector3.BACK.slide(axis).normalized().slerp(edge,.36)
	var normal=across.cross(axis)
	var right:Vector3=shoulders+form[0]
	var roff=-across*.065+normal*.027
	right+=reach_shift(sk,-1,right+roff)
	var palm=wrist(sk,-1,right+roff)
	primary_error=palm.origin.distance_to(right+roff)
	close_palm(sk,-1,right,axis,across)
	sleeve_roll(sk,-1)
	last_right=right
	var rotation=Basis(edge,axis,edge.cross(axis))
	last_model=Transform3D(rotation,right-rotation*KNIFE_FORM.HANDLE)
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
	sleeve_roll(sk,1)
	last_left=left

func pistol_grip(sk,prop,shoulders,look):
	var fx=game.guns
	var t=fx.progress()
	var u=fx.load_phase() if not display and fx.mode in ["reload","unload"] else 0.
	var inspect=smoothstep(0.,.29,t)-smoothstep(.7,1.,t) if not display and fx.mode=="inspect" else 0.
	var angle=smoothstep(.0,.23,u)-smoothstep(.69,.99,u)
	var draw=1.-smoothstep(0.,.92,t) if not display and fx.mode=="draw" else 0.
	var aim=fx.ads and not look
	var tuck=0. if look else fx.clearance.tuck
	var rise=0. if first_person else clampf(game.pitch,-.87,.74)
	if look:rise=-.19
	rise=lerpf(rise+fx.kick-.68*draw,-1.26,tuck)
	var yaw=.92 if look else 0. if aim else .115+.88*inspect+.37*angle
	var roll=-.32*angle+.67*inspect*cos((t-.29)*TAU)
	var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
	var muzzle=rot.y
	var up=-rot.z
	var handle=Vector3(0.,.042,.015)
	var right=shoulders+Vector3(-.135,-.103,.378)+Vector3(-.017,.085,-.038)*angle
	if aim:
		right=Vector3(0.,1.453,.278) if first_person else shoulders+Vector3(-.058,.067,.398).rotated(Vector3.RIGHT,-rise)
	if look:right=shoulders+Vector3(-.101,-.173,.34)
	right+=Vector3(.042,.087,-.034)*inspect+Vector3(-.053,-.129,-.088)*draw-muzzle*fx.kick*.44
	right=right.lerp(shoulders+Vector3(-.16,-.139,.233),tuck)
	var release=smoothstep(.033,.19,u)-smoothstep(.62,.81,u)
	pull=smoothstep(.196,.319,u)-smoothstep(.359,.562,u)
	var magazine=right-up*(.033+.11*pull)+rot.x*(.082*pull)
	var left=(right+rot.x*.043+muzzle*.015-up*.011).lerp(magazine,release)
	left=left.lerp(shoulders+Vector3(.137,-.165,.293),inspect)
	var roff=-rot.x*.026-muzzle*.065
	var loff=rot.x*.033-muzzle*.055
	var delta=reach_shift(sk,1,left+loff)
	delta+=reach_shift(sk,-1,right+roff+delta)
	right+=delta;left+=delta
	last_right=right;last_left=left
	last_model=Transform3D(rot,right-rot*handle)
	primary_error=wrist(sk,-1,right+roff).origin.distance_to(right+roff)
	support_error=wrist(sk,1,left+loff).origin.distance_to(left+loff)
	close_palm(sk,-1,right,up,muzzle)
	close_palm(sk,1,left,up,muzzle)
	sleeve_roll(sk,-1);sleeve_roll(sk,1)
	var hand=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=last_model if first_person else hand.affine_inverse()*last_model
	var core=prop.get_child(0)
	for part in core.get_children():
		if part.name not in ["Slide","Mag1"]:continue
		if not part.has_meta("seated"):part.set_meta("seated",part.transform)
		var tr=core.transform*part.get_meta("seated")
		if part.name=="Mag1":
			part.visible=fx.part_visible()
			tr.origin+=Vector3(.082,0.,.11)*pull
		else:
			var rack=smoothstep(.625,.696,u)-smoothstep(.7,.767,u)
			tr.origin.y-=.031*maxf(rack,clampf(fx.kick*48.,0.,1.))
		part.transform=core.transform.affine_inverse()*tr

func hinge(p):
	const PIN=Vector3(0.,.338,-.046)
	return PIN+Basis(Vector3.RIGHT,joint_open)*(p-PIN)

func moving_parts(prop,fx,model,shift,u):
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
			var offset=model.affine_inverse()*(shift+Vector3(.179,1.10,.218))-center
			tr.origin+=offset*pull
		elif part.name=="Bolt":
			var bolt=smoothstep(.615,.672,u)-smoothstep(.675,.734,u)
			if fx.mode=="reload" and not fx.ammo[0].rounds:tr.origin.y-=.062*bolt
		elif "sosgStock" in part.name or "Shells" in part.name:
			tr=Transform3D(Basis(Vector3.RIGHT,joint_open),pivot)*Transform3D(Basis.IDENTITY,-pivot)*tr
			if "Shells" in part.name:
				part.visible=fx.part_visible()
				var axis=Basis(Vector3.RIGHT,joint_open)*Vector3.UP
				if u<.345:
					tr.origin-=axis*.154*smoothstep(.215,.335,u)
				else:
					var palm=model.affine_inverse()*(shift+Vector3(.215,1.135,.234))
					tr.origin+=(palm-hinge(center))*pull-axis*.042*(smoothstep(.341,.409,u)-smoothstep(.409,.478,u))
		else:continue
		part.transform=core.transform.affine_inverse()*tr
