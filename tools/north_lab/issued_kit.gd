extends RefCounted
# Independent equipment surfaces share the actor's bind matrices. Attachments
# have their own visibility and material state. A removal affects one body.
const Duty=preload("res://fever_duty.gd")
const W=Duty.Work
const HEAD=1
const PLATE=2
const PACK=4
const COAT=8
const LEGS=16
const SHOES=32
const HANDS=64
const HEADGEAR={W.PATROL:"service",W.SOLDIER:"kevlar",W.CHEF:"toque",W.TOURIST:"trail"}
const LOAD={W.PATROL:"patrol",W.SOLDIER:"plates",W.CHEF:"bib",W.TOURIST:"daypack"}
var layers={}
var names={}
var mats={}
var bank
var memo
var taken=0
var hidden_hair=false
var pressure=0.
var wearer:Node3D
var socks:MeshInstance3D

static func shapes(cache,female,collection="issued"):
	var key=collection+("_f" if female else "_m")
	if key in cache:return cache[key]
	var doc=GLTFDocument.new()
	var context=GLTFState.new()
	var err=doc.append_from_file("res://art/"+key+".glb",context)
	assert(err==OK)
	var root=doc.generate_scene(context)
	var source=root.find_children("*","MeshInstance3D",true,false)[0]
	var asset={"parts":{},"skin":source.skin}
	for i in source.mesh.get_surface_count():
		var title=source.mesh.surface_get_material(i).resource_name
		var part=ArrayMesh.new()
		var a=source.mesh.surface_get_arrays(i)
		var targets=[]
		if title.begins_with("daypack"):
			# The soft sides bow out as the contents press against the
			# wearer's back. Straps and the chest buckle keep their fit.
			part.add_blend_shape("Ground")
			part.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
			targets.append(flatten(a,female,title.contains("wide")))
		elif title.begins_with("anvil"):
			part.add_blend_shape("Grip")
			part.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
			targets.append(preload("res://fever_anvil.gd").grip(a))
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,targets)
		part.resource_name=key+"_"+title
		asset.parts[title]=part
	cache[key]=asset
	root.free()
	return asset

static func flatten(a,female,wide):
	var target=[]
	target.resize(Mesh.ARRAY_MAX)
	var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX].duplicate()
	var ns:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate()
	var edge=-.196 if female else -.213
	if wide:edge-=.003
	for i in pts.size():
		var v=pts[i]
		if v.z>=edge:continue
		var fade=1.-.39*smoothstep(1.067,1.473,v.y)
		var u=smoothstep(.0,.169,edge-v.z)
		var squash=(.71 if female else .794)*fade
		v.x*=1.+.146*u
		v.z=lerpf(v.z,edge,squash)
		pts[i]=v
		ns[i]=(ns[i]*Vector3(1./(1.+.146*u),1.,1./(1.-squash))).normalized()
	target[Mesh.ARRAY_VERTEX]=pts
	target[Mesh.ARRAY_NORMAL]=ns
	target[Mesh.ARRAY_TANGENT]=a[Mesh.ARRAY_TANGENT]
	return target

func compress(amount:float):
	if pressure==amount:return
	pressure=amount
	if has_equipment(PACK):layers[PACK].set_blend_shape_value(0,amount)

static func piece(parent,skin,shader,title):
	var layer=MeshInstance3D.new()
	layer.name=title
	parent.add_child(layer)
	layer.skeleton=NodePath("..")
	layer.skin=skin
	layer.custom_aabb=AABB(Vector3(-1.1,-.29,-1.57),Vector3(2.2,2.56,3.3))
	layer.material_override=ShaderMaterial.new()
	layer.material_override.shader=shader
	return layer

static func tune(mat,job:int,tone:Color,roll:float,skinny:bool):
	mat.set_shader_parameter("hue",roll)
	mat.set_shader_parameter("duty",job)
	mat.set_shader_parameter("coat",tone)
	mat.set_shader_parameter("female",skinny)
	var rig=preload("res://field_apparel.gd")
	mat.set_shader_parameter("weave",rig.cloth("twill_fiber"))
	mat.set_shader_parameter("fibre_na",rig.cloth("twill_normal"))

func wear(body,fit):
	wearer=body
	var job=body.occupation
	names.clear()
	if job in HEADGEAR:
		names[HEAD]=HEADGEAR[job]
		var slot=COAT if job==W.CHEF else PACK if job==W.TOURIST else PLATE
		var wide=fit.suit=="work" and job!=W.CHEF
		names[slot]=LOAD[job]+("wide" if wide else "")
		bank=shapes(memo,fit.female)
		for bit in names:
			if bit not in layers:
				var layer=piece(body.sk,fit.book.skin,memo.tailoring[3],"Issued"+str(bit))
				var mat=layer.material_override
				mats[bit]=mat
				layers[bit]=layer
				body.cloth.append(mat)
			var mat=mats[bit]
			tune(mat,job,body.dye,fit.hue,fit.female)
			mat.set_shader_parameter("coverage",body.reveal)
			mat.set_shader_parameter("weathering",.18+fit.hue*.31)
	taken=0
	pressure=0.
	hidden_hair=job in HEADGEAR

func has_equipment(bit:int):
	return names.has(bit) and not taken&bit

func apply(fit,mask):
	if taken==mask:return
	taken=mask
	var mat=fit.materials[0]
	mat.set_shader_parameter("stripped",mask)
	var suit=("cityrib" if fit.avenue>=0 and fit.female else "summer") if mask&COAT else fit.suit
	if fit.suit=="anvil" and mask&COAT:suit="anvil_under"
	if fit.sections[0]!=suit:
		fit.sections[0]=suit
		var panel="cotton" if suit in ["summer","cityrib","anvil_under"] else "outer"
		mat.set_shader_parameter("long_coat",suit not in ["summer","cityrib","anvil_under"])
		mat.set_shader_parameter("textile",fit.Rig.cloth(panel))
		mat.set_shader_parameter("textile_na",fit.Rig.cloth(panel+"_na"))
	fit.show_level(fit.tier)
	if wearer.at_rest:
		wearer.at_rest=false
		wearer.pose("dead",1.,.0,.0)

func level(fit):
	if taken&SHOES:
		if not is_instance_valid(socks):
			socks=piece(wearer.sk,fit.book.skin,memo.tailoring[0],"UnderSocks")
			socks.material_override=fit.materials[0]
		var feet=shapes(memo,fit.female)
		socks.mesh=feet.parts["sock"+str(fit.tier)]
	elif is_instance_valid(socks):socks.mesh=null
	fit.frames[2].visible=not hidden_hair or bool(taken&HEAD)
	for bit in layers:
		var layer=layers[bit]
		layer.visible=bit in names and not taken&bit
		if layer.visible:
			layer.mesh=bank.parts[names[bit]+str(fit.tier)]
			mats[bit].set_shader_parameter("level",fit.tier)
			if bit==PACK:layer.set_blend_shape_value(0,pressure)
		else:layer.mesh=null
