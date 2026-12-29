extends RefCounted
# One local source per medium. The dimensions in the shader are metres.
const SEA=preload("res://coast_plan.gd").SEA
var clips={}
var wheel
var stroke
var wait_wheel=0.
var wait_step=0.
var index=0
var wheel_count=0
var water_count=0
var car_visible=false
var person_visible=false

func emitter(g,label):
	var voice=AudioStreamPlayer3D.new()
	voice.name=label
	voice.unit_size=3.
	voice.max_distance=18.
	voice.max_db=0.
	voice.bus=preload("res://north_options.gd").AUDIO.air
	g.zone.add_child(voice)
	return voice

func setup(g):
	wheel=emitter(g,"TyreSpray")
	stroke=emitter(g,"Wade")
	for key in ["spray","wade","pull"]:
		clips[key]=AudioStreamOggVorbis.load_from_file("res://sfx/tide."+key+".ogg")

func stop():
	for voice in [wheel,stroke]:
		if is_instance_valid(voice) and voice.stream:
			voice.stop()
			voice.stream=null
	wait_wheel=0.;wait_step=0.

func fire(voice,key,db,rate):
	voice.stream=clips[key]
	voice.pitch_scale=rate
	voice.volume_db=db
	voice.play()

func tick(g,dt):
	wait_wheel=maxf(0.,wait_wheel-dt)
	wait_step=maxf(0.,wait_step-dt)
	var ocean=g.region.ocean
	var m=g.motor
	var wet_car=is_instance_valid(m.body) and m.water.depth>.018 and m.position.distance_squared_to(g.pawn.position)<80.*80.
	var wet_foot=g.Sea.depth(g)>.035
	if wet_car:
		var spd=absf(m.speed)
		var centre=m.position
		var deep=m.water.centre>.23
		if not deep:
			centre=m.matrix()*Vector3(0.,0.,-1.4 if m.water.nose>m.water.centre else 1.4)
		var axes=m.matrix().basis.z
		var extent=Vector4(centre.x,centre.z,axes.x,axes.z)
		ocean.material_override.set_shader_parameter("vehicle",extent)
		ocean.material_override.set_shader_parameter("wash",Vector2(1.99 if deep else .489,clampf(spd*.13,0.,1.)))
		wheel.global_position=Vector3(centre.x,g.region.plan.waterline(centre.x,centre.z)+.11,centre.z)
		if spd>1.1 and wait_wheel<=0.:
			var weight=clampf(spd*.115,.21,1.)
			fire(wheel,"spray",lerpf(-23.,-5.,weight),.825+.245*weight)
			wait_wheel=1.58-.41*weight;wheel_count+=1
	elif car_visible:
		ocean.material_override.set_shader_parameter("wash",Vector2.ZERO)
		wait_wheel=0.
	car_visible=wet_car
	if wet_foot:
		var p=g.pawn.position
		var moving=g.pawn.get_real_velocity().slide(Vector3.UP).length()
		var swim=g.Sea.swimming(g)
		stroke.global_position=Vector3(p.x,g.Sea.line(g)+.07,p.z)
		ocean.material_override.set_shader_parameter("bather",Vector4(p.x,p.z,.31 if swim else .178,clampf(moving*.64,0.,1.)))
		if moving>.17 and wait_step<=0.:
			index=(index+1)%5
			fire(stroke,"pull" if swim else "wade",-10. if swim else -15.,[1.04,.92,1.10,.965,1.][index])
			wait_step=.756 if swim else clampf(.74/moving,.36,.715);water_count+=1
	elif person_visible:
		ocean.material_override.set_shader_parameter("bather",Vector4.ZERO)
		wait_step=0.
	person_visible=wet_foot
