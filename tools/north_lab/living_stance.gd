extends SkeletonModifier3D
# Idle is additive over the real stance. The base locomotion clip, stature
# modifier and held-item solver still own all translation and weapon contacts.
var signs
var view=false
var links={}
var joints=[]
var skull:Transform3D
var solver
const Response=preload("res://palm_flexion.gd")

func mount(state,sk:Skeleton3D,near:bool,grip):
	signs=state
	view=near
	name="ResponseHands" if view else "LivingStance"
	solver=grip
	for key in ["spine_01","spine_02","spine_03","neck_01","head","clavicle_l","clavicle_r"]:
		links[key]=sk.find_bone(key)
	for key in ["upperarm_l","lowerarm_l","hand_l"]:
		joints.append(sk.find_bone(key))
	if links.values().has(-1) or joints.has(-1):return
	skull=sk.get_bone_global_rest(links.head).affine_inverse()
	sk.add_child(self)

func turn(sk,k,angle):
	var frame=sk.get_bone_global_pose(k)
	frame.basis=Basis.from_euler(angle)*frame.basis
	sk.set_bone_global_pose(k,frame)

func _process_modification():
	if not signs or not is_instance_valid(signs.g) or signs.glance_only:return
	var sk=get_skeleton()
	if not sk or not sk.is_inside_tree():return
	if not view and signs.body_mix>.0001:
		var alive=signs.idle
		var push=signs.inhale*alive
		var look=signs.scan*alive
		var sway=signs.shift*alive
		var cough=signs.cough*signs.body_mix
		var ache=signs.ache*signs.body_mix
		var wipe=signs.reach if signs.anim=="wipe" else 0.
		var tremor=signs.shiver if signs.hands_clear and not signs.anim else .0
		var tuck=cough*.153+ache*.065+wipe*.031+tremor*.019
		var twist=.052*look-.05*cough+.024*wipe
		turn(sk,links.spine_01,Vector3(tuck*.43-.008*push,twist*.29,.026*sway))
		turn(sk,links.spine_02,Vector3(tuck*.41-.009*push,twist*.37,-.006*sway))
		turn(sk,links.spine_03,Vector3(tuck*.16+.005*push,twist*.34,-.02*cough))
		turn(sk,links.neck_01,Vector3(.036*cough+.056*ache,.029*look,-.009*sway+.01*wipe))
		turn(sk,links.head,Vector3(.105*cough+.061*ache+.074*wipe-.009*push+.025*absf(look),.129*look-.067*cough+.057*wipe,.031*look+.04*ache))
		var rise=push*.016+.036*cough+.058*tremor
		if signs.hands_clear:
			turn(sk,links.clavicle_l,Vector3(.0,-.017*push-.032*tremor,rise+.154*signs.reach))
			turn(sk,links.clavicle_r,Vector3(.0,.013*push+.029*tremor,-rise*.88))
	if signs.reach<=.0001 or not signs.hands_clear or (view and not signs.g.first):return
	raise_hand(sk)

func raise_hand(sk):
	var a=signs.reach
	var sweeping=signs.anim=="wipe"
	var path=signs.sweep
	var frame=sk.get_bone_global_pose(links.head)*skull
	var wrist=sk.get_bone_global_pose(joints[2])
	var goal:Vector3
	var along:Vector3
	# Draw the back of the glove across the brow, keeping the elbow
	# in front of the ribcage. For a cough the palm turns inward.
	var cap=signs.g.cap.visible
	var model=int(signs.g.female)+signs.g.identity.portrait_key()*2
	var lookout=.011 if cap else .0
	if sweeping:
		var gap=.063-.004*path+.007*sin(path*PI)+lookout+[.002,-.003,.003,-.005][model]
		goal=frame*Vector3(lerpf(.046,.163,path),1.707+sin(path*PI)*.003,gap)
		along=frame.basis*Vector3(-.973,.159-.143*path,-.059)
	else:
		var gap=[.109,.105,.106,.102][model]+(.057 if signs.g.mask.visible else 0.)
		goal=frame*Vector3(.066,1.538,gap-.002*signs.cough)
		along=frame.basis*Vector3(-.924,.176,.135)
	if view:
		# The first-person arms use their own projection and near plane.
		# Aim below the sight line at the start, sweep across, then lower.
		var seen=Vector3(lerpf(.041,.204,path),.103+.016*sin(path*PI),.193) if sweeping else Vector3(.07,-.137,.211)
		goal=seen+Vector3.UP*1.642
		along=Vector3(-.98,.091-.149*path,.08) if sweeping else Vector3(-.924,.176,.135)
	var upper=sk.get_bone_global_pose(joints[0]).origin
	var elbow=sk.get_bone_global_pose(joints[1]).origin
	var target=wrist.origin.lerp(goal,a)+Vector3(.041,.015,.244)*sin(PI*a)
	var u=upper.distance_to(elbow)
	var f=elbow.distance_to(wrist.origin)
	if minf(u,f)<.04:return
	var ray=upper.direction_to(target)
	var length=clampf(upper.distance_to(target),absf(u-f)+.003,u+f-.003)
	var aim=upper+length*ray
	# Transport the elbow bend with the whole arm before blending toward
	# its lifted position. Projecting against a changing ray directly
	# can invert the elbow at the start of a cough.
	var bias=Vector3(.818,-.58,.47) if sweeping else Vector3(.642,-.82,.41)
	var initial=upper.direction_to(wrist.origin)
	var prior=Quaternion(initial,ray)*(elbow-upper).slide(initial)
	var pole=prior.normalized().lerp(bias.slide(ray).normalized(),smoothstep(.0,.79,a))
	if pole.is_zero_approx():pole=solver.perpendicular(ray)
	var span=(u*u+length*length-f*f)*.5/length
	var next=upper+span*ray+pole.normalized()*sqrt(maxf(u*u-span*span,0.))
	solver.point(sk,joints[0],joints[1],next-upper)
	solver.point(sk,joints[1],joints[2],aim-next)
	var contact=sk.get_bone_global_pose(joints[2])
	var desired=Response.contact(solver,sk,along,Basis.IDENTITY if view else frame.basis,sweeping).orthonormalized()
	contact.basis=wrist.basis.orthonormalized().slerp(desired,a)
	sk.set_bone_global_pose(joints[2],contact)
	# Sleeve twist follows two distinct rotations. A gun grip's choice of
	# wrap can cross a half-turn while the palm is turning toward the lips.
	var lower=sk.get_bone_global_pose(joints[1])
	var axis=lower.origin.direction_to(contact.origin)
	var twist=lerpf(.0,-.549 if sweeping else 1.14,smoothstep(.0,.93,a))
	lower.basis=Basis(axis,twist)*lower.basis
	sk.set_bone_global_pose(joints[1],lower)
	sk.set_bone_global_pose(joints[2],contact)
