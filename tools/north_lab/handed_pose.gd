extends RefCounted

# Reflect the evaluated pose about the actor's sagittal plane. A simple
# negative scale on the actor also reverses the face, clothes and labels.
const ACROSS=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
const THROUGH=Basis(Vector3.RIGHT,Vector3.UP,Vector3.FORWARD)
var binding=[]
var source_id=0
var version=-1
var spine=-1
var hand=-1
var middle=.0

func prepare(sk:Skeleton3D):
	if source_id==sk.get_instance_id() and version==sk.get_version():return
	source_id=sk.get_instance_id()
	version=sk.get_version()
	binding.clear()
	spine=sk.find_bone("spine_03")
	hand=sk.find_bone("hand_l")
	if spine<0 or hand<0:return
	var pending=[spine]
	while not pending.is_empty():
		var to=pending.pop_front()
		var name_=String(sk.get_bone_name(to))
		var from=to
		if name_.ends_with("_l"):from=sk.find_bone(name_.trim_suffix("_l")+"_r")
		elif name_.ends_with("_r"):from=sk.find_bone(name_.trim_suffix("_r")+"_l")
		if from<0:continue
		# Right and left bone axes are asset-specific. Reflect the *change*
		# from rest in model space, then restore the target's rest basis.
		var base=sk.get_bone_global_rest(from).basis.inverse()*ACROSS*sk.get_bone_global_rest(to).basis
		binding.append([to,from,base,Transform3D.IDENTITY])
		for child in sk.get_bone_children(to):pending.append(child)

func reflect(point:Vector3)->Vector3:
	return Vector3(2.*middle-point.x,point.y,point.z)

func place(solver,prop,transient):
	var sk=solver.get_skeleton()
	prepare(sk)
	if binding.is_empty():return
	middle=0. if solver.first_person else sk.get_bone_global_pose(spine).origin.x
	# Take a snapshot before changing the parent of either arm.
	for row in binding:
		var src=sk.get_bone_global_pose(row[1])
		row[3]=Transform3D(ACROSS*src.basis*row[2],reflect(src.origin))
	for row in binding:sk.set_bone_global_pose(row[0],row[3])
	var g=solver.game
	var previous=solver.last_model
	var right=solver.last_right
	solver.last_right=reflect(solver.last_left)
	solver.last_left=reflect(right)
	if not is_instance_valid(prop):return
	var goods=transient or solver.cargo.ordinary(g)
	var cut=not goods and g.guns.equipped<0
	var item=g.carry if transient else g.active
	# Hinged hardware must open away from the wrist on either side.
	var plane=THROUGH if cut or (item and g.WORLD[item][1] in ["opener","flip"]) else ACROSS
	var aligned=ACROSS*previous.basis*plane
	var centre=reflect(previous.origin)
	# A break-action grip is deliberately off the bore. Mirroring
	# its offset a second time pushes a left-hand sight sideways.
	if not goods and g.guns.equipped not in [1,3]:
		var grip=previous.affine_inverse()*right
		centre=solver.last_left-aligned*grip
	solver.last_model=Transform3D(aligned,centre)
	if solver.first_person or transient:prop.transform=solver.last_model
	else:prop.transform=sk.get_bone_global_pose(hand).affine_inverse()*solver.last_model

static func opening(tr:Transform3D)->Transform3D:
	return Transform3D(ACROSS*tr.basis*THROUGH,ACROSS*tr.origin)

static func imported(view):
	# The imported rifle has its own skinned arms and magazine. Mirror as one, after the authored pose is rebuilt.
	view.transform=Transform3D(ACROSS*view.basis,ACROSS*view.position)
