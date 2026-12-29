extends RefCounted
const FILES=["pad","skid","slide","wet","snow","grit"]
const GAIN=[-16.,-8.5,-10.5,-12.,-13.,-12.]
var samples=[]
var voices=[]
var choice=""
var loudness=0.
var triggers=0
var notice=0.

func setup(parent):
	for key in FILES:
		var s=AudioStreamOggVorbis.load_from_file("res://sfx/drive.tyre."+key+".ogg")
		if s:s.loop=true
		samples.append(s)
		var p=AudioStreamPlayer3D.new()
		p.name="Tyre"+key.capitalize()
		p.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		p.unit_size=5.4;p.max_distance=37.;p.max_db=-2.
		p.bus=preload("res://north_options.gd").AUDIO.engines
		parent.add_child(p)
		voices.append(p)

func hush():
	for p in voices:
		if p.stream:
			p.stop();p.stream=null
	choice="";loudness=0.

func reset():
	hush()
	notice=0.

func mix(g,m,dt,road,lock_amount,slide,braking):
	var pace=absf(m.speed)
	notice=maxf(0.,notice-dt)
	var slip=maxf(lock_amount,slide)
	if pace<.43 or m.seat!=0 or m.water.depth>.038 or (not braking and slip<.071):
		hush()
		return
	var id=0
	if slip>.105:id=1 if lock_amount>slide else 2
	if road>0:id=road+2
	var level=clampf(maxf(slip,.48 if braking else 0.)*smoothstep(.43,3.1,pace),0.,1.)
	if not level:
		hush()
		return
	var p=m.matrix()*Vector3(0.,.205,1.19 if slide>lock_amount else -1.14)
	var change=choice!=FILES[id]
	if change:triggers+=1
	choice=FILES[id]
	loudness=level
	if notice<=0. and slip>.46 and pace>5.2:
		notice=1.64
		if g.encounter.active:g.encounter.service_noise(p,28.+30.*slip,"skid")
	for i in voices.size():
		var v=voices[i]
		if i!=id:
			if v.stream:
				v.volume_db=move_toward(v.volume_db,-63.,dt*320.)
				if v.volume_db<=-62.:
					v.stop();v.stream=null
			continue
		var db=GAIN[id]+linear_to_db(level)-(3.2 if g.first else 0.)
		v.position=p
		v.pitch_scale=clampf(.76+.019*pace+slide*.073,.73,1.28)
		if not v.stream:
			v.stream=samples[i]
			v.volume_db=db-5.
			if v.stream:v.play()
		else:v.volume_db=move_toward(v.volume_db,db,dt*145.)
