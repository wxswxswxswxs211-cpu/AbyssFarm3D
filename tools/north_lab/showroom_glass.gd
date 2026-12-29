extends MultiMeshInstance3D
# One draw per broken pane. Each shard has a fixed resting position derived
# from its panel number. Only the initial impact needs a running process.
const COUNT=103
const GRAVITY=9.81
var bits=[]
var elapsed=0.

func shard():
	var raw=ArrayMesh.new()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.6,0.,-.34),Vector3(.18,0.,.71),Vector3(.42,0.,-.37)])
	data[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP])
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat=StandardMaterial3D.new()
	mat.roughness=.16
	mat.metallic=.28
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	raw.surface_set_material(0,mat)
	return raw

func setup(id:int,w:float,base:float,burst:bool):
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng=RandomNumberGenerator.new()
	rng.seed=47177+id*3583
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=shard()
	multimesh.instance_count=COUNT
	for i in COUNT:
		var x=rng.randf_range(-.47,.47)*w
		var start=Vector3(x,rng.randf_range(.18,base*2.-.07)-base,0.)
		var size=rng.randf_range(.033,.166)
		var flat=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,1.,size*rng.randf_range(.34,1.19)))
		var dest=Vector3(clampf(x+rng.randf_range(-.46,.46),-.48*w,.48*w),-base+rng.randf_range(.009,.017),rng.randf_range(-1.02,1.25))
		# Outside the aisle, chips land on the lower concrete apron.
		if dest.z>.2:dest.y-=.037
		var vy=rng.randf_range(-1.27,2.05)
		var duration=(vy+sqrt(vy*vy+2.*GRAVITY*(start.y-dest.y)))/GRAVITY
		var tint=Color("8bbabf").lerp(Color("e0f6f8"),rng.randf())
		tint.a=rng.randf_range(.45,.88)
		multimesh.set_instance_color(i,tint)
		if burst:
			bits.append([start,Transform3D(flat,dest),vy,duration,rng.randf_range(14.,26.)])
		else:multimesh.set_instance_transform(i,Transform3D(flat,dest))
	set_process(burst)
	if burst:_process(0.)

func _process(dt):
	elapsed+=dt
	var moving=false
	for i in bits.size():
		var b=bits[i]
		var t=elapsed-b[3]
		var pose=b[1]
		if t<0.:
			pose.origin=b[0].lerp(pose.origin,elapsed/b[3])
			pose.origin.y=b[0].y+b[2]*elapsed-.5*GRAVITY*elapsed*elapsed
			pose.basis=pose.basis.rotated(Vector3.RIGHT,t*b[4])
			moving=true
		elif t<.18:
			pose.origin.y+=.5*GRAVITY*t*(.18-t)
			pose.basis=pose.basis.rotated(Vector3.RIGHT,.6*sin(PI*t/.18))
			moving=true
		multimesh.set_instance_transform(i,pose)
	if not moving:
		bits.clear()
		set_process(false)
