extends RefCounted
# Shared wrist space for arm IK, independent finger joints and both cameras.
const Hand=preload("res://hand_surface.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const MIRROR=Vector3(-1.,1.,1.)
const WRIST=Vector3(-.032,-.006,-.064)
const RESULT="ArticulatedHand"
var bind={}
var sk
var arm
var source
var hand
var elbow
var origin
var frame
var current
var morph
var prev=[]
var mirror=false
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

static func orient(skel,side,ax):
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

func prepare(node,female):
	var rig=node.get_node(node.skeleton)
	Hand.install(node,female,[rest_frame(rig,-1),rest_frame(rig,1)])

func fit_mesh(node,basic,female):
	arm=node
	sk=node.get_node(node.skeleton)
	source=basic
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
		if role in ["Gloves","Forearm"]:
			for c in Mesh.ARRAY_MAX:
				if current[c]!=null:current[c].clear()
			for layer in morph:
				for c in Mesh.ARRAY_MAX:
					if layer[c]!=null:layer[c].clear()
			for s in [-1,1]:
				begin(s)
				if role=="Forearm":
					if upper.is_empty():camera_arm()
					else:shaped_lower(upper)
					continue
				cuff()
				Hand.append(self,female)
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
	elbow=bind.get("lowerarm_twist_01"+suffix,bind["lowerarm"+suffix])
	origin=sk.get_bone_global_rest(sk.find_bone("hand"+suffix)).origin
	frame=rest_frame(sk,s)
	prev=[]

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
	current[Mesh.ARRAY_BONES].append_array(PackedInt32Array([hand,elbow,0,0]))
	current[Mesh.ARRAY_WEIGHTS].append_array(PackedFloat32Array([1.-arm_weight,arm_weight,0.,0.]))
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
	var sides=20
	for i in sides:
		var a=TAU*i/sides
		var dx=cos(a);var dy=sin(a)
		var x=lerpf(dx,signf(dx)*pow(absf(dx),.58),block)
		var y=lerpf(dy,signf(dy)*pow(absf(dy),.58),block)
		var p=centre+(u*x*w+v*y*h)*slim
		var slope=.11 if centre.z<-.5 else 0.
		var n=(u*(dx*h/w)+v*dy+u.cross(v)*slope).normalized()
		if cap:n=(n+u.cross(v)*.58).normalized()
		ring_uv=Vector2.ZERO if mark==0. else Vector2(mark,dy)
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

func camera_arm():
	# The first-person mesh ends beyond the hinge, not in the middle of
	# the forearm. During a slide rack the camera can see around an elbow.
	var suffix="_l" if mirror else "_r"
	var up="upperarm"+suffix
	var low="lowerarm"+suffix
	var hinge=sk.get_bone_global_rest(sk.find_bone(low)).origin
	var shoulder=sk.get_bone_global_rest(sk.find_bone(up)).origin
	var reach=(frame.inverse()*(shoulder-hinge))*1000.
	if mirror:reach*=MIRROR
	var length=origin.distance_to(hinge)*1000.
	var pivot=-Z*length
	# Upper sleeve, epicondyles, extensor mass and the radial ridge.
	# The flexion weights are independent of the rolling wrist bone.
	mark=-19.
	for row in [[.81,56.,60.,1.],[.51,55.,56.,1.],[.26,48.,51.,1.],
			[.144,44.,49.,.924],[.065,45.,48.,.796],[.0,46.,47.,.505]]:
		var centre=pivot+reach*row[0]
		var q=Quaternion(Z,-reach.normalized())
		var form=Basis(Quaternion.IDENTITY.slerp(q,row[3]))
		oval(centre,form.x,form.y,row[1],row[2],1.)
		band_bind(bind[up],bind[low],row[3])
	for row in [[.056,45.3,47.1,.205],[.129,45.,47.,.07],[.213,46.,48.,.0],
			[.3,45.,47.3,-.125],[.412,41.,45.,-.41],[.53,36.,41.,-.71],[.648,32.8,37.9,-.924]]:
		var centre=pivot*(1.-row[0])+Vector3(2.,1.,0.)*sin(PI*row[0])
		oval(centre,X,U,row[1],row[2],1.)
		if row[3]>0.:band_bind(bind[up],bind[low],row[3])
		else:band_bind(elbow,bind[low],-row[3])
	mark=-4.
	oval(Vector3(1,1,-76),X,U,29.8,34.,.954)
	oval(Vector3(0,1,-51),X,U,27.2,32.6,.8)
	joint_band(25.,32.4)

func band_bind(a,b,mix):
	for j in prev:
		current[Mesh.ARRAY_BONES][j*4]=a
		current[Mesh.ARRAY_BONES][j*4+1]=b
		current[Mesh.ARRAY_WEIGHTS][j*4]=mix
		current[Mesh.ARRAY_WEIGHTS][j*4+1]=1.-mix

func cuff():
	mark=0.
	oval(Vector3.ZERO,X,U,20.5,28.5,.255)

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
	joint_band(25.,32.4)

func joint_band(width,height):
	# Graduate the twist and extensor ridge toward the two wrist bones.
	oval(Vector3(-1,1,-28),X,U,width,height,.668)
	oval(Vector3(-.92,.65,-20),X,U,24.56,32.73,.579)
	oval(Vector3(-.64,.28,-13),X,U,23.34,32.11,.454)
	oval(Vector3(-.37,.24,-6),X,U,21.81,30.24,.324)
	cuff()
