extends RefCounted
# Both source characters carry a continuous section of upper chest with
# the head. Tuck the buried part into the thorax. Leave the cervical
# bridge, chin, face and all five expressions in their original space.
static func seat(data:Array,targets:Array):
	var bind=data[Mesh.ARRAY_VERTEX]
	var moved=PackedInt32Array()
	var steps=PackedVector3Array()
	for i in bind.size():
		var v=bind[i]
		if v.y>=1.485:continue
		var t=1.-smoothstep(1.378,1.485,v.y)
		var inset=(.384+.061*smoothstep(-.094,-.009,v.z))*t
		var delta=Vector3(-v.x*.168*t,0.,-(v.z+.078)*inset)
		moved.append(i)
		steps.append(delta)
		bind[i]+=delta
	data[Mesh.ARRAY_VERTEX]=bind
	for target in targets:
		var points=target[Mesh.ARRAY_VERTEX]
		for k in moved.size():points[moved[k]]+=steps[k]
		target[Mesh.ARRAY_VERTEX]=points

# At the leanest build the original cloth went inside the rib cage.
# Leave the full Build target unchanged, adjust the neutral and the
# other absolute targets together. The straps follow the same curve.
static func room(data:Array,targets:Array,labels:Array):
	var points=data[Mesh.ARRAY_VERTEX]
	var pulls=PackedFloat32Array()
	pulls.resize(points.size())
	for i in points.size():
		var v=points[i]
		var pad=smoothstep(1.123,1.3,v.y)*(1.-smoothstep(1.412,1.494,v.y))
		pad*=1.-smoothstep(.082,.172,absf(v.x))
		var move=(.008*smoothstep(-.072,-.006,v.z)-.004*(1.-smoothstep(-.167,-.092,v.z)))*pad
		points[i].z+=move
		pulls[i]=move
	data[Mesh.ARRAY_VERTEX]=points
	for j in targets.size():
		if labels[j]==&"Build":continue
		var posed=targets[j][Mesh.ARRAY_VERTEX]
		for k in posed.size():posed[k].z+=pulls[k]
		targets[j][Mesh.ARRAY_VERTEX]=posed

# The intersecting regions track Build and Frame with opposite signs.
# Apply one offset in neutral space and preserve the Chest morph exactly.
# Positive values ease the hem outwards and bring the waistband inwards.
static func hem(data:Array,targets:Array,labels:Array,bottom:bool):
	var v=data[Mesh.ARRAY_VERTEX]
	var delta=PackedVector3Array()
	delta.resize(v.size())
	var active=PackedInt32Array()
	for i in v.size():
		var p=v[i]
		var factor=smoothstep(.855,.981,p.y) if bottom else (1.-smoothstep(1.005,1.120,p.y))*(1.-smoothstep(.238,.285,absf(p.x)))
		if factor<.00001:continue
		var dx=-.084 if bottom else .066
		var dz=-.134 if bottom else .099
		var ease=Vector3(p.x*dx,0.,(p.z+.060)*dz)*factor
		delta[i]=ease
		active.append(i)
		v[i]+=ease*.817
	data[Mesh.ARRAY_VERTEX]=v
	for k in targets.size():
		var m=.817
		if labels[k]==&"Build":m-=.760
		elif labels[k]==&"Frame":m+=.226
		var shape=targets[k][Mesh.ARRAY_VERTEX]
		for i in active:shape[i]+=delta[i]*m
		targets[k][Mesh.ARRAY_VERTEX]=shape

# At rest the waistband and shirt agree, but a knee drive rotates the
# waistband out through a pelvis-only shirt. Keep the shared overlap on
# a single weight field, with a continuous left/right blend at the fly.
static func hinge(data:Array,joints:Dictionary,bottom:bool):
	var v=data[Mesh.ARRAY_VERTEX]
	var bones=data[Mesh.ARRAY_BONES]
	var weights=data[Mesh.ARRAY_WEIGHTS]
	var ids=[joints.pelvis,joints.spine_01,joints.thigh_l,joints.thigh_r]
	for i in v.size():
		var p=v[i]
		var influence=smoothstep(.824,.902,p.y) if bottom else 1.-smoothstep(.987,1.055,p.y)
		if influence<=.00001 or absf(p.x)>.26:continue
		var front=smoothstep(-.162,.021,p.z)
		var leg=(1.-smoothstep(.835,.983,p.y))*(.374+.369*front)
		var side=smoothstep(-.066,.066,p.x)
		var spine=smoothstep(.929,1.111,p.y)
		var kernel=[(1.-leg-spine)*influence,spine*influence,leg*side*influence,leg*(1.-side)*influence]
		var four=i*4
		for a in 4:
			var at=ids.find(bones[four+a])
			kernel[0 if at<0 else at]+=weights[four+a]*(1.-influence)
		for a in 4:
			bones[four+a]=ids[a]
			weights[four+a]=kernel[a]
	data[Mesh.ARRAY_BONES]=bones
	data[Mesh.ARRAY_WEIGHTS]=weights

static func panel(source:ArrayMesh,index:int)->Array:
	var arrays=source.surface_get_arrays(index)
	var poses=source.surface_get_blend_shape_arrays(index)
	var labels=[]
	for k in source.get_blend_shape_count():labels.append(source.get_blend_shape_name(k))
	assert(source.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	var name_=source.surface_get_material(index).resource_name
	var bottom=name_ in ["Denim","Short"]
	if not bottom:room(arrays,poses,labels)
	hem(arrays,poses,labels,bottom)
	return [arrays,poses]

# Measure the geodesic distance to a real garment boundary once for each
# rest mesh. Rejoin UV splits for the search only. A zipper or cuff on a
# neighbouring sheet must never be projected across the gap.
static var selvedge={}

static func border(source:ArrayMesh,index:int)->PackedFloat32Array:
	if not selvedge.has(source):selvedge[source]={}
	if selvedge[source].has(index):return selvedge[source][index]
	var data=source.surface_get_arrays(index)
	var v=data[Mesh.ARRAY_VERTEX]
	var idx=data[Mesh.ARRAY_INDEX]
	var weld={}
	var verts=PackedVector3Array()
	var remap=PackedInt32Array()
	var links=[]
	for p in v:
		var key=Vector3i((p*10000.).round())
		if not weld.has(key):
			weld[key]=verts.size()
			verts.append(p)
			links.append({})
		remap.append(weld[key])
	var count={}
	for i in range(0,idx.size(),3):
		var a=remap[idx[i+2]]
		for j in 3:
			var b=remap[idx[i+j]]
			if a==b:continue
			var side=Vector2i(mini(a,b),maxi(a,b))
			count[side]=count.get(side,0)+1
			if not links[a].has(b):
				var span=verts[a].distance_to(verts[b])
				links[a][b]=span
				links[b][a]=span
			a=b
	var q=PackedInt32Array()
	var distance=PackedFloat32Array()
	distance.resize(verts.size())
	distance.fill(.052)
	for side in count:
		if count[side]!=1:continue
		for a in [side.x,side.y]:
			if distance[a]>0.:
				q.append(a)
				distance[a]=0.
	var cursor=0
	while cursor<q.size():
		var i=q[cursor]
		cursor+=1
		for other in links[i]:
			var metres=distance[i]+links[i][other]
			if metres<distance[other]-.000001:
				distance[other]=metres
				q.append(other)
	var trim=PackedFloat32Array()
	for k in remap:trim.append(clampf(distance[k]/.052,0.,1.))
	selvedge[source][index]=trim
	return trim
