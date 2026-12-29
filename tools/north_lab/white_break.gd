extends RefCounted
# A secondary collapse inside the already damaged station. The incident
# belongs to the world, not to the streamed scenery or to one survivor.
const SMOKE=preload("res://white_break.gdshader")
const FACE=Vector3(50.7,30.52,-28.3)
const SPAN=14.
const G=14.3
const COUNT=34
var age=-1.
var heard=false
var cloud:MeshInstance3D
var lamp:OmniLight3D
var chips:MultiMeshInstance3D
var report:AudioStreamPlayer3D
var paths=[]
var fires=0
var arrivals=0
var pending=false

func record():
	return {"age":age,"heard":heard}

func valid(d):
	if not d.has("unit_three"):return true
	var v=d.unit_three
	if not v is Dictionary or not v.get("heard") is bool:return false
	var time=v.get("age")
	if typeof(time) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(time):return false
	if time==-1:return not v.heard
	return time>=0. and time<=SPAN and (time<4.5 or v.heard)

func restore(g,d,plant):
	clear()
	var state=d.get("unit_three",{})
	age=state.get("age",-1.)
	heard=state.get("heard",false)
	# Never put the owner of an older save underneath an unannounced
	# impact. The same fire, fallout and shelters are present.
	if state.is_empty() and g.pawn.position.distance_to(plant.A+FACE)<109.:
		age=SPAN;heard=true
	if plant.root and age>=0. and age<SPAN:
		build(g,plant)
		paint(g)

func clear():
	if is_instance_valid(report):
		report.stop()
		report.stream=null
	if is_instance_valid(cloud):cloud.free()
	cloud=null;lamp=null;chips=null;report=null
	paths.clear();pending=false

func unload():
	clear()
	if age>=0.:age=SPAN;heard=true

func pause(flag):
	if not report:return
	# The first 3D voice enters the mixer on a physics update. Cancelling
	# a queued play and starting it on resume also covers that first frame.
	if not flag and pending:
		pending=false;report.play()
	elif report.has_stream_playback() and report.stream_paused!=flag:
		report.stream_paused=flag
		if flag and not report.stream_paused and report.playing:
			pending=true;report.stop()

func sheets():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng=RandomNumberGenerator.new()
	rng.seed=7274
	var n=0
	for family in 5:
		var count=[26,43,34,79,4][family]
		for j in count:
			var theta=2.39996*j+family*1.471
			var pt=Vector3(cos(theta),.0,sin(theta))
			var dye=Color(rng.randf(),rng.randf(),rng.randf())
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				st.set_uv(uv);st.set_uv2(Vector2((j+.5)/count,family))
				st.set_color(dye);st.add_vertex(pt+Vector3(uv.x,uv.y,0.)*.0001)
			for i in [0,1,2,0,2,3]:st.add_index(n+i)
			n+=4
	return st.commit()

func debris(g,plant):
	var geo=MultiMesh.new()
	geo.transform_format=MultiMesh.TRANSFORM_3D
	geo.use_colors=true
	var shard=PrismMesh.new()
	shard.left_to_right=.249
	shard.size=Vector3.ONE
	geo.mesh=shard
	geo.instance_count=COUNT
	var rng=RandomNumberGenerator.new();rng.seed=1107
	for i in COUNT:
		var slope=Vector3.FORWARD.rotated(Vector3.UP,i*2.39996)
		var long_edge=rng.randf_range(.825,3.226)
		var scale=Vector3(long_edge,long_edge*rng.randf_range(.19,.45),long_edge*rng.randf_range(.44,.8))
		var velocity=slope*rng.randf_range(6.6,22.65)+Vector3.UP*rng.randf_range(9.,35.3)
		var start=slope*rng.randf_range(2.,9.26)+Vector3.UP*rng.randf_range(-1.,9.)
		var axis=Vector3(slope.z,rng.randf_range(-.75,.75),-slope.x).normalized()
		# Catch a falling plate on the cracked dome or a turbine roof.
		# Solve once per plate, never recast on a frame or add physics bodies.
		var ground=-FACE.y
		for k in 2:
			var fall=(velocity.y+sqrt(maxf(0.,velocity.y*velocity.y+2.*G*(start.y-ground))))/G
			var end=plant.A+FACE+start+velocity*fall
			var hit=g.cast(Vector3(end.x,plant.A.y+58.,end.z),Vector3(end.x,plant.A.y-2.,end.z))
			ground=hit.position.y-(plant.A.y+FACE.y) if hit else -FACE.y
		var finish=(velocity.y+sqrt(maxf(0.,velocity.y*velocity.y+2.*G*(start.y-ground))))/G
		paths.append([start,velocity,axis,rng.randf_range(2.,7.),scale,rng.randf_range(.015,.325),finish])
		geo.set_instance_color(i,Color(["484441","777164","282829","7e5742"][i%4]))
	chips=MultiMeshInstance3D.new()
	chips.multimesh=geo
	var metal=StandardMaterial3D.new()
	metal.vertex_color_use_as_albedo=true;metal.vertex_color_is_srgb=true
	metal.roughness=.813
	chips.material_override=metal
	chips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.add_child(chips)

func build(g,plant):
	cloud=MeshInstance3D.new()
	cloud.name="SecondaryCollapse"
	cloud.mesh=sheets()
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.custom_aabb=AABB(Vector3(-214.,-70.,-210.),Vector3(496.,371.,420.))
	var mat=ShaderMaterial.new();mat.shader=SMOKE
	cloud.material_override=mat
	plant.root.add_child(cloud)
	cloud.position=FACE
	lamp=OmniLight3D.new()
	lamp.position=Vector3(0.,14.,9.)
	lamp.light_color=Color("ffae61");lamp.shadow_enabled=false
	lamp.omni_range=145.;lamp.omni_attenuation=.392
	cloud.add_child(lamp)
	debris(g,plant)
	report=AudioStreamPlayer3D.new()
	report.bus=preload("res://north_options.gd").AUDIO.air
	report.unit_size=255.
	report.max_distance=1230.
	report.max_db=-5.
	cloud.add_child(report)

func paint(g):
	var mat=cloud.material_override
	mat.set_shader_parameter("seconds",age)
	mat.set_shader_parameter("sun",g.zone.shift.daylight)
	mat.set_shader_parameter("wet",clampf(g.zone.shift.wetness,0.,1.))
	lamp.light_energy=12.21*exp(-age*3.16)+1.762*exp(-age*1.68)
	lamp.visible=age<2.5
	if not chips.visible:return
	var any=false
	for i in paths.size():
		var v=paths[i]
		var f=age-v[5]
		var transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO)
		if f<v[6]:
			any=true
			if f>=0.:
				transform=Transform3D(Basis(v[2],v[3]*f).scaled_local(v[4]),v[0]+f*v[1]+Vector3.DOWN*(.5*G*f*f))
		chips.multimesh.set_instance_transform(i,transform)
	chips.visible=any

func pressure(g,dist):
	heard=true;arrivals+=1
	var origin=cloud.global_position
	var shelter=g.motor.seat>=0 or g.life.enclosed()
	var hit=g.cast(g.eye(),origin,[g.motor.body] if g.motor.seat>=0 and g.motor.body else [])
	var blocked=not hit.is_empty() and hit.position.distance_to(origin)>26.
	var muffled=shelter or blocked
	report.stream=AudioStreamOggVorbis.load_from_file("res://sfx/signal.tide_break.ogg")
	report.volume_db=-6.3-(6.8 if muffled else .0)
	report.attenuation_filter_cutoff_hz=1427. if muffled else lerpf(10284.,3426.,smoothstep(84.,442.,dist))
	report.attenuation_filter_db=-14. if muffled else -7.
	report.play()
	g.encounter.service_noise(origin,236.,"rupture")
	# The sound front reaches the local, streamed wildlife here. The
	# investigation target for infected stays at the reactor.
	if g.region.fauna.host:
		g.region.fauna.panic(g.pawn.position,lerpf(1.51,.44,smoothstep(120.,525.,dist)))
	if dist<70. and not muffled:
		var energy=1.-smoothstep(27.,70.,dist)
		g.energy=maxf(0.,g.energy-27.*energy)
		g.hp=maxi(0,g.hp-roundi(14.*energy))
	g.notify("白潮电站   ·   三号机组发生爆炸",3.7)

func tick(g,plant,dt):
	if age>=SPAN:return
	var dist=g.pawn.position.distance_to(plant.A+FACE)
	if age<0.:
		var reach=clampf(g.zone.env.fog_depth_end*.561,164.,421.)
		if dist>reach:return
		age=0.;fires+=1
	if not cloud:build(g,plant)
	pause(false)
	age=minf(SPAN,age+maxf(.0,dt))
	if not heard and age>=dist/332.:pressure(g,dist)
	if age>=SPAN:
		heard=true
		clear()
		return
	paint(g)
