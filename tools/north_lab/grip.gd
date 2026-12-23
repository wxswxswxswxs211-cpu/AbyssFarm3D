extends SkeletonModifier3D
# The imported viewmodel has its own hand rig. World weapons and melee use
# two wrist targets in character space, applied after the locomotion clip.
var game
var first_person=false
var support_error=0.
var primary_error=0.

func bind(g,sk,fp):
	game=g
	first_person=fp
	sk.add_child(self)

func point(sk,bone,next,direction):
	var pose=sk.get_bone_global_pose(bone)
	var previous=sk.get_bone_global_pose(next).origin-pose.origin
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
	var forward=origin.direction_to(goal)
	var reach=clampf(origin.distance_to(goal),absf(a-b)+.003,a+b-.002)
	var bend=Vector3((.37 if first_person else .69)*side,-.94,-.19).slide(forward).normalized()
	var along=(a*a-b*b+reach*reach)/(2.*reach)
	var elbow=origin+forward*along+bend*sqrt(maxf(0.,a*a-along*along))
	point(sk,u,f,elbow-origin)
	point(sk,f,h,origin+forward*reach-elbow)
	return sk.get_bone_global_pose(h)

func axes(a,b):
	var n=a.normalized()
	var across=b.slide(n).normalized()
	return Basis(n,across,n.cross(across))

# Align the two finger chains and thumb to a cylinder. The hand keeps a
# consistent side of the handle even as the blade crosses the horizon.
func close_palm(sk,side,goal,axis,across):
	var suffix="_r" if side<0 else "_l"
	var hand=sk.find_bone("hand"+suffix)
	var ring=sk.find_bone("ring_01"+suffix)
	var pinky=sk.find_bone("pinky_01"+suffix)
	var rest=sk.get_bone_global_rest(hand)
	var a=sk.get_bone_global_rest(ring).origin
	var b=sk.get_bone_global_rest(pinky).origin
	var pose=sk.get_bone_global_pose(hand)
	var rod=axis.normalized()*side
	var forward=across.slide(rod).normalized()
	var inward=forward.cross(rod).normalized()
	var target=goal+forward*.009-inward*.021-pose.origin
	if target.slide(rod).length()<.01:target=forward
	var basis=axes(target.normalized(),rod)
	pose.basis=basis*axes((a+b)*.5-rest.origin,b-a).inverse()*rest.basis
	sk.set_bone_global_pose(hand,pose)
	for joint in [ring,pinky]:
		var finger="ring" if joint==ring else "pinky"
		var tip=sk.find_bone(finger+"_02"+suffix)
		point(sk,joint,tip,inward+.29*forward)
		point(sk,tip,sk.find_bone(finger+"_03"+suffix),-forward+.45*inward)
	var thumb=sk.find_bone("thumb_01"+suffix)
	var knuckle=sk.find_bone("thumb_02"+suffix)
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
	if not is_instance_valid(g) or not g.active:return
	var sk=get_skeleton()
	if not sk or not sk.is_inside_tree():return
	var prop=display_prop if display else g.pov_prop if first_person else g.hand_prop
	if not is_instance_valid(prop):return
	var gun=g.guns.equipped>=0
	var inspect=g.lock=="present" and not g.held
	if gun:
		if (first_person and not g.guns.break_action()) or g.lock!="":return
	elif not g.play.long_item() or (g.lock not in ["","swing"] and not inspect):return
	if first_person and not g.hand_view.visible:return
	var look=display or g.portrait
	var t=clampf(g.elapsed/g.anim.get_animation(g.lock).length,0.,1.) if g.lock else 0.
	# Rotate about the spine instead of pulling one wrist across the body.
	var high=smoothstep(0.,.29,t)
	var cut=smoothstep(.307,.626,t)
	var settle=smoothstep(.61,.984,t)
	var torque=0.
	if g.lock=="swing" and not first_person:torque=-.36*high+.67*cut-.31*settle
	if gun and g.guns.mode in ["reload","unload","inspect"]:
		torque=.15*sin(PI*g.guns.progress())
	if look:torque=.15
	if absf(torque)>.0001:
		var bone=sk.find_bone("spine_03")
		var torso=sk.get_bone_global_pose(bone)
		torso.basis=Basis(Vector3.UP,torque)*torso.basis
		sk.set_bone_global_pose(bone,torso)
		var head=sk.find_bone("head")
		var pose=sk.get_bone_global_pose(head)
		var tilt=.20 if look else .16 if gun else .065
		pose.basis=Basis(Vector3.UP,-torque*.71)*Basis(Vector3.RIGHT,tilt*minf(1.,absf(torque)*7.))*pose.basis
		sk.set_bone_global_pose(head,pose)
	var shoulders=(sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin+sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin)*.5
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
		var shotgun=fx.equipped==1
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
		var roll=.12 if look else -.42*angle+.43*check*cos((t-.29)*PI*2.)
		var rot=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,roll)
		var muzzle=rot.y
		var up=-rot.z
		right=shift+Vector3(-.12,1.294-.112*draw,.197-fx.kick*.71)
		if look:right=shift+Vector3(-.128,1.235,.258)
		right+=Vector3(-.012,.046,.057)*check+Vector3(-.016,-.008,.057)*angle
		if first_person:
			right=shift+Vector3(-.107,1.325,.177)+Vector3(-.012,.073,.09)*angle
			rot=Basis(Vector3.UP,.145+.967*angle)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,-.194*angle)
			muzzle=rot.y;up=-rot.z
		var handle=Vector3(0.,.144,-.012) if shotgun else Vector3(.003,.291,.056)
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
		if g.play.guarding:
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
		right+=shift
		left=right+dir*spacing
		r_axis=dir;l_axis=dir
		model=Transform3D(Basis(blade,dir,blade.cross(dir)),right-dir*(.118 if g.active=="axe" else .298)+blade*(.021 if g.active=="axe" else 0.))
	last_right=right;last_left=left;last_model=model
	var rpose=wrist(sk,-1,right+roff)
	var lpose=wrist(sk,1,left+loff)
	primary_error=rpose.origin.distance_to(right+roff)
	support_error=lpose.origin.distance_to(left+loff)
	close_palm(sk,-1,right,r_axis,forward_r)
	close_palm(sk,1,left,l_axis,forward_l)
	rpose=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=model if first_person else rpose.affine_inverse()*model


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
