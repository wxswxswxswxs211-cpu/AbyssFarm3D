extends RefCounted
# Display rig only. The item's place, wetness and integrity live in
# the equipment ledger, never on a disposable camera or preview mesh.
const Helm=preload("res://guard_head.gd")
const MASKS=["ng_riot","ng_cross"]
static func head(g,key,condition=100.,damp=.0,raised=.0):
	var socket=g.looks.head
	var node=socket.get_node_or_null("ProtectiveHeadgear")
	if node and node.get_meta("product")!=key:
		node.free()
		node=null
	if key not in Helm.MODELS:return
	if not node:
		node=g.zone.make_asset(key)
		node.name="ProtectiveHeadgear"
		node.set_meta("product",key)
		socket.add_child(node)
		var shell=node.get_node("Lining")
		shell.transform=Transform3D(Basis.from_scale(Vector3(.969,.978,.955)) if g.female else Basis.IDENTITY,Vector3.ZERO)
		for piece in node.get_children():piece.lod_bias=1.68
	var bare=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
	var sex=g.female
	var p=Vector3(0.,1.66,-.063 if sex else -.069)
	var shape=Vector3(.959,.985,.969) if sex else Vector3.ONE
	if g.mask.visible:
		p+=Vector3(.0,.011,.003)
		shape*=Vector3(1.097,1.037,1.099)
	node.transform=bare.affine_inverse()*Transform3D(Basis.from_scale(shape),p)
	shield(node,raised)
	for piece in node.get_children():
		if piece.name=="Vizor":continue
		piece.set_instance_shader_parameter(&"scuff",1.-condition*.01)
		piece.set_instance_shader_parameter(&"damp",damp)

static func shield(node,raised):
	var lens=node.get_node_or_null("Vizor")
	if not lens:return
	var axis=Vector3(.0,.011,.051)
	var b=Basis(Vector3.RIGHT,-1.219*smoothstep(.0,1.,raised))
	lens.transform=Transform3D(b,axis-b*axis)

const Carrier=preload("res://guard_vest.gd")
const Case=preload("res://case_horizon.gd")
const Garment=preload("res://field_apparel.gd")
static var suits={}
const ORIGIN=Vector3(.0,1.017,-.066)
# One neutral body. Grade to the actual thickness of a shirt or jacket
# and store only the joint weights needed by the rigid panels.
static func grade(v,thin,female):
	var y=v.y
	var h=smoothstep(.298,.514,y)
	var fore=smoothstep(.0,.129,v.z)
	var rear=smoothstep(.0,.121,-v.z)
	var top=smoothstep(.387,.468,y)
	var mid=smoothstep(.11,.289,y)*(1.-smoothstep(.31,.438,y))
	var a=v+ORIGIN
	if thin:
		a.x-=v.x*(.113-.073*h)
		a.z-=fore*.014*(1.-top)+fore*.018*top-rear*.024
		a.y-=.021*top
	if female:
		a.x-=v.x*(.075+.035*mid)
		a.z+=(-.011*fore+.011*rear)*(1.-.7*top)
		a.y-=.026*top
	a.y-=top*(.004+.010*fore+.017*smoothstep(.061,.177,absf(v.x)))
	if not thin:
		a.z+=fore*.008*smoothstep(.28,.366,y)
		a.x-=.015*v.x
	# The waist panels can now be cut to the neutral jacket directly,
	# without spare room for the retired heavy-body target.
	var waist=1.-smoothstep(.207,.414,y)
	a.x-=v.x*waist*(.068 if thin else .062)
	a.z+=waist*(rear*.008-fore*(.012 if thin else .008))
	a.z-=fore*maxf(v.z-.202,.0)*.188
	return a
static func carrier_mesh(g,key):
	var thin=not g.kit.coat_worn()
	var lookup=key+str(int(thin))+str(int(g.female))
	if suits.has(lookup):return suits[lookup]
	var sample=g.zone.make_asset(key)
	var part=sample.get_node("Body")
	var cloth=part.get_active_material(0)
	var data=part.mesh.surface_get_arrays(0)
	var source=data[Mesh.ARRAY_VERTEX]
	var fitted=PackedVector3Array()
	var bone=PackedInt32Array()
	var w=PackedFloat32Array()
	var joints=Garment.panels(g.female)[2].joints
	# Preserve UV seams, AO chart splits and all four distant silhouettes.
	var cache={}
	for v in source:
		if not cache.has(v):cache[v]=grade(v,thin,g.female)
		fitted.append(cache[v])
		var y=v.y
		var clav=smoothstep(.322,.492,y)*smoothstep(.023,.172,absf(v.x))*.558
		var upper=smoothstep(.188,.365,y)
		var middle=smoothstep(.075,.24,y)
		var hip=(1.-smoothstep(.005,.096,y))*.264
		bone.append(joints.pelvis if y<.193 else (joints.clavicle_l if v.x>.0 else joints.clavicle_r))
		bone.append(joints.spine_01)
		bone.append(joints.spine_02)
		bone.append(joints.spine_03)
		w.append(hip+clav)
		w.append(1.-middle-hip)
		w.append(middle*(1.-upper))
		w.append(upper-clav)
	data[Mesh.ARRAY_VERTEX]=fitted
	data[Mesh.ARRAY_BONES]=bone
	data[Mesh.ARRAY_WEIGHTS]=w
	var formed=ArrayMesh.new()
	var lod={}
	if part.mesh.has_meta(&"counts"):
		var record=JSON.parse_string(FileAccess.get_file_as_string(Case.path_for(key)))
		for item in record.parts[0].levels:
			lod[Case.DISTANCE[lod.size()]]=Case.unpack(item).to_int32_array()
		formed.set_meta(&"counts",part.mesh.get_meta(&"counts"))
	formed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lod,Case.CUSTOM)
	formed.surface_set_material(0,cloth)
	formed.resource_name=lookup
	sample.free()
	suits[lookup]=formed
	return formed

static func vest(g,key,condition=100.,damp=.0):
	var node=g.skin.get_node_or_null("ProtectiveVest")
	if key not in Carrier.MODELS:
		if node:node.visible=false
		return
	if not node:
		node=MeshInstance3D.new()
		node.name="ProtectiveVest"
		node.lod_bias=1.55
		g.skin.add_child(node)
		node.skeleton=node.get_path_to(g.rig)
	var mesh=carrier_mesh(g,key)
	if node.mesh!=mesh:node.mesh=mesh
	node.skin=g.skin.skin
	node.visible=true
	node.set_instance_shader_parameter(&"scuff",1.-condition*.01)
	node.set_instance_shader_parameter(&"damp",damp)
