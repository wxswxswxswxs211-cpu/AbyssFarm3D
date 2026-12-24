extends RefCounted

# Keep this in step with the source and rest-space chains for cast_12
# in pipeline/bake_cast.py. Work in the lateral / vertical plane. Godot
# stores Blender's depth with the opposite sign.
const SOURCE=[Vector2(.197,1.45),Vector2(.365,1.22),Vector2(.456,1.025),Vector2(.51,.84)]
const REST=[Vector2(.21,1.425),Vector2(.377,1.257),Vector2(.54,1.119),Vector2(.648,1.018)]
# Mid-chest depth offsets in metres, measured on Character_Male_46..57.
# Align torso to the rig before rotating shoulders for the guard and run.
const DEPTH=[-.105,-.197,-.131,-.117,-.113,.05,-.181,-.11,.062,-.108,-.05,-.108]

static func project(p:Vector2,src:Array,dst:Array):
	var nearest=INF
	var mapped=Vector3.ZERO
	for k in 3:
		var axis=src[k+1]-src[k]
		var t=clampf((p-src[k]).dot(axis)/axis.length_squared(),0.,1.)
		var rel=p-src[k]-axis*t
		if rel.length_squared()>=nearest:continue
		nearest=rel.length_squared()
		var goal=dst[k+1]-dst[k]
		var q=dst[k]+goal*t+rel.rotated(axis.angle_to(goal))
		mapped=Vector3(q.x,q.y,k+t)
	return mapped

static func repair(index:int,v:Vector3,bone:String):
	var side=signf(v.x)
	var x=absf(v.x)
	# The old arm test cut off at 767 mm, so a few fingertips got
	# spread with the thighs. Undo the leg spread before mapping them.
	if bone.begins_with("thigh_") and x>.35 and v.y<.768:
		var original=x-.046*clampf((.899-v.y)*2.4,0.,1.)
		var mapped=project(Vector2(original,v.y),SOURCE,REST)
		return [Vector3(side*mapped.x,mapped.y,v.z+.052),"hand_l" if side>0. else "hand_r","",0.]
	if index<26 or not ("arm_" in bone or bone.begins_with("hand_")):return []
	# Reproject the wide coat panels that became part of a sleeve. Leave
	# the inner arm seam intact above the armpit. Only the heavy suit
	# has coat tails extending to 29 cm either side of the centre.
	if x>.51 or v.y>1.345:return []
	var src=project(Vector2(x,v.y),REST,SOURCE)
	if index==27:
		if src.x>.298 or src.y>1.29:return []
	elif src.x>.235 or src.y>1.18:return []
	var pos=Vector3(side*src.x,src.y,v.z+.038-.09*clampf(src.z-1.,0.,1.))
	if src.y<1.145:return [pos,"pelvis","spine_01",smoothstep(1.021,1.09,src.y)]
	return [pos,"spine_01","spine_02",smoothstep(1.18,1.254,src.y)]

static func fit(index,body,sk):
	if index<14 or index>37 or not body.mesh is ArrayMesh or not body.skin:return
	var mesh=body.mesh
	if mesh.get_surface_count()!=1:return
	if index>=26:
		var material=mesh.surface_get_material(0)
		if not material or material.resource_name!="Character_Male_%d"%(index+20):return
	var a=mesh.surface_get_arrays(0)
	var v=a[Mesh.ARRAY_VERTEX]
	var bones=a[Mesh.ARRAY_BONES]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	if bones==null or bones.size()!=v.size()*4:return
	var names=[]
	var binds={}
	for b in body.skin.get_bind_count():
		var label=String(body.skin.get_bind_name(b))
		if not label and body.skin.get_bind_bone(b)>=0:label=String(sk.get_bone_name(body.skin.get_bind_bone(b)))
		binds[label]=b
		names.append(label)
	var changed=[]
	for i in v.size():
		var k=i*4
		var record=repair(index,v[i],names[bones[k]])
		if record.is_empty():continue
		if not binds.has(record[1]) or (record[2] and not binds.has(record[2])):return
		changed.append(i)
		v[i]=record[0]
		bones[k]=binds[record[1]]
		bones[k+1]=binds.get(record[2],0)
		weights[k]=1.-record[3]
		weights[k+1]=record[3]
		weights[k+2]=0.
		weights[k+3]=0.
	var dz=DEPTH[index-26] if index>=26 else 0.
	if dz!=0.:
		for i in v.size():v[i].z+=dz
	elif changed.is_empty():return
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=mesh.blend_shape_mode
	for j in mesh.get_blend_shape_count():copy.add_blend_shape(mesh.get_blend_shape_name(j))
	var shapes=mesh.surface_get_blend_shape_arrays(0)
	for shape in shapes:
		var target=shape[Mesh.ARRAY_VERTEX]
		if dz!=0. and mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
			for i in target.size():target[i].z+=dz
		for i in changed:target[i]=v[i] if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else Vector3.ZERO
		shape[Mesh.ARRAY_VERTEX]=target
	copy.add_surface_from_arrays(mesh.surface_get_primitive_type(0),a,shapes)
	copy.surface_set_material(0,mesh.surface_get_material(0))
	body.mesh=copy
