extends RefCounted

# The shirt has only three front vertices on some horizontal rings.
# Split each eligible edge once on both incident faces. Keep collar,
# waistband and sleeve boundaries identical to the companion meshes.
static func refine(a:Array,shapes:Array,part:String):
	var edges={}
	var triangles=PackedInt32Array()
	var order=a[Mesh.ARRAY_INDEX]
	var points=a[Mesh.ARRAY_VERTEX]
	if order==null:order=PackedInt32Array(range(points.size()))
	for i in range(0,order.size(),3):
		var face=[order[i],order[i+1],order[i+2]]
		var parts=[face]
		for j in 3:
			var u=face[j]
			var v=face[(j+1)%3]
			var p=(points[u]+points[v])*.5
			if part=="Shirt" and (absf(p.x)>.192 or p.y<.965 or p.y>1.463 or p.z<-.111):continue
			if part=="Shin" and (p.y<.185 or p.y>.535):continue
			if part=="Forearm" and (absf(p.x)<.396 or absf(p.x)>.505):continue
			if part=="Shoes" and p.y>.119:continue
			var pair=Vector2i(mini(u,v),maxi(u,v))
			if not edges.has(pair):edges[pair]=points.size()+edges.size()
			var m=edges[pair]
			for n in parts.size():
				var f=parts[n]
				var k=f.find(u)
				if k<0 or f[(k+1)%3]!=v:continue
				var w=f[(k+2)%3]
				parts[n]=[u,m,w]
				parts.append([m,v,w])
				break
		for f in parts:triangles.append_array(PackedInt32Array(f))
	a[Mesh.ARRAY_INDEX]=triangles
	for surface in [a]+shapes:
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR]:
			var attr=surface[channel]
			if attr==null:continue
			for e in edges:
				var avg=attr[e.x].lerp(attr[e.y],.5)
				attr.append(avg.normalized() if channel==Mesh.ARRAY_NORMAL else avg)
			surface[channel]=attr
		var t=surface[Mesh.ARRAY_TANGENT]
		if t!=null:
			for e in edges:
				for q in 4:t.append(t[e.x*4+q])
			surface[Mesh.ARRAY_TANGENT]=t
	var bones=a[Mesh.ARRAY_BONES]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	for e in edges:
		var influence={}
		for start in [4*e.x,4*e.y]:
			for j in range(start,start+4):
				var bone=bones[j]
				influence[bone]=influence.get(bone,0.)+weights[j]
		var keys=influence.keys()
		keys.sort_custom(func(u,v):return influence[u]>influence[v])
		var total=0.
		for r in mini(4,keys.size()):total+=influence[keys[r]]
		for r in 4:
			bones.append(keys[r] if r<keys.size() else 0)
			weights.append(influence[keys[r]]/maxf(total,.0001) if r<keys.size() else 0.)
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights

# Correct the original straight-sided limbs and pointed collar in bind
# space. Offsets are shared at material boundaries and applied to every
# absolute clothing state before deriving any of the slider targets.
static func contour(a:Array,shapes:Array,part:String,female:bool):
	var neutral=a[Mesh.ARRAY_VERTEX]
	var offsets=PackedVector3Array()
	for v in neutral:
		var x=absf(v.x)
		var y=v.y
		var shift=Vector3.ZERO
		if part=="Shin":
			var mid=smoothstep(.18,.318,y)*(1.-smoothstep(.321,.51,y))
			var ankle=1.-smoothstep(.21,.34,y)
			var centre=Vector3(signf(v.x)*.153,y,-.068)
			shift=(v-centre)*(.122*mid-.14*ankle)*smoothstep(.16,.245,y)
			shift.z-=.011*mid
		elif part=="Forearm":
			var wrist=Vector3(.54,1.119,-.04)
			var elbow=Vector3(.377,1.257,-.129)
			var q=Vector3(x,y,v.z)
			var near=Geometry3D.get_closest_point_to_segment(q,wrist,elbow)
			var span=near.distance_to(wrist)
			var taper=smoothstep(.024,.09,span)*(1.-smoothstep(.12,.178,span))
			shift=(q-near)*Vector3(signf(v.x),1.,1.)*taper*(-.125 if female else -.079)
		elif part=="Shirt":
			var shoulder=smoothstep(.084,.178,x)*(1.-smoothstep(.22,.32,x))
			shift.y-=smoothstep(1.415,1.54,y)*shoulder*.042
			var collar=smoothstep(.074,.11,x)*(1.-smoothstep(.128,.185,x))
			shift.y-=smoothstep(1.473,1.536,y)*collar*.034
			var waist=(1.-smoothstep(0.,.192,absf(y-1.09)))
			shift.x-=v.x*waist*(.105 if female else .042)*(1.-smoothstep(.19,.23,x))
		offsets.append(shift)
	for surface in [a]+shapes:
		var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX].duplicate()
		for i in points.size():points[i]+=offsets[i]
		surface[Mesh.ARRAY_VERTEX]=points

static func swell(p:Vector3,part:String,female:bool,key:String)->Vector3:
	var x=absf(p.x)
	var y=p.y
	var side=signf(p.x)
	if key=="Chest":
		# Anterior ribcage only. No displacement on head, neck, axilla,
		# rear panel, shoulder or elbow. Shirt and winter coat share seams.
		if part!="Shirt" or y<=1.15 or y>=1.475 or x>=.207:return Vector3.ZERO
		var front=smoothstep(-.079,.012,p.z)
		var chest=smoothstep(1.15,1.308,y)*(1.-smoothstep(1.335,1.475,y))
		var lateral=1.-smoothstep(.117,.207,x)
		var curve=1.-smoothstep(.0,.115,absf(x-.075))
		var amount=front*chest*lateral
		return Vector3(.106*p.x,-.006*curve,(.033+.031*curve) if female else (.027+.014*curve))*amount
	var frame=key=="Frame"
	var v=Vector3.ZERO
	if part=="Shin" or (part=="Shorts" and y<.826):
		# Expand each leg about its own centreline. Taper at the knee and
		# boot, leaving the foot geometry and the space between ankles intact.
		var calf=smoothstep(.159,.31,y)*(1.-smoothstep(.315,.52,y))
		var thigh=smoothstep(.48,.696,y)
		var centre=Vector3(side*lerpf(.166,.106,smoothstep(.19,.78,y)),y,lerpf(-.082,-.042,smoothstep(.16,.52,y)))
		var width=(calf*.245+thigh*.204+smoothstep(.19,.48,y)*.086)
		v=(p-centre)*width*Vector3(.84,0.,1.16)
		if side*v.x<0.:v.x*=smoothstep(.0,.084,x)
		if frame:return v*.19
		return v
	if part=="Forearm" or (part=="Shirt" and x>.235):
		var shoulder=Vector3(.232,1.425,-.127)
		var elbow=Vector3(.377,1.257,-.129)
		var wrist=Vector3(.54,1.119,-.04)
		var q=Vector3(x,y,p.z)
		var near=Geometry3D.get_closest_point_to_segment(q,shoulder,elbow)
		var lower=Geometry3D.get_closest_point_to_segment(q,elbow,wrist)
		if q.distance_to(lower)<q.distance_to(near):near=lower
		var envelope=smoothstep(.028,.172,near.distance_to(wrist))*smoothstep(.215,.307,x)
		v=(q-near)*Vector3(side,1.,1.)*envelope*.24
		if frame:return v*.21
		return v
	if part not in ["Shirt","Shorts"]:return v
	var shoulder=smoothstep(1.285,1.429,y)
	var hip=1.-smoothstep(.846,1.08,y)
	var waist=1.-smoothstep(.0,.295,absf(y-1.08))
	var front=smoothstep(-.095,.026,p.z)
	var strength=(1.-smoothstep(1.404,1.502,y))*smoothstep(.708,.90,y)
	if frame:
		v.x=p.x*(.056+.046*shoulder-.042*waist)
		v.z=(p.z+.061)*(.048-.104*waist)
	else:
		v.x=p.x*(.152+.154*waist+.033*hip)
		v.z=(p.z+.062)*(.194+.105*hip)+.068*front*waist
		v.y=-.016*front*waist
	return v*strength

# All glTF morphs in both bases are absolute NORMALIZED targets.
# Each key starts from exactly the same neutral array, never another key.
static func append_shapes(a:Array,shapes:Array,part:String,female:bool):
	for key in ["Chest","Build","Frame"]:
		var shape=[]
		shape.resize(Mesh.ARRAY_MAX)
		for j in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:shape[j]=a[j]
		if part in ["Shirt","Forearm","Shorts","Shin"] and (key!="Chest" or part=="Shirt"):
			var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate()
			for k in vertices.size():
				var p=vertices[k]
				var offset=swell(p,part,female,key)
				if offset==Vector3.ZERO:continue
				vertices[k]=p+offset
				# Local surface derivatives preserve the source's hard edges.
				var n=normals[k]
				var t=n.cross(Vector3.RIGHT if absf(n.x)<.8 else Vector3.UP).normalized()*.001
				var b=n.cross(t)
				var dt=t+swell(p+t,part,female,key)-offset
				var db=b+swell(p+b,part,female,key)-offset
				normals[k]=dt.cross(db).normalized()
			shape[Mesh.ARRAY_VERTEX]=vertices
			shape[Mesh.ARRAY_NORMAL]=normals
		shapes.append(shape)

# The outer wrist ring crosses two material islands. Taper both sets of
# coincident vertices about the radius/ulna axis, conserving their weights
# and the skinning deltas of every authored pose. Leave the fingertips alone.
static func wrist(a:Array,shapes:Array,near_arm:=false):
	var hinge=Vector3(.539898,1.118635,-.040203)
	var axis=Vector3(-.683,.583,-.374).normalized()
	var up=Vector3(.649,.761,0.).normalized()
	var side=up.cross(axis).normalized()
	var offsets=PackedVector3Array()
	var radial=PackedVector3Array()
	for v in a[Mesh.ARRAY_VERTEX]:
		var delta=Vector3(absf(v.x),v.y,v.z)-hinge
		var h=delta.dot(axis)
		var t=smoothstep(-.051,-.009,h)*(1.-smoothstep(.012,.138,h))
		var d=delta.dot(up)
		var w=delta.dot(side)-.007
		var shift=(-.34*d*up-.275*w*side)*t
		shift.x*=signf(v.x)
		offsets.append(shift)
		var normal=(up*d*1.13+side*w).normalized()
		var weight=.47*t+.20*smoothstep(.024,.079,h)*(1.-smoothstep(.12,.215,h))
		if near_arm:
			# The camera mesh has split normals on either side of its old
			# UV seams. Continue the elliptical cuff towards the elbow using
			# the rest position shared by both sides. Do not alter the grip.
			var sleeve=smoothstep(.072,.118,h)*(1.-smoothstep(.23,.305,h))
			var radial_dir=(up*d*1.14+side*(w+.007)).normalized()
			var slope=.11*(1.-smoothstep(.157,.229,h))
			normal=normal.lerp((radial_dir-axis*slope).normalized(),sleeve).normalized()
			weight=lerpf(weight,.978,sleeve)
		normal.x*=signf(v.x)
		radial.append(normal*weight)
	for surface in [a]+shapes:
		var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX].duplicate()
		var normals:PackedVector3Array=surface[Mesh.ARRAY_NORMAL].duplicate()
		for i in points.size():
			points[i]+=offsets[i]
			if radial[i].dot(normals[i])>.0:
				normals[i]=normals[i].lerp(radial[i].normalized(),radial[i].length()).normalized()
		surface[Mesh.ARRAY_VERTEX]=points
		surface[Mesh.ARRAY_NORMAL]=normals

# Close the two material islands on a common ankle ring. The boot has
# its own rigid last and only the knitted inner cuff should bend.
static func ankle(a:Array,shapes:Array):
	var offsets=PackedVector3Array()
	for v in a[Mesh.ARRAY_VERTEX]:
		var centre=Vector3(signf(v.x)*.166,v.y,-.083)
		var shift=(v-centre)*(-.266*smoothstep(.056,.129,v.y)*(1.-smoothstep(.16,.244,v.y)))
		if v.y<.137:
			# Narrow the heel more than the ball, then lift the instep along
			# the inner arch. Leave the ball bone and contact plane intact.
			var side=signf(v.x)
			var dx=absf(v.x)-(.181+v.z*.12)
			var heel=1.-smoothstep(-.083,.014,v.z)
			var instep=smoothstep(-.11,-.025,v.z)*(1.-smoothstep(-.025,.039,v.z))
			var toe=smoothstep(.051,.103,v.z)
			var edge=1.-smoothstep(.042,.137,v.y)
			shift.x-=side*dx*(.134+.275*heel+.27*instep)*edge
			shift.y+=.016*instep*edge*(1.-smoothstep(-.035,.022,dx))
			shift.y-=.011*smoothstep(.011,.048,v.y)*(.37+.63*toe)*edge
			shift.y+=.006*toe*edge
			shift.z+=edge*(.021*heel-.008*toe-.21*dx*toe)
		offsets.append(shift)
	for surface in [a]+shapes:
		var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX].duplicate()
		for i in points.size():points[i]+=offsets[i]
		surface[Mesh.ARRAY_VERTEX]=points

# The same slit occurs on both starting models. Identify the paired edges in
# rest-space millimetres rather than relying on the GLB's vertex order.
# Weld the skin weights too, or the opening returns as soon as the hand bends.
const WEB=[
	[Vector3i(642,1015,69),Vector3i(646,1001,60)],
	[Vector3i(640,1043,58),Vector3i(643,1031,53)],
	[Vector3i(635,1011,65),Vector3i(637,1000,57)],
	[Vector3i(626,1036,52),Vector3i(629,1023,47)],
	[Vector3i(613,1056,38),Vector3i(616,1046,36)],
	[Vector3i(626,1068,43),Vector3i(629,1058,40)],
	[Vector3i(599,1090,21),Vector3i(604,1086,21)]
]

static func join_pad(a:Array,shapes:Array):
	var points=a[Mesh.ARRAY_VERTEX]
	var bones=a[Mesh.ARRAY_BONES]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var indices=a[Mesh.ARRAY_INDEX]
	var by_point={}
	var seam={}
	var keys={}
	for pair in WEB:
		for q in pair:keys[q]=true
	for i in points.size():
		var v=points[i]
		var k=Vector3i((Vector3(absf(v.x),v.y,v.z)*1000.).round())
		if keys.has(k):
			var site=Vector3i(k.x*signi(roundi(v.x)),k.y,k.z)
			if not by_point.has(site):by_point[site]=[]
			by_point[site].append(i)
			seam[i]=true
		elif k==Vector3i(591,1070,19):seam[i]=true
	if by_point.size()!=WEB.size()*4:return
	for side in [-1,1]:
		for pair in WEB:
			var mirror=Vector3i(side,1,1)
			var x=by_point[pair[0]*mirror]
			var y=by_point[pair[1]*mirror]
			var union=x+y
			var influence={}
			for i in [x[0],y[0]]:
				for k in 4:
					var slot=i*4+k
					var b=bones[slot]
					influence[b]=influence.get(b,.0)+weights[slot]
			var rank=influence.keys()
			rank.sort_custom(func(l,r):return influence[l]>influence[r])
			var sum=.0
			for k in mini(4,rank.size()):sum+=influence[rank[k]]
			for i in union:
				for k in 4:
					bones[i*4+k]=rank[k] if k<rank.size() else 0
					weights[i*4+k]=influence[rank[k]]/sum if k<rank.size() else .0
			for shape in [a]+shapes:
				var v=shape[Mesh.ARRAY_VERTEX]
				var n=shape[Mesh.ARRAY_NORMAL]
				var centre=v[x[0]].lerp(v[y[0]],.5)
				var outside=Vector3.ZERO
				for i in union:outside+=n[i]
				for i in union:
					v[i]=centre
					if outside.length_squared()>.00001:n[i]=outside.normalized()
				shape[Mesh.ARRAY_VERTEX]=v
				shape[Mesh.ARRAY_NORMAL]=n
	var open=PackedInt32Array()
	for j in range(0,indices.size(),3):
		if seam.has(indices[j]) and seam.has(indices[j+1]) and seam.has(indices[j+2]):continue
		for k in 3:open.append(indices[j+k])
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	a[Mesh.ARRAY_INDEX]=open
