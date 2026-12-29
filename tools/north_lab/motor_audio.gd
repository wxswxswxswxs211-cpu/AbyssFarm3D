extends RefCounted
# One voice set for the driven car. The loops stay in phase through gear
# changes, independent from the starter, gear lever and shut-down transient.
const MODELS=["i4","v6","v8","v12"]
const NAMES=["I4","V6","V8","V12"]
const CATCH=[.68,.48,.595,.36]
const BASE_REV=[3070.,2680.,3030.,3470.]
const LEVEL=[-7.,-9.,-6.,-9.]
var clips={}
var voices=[]
var model=-1
var cut=false
var mode="off"
var delay=0.
var gear_delay=0.
var pedal=false
var last_gear=0
var blend=0.
var pitch=1.
var pull_pitch=1.
var seconds=0.
var starts=0
var faults=0
var shifts=0
var stops=0

func setup(parent):
	for n in ["Block","Intake","Key","Lever"]:
		var v=AudioStreamPlayer3D.new()
		v.name="Car"+n
		v.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		v.max_db=-1.;v.max_distance=62.;v.unit_size=4.1
		v.attenuation_filter_cutoff_hz=4700.
		v.bus=preload("res://north_options.gd").AUDIO.engines
		parent.add_child(v);voices.append(v)

func sample(key):
	if not clips.has(key):
		var sound=AudioStreamOggVorbis.load_from_file("res://sfx/drive."+key+".ogg")
		if not sound:return null
		sound.loop=key.ends_with(".idle") or key.ends_with(".pull")
		clips[key]=sound
	return clips[key]

func locate(car):
	var pose=car.matrix()
	for i in voices.size():
		voices[i].position=pose*Vector3(0.,.69,-1.37 if i!=3 else -.27)

func stop_channel(i):
	if i>=voices.size():return
	var v=voices[i]
	v.stop();v.stream=null

func play(i,key,db,ratio=1.):
	if i>=voices.size():return
	var v=voices[i]
	stop_channel(i)
	v.pitch_scale=ratio;v.volume_db=db;v.stream=sample(key)
	if v.stream:v.play()

func hush():
	for i in voices.size():stop_channel(i)

func reset():
	hush()
	mode="off";model=-1;delay=0.;seconds=0.;pedal=false
	last_gear=0;gear_delay=0.;blend=0.;cut=false
	pitch=1.;pull_pitch=1.

func mounted(car,off=false):
	reset()
	cut=off and car.seat==0
	if car.seat==0 and not cut:mode="auto"

func stop_engine():
	if mode=="running":
		play(2,MODELS[model]+".stop",-9.)
		stops+=1
	for i in [0,1,3]:stop_channel(i)
	mode="off";last_gear=0;delay=.42;gear_delay=0.
	pitch=1.;pull_pitch=1.;blend=0.;seconds=0.

func dismount():
	if mode=="running":stop_engine()
	else:hush()
	cut=false;pedal=false;mode="off"

func fail(g,car):
	if delay>0.:return
	locate(car)
	faults+=1
	mode="off"
	if not car.parts[0] or car.water.failed:
		play(2,"gear",-6.,.78);delay=.65
	else:
		play(2,"fail",-7.,.93 if car.water.stopped else 1.)
		delay=2.3
	if g.encounter.active:g.encounter.service_noise(car.position,10.,"starter")
	if car.water.failed:g.notify("车辆报废，点火线路损坏")
	elif car.water.stopped:g.notify("发动机进水，无法启动")
	elif car.site>=0 and car.parts.has(false):g.notify(car.hint(g,""))
	elif car.parts.has(false):g.notify("检修未完成，缺少"+car.LABELS[car.parts.find(false)])
	elif car.fuel<=0.:g.notify("启动失败，油箱已空")
	else:g.notify("请先关好车门与前后盖")

func start(g,car):
	model=car.garage.tune(car)
	mode="running";seconds=0.;blend=0.;pitch=1.;pull_pitch=1.
	last_gear=0;delay=.2;gear_delay=0.;starts+=1
	locate(car)
	play(2,MODELS[model]+".start",-7.)
	if g.encounter.active and absf(car.speed)<.2:
		g.encounter.service_noise(car.position,21.,"starter")

func toggle(g,car):
	if car.seat!=0:return
	if absf(car.speed)>.14:
		g.notify("停稳后按 I 操作点火开关")
		return
	if delay>0.:return
	if mode=="running":
		cut=true;stop_engine();car.reset_tach()
		g.notify("已熄火    按 I 重新点火")
	elif car.can_roll() and car.fuel>0. and not car.water.stopped:
		cut=false
		start(g,car)
		g.notify(NAMES[model]+"  发动机启动")
	else:fail(g,car)

func live(i,key,db,scale_):
	if voices.is_empty():return
	var v=voices[i]
	if not v.playing or not v.stream:
		play(i,key,db,scale_)
	else:
		v.volume_db=db
		v.pitch_scale=scale_

func tick(g,car,dt,input,braking):
	if voices.is_empty():return
	delay=maxf(0.,delay-dt)
	gear_delay=maxf(0.,gear_delay-dt)
	var pressing=absf(input)>.22
	var edge=pressing and not pedal
	pedal=pressing
	if car.seat!=0:return
	if not car.ready_to_move():
		if mode=="running":stop_engine()
		if edge and not cut and (car.fuel<=0. or car.water.stopped or car.parts.has(false)):
			fail(g,car)
		return
	if mode!="running" or model!=car.garage.tune(car):start(g,car)
	locate(car)
	seconds+=dt
	var gear=car.gear
	if gear!=last_gear:
		if gear_delay<=0. and (gear<0 or (last_gear>0 and gear>0)):
			play(3,"gear",-23. if gear<last_gear else -20.,.85 if gear<0 else 1.+.04*gear)
			gear_delay=.24;shifts+=1
		last_gear=gear
	var idle=car.garage.IDLE[model]
	var rpm=maxf(idle,car.rpm)
	var rev=smoothstep(idle,3950.,rpm)
	var grade=clampf(car.slope.x*signf(car.speed)*3.,-.35,.5)
	var thrust=absf(input) if not braking else 0.
	var coast=absf(car.speed)>2. and thrust<.1
	var drive=clampf(thrust*(.72+grade)+rev*.51+(.11 if gear<0 else 0.),0.,1.)
	if coast:drive=.11+rev*.26
	if car.shift_remaining>0.:drive*=.47
	blend=lerpf(blend,drive,1.-exp(-dt*(11.5 if drive>blend else 6.4)))
	var wobble=.007*sin(seconds*4.5+model)+.003*sin(seconds*2.7)
	pitch=lerpf(pitch,clampf(pow(rpm/idle,.48),.84,2.41)+wobble,1.-exp(-dt*16.))
	pull_pitch=lerpf(pull_pitch,clampf(pow(rpm/BASE_REV[model],.79),.52,1.96)+wobble,1.-exp(-dt*18.))
	var fade=smoothstep(CATCH[model]-.12,CATCH[model]+.58,seconds)
	# An immediate throttle input brings the power band in over the starter.
	if absf(car.speed)>1.3:fade=maxf(fade,smoothstep(.04,.44,seconds))
	var balance=LEVEL[model]-1.5+(-2.6 if g.first else 0.)-(2.7 if coast else 0.)
	var a=maxf(.0003,fade*(.63-.42*blend))
	var b=maxf(.0003,fade*blend*.89)
	live(0,MODELS[model]+".idle",balance+linear_to_db(a),pitch)
	live(1,MODELS[model]+".pull",balance+linear_to_db(b),pull_pitch)
