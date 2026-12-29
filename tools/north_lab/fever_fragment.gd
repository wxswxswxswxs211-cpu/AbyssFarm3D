extends RefCounted
# Pose and detach only the affected sleeve or leg. The four contours are
# baked after polygon reduction, never by cutting untrusted runtime input.
# Cache an indexed patch per suit, not a second Skeleton3D for every wound.
static func rest_patch(book,suit,bit):
	var key=suit+"-"+str(bit)
	var patches=book.get_or_add("patches",{})
	if patches.has(key):return patches[key]
	var src=book.patterns[suit+"0"].surface_get_arrays(0)
	var keep=PackedInt32Array()
	var map=PackedInt32Array()
	map.resize(src[Mesh.ARRAY_VERTEX].size());map.fill(-1)
	var index=PackedInt32Array()
	var color=src[Mesh.ARRAY_COLOR]
	var faces=src[Mesh.ARRAY_INDEX]
	for i in range(0,faces.size(),3):
		if roundi(color[faces[i]].b*16.)!=bit:continue
		for j in 3:
			var v=faces[i+j]
			if map[v]<0:
				map[v]=keep.size()
				keep.append(v)
			index.append(map[v])
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_INDEX]=index
	for stream in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
		if src[stream]==null:continue
		var span=4 if stream in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS] else 1
		var data=src[stream]
		var part=data.slice(0,keep.size()*span)
		for j in keep.size():
			for k in span:part[j*span+k]=data[keep[j]*span+k]
		a[stream]=part
	patches[key]=a
	return a

static func freeze(body,bit):
	var book=body.fit.book
	var skin=book.skin
	var rig=body.sk
	var raw=rest_patch(book,body.fit.suit,bit)
	var pose=[]
	for i in skin.get_bind_count():
		var bone=skin.get_bind_bone(i)
		if bone<0:bone=rig.find_bone(skin.get_bind_name(i))
		pose.append(rig.global_transform*rig.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var joints=raw[Mesh.ARRAY_BONES]
	var weights=raw[Mesh.ARRAY_WEIGHTS]
	var points=raw[Mesh.ARRAY_VERTEX].duplicate()
	var normals=raw[Mesh.ARRAY_NORMAL].duplicate()
	var tangent=raw[Mesh.ARRAY_TANGENT]
	if tangent!=null:tangent=tangent.duplicate()
	var centre=Vector3.ZERO
	for i in points.size():
		var vertex=Vector3.ZERO
		var n=Vector3.ZERO
		var ax=Vector3.ZERO
		var first=i*4
		for k in range(first,first+4):
			var amount=weights[k]
			if amount<=.0:continue
			var joint=pose[joints[k]]
			vertex+=(joint*points[i])*amount
			n+=joint.basis*normals[i]*amount
			if tangent!=null:ax+=joint.basis*Vector3(tangent[first],tangent[first+1],tangent[first+2])*amount
		centre+=vertex
		points[i]=vertex
		normals[i]=n.normalized()
		if tangent!=null:
			ax=ax.normalized()
			tangent[first]=ax.x
			tangent[first+1]=ax.y
			tangent[first+2]=ax.z
	centre/=points.size()
	for i in points.size():points[i]-=centre
	var frozen=raw.duplicate()
	frozen[Mesh.ARRAY_VERTEX]=points
	frozen[Mesh.ARRAY_NORMAL]=normals
	frozen[Mesh.ARRAY_TANGENT]=tangent
	frozen[Mesh.ARRAY_BONES]=null
	frozen[Mesh.ARRAY_WEIGHTS]=null
	var node=MeshInstance3D.new()
	var surface=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,frozen)
	node.mesh=surface
	node.material_override=body.fit.materials[0].duplicate()
	node.material_override.set_shader_parameter("detached",true)
	node.material_override.set_shader_parameter("coverage",1.)
	node.material_override.set_shader_parameter("level",0)
	body.add_child(node);node.top_level=true
	node.global_transform=Transform3D(Basis.IDENTITY,centre)
	return node

static func release(body,bit,g):
	var part=freeze(body,bit)
	var position=part.global_position
	var side="_r" if bit in [1,4] else "_l"
	var start=body.joint(("upperarm" if bit<4 else "thigh")+side)
	var stop=body.joint(("hand" if bit<4 else "foot")+side)
	var dir=start.direction_to(stop)
	var right=body.global_basis.x.normalized()*(1. if side=="_r" else -1.)
	var flat=(right*.59+Vector3(dir.x,0.,dir.z)*.41).normalized()
	var spin=Quaternion(flat,1.18 if side=="_r" else -1.43)*Quaternion(dir,flat)
	var depth=.0
	for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		depth=maxf(depth,-(spin*v).y)
	var velocity=right*.69+body.global_basis.z.normalized()*.23
	var end=position+velocity*.57
	var wall=g.cast(position,end)
	if not wall.is_empty():
		velocity*=clampf(position.distance_to(wall.position)/.46-.36,.0,1.)
		end=position+velocity*.57
	var floor_hit=g.cast(end+Vector3.UP*.095,end+Vector3.DOWN*2.5)
	var height=floor_hit.get("position",body.global_position).y+depth+.003
	var air=clampf((.81+sqrt(.81*.81+19.62*maxf(0.,position.y-height)))/9.81,.172,.94)
	return {"node":part,"age":.0,"spin":spin,"air":air,"from":position,
			"to":Vector3(position.x,height,position.z)+velocity*air}

static func advance(body,dt):
	for part in body.pieces.duplicate():
		var node=part.node
		var previous=part.age
		part.age+=dt
		if part.age>6.:
			body.pieces.erase(part)
			node.mesh=null
			node.free()
		elif previous<part.air:
			var ratio=minf(part.age/part.air,1.)
			var at=part.from.lerp(part.to,ratio)
			at.y+=4.905*part.air*part.air*ratio*(1.-ratio)
			node.global_transform=Transform3D(Basis(Quaternion.IDENTITY.slerp(part.spin,smoothstep(0.,1.,ratio))),at)
