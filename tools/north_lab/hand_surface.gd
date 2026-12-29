extends RefCounted
# Geometry and anatomical markers from the CC0 MPFB base. Coordinates in
# millimetres. Local +Z reaches along the palm, +X is the palmar surface
# and +Y the index side. Reflect X before placing the opposite hand.
const FINGERS=["thumb","index","middle","ring","pinky"]
const PATCH="res://finishes/field_hand.txt"
static var patch={}
static var roots=[]
static var axes=[]
static var key_list=[]

static func ensure():
	if patch:return
	patch=JSON.parse_string(FileAccess.get_file_as_string(PATCH))
	for d in 5:
		var chain=patch.joints[d]
		for i in 3:
			var a=vec(chain[i])
			var z=a.direction_to(vec(chain[i+1]))
			var x=Vector3.UP.cross(z).normalized()
			axes.append(Basis(x,z.cross(x),z))
			roots.append(a)
			key_list.append(FINGERS[d]+"_flex"+str(i+1))

static func vec(row):
	return Vector3(row[0],row[1],row[2])

static func scale_for(female):
	return Vector3(.924,.94,.959) if female else Vector3.ONE

static func install(node:MeshInstance3D,female:bool,frames):
	ensure()
	var sk:Skeleton3D=node.get_node(node.skeleton)
	if sk.find_bone("pinky_flex3_l")>=0:return
	# Shared skins are also used by clothing and infected. Never append
	# bindings to a resource owned by the imported model.
	var isolated:Skin=node.skin.duplicate()
	for side in 2:
		var suffix="_r" if side==0 else "_l"
		var flip=Vector3.ONE if side==0 else Vector3(-1,1,1)
		var wrist=sk.find_bone("hand"+suffix)
		var origin=sk.get_bone_global_rest(wrist).origin
		var parent=wrist
		var frame=frames[side]
		for k in 15:
			if k%3==0:parent=wrist
			var label=key_list[k]+suffix
			var b=sk.add_bone(label)
			sk.set_bone_parent(b,parent)
			var at=origin+frame*(roots[k]*flip*scale_for(female))*.001
			var t=Transform3D(frame,at)
			sk.set_bone_rest(b,sk.get_bone_global_rest(parent).affine_inverse()*t)
			sk.reset_bone_pose(b)
			isolated.add_named_bind(label,t.affine_inverse())
			parent=b
	node.skin=isolated

static func append(fitter,female):
	# Keep the 20 shared wrist vertices identical to the sleeve on both
	# sides. Append in batches; writing a Mesh array per vertex makes copies.
	var a=fitter.current
	var cuff=fitter.prev
	assert(cuff.size()==20)
	var offset=a[Mesh.ARRAY_VERTEX].size()-20
	# UV2 holds uncurled pattern Y,Z and vertex alpha holds palm depth.
	# Preserve the shared cuff positions, normals, weights and colour.
	for i in 20:
		var q=patch.points[i]
		var c=a[Mesh.ARRAY_COLOR][offset+i]
		c.a=.5+q[0]/160.
		a[Mesh.ARRAY_COLOR][offset+i]=c
		a[Mesh.ARRAY_TEX_UV2][offset+i]=Vector2(q[1],q[2])
	var suffix="_l" if fitter.mirror else "_r"
	var flip=Vector3(-1,1,1) if fitter.mirror else Vector3.ONE
	var scale3=scale_for(female)
	var table=[fitter.hand]
	for key in key_list:table.append(fitter.bind[key+suffix])
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var tangent=PackedFloat32Array()
	var uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	var tint=PackedColorArray()
	var bones=PackedInt32Array()
	var weights=PackedFloat32Array()
	var tris=PackedInt32Array()
	var has_tangent=a[Mesh.ARRAY_TANGENT]!=null
	for i in range(20,patch.points.size()):
		var row=patch.points[i]
		var p=fitter.origin+fitter.frame*(vec(row)*flip*scale3)*.001
		var normal=(fitter.frame*(Vector3(row[3],row[4],row[5])*flip/scale3)).normalized()
		n.append(normal);v.append(p)
		if has_tangent:
			var t=normal.cross(Vector3.UP if absf(normal.y)<.9 else Vector3.RIGHT).normalized()
			tangent.append_array(PackedFloat32Array([t.x,t.y,t.z,1.]))
		tint.append(Color(absf(p.x),p.y*.5,p.z+.5,.5+row[0]/160.))
		uv2.append(Vector2(row[1],row[2]))
		uv.append(Vector2(row[14],row[15]))
		for j in 4:
			bones.append(table[int(row[6+j])])
			weights.append(row[10+j])
	for i in range(0,patch.triangles.size(),3):
		tris.append(offset+int(patch.triangles[i]))
		tris.append(offset+int(patch.triangles[i+(2 if fitter.mirror else 1)]))
		tris.append(offset+int(patch.triangles[i+(1 if fitter.mirror else 2)]))
	for data in [a]+fitter.morph:
		data[Mesh.ARRAY_VERTEX].append_array(v)
		data[Mesh.ARRAY_NORMAL].append_array(n)
		if has_tangent:data[Mesh.ARRAY_TANGENT].append_array(tangent)
	a[Mesh.ARRAY_BONES].append_array(bones)
	a[Mesh.ARRAY_WEIGHTS].append_array(weights)
	a[Mesh.ARRAY_COLOR].append_array(tint)
	a[Mesh.ARRAY_TEX_UV].append_array(uv)
	a[Mesh.ARRAY_TEX_UV2].append_array(uv2)
	a[Mesh.ARRAY_INDEX].append_array(tris)
