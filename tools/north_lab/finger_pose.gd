extends RefCounted
# Pose all five chains in the same hand frame. Each angle is relative to
# the preceding knuckle. The thumb has its own opposition and pronation.
const Hand=preload("res://hand_surface.gd")
const REFLECT=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LOOSE=[Vector3(10,19,8),Vector3(14,24,11),Vector3(18,28,14),Vector3(21,31,17)]
const RELAXED=[7.,.3,-5.,-12.]
const TOGETHER=[1.,-1.5,-2.,-5.]
const FIST=[Vector3(79,99,61),Vector3(89,105,62),Vector3(90,105,64),Vector3(87,99,62)]
const THUMB_OPEN=[Vector3(.42,.71,.61),Vector3(.433,.58,.727),Vector3(.39,.49,.77)]
const Response=preload("res://palm_flexion.gd")
const Grip=preload("res://grasp_shapes.gd")
var dominant=[]
var other=[]
func select(side,section):
	if side<0:dominant=section
	else:other=section
	return section[0]*.001*Vector3(-side,1,1)

func reset():
	dominant=[];other=[]

func thumb_axis(section,i):
	var heading=deg_to_rad(section[1][i])
	var pitch=deg_to_rad(section[2][i])
	return Vector3(sin(heading)*cos(pitch),sin(pitch),cos(heading)*cos(pitch))

var index=[]
var homes=[]
var token=0
var version=-1

func prepare(sk):
	if sk.get_instance_id()==token and sk.get_version()==version:return not index.is_empty()
	token=sk.get_instance_id()
	version=sk.get_version()
	index.clear();homes.clear()
	if sk.find_bone("pinky_flex3_l")<0:return false
	Hand.ensure()
	for suffix in ["_r","_l"]:
		for label in Hand.key_list:
			var i=sk.find_bone(label+suffix)
			if i<0:
				index.clear()
				return false
			index.append(i)
			homes.append(sk.get_bone_rest(i).basis)
	return true

func drive(rig,sk):
	if not is_instance_valid(sk) or not prepare(sk):return
	var g=rig.game
	for side in [-1,1]:
		var right=side<0
		var choice_set=dominant if right else other
		var pressure=0. if choice_set.is_empty() else 1.
		var opposition=.8
		var punching=false
		var release=.0
		var aim=.0
		var trigger=.0
		var finger_clear=false
		if not right and not rig.display and is_instance_valid(g) and g.signs.hands_clear and g.signs.reach>.0 and not g.active and not g.held:
			choice_set=Response.BROW if g.signs.anim=="wipe" else Response.COUGH
			pressure=g.signs.reach
		elif not rig.display and g.toss.returning(g):
			release=.86*smoothstep(.0,.21,g.toss.follow/g.toss.RECOVER)
		elif rig.posed and not rig.cargo.in_use(g) and g.guns.equipped>=0:
			var fx=g.guns
			var u=fx.load_phase() if fx.mode in ["reload","unload"] and not rig.display else .0
			if right:
				finger_clear=fx.mode!="bash"
				aim=fx.sight_weight
				if fx.mode=="fire":
					var manual=fx.Book.bolt(fx.weapon_id) or fx.weapon_id=="awm"
					trigger=1.-(smoothstep(.009,.095,fx.progress()) if manual else smoothstep(.23,.71,fx.progress()))
				if rig.change.claw>0.:
					finger_clear=choice_set.size()>=12
					trigger*=1.-smoothstep(.0,.32,rig.change.claw)
					release=rig.change.right_open
				elif not rig.change.active and fx.mode in ["fire","reload"] and fx.Book.bolt(fx.weapon_id):
					release=fx.bolt_lift(fx.progress())*.51 if fx.mode=="fire" else .41*(smoothstep(.54,.605,u)-smoothstep(.736,.85,u))
			else:
				release=rig.open_hand
				if rig.change.active:release=rig.change.relax
				elif fx.equipped==2:
					if choice_set.size()<9:opposition=.72
					release=maxf(release,.54*(smoothstep(.02,.13,u)-smoothstep(.13,.22,u))+.67*(smoothstep(.54,.63,u)-smoothstep(.63,.79,u)))
				elif fx.equipped==0:
					release=maxf(release,.66*(smoothstep(.026,.103,u)-smoothstep(.103,.199,u))+.59*(smoothstep(.59,.68,u)-smoothstep(.68,.79,u)))
				if fx.mode=="inspect" and fx.equipped==2:
					release=maxf(release,smoothstep(.0,.25,fx.progress())-smoothstep(.72,1.,fx.progress()))
		elif rig.posed and not g.active and not g.held:
			pressure=1.;punching=true;opposition=.95
			choice_set=Grip.SHAPES.thin
		elif g.motor.seat==0 and choice_set.is_empty():
			pressure=.91;choice_set=Grip.SHAPES.light
		var strength=pressure*(1.-release)
		var start=0 if right else 15
		for d in 5:
			var bend=Vector3.ZERO
			var spread=.0
			if d>0:
				var choice=LOOSE[d-1] if choice_set.is_empty() else FIST[d-1] if punching else choice_set[2+d]
				if d==1 and finger_clear:
					if choice_set.size()>=12:
						# The pad clears the rim before starting to flex.
						var pull=maxf(aim,trigger)
						var curve=choice_set[11]-(choice+choice_set[10])*.5
						choice=choice.lerp(choice_set[10],pull)+4.*pull*(1.-pull)*curve
						choice+=Vector3(1.,2.5,1.)*trigger
					else:
						choice=Vector3(5,5,4).lerp(Vector3(14,39,28),aim)
						choice=choice.lerp(Vector3(29,56,40),trigger)
				bend=LOOSE[d-1].lerp(choice,strength)*(1.-.82*release)
				spread=lerpf(RELAXED[d-1],TOGETHER[d-1],strength)
				if choice_set.size()>=9:
					var opening=choice_set[7][d-1] if d<4 else choice_set[8].x
					if choice_set.size()>=12 and finger_clear and d==1:
						var pull=maxf(aim,trigger)
						var curve=choice_set[8].z-(opening+choice_set[8].y)*.5
						opening=lerpf(opening,choice_set[8].y,pull)+4.*pull*(1.-pull)*curve
					spread=lerpf(RELAXED[d-1],opening,strength)
				elif finger_clear and d==1:spread+=5.*(1.-maxf(aim,trigger))
			var parent=Basis.IDENTITY
			var total=.0
			for k in 3:
				var j=d*3+k
				var target:Basis
				if d==0:
					var dest=THUMB_OPEN[k] if choice_set.is_empty() else thumb_axis(choice_set,k)
					var z=THUMB_OPEN[k].slerp(dest,strength).normalized()
					var x=Y.cross(z).normalized()
					var roll=opposition*strength*(-.28-.42*k)
					target=Basis(x,z.cross(x),z)*Basis(Z,roll)
				else:
					total+=bend[k]
					target=Basis(X,-deg_to_rad(spread))*Basis(Y,deg_to_rad(total))
				var delta=target*Hand.axes[j].transposed()
				if not right:delta=REFLECT*delta*REFLECT
				var local=homes[start+j]*parent.transposed()*delta
				sk.set_bone_pose_rotation(index[start+j],local.orthonormalized().get_rotation_quaternion())
				parent=delta
