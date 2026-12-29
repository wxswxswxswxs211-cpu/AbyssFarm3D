extends RefCounted
# Curved aluminium reflector with a crimp, dark gasket and ribbed bowl.
# Every fitting shares one vertex buffer, including unpowered fittings.
const STEPS=20
const PROFILE=[
	# centre along arm, half length, half width, height, finish
	[-.09,.096,.053,.124,0],[-.064,.312,.144,.091,0],
	[-.037,.448,.173,.052,0],[0.,.492,.19,.009,0],
	[.0,.50,.201,-.012,1],[.0,.50,.201,-.028,1],
	[.0,.488,.188,-.032,2],[.0,.475,.184,-.043,2],
	[.013,.423,.164,-.047,2],[.015,.408,.155,-.053,3],
	[.028,.381,.142,-.091,3],[.037,.271,.115,-.134,3],
	[.047,.142,.061,-.151,3]]
var shell:ArrayMesh
var finish:ShaderMaterial
var pool=0.

static func bridge(list,step:int):
	var index=PackedInt32Array()
	for i in range(0,STEPS,step):
		var n=(i+step)%STEPS
		index.append_array(PackedInt32Array([PROFILE.size()*STEPS,i,n,PROFILE.size()*STEPS+1,(list[-1]*STEPS)+n,(list[-1]*STEPS)+i]))
		for j in range(1,list.size()):
			var a=list[j-1]*STEPS
			var b=list[j]*STEPS
			index.append_array(PackedInt32Array([a+i,b+i,a+n,a+n,b+i,b+n]))
	return index

static func make()->ArrayMesh:
	var vertices=PackedVector3Array()
	var colours=PackedColorArray()
	var normals=PackedVector3Array()
	var body=ArrayMesh.new()
	for j in PROFILE.size():
		var row=PROFILE[j]
		for i in STEPS:
			var rad=i*TAU/STEPS
			var w=cos(rad)
			var h=sin(rad)
			var offset=signf(w)*pow(absf(w),.783)
			var breadth=signf(h)*pow(absf(h),.81)
			var point=Vector3(row[0]+row[1]*offset,row[3],row[2]*breadth*(1.-offset*.16))
			vertices.append(point)
			colours.append(Color(row[4]/3.,.5+.5*offset,.5+.5*breadth,1.))
			var r=Vector3(w/row[1],0.,h/row[2]).normalized()
			var a=[.15,.29,.696,1.109,1.432,1.687,1.81,2.351,2.96,1.914,2.17,2.655,2.986][j]
			normals.append(r*sin(a)+Vector3.UP*cos(a))
	vertices.append(Vector3(-.09,.124,0.))
	vertices.append(Vector3(.047,-.155,0.))
	normals.append(Vector3.UP)
	normals.append(Vector3.DOWN)
	colours.append(Color(.0,.5,.5))
	colours.append(Color(1.,.5,.5))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_INDEX]=bridge(range(PROFILE.size()),1)
	var lod={.0033:bridge([0,2,4,6,8,10,12],2),.015:bridge([1,4,9,12],4)}
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lod)
	body.set_meta("triangles",[arrays[Mesh.ARRAY_INDEX].size()/3,lod[.0033].size()/3,lod[.015].size()/3])
	return body

func paint(power):
	pool=power
	if finish:finish.set_shader_parameter("output_level",power)

func mount(parent,at,heading,length_m,tint,power,reach):
	if not shell:
		shell=make()
		finish=ShaderMaterial.new()
		finish.shader=Shader.new()
		finish.shader.code=FileAccess.get_file_as_string("res://road_lantern.gdshader")
		shell.surface_set_material(0,finish)
		paint(pool)
	var body=MeshInstance3D.new()
	body.name="LanternBowl%d"%parent.get_child_count()
	body.mesh=shell
	body.position=at
	body.rotation.y=heading
	body.scale=Vector3(length_m,.73+.27*length_m,length_m)
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.visibility_range_end=230.
	body.visibility_range_end_margin=13.
	parent.add_child(body)
	body.set_instance_shader_parameter("operable",1. if power>0. else 0.)
	if power<=0.:return
	var emitter=SpotLight3D.new()
	emitter.name="LanternPool%d"%parent.get_child_count()
	parent.add_child(emitter)
	emitter.position=at-Vector3.UP*.268
	emitter.rotation.x=-PI*.5
	emitter.spot_range=reach
	emitter.spot_angle=55.
	emitter.spot_angle_attenuation=1.12
	emitter.spot_attenuation=.783
	emitter.light_color=Color(tint)
	emitter.distance_fade_enabled=true
	emitter.distance_fade_begin=67.
	emitter.distance_fade_length=31.
	emitter.light_energy=pool*power
	emitter.light_specular=.585
	return emitter
