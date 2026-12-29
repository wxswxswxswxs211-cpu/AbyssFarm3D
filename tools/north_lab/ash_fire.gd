extends RefCounted
const COLUMN=preload("res://ash_column.gdshader")
var sheet
var audio_stream

func geometry():
	if sheet:return sheet
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=0
	for layer in 3:
		var count=[31,25,12][layer]
		for i in count:
			var ar=i*2.399963+layer
			var u=(i+.5)/count
			var radius=.657*sqrt(u)
			var pt=Vector3(cos(ar)*radius,0.,sin(ar)*radius*.879)
			var rng=Color(.51+.47*sin(3.82*i+.79),.5+.49*sin(93.17*i),.5+.5*cos(8.451*i))
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				st.set_uv(uv);st.set_uv2(Vector2(fposmod(u*3.77,1.),layer))
				st.set_color(rng)
				st.add_vertex(pt+Vector3(uv.x,uv.y,0.)*.002)
			for index in [0,1,2,0,2,3]:st.add_index(n+index)
			n+=4
	sheet=st.commit()
	return sheet

func spawn(g,parent,point,span,height,code,hot=true):
	var plume=MeshInstance3D.new()
	plume.name="Plume_"+str(code)
	plume.mesh=geometry()
	plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint=ShaderMaterial.new()
	paint.shader=COLUMN
	paint.set_shader_parameter("plume_height",height)
	paint.set_shader_parameter("span",span)
	paint.set_shader_parameter("seed",fposmod(float(code)*2.3999,8.2))
	paint.set_shader_parameter("exposure",1.+.077*sin(code))
	paint.set_shader_parameter("clock_rate",clampf(1./sqrt(span),.41,1.22))
	plume.material_override=paint
	plume.custom_aabb=AABB(Vector3(-height,-.68*span,-height),Vector3(height*2.,height*1.42+2.,height*2.))
	parent.add_child(plume)
	plume.position=point
	var light=OmniLight3D.new()
	plume.add_child(light)
	light.light_color=Color("ffa157")
	light.light_energy=2.66
	light.omni_range=clampf(7.06*span,5.,24.)
	light.position.y=span*1.24
	light.shadow_enabled=false
	light.distance_fade_enabled=true
	light.distance_fade_begin=51.;light.distance_fade_length=19.
	var sound=AudioStreamPlayer3D.new()
	if not audio_stream:
		if g.life and g.life.crackle.stream:audio_stream=g.life.crackle.stream
		else:audio_stream=preload("res://hearth_audio.gd").make_loop()
	sound.stream=audio_stream
	sound.bus=preload("res://north_options.gd").AUDIO.air
	sound.position.y=.6
	sound.max_distance=24.+6.*span;sound.unit_size=3.75*span
	sound.volume_db=-4.6;sound.pitch_scale=.768+.094*sin(code*4.2)
	plume.add_child(sound)
	return {"node":plume,"lamp":light,"audio":sound,"code":code,"span":span,"hot":hot,"phase":-1.}

static func tick(g,fire,_dt,seconds):
	var centre=fire.node.global_position
	var diff=g.pawn.position-centre
	var d=diff.length_squared()
	var wet=1. if g.kit.raining else 0.
	var period=floorf(seconds*12.)
	if fire.phase!=period:
		var t=period*.08333+fire.code
		fire.phase=period
		if d<5100.:
			fire.lamp.light_energy=(2.94+.46*sin(t*12.24)+.34*cos(t*7.93))*minf(fire.span,3.4)*(1.-wet*.24)
		var view=fire.node.material_override
		view.set_shader_parameter("wet",wet)
		view.set_shader_parameter("breeze",Vector2(.263+.061*sin(seconds*.197),-.097+.064*sin(seconds*.137))*(1.+wet*.39))
	var audio=fire.audio
	if d<audio.max_distance*audio.max_distance:
		if not audio.playing and not g.frozen and g.is_inside_tree():audio.play()
	elif audio.playing:audio.stop()
	if not fire.hot or d>64.:return .0
	var reach=fire.span*1.19+.44
	if diff.y< -1.64 or diff.y>2.46*fire.span:return .0
	var ground=Vector2(diff.x,diff.z).length()
	if ground>reach:return .0
	var from=g.pawn.position+Vector3.UP*1.16
	var hit=g.cast(from,centre+Vector3.UP*.545*fire.span,[g.motor.body] if g.motor.seat>=0 and g.motor.body else [])
	if hit and not hit.collider.has_meta("ash_shell") and hit.position.distance_to(centre)>.71:return .0
	return (1.-smoothstep(reach*.39,reach,ground))*(1.-.175*wet)*(.34 if g.motor.seat>=0 else 1.)
