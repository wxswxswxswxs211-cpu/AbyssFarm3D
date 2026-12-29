extends RefCounted
# MPFB2 base heads and CC0 system assets. See finishes/visage_sources.txt.
# Use the head and neck bind indices of the player rig, not the index of
# the attachment node. The same mesh follows the live actor and its previews.
static var library:Dictionary={}
const HEADS=[["ilya","mira"],["chuan","lan"]]
static func fetch(female:bool,origin:int=0)->Dictionary:
	var name_="visage_"+HEADS[origin][int(female)]
	if not library.has(name_):library[name_]=load_style(name_)
	return library[name_]

static func load_style(id:String)->Dictionary:
	var m=read_shape(id)
	var atlas=Image.load_from_file("res://finishes/"+id+".png")
	atlas.generate_mipmaps()
	# The far topology uses the original face loops. Vertex positions,
	# blink parameters, weights, UVs and all five morphs stay shared.
	var extras=m.get_meta("extras")
	var far=Marshalls.base64_to_raw(extras.fieldSimple).to_int32_array()
	assert(far.size()%3==0 and far.size()<m.surface_get_array_index_len(0))
	var bundle=faces(m,far)
	bundle.mesh=m
	bundle.atlas=ImageTexture.create_from_image(atlas)
	return bundle

# The last two features are continuous strips with their own coverage,
# not holes in an opaque face. Keep all 376 vertices, the morph vectors,
# and the lower eyelid weights. The far face has the same two strips.
static func split_at(arrays:Array,first:int,last:int)->Array:
	var section=[]
	section.resize(Mesh.ARRAY_MAX)
	for i in Mesh.ARRAY_INDEX:
		if arrays[i]==null:continue
		var size=4 if i in [Mesh.ARRAY_TANGENT,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS] else 1
		section[i]=arrays[i].slice(first*size,last*size)
	return section

static func indices_in(indices:PackedInt32Array,boundary:int):
	var solid=PackedInt32Array()
	var fringe=PackedInt32Array()
	for i in range(0,indices.size(),3):
		var layer=indices[i]>=boundary
		assert(layer==(indices[i+1]>=boundary) and layer==(indices[i+2]>=boundary))
		for j in 3:
			if layer:fringe.append(indices[i+j]-boundary)
			else:solid.append(indices[i+j])
	return [solid,fringe]

static func faces(m:ArrayMesh,far:PackedInt32Array)->Dictionary:
	var a=m.surface_get_arrays(0)
	var channel=a[Mesh.ARRAY_COLOR]
	var n=channel.size()
	var boundary=n
	for i in n:
		if roundi(channel[i].b*8.) in [2,3]:
			boundary=mini(i,boundary)
		else:assert(boundary==n)
	assert(boundary<n and boundary>0)
	var close=indices_in(a[Mesh.ARRAY_INDEX],boundary)
	var distant=indices_in(far,boundary)
	assert(close[1]==distant[1])
	var shells=[]
	var original=m.surface_get_blend_shape_arrays(0)
	for k in 2:
		var start=0 if k==0 else boundary
		var end=boundary if k==0 else n
		var values=split_at(a,start,end)
		values[Mesh.ARRAY_INDEX]=close[k]
		var poses=[]
		for shape in original:poses.append(split_at(shape,start,end))
		if k==0:preload("res://wardrobe_fit.gd").seat(values,poses)
		shells.append({"a":values,"poses":poses})
	return {"head":shells[0],"fibre":shells[1],"lod":{.0024:distant[0]}}

static func read_shape(id:String,binding=null)->ArrayMesh:
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	var status=doc.append_from_file("res://art/"+id+".glb",state)
	if status!=OK:
		push_error("Missing character asset "+id)
		return null
	var root=doc.generate_scene(state)
	var source=root if root is MeshInstance3D else root.find_children("*","MeshInstance3D",true,false)[0]
	var m:ArrayMesh=source.mesh
	if binding!=null:
		var sk:Skeleton3D=source.get_node(source.skeleton)
		var skin:Skin=source.skin
		var rest={}
		var joints={}
		for j in sk.get_bone_count():
			rest[sk.get_bone_name(j)]=sk.get_bone_rest(j)
		for j in skin.get_bind_count():
			var key=skin.get_bind_name(j)
			if key==&"":key=sk.get_bone_name(skin.get_bind_bone(j))
			joints[key]=j
		binding.merge({"rest":rest,"joints":joints,"skin":skin})
	root.free()
	return m

static func mount(dst:ArrayMesh,surface:int,mat:Material,joints:Dictionary,female:bool,origin:int=0,fibre:=false):
	var bundle=fetch(female,origin)
	var m:ArrayMesh=bundle.mesh
	assert(m.blend_shape_mode==dst.blend_shape_mode)
	var part=bundle.fibre if fibre else bundle.head
	var a=part.a.duplicate()
	var head=joints.head
	var bones=PackedInt32Array()
	var weights=PackedFloat32Array()
	# The order of the common bind table is checked at rig attachment.
	# Put the occiput and jaw on the skull, the middle of the neck on
	# the cervical joint, the collar and trapezius on the upper spine.
	var cervical=joints.neck_01
	var thorax=joints.spine_03
	for p in a[Mesh.ARRAY_VERTEX]:
		var front=smoothstep(-.105,-.017,p.z)
		var along=p.y+.041*front
		var skull=smoothstep(1.522,1.582,along)
		var neck=(1.-skull)*smoothstep(1.414,1.526,p.y+.013*front)*(1.-smoothstep(.054,.113,absf(p.x)))
		bones.append_array(PackedInt32Array([head,cervical,thorax,0]))
		weights.append_array(PackedFloat32Array([skull,neck,1.-skull-neck,0.]))
	a[Mesh.ARRAY_BONES]=bones
	a[Mesh.ARRAY_WEIGHTS]=weights
	var rest=[]
	rest.resize(Mesh.ARRAY_MAX)
	for ch in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:rest[ch]=a[ch]
	var shapes=[]
	var expressions=part.poses
	for i in dst.get_blend_shape_count():
		var channel=-1
		for j in m.get_blend_shape_count():
			if dst.get_blend_shape_name(i)==m.get_blend_shape_name(j):channel=j
		shapes.append(expressions[channel] if channel>=0 else rest)
	if not fibre:dst.set_meta("face_lods",bundle.lod)
	dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes,{} if fibre else bundle.lod)
	dst.surface_set_material(surface,mat)
