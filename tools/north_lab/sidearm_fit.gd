extends RefCounted
# The two survivor meshes use a single curved finger pad. The pistol cannot
# borrow the axe's cylindrical fist: the web has to tuck under the slide.
# Build once in the GLB's bind space. Both cameras, inventory and world use
# this same skin. No camera-only nodes or additional per-frame draw calls.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const MIRROR=Vector3(-1.,1.,1.)
const WRIST=Vector3(-.022,-.009,-.062)
const RESULT="SidearmFit"
var bind={}
var sk
var arm
var source
var hand
var elbow
var thumb_base
var pad_base
var origin
var frame
var current
var morph
var prev=[]
var mirror=false
var fit=1.
var slim=1.
var mark=0.
var ring_uv=Vector2.ZERO

static func rest_frame(skel,sign_):
	var suffix="_r" if sign_<0 else "_l"
	var e=skel.get_bone_global_rest(skel.find_bone("lowerarm"+suffix)).origin
	var w=skel.get_bone_global_rest(skel.find_bone("hand"+suffix)).origin
	var z=e.direction_to(w)
	# Keep this frame proper on the other arm. HandedPose mirrors the
	# whole bind-space offset. Flipping x twice opens the gripping pad.
	var x=Vector3(.649,sign_*.761,.0).slide(z).normalized()
	return Basis(x,z.cross(x).normalized(),z)

static func aim_axes(axis,across):
	var y=axis.normalized()
	var z=across.slide(y)
	if z.length_squared()<.01:z=X.slide(y) if absf(y.x)<.9 else U.slide(y)
	z=z.normalized()
	return Basis(y.cross(z).normalized(),y,z)

static func size_for(id):
	if id in ["eagle","ns_gold","ns_silver"]:return 1.
	return .899 if id in ["ns_derr","ns_rose"] else .938

static func orient(skel,side,ax,opening=.0):
	var suffix="_r" if side<0 else "_l"
	var h=skel.find_bone("hand"+suffix)
	var l=skel.find_bone("lowerarm"+suffix)
	var reference=rest_frame(skel,side)
	var palm=skel.get_bone_global_pose(h)
	var fore=skel.get_bone_global_pose(l)
	palm.basis=ax*reference.inverse()*skel.get_bone_global_rest(h).basis
	var along=fore.origin.direction_to(palm.origin)
	var out=ax.x.slide(along)
	if out.length_squared()<.045:out=ax.y.cross(along)
	var basis=Basis(out.normalized(),along.cross(out).normalized(),along)
	var base=skel.get_bone_global_rest(l).basis
	var from=fore.basis*base.inverse()*reference
	var angle=from.x.signed_angle_to(basis.x,along)
	# Keep the inside of the elbow in line with the upper sleeve. The
	# second roll bone carries the forearm, and ends exactly at the wrist.
	var helper=skel.find_bone("lowerarm_twist_01"+suffix)
	if helper>=0:
		fore.basis=Basis(along,angle*.35)*fore.basis
		skel.set_bone_global_pose(l,fore)
		var roll=skel.get_bone_global_pose(helper)
		var turn=Basis(along,angle*.70)*from
		var rest=skel.get_bone_global_rest(helper)
		roll.basis=turn*reference.inverse()*rest.basis
		var delta=rest.origin-skel.get_bone_global_rest(h).origin
		roll.origin=palm.origin+turn*reference.inverse()*delta
		skel.set_bone_global_pose(helper,roll)
	else:
		fore.basis=basis*reference.inverse()*base
		skel.set_bone_global_pose(l,fore)
	skel.set_bone_global_pose(h,palm)
	# Existing thumb and ring chains move the two arcs of the mitten.
	# Resolve them in the new palm frame instead of inheriting a gesture
	# from the base locomotion clip. No extra bones in either skeleton.
	var hand_delta=palm*skel.get_bone_global_rest(h).affine_inverse()
	for digit in ["thumb_01","ring_01"]:
		var j=skel.find_bone(digit+suffix)
		if j<0:continue
		var end=hand_delta*skel.get_bone_global_rest(j)
		if opening>0.:
			var thumb_part=digit=="thumb_01"
			var root=Vector3(0,.006,.015) if thumb_part else Vector3(.013*side,.0,.082)
			var pivot=palm.origin+ax*root
			var roll=Basis(ax.y,opening*side*(-.83 if thumb_part else 1.91))
			end.origin=pivot+roll*(end.origin-pivot)
			end.basis=roll*end.basis
		skel.set_bone_global_pose(j,end)

func fit_mesh(node,basic,scale_,female):
	arm=node
	sk=node.get_node(node.skeleton)
	source=basic
	fit=scale_
	slim=.945 if female else 1.
	for j in arm.skin.get_bind_count():
		var key=String(arm.skin.get_bind_name(j))
		if not key:key=String(sk.get_bone_name(arm.skin.get_bind_bone(j)))
		bind[key]=j
	for key in ["hand_l","hand_r","lowerarm_l","lowerarm_r"]:
		if key not in bind:return source
	if source.blend_shape_mode!=Mesh.BLEND_SHAPE_MODE_NORMALIZED:return source
	var out=ArrayMesh.new()
	out.resource_name=RESULT
	out.blend_shape_mode=source.blend_shape_mode
	for j in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(j))
	var upper=[]
	if source.has_meta("tailored"):
		for j in source.get_surface_count():
			if source.surface_get_material(j).resource_name=="Jacket":
				upper=[source.surface_get_arrays(j),source.surface_get_blend_shape_arrays(j)]
				break
	for j in source.get_surface_count():
		var mat=source.surface_get_material(j)
		var role=mat.resource_name
		current=source.surface_get_arrays(j)
		morph=source.surface_get_blend_shape_arrays(j)
		if role=="Forearm" and upper.is_empty():
			crop()
			for s in [-1,1]:
				begin(s)
				lower()
		elif role in ["Gloves","Forearm"]:
			for c in Mesh.ARRAY_MAX:
				if current[c]!=null:current[c].clear()
			for layer in morph:
				for c in Mesh.ARRAY_MAX:
					if layer[c]!=null:layer[c].clear()
			for s in [-1,1]:
				begin(s)
				if role=="Forearm":
					shaped_lower(upper)
					continue
				cuff()
				palm()
				thumb()
		var lod={}
		if role=="Face" and source.has_meta("face_lods"):
			lod=source.get_meta("face_lods")
			out.set_meta("face_lods",lod)
		out.add_surface_from_arrays(source.surface_get_primitive_type(j),current,morph,lod)
		out.surface_set_material(j,mat)
	return out

func begin(s):
	mirror=s>0
	var suffix="_l" if mirror else "_r"
	hand=bind["hand"+suffix]
	thumb_base=bind.get("thumb_01"+suffix,hand)
	pad_base=bind.get("ring_01"+suffix,hand)
	elbow=bind.get("lowerarm_twist_01"+suffix,bind["lowerarm"+suffix])
	origin=sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
	frame=rest_frame(sk,s)
	prev=[]

func crop():
	# Keep the upper elbow seam and its original clothing morphs intact.
	var ids=current[Mesh.ARRAY_INDEX]
	var v=current[Mesh.ARRAY_VERTEX]
	var cut={}
	for s in [-1,1]:
		begin(s)
		for k in v.size():
			if v[k].x*s>0. and frame.z.dot(origin-v[k])<.081:cut[k]=true
	var trimmed=PackedInt32Array()
	for i in range(0,ids.size(),3):
		if cut.has(ids[i]) or cut.has(ids[i+1]) or cut.has(ids[i+2]):continue
		for j in 3:trimmed.append(ids[i+j])
	compact(trimmed,v)

func compact(trimmed,v):
	current[Mesh.ARRAY_INDEX]=trimmed
	# Remove unused vertices. In the source mesh several vertices of the
	# old thumb live within the sleeve surface and use thumb weights there.
	var before=v.size()
	var used={}
	for k in trimmed:
		if k not in used:used[k]=used.size()
	for j in trimmed.size():trimmed[j]=used[trimmed[j]]
	for pack in [current]+morph:
		for c in Mesh.ARRAY_INDEX:
			if pack[c]==null:continue
			# Several neutral keys share the same packed channel. Do not
			# resize the source or the next key will get an empty stride.
			var original=pack[c]
			var out=original.duplicate()
			var stride=original.size()/before
			out.resize(used.size()*stride)
			for k in used:
				for j in stride:out[used[k]*stride+j]=original[k*stride+j]
			pack[c]=out

func lip():
	var ids=current[Mesh.ARRAY_INDEX]
	var v=current[Mesh.ARRAY_VERTEX]
	var remap={}
	var links={}
	for j in range(0,ids.size(),3):
		for i in 3:
			var a=ids[j+i];var b=ids[j+(i+1)%3]
			if (v[a].x>0.)!=mirror:continue
			for k in [a,b]:
				if v[k] not in remap:remap[v[k]]=k
			a=remap[v[a]];b=remap[v[b]]
			var key=Vector2i(mini(a,b),maxi(a,b))
			links[key]=links.get(key,0)+1
	var open={}
	for edge in links:
		if links[edge]!=1:continue
		for i in [edge.x,edge.y]:
			var p=frame.inverse()*(v[i]-origin)
			if p.z<-.151 or p.z>-.080:continue
			if mirror:p.x*=-1.
			open[i]=fposmod(atan2(p.y,p.x)+.10,TAU)
	var band=open.keys()
	band.sort_custom(func(a,b):return open[a]<open[b])
	# One original sleeve seam on Mira / Ilya can run to the upper
	# cuff between two adjacent points on the lower ring. Where that
	# happens, close the triangular dart with the actual third vertex.
	var rim={}
	for edge in links:
		if links[edge]!=1:continue
		for p in [edge.x,edge.y]:
			if p not in rim:rim[p]=[]
			rim[p].append(edge.y if p==edge.x else edge.x)
	for i in band.size():
		var a=band[i]
		var b=band[(i+1)%band.size()]
		if b in rim[a]:continue
		for c in rim[a]:
			if c in rim[b] and c not in open:
				tri(a,b,c);break
	return band

func put(raw,normal,arm_weight):
	var flip=MIRROR if mirror else Vector3.ONE
	var v=origin+frame*(raw*flip)*.001
	var n=(frame*(normal*flip)).normalized()
	var j=current[Mesh.ARRAY_VERTEX].size()
	for data in [current]+morph:
		data[Mesh.ARRAY_VERTEX].append(v)
		data[Mesh.ARRAY_NORMAL].append(n)
		if data[Mesh.ARRAY_TANGENT]!=null:
			var tan=n.cross(U if absf(n.y)<.9 else X).normalized()
			data[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([tan.x,tan.y,tan.z,1.]))
	var digit=thumb_base if mark>=20. else pad_base
	var flex=smoothstep(20.,23.,mark) if mark>=20. else smoothstep(3.,7.,mark)
	current[Mesh.ARRAY_BONES].append_array(PackedInt32Array([hand,elbow,digit,0]))
	current[Mesh.ARRAY_WEIGHTS].append_array(PackedFloat32Array([1.-arm_weight-flex,arm_weight,flex,0.]))
	current[Mesh.ARRAY_COLOR].append(Color(absf(v.x),v.y*.5,v.z+.5))
	current[Mesh.ARRAY_TEX_UV2].append(Vector2(v.x,v.y))
	if current[Mesh.ARRAY_TEX_UV]!=null:current[Mesh.ARRAY_TEX_UV].append(ring_uv)
	return j

func tri(a,b,c):
	var p=current[Mesh.ARRAY_VERTEX]
	var n=current[Mesh.ARRAY_NORMAL]
	var face=(p[b]-p[a]).cross(p[c]-p[a])
	var forward=face.dot(n[a]+n[b]+n[c])<0.
	current[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([a,b if forward else c,c if forward else b]))

func bridge(b,cap=false):
	var x=prev.size()
	var y=b.size()
	if x:
		var a=0;var k=0
		while a<x or k<y:
			if (a+1)*y<=(k+1)*x:
				tri(prev[a%x],prev[(a+1)%x],b[k%y]);a+=1
			else:
				tri(prev[a%x],b[(k+1)%y],b[k%y]);k+=1
	if cap:
		for j in range(1,y-1):tri(b[0],b[j],b[j+1])
	prev=b

func oval(centre,u,v,w,h,arm_weight=.0,block=.0,cap=false):
	var band=[]
	var sides=10 if mark==0. else 6 if mark>=20. else 8
	for i in sides:
		var a=TAU*i/sides
		var dx=cos(a);var dy=sin(a)
		var x=lerpf(dx,signf(dx)*pow(absf(dx),.58),block)
		var y=lerpf(dy,signf(dy)*pow(absf(dy),.58),block)
		var p=centre+(u*x*w+v*y*h)*slim
		var n=(u*dx+v*dy).normalized()
		if cap:n=(n+u.cross(v)*.58).normalized()
		ring_uv=Vector2(mark,dy)
		band.append(put(p,n,arm_weight))
	bridge(band,cap)
	mark+=1.

func shape_rim(w,h):
	var flip=MIRROR if mirror else Vector3.ONE
	var unique={}
	var pts=current[Mesh.ARRAY_VERTEX].duplicate()
	for i in prev.size():unique[pts[prev[i]]]=TAU*i/prev.size()
	for i in pts.size():
		if pts[i] not in unique:continue
		var a=unique[pts[i]]
		var delta=(Vector3(cos(a)*w,sin(a)*h,-109.)*flip)*.001
		var n=frame*(Vector3(cos(a),sin(a),.118)*flip).normalized()
		var p=origin+frame*delta
		if elbow!=null:
			for k in 4:
				current[Mesh.ARRAY_BONES][4*i+k]=elbow
				current[Mesh.ARRAY_WEIGHTS][4*i+k]=1. if k==0 else 0.
		current[Mesh.ARRAY_COLOR][i]=Color(absf(p.x),p.y*.5,p.z+.5)
		current[Mesh.ARRAY_TEX_UV2][i]=Vector2(p.x,p.y)
		for data in [current]+morph:
			data[Mesh.ARRAY_VERTEX][i]=p
			data[Mesh.ARRAY_NORMAL][i]=n

func lower():
	prev=lip()
	shape_rim(42.4,46.6)
	mark=-4.
	oval(Vector3(1,1,-76),X,U,38.3,42.,.954)
	oval(Vector3(0,1,-51),X,U,32.,37.9,.8)
	oval(Vector3(-1,1,-28),X,U,27.2,34.7,.64)
	oval(Vector3(-.7,0,-13),X,U,24.1,33.8,.46)
	cuff()

func cuff():
	mark=0.
	oval(Vector3.ZERO,X,U,23.5,32.6,.255,.07)

func palm():
	# One wrapped pad and a separate thenar arc. Narrow toward the heel
	# and slope the front strap in the same direction as the magazine well.
	var along=(U+Z*.199).normalized()
	var f=Vector3(0,-.199,1).normalized()
	oval(Vector3(-2,1,14),X,U,23.3,35.1,.10,.18)
	oval(Vector3(-9,2,31),X,along,20.1,38.4,0.,.42)
	oval(Vector3(-13,3,48),X,along,17.,39.7,0.,.73)
	oval(Vector3(-14,1,68)*fit,X,along,15.3,35.3,0.,.59)
	oval(Vector3(-10,-2,84)*fit,(X*.843-f*.538).normalized(),along,14.,29.,0.,.72)
	oval(Vector3(0,-7,95)*fit,-f,along,11.7,28.7,0.,.72)
	oval(Vector3(20,-10,96)*fit,-f,along,10.7,27.8,0.,.78)
	oval(Vector3(40,-10,91)*fit,(-f*.89-X*.46).normalized(),along,9.8,24.8,0.,.74)
	oval(Vector3(50,-9,81)*fit,(-X*.94-f*.342).normalized(),along,8.5,22.4,0.,.61)
	oval(Vector3(52,-11,72)*fit,-X,along,8.1,21.4,0.,.63)
	oval(Vector3(52,-10,59)*fit,-X,along,6.4,18.,0.,.51,true)

func thumb():
	mark=20.
	prev=[]
	oval(Vector3(-1,6,13),X,U,17.,23.,.05,.1,true)
	oval(Vector3(14,10,16),-Z,U,19.,23.4)
	oval(Vector3(29,13,21),(X*.28-Z).normalized(),U,14.,16.7)
	oval(Vector3(44,17,29),(X*.78-Z*.62).normalized(),U,12.8,14.7)
	oval(Vector3(51,23,44),X,U,11.8,12.2)
	oval(Vector3(52,25,58)*fit,X,U,10.4,11.3)
	oval(Vector3(52,27,73)*fit,X,U,8.8,10.1,0.,.28)
	oval(Vector3(51,28,81)*fit,X,U,5.9,7.4,0.,.18,true)

# A portable item's grip and the gun finger pad have different topology.
# Both meet the exact same pair of rings on the anatomical upper arm.
# Copy normals, skin and every blend target too, so the joint stays closed
# when the forearm turns or the player changes sleeve size.
func outer_ring(upper):
	var arrays=upper[0]
	var verts=arrays[Mesh.ARRAY_VERTEX]
	var rank={}
	var ids={}
	for i in verts.size():
		var v=verts[i]
		if (v.x>0.)!=mirror or v in ids:continue
		var h=frame.inverse()*(v-origin)
		if absf(h.z+.185)>.0001:continue
		ids[v]=i
		rank[i]=fposmod(atan2(h.y,-h.x if mirror else h.x),TAU)
	var band=rank.keys()
	band.sort_custom(func(a,b):return rank[a]<rank[b])
	assert(band.size()==20)
	var start=current[Mesh.ARRAY_VERTEX].size()
	var donors=[arrays]+upper[1]
	var target=[current]+morph
	for k in target.size():
		for ch in Mesh.ARRAY_INDEX:
			if target[k][ch]==null:continue
			var n=4 if ch in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TANGENT] else 1
			for i in band:
				for j in n:target[k][ch].append(donors[k][ch][n*i+j])
	return range(start,start+band.size())

func graft(a,shapes,upper,rig,female):
	sk=rig
	current=a
	morph=shapes
	var old=Vector3(.539898,1.118635,-.040203)
	var delta=rig.get_bone_global_rest(rig.find_bone("hand_l")).origin-old
	for data in [current]+morph:
		var pos=data[Mesh.ARRAY_VERTEX].duplicate()
		for i in pos.size():
			pos[i]+=delta*(Vector3.ONE if pos[i].x>0. else MIRROR)
		data[Mesh.ARRAY_VERTEX]=pos
	var v=a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var q=v[i]
		a[Mesh.ARRAY_COLOR][i]=Color(absf(q.x),q.y*.5,q.z+.5)
		a[Mesh.ARRAY_TEX_UV2][i]=Vector2(q.x,q.y)
	if upper.is_empty():return
	var ids=a[Mesh.ARRAY_INDEX]
	var cut={}
	var anchor=old+delta
	var axis=rest_frame(rig,1).z
	for i in v.size():
		if axis.dot(anchor-Vector3(absf(v[i].x),v[i].y,v[i].z))>.145:cut[i]=true
	var trimmed=PackedInt32Array()
	for i in range(0,ids.size(),3):
		if ids[i] in cut or ids[i+1] in cut or ids[i+2] in cut:continue
		for j in 3:trimmed.append(ids[i+j])
	compact(trimmed,v)
	for s in [-1,1]:
		mirror=s>0
		origin=anchor if mirror else anchor*MIRROR
		frame=rest_frame(sk,s)
		prev=lip()
		assert(prev.size()>=8)
		shape_rim(29.5 if female else 33.2,33.5 if female else 37.1)
		bridge(outer_ring(upper))

func shaped_lower(upper):
	prev=outer_ring(upper)
	mark=-6.
	oval(Vector3(2,1,-143),X,U,35.,39.,1.)
	oval(Vector3(1,1,-109),X,U,32.,36.,1.)
	mark=-4.
	oval(Vector3(1,1,-76),X,U,29.8,34.,.954)
	oval(Vector3(0,1,-51),X,U,27.2,32.6,.8)
	oval(Vector3(-1,1,-28),X,U,25.,32.4,.64)
	oval(Vector3(-.7,0,-13),X,U,24.1,32.5,.46)
	cuff()
