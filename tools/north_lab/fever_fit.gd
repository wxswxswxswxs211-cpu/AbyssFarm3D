extends RefCounted
# North Coast | fitted skinned surfaces. One immutable library per rig in the
# encounter cache, independent poses and material parameters for each human.
const Rig=preload("res://field_apparel.gd")
const Face=preload("res://visage.gd")
const Locks=preload("res://hair_styles.gd")
const Tissue=preload("res://skin_fields.gd")
const NAMES=["Clothes","Expression","Locks"]
const LEVELS=[12.5,30.]
const MARGIN=[1.45,3.1]
var book
var gear=preload("res://issued_kit.gd").new()
var female=false
var frames=[]
var materials=[]
var sections=[]
var tier=-1
var mandible=-1
var jaw_rest:Quaternion
var fitted=false
var face_key=""
var haircut=""
var suit=""
var hue=0.
var shade=Color.WHITE
var distance_clock=.0

static func library(cache,f):
	var key="fever_f" if f else "fever_m"
	if cache.has(key):return cache[key]
	var doc=GLTFDocument.new()
	var context=GLTFState.new()
	var err=doc.append_from_file("res://art/"+key+".glb",context)
	assert(err==OK)
	var root=doc.generate_scene(context)
	var mesh=root.find_children("*","MeshInstance3D",true,false)[0]
	var source=mesh.get_node(mesh.skeleton) as Skeleton3D
	var master={"bones":[],"patterns":{},"skin":mesh.skin}
	for i in source.get_bone_count():
		master.bones.append([source.get_bone_name(i),source.get_bone_parent(i),source.get_bone_rest(i)])
	for i in mesh.mesh.get_surface_count():
		var title=mesh.mesh.surface_get_material(i).resource_name
		var part=ArrayMesh.new()
		var a=mesh.mesh.surface_get_arrays(i)
		part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		part.resource_name=key+"_"+title
		master.patterns[title]=part
	root.free()
	if not cache.has("tailoring"):
		cache["tailoring"]=[]
		for id in ["tunic","face","thread","issue"]:
			var shader=Shader.new()
			shader.code=preload("res://issued_fabric.gd").source().replace("shader_type spatial;","shader_type spatial;\n#define FEVER_"+id.to_upper())
			cache.tailoring.append(shader)
	cache[key]=master
	return master

func install(body,g):
	female=body.kind in [1,3]
	book=library(g.encounter.fabrics,female)
	gear.memo=g.encounter.fabrics
	var sk=Skeleton3D.new()
	sk.name="PatrolRig"
	for data in book.bones:
		var b=sk.get_bone_count()
		sk.add_bone(data[0])
		sk.set_bone_parent(b,data[1])
		sk.set_bone_rest(b,data[2])
	sk.reset_bone_poses()
	mandible=sk.find_bone("mandible")
	jaw_rest=sk.get_bone_rest(mandible).basis.get_rotation_quaternion()
	body.sk=sk
	body.actor.add_child(sk)
	for i in sk.get_bone_count():
		var key=sk.get_bone_name(i)
		body.gait.bones[key]=i
		body.gait.rest[key]=sk.get_bone_global_rest(i)
	body.gait.sk=sk
	body.head_id=sk.find_bone("head")
	for i in NAMES.size():
		var instance=MeshInstance3D.new()
		instance.name=NAMES[i]
		sk.add_child(instance)
		instance.skeleton=NodePath("..")
		instance.skin=book.skin
		instance.custom_aabb=AABB(Vector3(-1.11,-.29,-1.46),Vector3(2.22,2.43,3.14))
		var mat=ShaderMaterial.new()
		mat.shader=g.encounter.fabrics.tailoring[i]
		instance.material_override=mat
		materials.append(mat);frames.append(instance)
		body.cloth.append(mat)
	# These are the same fabric maps as the survivors' clothing and shoes.
	# Bind the shared resources once. Never bake dye into the shared atlas.
	for file in ["denim","boots"]:
		materials[0].set_shader_parameter(file,Rig.cloth(file))
		materials[0].set_shader_parameter(file+"_na",Rig.cloth(file+"_na"))
	materials[0].set_shader_parameter("weave",Rig.cloth("twill_fiber"))
	Tissue.bind(materials[1])
	materials[1].set_shader_parameter("ciliary",Tissue.load_field("ciliary"))
	Locks.prepare()
	materials[2].set_shader_parameter("locks",Locks.atlas.ca)
	materials[2].set_shader_parameter("combed",Locks.atlas.combed)
	materials[2].set_shader_parameter("silk",Locks.atlas.nohq)
	materials[2].set_shader_parameter("sheen",Locks.atlas.smdi)
	materials[0].set_shader_parameter("fibre_na",Rig.cloth("twill_normal"))
	dress(body,"")
	distance_clock=fposmod(body.get_instance_id()*.043,.21)

# Rest-space shaping keeps teeth, eyelids and eyebrows registered across
# the four source atlases. It has no effect on hairline, neck seam or gear.
# Cache at most four fits per atlas and detail level, never one per NPC.
const PROFILE=[
	Vector4(.0,.0,.0,.0),
	Vector4(.94,-.46,.8,.85),
	Vector4(-.91,.77,-.32,-.56),
	Vector4(-.18,-.91,1.,-.19)
]
var profile=0

func portrait():
	var key=face_key+str(tier)
	var shell=book.patterns[key]
	if profile==0:return shell
	key+="_"+str(profile)
	if book.patterns.has(key):return book.patterns[key]
	var a=shell.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var spec:Vector4=PROFILE[profile]
	for i in v.size():
		var p=v[i]
		var face=smoothstep(-.058,-.006,p.z)*smoothstep(1.51,1.555,p.y)*(1.-smoothstep(1.667,1.707,p.y))
		if face<.0001:continue
		var x=absf(p.x)*1000.
		var y=p.y*1000.-1645.
		var jaw=smoothstep(19.,49.,x)*(1.-smoothstep(-74.,-28.,y))
		var cheek=smoothstep(18.,48.,x)*smoothstep(-74.,-45.,y)*(1.-smoothstep(-33.,-9.,y))
		var bridge=(1.-smoothstep(7.,21.,x))*smoothstep(-48.,-27.,y)*(1.-smoothstep(-14.,9.,y))
		var brow=(1.-smoothstep(45.,61.,x))*smoothstep(7.,17.,y)
		var eye=smoothstep(9.,20.,x)*(1.-smoothstep(39.,59.,x))*(1.-smoothstep(13.,26.,absf(y)))
		var side=signf(p.x)
		p.x+=face*side*(.0087*jaw*spec.x+.0048*cheek*spec.y+.0027*eye*spec.z)
		p.y+=face*(.0024*brow*spec.w-.0046*(1.-smoothstep(-101.,-69.,y))*spec.y)
		p.z+=face*(.0064*bridge*spec.z+.0036*brow*spec.w+.005*cheek*spec.y+.004*jaw*spec.x)
		v[i]=p
	a[Mesh.ARRAY_VERTEX]=v
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	shape.resource_name=shell.resource_name+"_fit"+str(profile)
	book.patterns[key]=shape
	return shape

static func cut_for(id,k,job):
	if id in ["watch_queue","watch_outlet"]:return "outer"
	var roll=hash("saltmarsh/"+id+str(k))
	var light=job in [1,5,7,10] or (job==0 and k!=2 and roll%3==1)
	return "work" if k==2 else "summer" if light else "outer"

func dress(body,id):
	var k=body.kind
	var job=body.occupation
	var roll=hash("saltmarsh/"+id+str(k))
	profile=(roll>>21)&3
	var origin=(roll>>7)&1
	face_key=Face.HEADS[origin][int(female)]
	suit=cut_for(id,k,job)
	var pick=[0,1,5][(roll>>5)%3] if job not in [2,3,4,body.Work.SOLDIER,body.Work.CHEF] else 0
	haircut="hair"+str(pick)
	hue=float((roll>>10)%1024)/1024.
	shade=Color(["372c27","493830","241f1f","554d42","292421","706958"][(roll>>8)%6])
	var panel="cotton" if suit=="summer" else "outer"
	materials[0].set_shader_parameter("textile",Rig.cloth(panel))
	materials[0].set_shader_parameter("textile_na",Rig.cloth(panel+"_na"))
	materials[0].set_shader_parameter("long_coat",suit!="summer")
	materials[1].set_shader_parameter("atlas",Face.fetch(female,origin).atlas)
	for mat in materials:
		mat.set_shader_parameter("female",female)
		mat.set_shader_parameter("hue",hue)
		mat.set_shader_parameter("cuts",body.cuts)
		mat.set_shader_parameter("variant",k)
		mat.set_shader_parameter("duty",job)
		mat.set_shader_parameter("coat",body.dye)
		mat.set_shader_parameter("strand",shade)
		mat.set_shader_parameter("coverage",body.reveal)
	materials[0].set_shader_parameter("stripped",0)
	gear.wear(body,self)
	sections=[suit,face_key,haircut]
	fitted=true
	show_level(select(body,true))

func select(body,reset=false):
	var camera=body.get_viewport().get_camera_3d()
	if not camera:return 0
	var p=body.global_position+Vector3.UP*.94
	var gap=camera.global_position.distance_to(p)*tan(deg_to_rad(camera.fov*.5))/.72654
	if not reset:
		if tier==0 and gap<LEVELS[0]+MARGIN[0]:return 0
		if tier==1 and gap>LEVELS[0]-MARGIN[0] and gap<LEVELS[1]+MARGIN[1]:return 1
		if tier==2 and gap>LEVELS[1]-MARGIN[1]:return 2
	return 0 if gap<LEVELS[0] else 1 if gap<LEVELS[1] else 2

func show_level(which):
	tier=which
	for i in frames.size():
		frames[i].mesh=portrait() if i==1 else book.patterns[sections[i]+str(tier)]
		materials[i].set_shader_parameter("level",tier)
	gear.level(self)

func distance_tick(body,dt):
	distance_clock-=dt
	if distance_clock>0.:return
	distance_clock=.21
	var desired=select(body)
	if desired!=tier:show_level(desired)

func expression(body,state,p):
	var gape=1.55+.77*sin(body.clock*4.07+hue*19.)
	if state=="strike":
		var peak=1.-smoothstep(.011,.27,absf(p-.57))
		gape+=(16. if body.attack in ["撕咬","扑咬","咬踝","腾扑"] else 10.)*peak
	elif state=="howl":gape+=17.5*smoothstep(.11,.36,p)*(1.-smoothstep(.7,.99,p))
	elif state=="stagger":gape+=10.*sin(p*PI)
	elif state=="chase":gape+=4.
	elif state=="dead":gape=lerpf(8.,4.4,p)
	body.sk.set_bone_pose_rotation(mandible,jaw_rest*Quaternion(Vector3.RIGHT,deg_to_rad(gape)))
