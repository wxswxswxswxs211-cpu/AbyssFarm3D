extends RefCounted
# Local one-shots only. The world simulation chooses when and where.
# No recorded bed is started when a level loads.
const TAKES={"sail":1,"sluice":1,"nectar":1,"straw":1,"minedrop":3,"minetimber":1,"stoneroom":1,"fish":2,"stag":2,"boar":4,"bear":3,"cow":2,"rook":2,"pheasant":1,"finch":2,"thrush":2,"squirrel":1,"flies":1,"distant_dog":4}
var samples={}
var voices=[]
var age=0.
var hush=0.
var next=.0
var quiet_inside=false
var muted=false
var calls=0
var previous=""
var last_pos=Vector3.ZERO
var last_kind=""
var last_sample={}
var until={}
var rng=RandomNumberGenerator.new()
var indoors=0.
var listener=Vector3.ZERO

func setup(g,parent):
	rng.seed=1027+int(g.zone.shift.day)*1583
	for i in 8:
		var p=AudioStreamPlayer3D.new()
		p.bus=preload("res://north_options.gd").AUDIO.air
		p.name="Forest_%02d"%i
		p.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_db=-7.;p.attenuation_filter_cutoff_hz=13800.
		p.panning_strength=1.28
		parent.add_child(p)
		voices.append(p)
	for k in TAKES:
		samples[k]=[]
		for i in TAKES[k]:
			samples[k].append(AudioStreamOggVorbis.load_from_file("res://sfx/call."+k+"."+str(i+1)+".ogg"))

func stop():
	for p in voices:
		if is_instance_valid(p):p.stop();p.stream=null
	next=age+1.15

func call_at(k,where,db=-15.,size=8.,priority=false):
	if k not in samples or muted or where.distance_to(listener)>size*6.:return false
	if until.get(k,0.)>age or (not priority and (hush>0. or age<next)):return false
	var p:AudioStreamPlayer3D
	for a in voices:
		if not a.playing:p=a;break
	if not p:return false
	var list=samples[k]
	var pick=rng.randi_range(0,list.size()-1)
	if list.size()>1 and pick==last_sample.get(k,-1):pick=(pick+1)%list.size()
	p.global_position=where
	p.pitch_scale=rng.randf_range(.93,1.08)
	p.unit_size=size
	p.max_distance=size*6.
	p.set_meta("gain",db)
	p.volume_db=db-indoors*12.
	p.attenuation_filter_cutoff_hz=lerpf(13800.,2900.,indoors)
	p.stream=list[pick];p.play()
	last_sample[k]=pick
	until[k]=age+p.stream.get_length()+(.35 if priority else 2.2)
	if not priority:next=until[k]
	previous=last_kind
	calls+=1;last_kind=k;last_pos=where
	return true

func update(g,dt):
	age+=dt
	hush=maxf(0.,hush-dt)
	listener=g.cam.global_position
	muted=g.studio_active() or g.Sea.depth(g)>1.36
	var target=1. if g.motor.seat>=0 else g.zone.shift.interior
	if muted:target=2.
	indoors=move_toward(indoors,target,dt*3.6)
	for v in voices:
		if not v.playing:continue
		v.volume_db=float(v.get_meta("gain",-12.))-indoors*12.
		v.attenuation_filter_cutoff_hz=lerpf(13800.,2900.,minf(1.,indoors))

func interval(s):
	var dawn=1.-smoothstep(24.,137.,absf(s.minute-s.sunrise))
	var dusk=1.-smoothstep(25.,111.,absf(s.minute-s.sunset))
	var rate=lerpf(1.,.54,maxf(dawn,dusk*.77))
	return rng.randf_range(7.8,16.6)*rate*[.82,.94,1.24,1.82][s.season]*(1.+s.overcast*.35)
