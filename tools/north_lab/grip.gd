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

func curl_grip(sk,side,goal,rod):
	var suffix="_r" if side<0 else "_l"
	var hand=sk.find_bone("hand"+suffix)
	var ring=sk.find_bone("ring_01"+suffix)
	var pinky=sk.find_bone("pinky_01"+suffix)
	var origin=sk.get_bone_global_rest(hand)
	var a=sk.get_bone_global_rest(ring).origin
	var b=sk.get_bone_global_rest(pinky).origin
	var pose=sk.get_bone_global_pose(hand)
	var up=rod.cross(Vector3.BACK).normalized()
	if up.y<0.:up=-up
	var rest=axes((a+b)*.5-origin.origin,b-a)
	var hold=axes(goal+up*.028-pose.origin,rod*side)
	pose.basis=hold*rest.inverse()*origin.basis
	sk.set_bone_global_pose(hand,pose)
	var toward=up.cross(rod).normalized()
	if toward.z<0.:toward=-toward
	for finger in ["ring","pinky"]:
		var joint=sk.find_bone(finger+"_01"+suffix)
		var next=sk.find_bone(finger+"_02"+suffix)
		point(sk,joint,next,toward*.93-up*.34)
		point(sk,next,sk.find_bone(finger+"_03"+suffix),-up-toward*.4)
	var thumb=sk.find_bone("thumb_01"+suffix)
	point(sk,thumb,sk.find_bone("thumb_02"+suffix),toward-.43*up)
	point(sk,sk.find_bone("thumb_02"+suffix),sk.find_bone("thumb_03"+suffix),toward+.36*up)

func _process_modification():
	var g=game
	if not is_instance_valid(g) or not g.active:return
	var sk=get_skeleton()
	if not sk or not sk.is_inside_tree():return
	var prop=g.pov_prop if first_person else g.hand_prop
	if not is_instance_valid(prop):return
	var gun=g.guns.equipped>=0
	var inspect=g.lock=="present" and not g.held
	if gun:
		if first_person or g.lock!="":return
	elif not g.play.long_item() or (g.lock not in ["","swing"] and not inspect):return
	if first_person and not g.hand_view.visible:return
	var shoulders=(sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin+sk.get_bone_global_pose(sk.find_bone("upperarm_l")).origin)*.5
	var low=shoulders.y-1.41 if not first_person else 0.
	var shift=Vector3(0.,low,shoulders.z if not first_person else 0.)
	var right:Vector3
	var left:Vector3
	var model:Transform3D
	var pull=0.
	if gun:
		var fx=g.guns
		var t=clampf(1.-fx.remaining/fx.duration,0.,1.) if fx.duration else 1.
		var reload=fx.mode in ["reload","unload"]
		var check=sin(PI*t) if fx.mode=="inspect" else 0.
		var angle=sin(PI*t) if reload else 0.
		var draw=(1.-smoothstep(0.,.94,t)) if fx.mode=="draw" else 0.
		var rise=clampf(g.pitch*.74,-.59,.55)+fx.kick-.28*angle-.68*draw
		var rot=Basis(Vector3.UP,.17+.77*check)*Basis(Vector3.RIGHT,PI*.5-rise)*Basis(Vector3.UP,.54*angle+.36*check)
		right=shift+Vector3(-.124,1.299+.048*check-.11*draw,.232-fx.kick)
		var muzzle=rot.y
		var up=-rot.z
		model=Transform3D(rot,right+up*.078-muzzle*(.268 if fx.equipped==0 else .187))
		left=right+muzzle*.247+up*.074
		if reload:
			var progress=t*.52 if fx.mode=="unload" else t
			pull=smoothstep(.13,.42,progress)-smoothstep(.59,.84,progress)
			var mag=right+muzzle*.115-up*.039
			left=left.lerp(mag,smoothstep(0.,.13,progress)-smoothstep(.84,1.,progress))
			left=left.lerp(shift+Vector3(.18,1.005,.202),pull)
	else:
		var brace=g.play.guarding
		var t=clampf(g.elapsed/g.anim.get_animation(g.lock).length,0.,1.) if g.lock else 0.
		var dir=Vector3(.78,.56,.29).normalized()
		right=Vector3(-.235,1.299 if first_person else 1.127,.331)
		if brace:
			dir=Vector3(.99,.136,.025).normalized()
			right=Vector3(-.24,1.471 if first_person else 1.413,.419)
		elif g.lock=="swing":
			var lift=smoothstep(0.,.26,t)
			var arc=smoothstep(.26,.57,t)
			var recover=smoothstep(.59,1.,t)
			dir=dir.lerp(Vector3(.12,1.,.07),lift).lerp(Vector3(.38,-.14,.91),arc).lerp(dir,recover).normalized()
			right=right.lerp(Vector3(-.135,1.488,.294),lift).lerp(Vector3(-.105,1.24,.436),arc).lerp(right,recover)
		elif inspect:
			var lift=sin(PI*t)
			right+=Vector3(.056,.011,.035)*lift
			dir=dir.lerp(Vector3(.94,.36,.03),lift).normalized()
		var blade=Vector3(.04,.69,.72).slide(dir).normalized()
		if inspect:blade=blade.rotated(dir,sin(t*TAU)*1.07)
		right+=shift
		left=right+dir*(.383 if brace else .328)
		model=Transform3D(Basis(blade,dir,blade.cross(dir)),right-dir*(.118 if g.active=="axe" else .298)+blade*(.029 if g.active=="axe" else 0.))
	var rpose=wrist(sk,-1,right-Vector3(-.004,0,.071))
	var lpose=wrist(sk,1,left-Vector3(.004,0,.071))
	primary_error=rpose.origin.distance_to(right-Vector3(-.004,0,.071))
	support_error=lpose.origin.distance_to(left-Vector3(.004,0,.071))
	if not gun:
		curl_grip(sk,-1,right,model.basis.y)
		curl_grip(sk,1,left,model.basis.y)
		rpose=sk.get_bone_global_pose(sk.find_bone("hand_r"))
	prop.transform=model if first_person else rpose.affine_inverse()*model
	if gun and g.guns.equipped==0:
		var mag=prop.find_child("Mag1",true,false)
		if mag:
			mag.visible=g.guns.ammo[0].loaded or g.guns.mode=="reload"
			if not mag.has_meta("inserted"):mag.set_meta("inserted",mag.position)
			mag.position=mag.get_meta("inserted")+model.basis.inverse()*Vector3(.165,-.245,-.13)*pull/mag.get_parent().scale.y
