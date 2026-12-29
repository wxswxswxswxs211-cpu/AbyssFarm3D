extends RefCounted
# A defensive blow shares the weapon clock with fire, draw and reload.
# Only the clock edge can do damage. The world and near rigs read the pose.
const CONTACT=.425
const UP=Vector3.UP
var short=false
var low=false
var second=false
var connected=false
var committed=false
var reach=0.
var damage=0
var fatigue=0.
var cooldown=0.
var window=0.
var previous=""
var whoosh:AudioStreamPlayer
var impact:AudioStreamPlayer
var samples={}
var sample_index=0

func setup(f):
	whoosh=player(f,"Cloth")
	impact=player(f,"Contact")

func player(f,label):
	var source=AudioStreamPlayer.new()
	source.name="Close"+label
	source.bus=f.g.Pref.AUDIO.report
	f.add_child(source)
	return source

func play(f,hitting:bool):
	if DisplayServer.get_name()=="headless" or f.g.running_tests:return
	var node=impact if hitting else whoosh
	var cue=("hit" if hitting else "cloth")+str(sample_index)
	if not samples.has(cue):
		samples[cue]=AudioStreamOggVorbis.load_from_file("res://sfx/contact_"+cue+".ogg")
	node.stop()
	node.stream=samples[cue]
	node.pitch_scale=(1.092 if short else .943)*(.961 if second else 1.)
	node.volume_db=(-10.2 if short else -7.4) if hitting else -18.
	node.play()

func cancel():
	if is_instance_valid(whoosh):whoosh.stop()

func clear():
	cancel()
	if is_instance_valid(impact):impact.stop()
	previous="";window=0.;cooldown=0.

func start(f):
	var g=f.g
	if cooldown>0. or f.mode or f.equipped<0 or g.lock or g.inspection or g.frozen or g.portrait or g.play.atlas:return
	if g.hp<=0 or g.motor.seat>=0 or g.rest_seat.sitting or g.jumped or g.street.free_look or g.toss.bearing() or g.placing.pending():return
	if not is_instance_valid(g.hand_prop) or g.active!=f.weapon_id:return
	short=f.equipped==2
	low=g.play.stance==2
	fatigue=(6. if short else 9.)+(2. if low else 0.)
	if g.energy<fatigue:
		g.notify("体力不足",.75)
		return
	second=not second and previous==f.weapon_id and window>0.
	previous=f.weapon_id
	reach=(1.03 if short else 1.28)-(.09 if low else 0.)
	damage=(17 if short else 25)-(3 if low else 0)
	committed=false;connected=false
	f.stop()
	g.energy-=fatigue
	f.mode="bash"
	f.duration=(.501 if short else .674)+(.036 if second else 0.)+(.099 if low else 0.)
	f.remaining=f.duration
	window=f.duration+.55
	cooldown=f.duration
	sample_index=(sample_index+1)%3
	play(f,false)

func tick(dt):
	cooldown=maxf(.0,cooldown-dt)
	window=maxf(.0,window-dt)

func strike(f):
	if committed or f.progress()<CONTACT:return
	committed=true
	var g=f.g
	if g.gallery_mode or g.active!=previous or g.hp<=0:return
	connected=g.life.hit()
	if connected:play(f,true)
	g.encounter.service_noise(g.pawn.position,8.6 if connected else 2.1,"bash")

# Independent anticipation, acceleration and follow-through. A miss carries
# farther past the centre line. The contact is brief and the return slower.
func phases(t):
	var lift=smoothstep(0.,.202,t)-smoothstep(.202,CONTACT,t)
	var hit=smoothstep(.204,CONTACT,t)-smoothstep(CONTACT,.72,t)
	var through=(smoothstep(CONTACT,.60,t)-smoothstep(.60,1.,t))*(.47 if connected else 1.)
	return Vector3(lift,hit,through)

func twist(t):
	var p=phases(t)
	var side=-1. if second else 1.
	return side*(-.24*p.x+.42*p.y+.27*p.z)*(.57 if short else 1.)

func camera(t,left):
	var p=phases(t)
	var side=-1. if second!=left else 1.
	var stop=smoothstep(CONTACT,CONTACT+.032,t)-smoothstep(CONTACT+.032,.597,t) if connected else 0.
	return Vector3(.014*p.x-.021*p.y+.016*stop,0.,side*(.018*p.x-.026*p.y-.015*p.z))*(.56 if short or low else 1.)

# Both palms stay attached to the same rigid prop. For a stock check,
# bring the heel across the shoulder line. At ground level use a shorter
# forward shove. The sidearm stays below the eye and the hands roll inward.
func pose(f,base:Basis,right:Vector3,shoulders:Vector3,fp:bool)->Transform3D:
	var t=f.progress()
	var p=phases(t)
	var w=smoothstep(0.,.213,t)-smoothstep(.596,1.,t)
	var shoulder=Vector3(0.,1.41,.0) if fp else shoulders
	var lead=1. if not second else -1.
	var across=1. if second else .0
	var bias=.0 if fp else clampf(f.g.pitch,-.73,.62)
	var drive=p.y+.51*p.z
	var arc=1. if not short and not low else .0
	var x=-.155-.049*lead*p.x+.073*across
	var y=-.147+.091*p.x+.112*p.y+.012*p.z
	var z=.211-.086*p.x+.286*drive
	var yaw=.334+.116*lead*p.x
	var rise=.061+.098*p.x-.048*p.y-.187*p.z
	var roll=-.205*lead*p.x
	if short:
		x+=.054*drive+.069*lead*p.z
		y-=.036*drive
		yaw+=.09*p.x+.276*lead*p.y
		roll+=lead*(.49*p.y+.33*p.z)
		rise-=.33*p.y+.126*p.z
	elif low:
		x-=.062*p.x
		y=.028-.044*p.x-.028*drive
		yaw+=.216*drive
		z-=.058*drive
		roll+=.20*lead*drive
	else:
		x+=.175*p.y+(.19+.079*lead)*p.z
		y+=.008+.037*lead*p.x
		yaw+=.453*p.x+1.588*p.y+1.074*p.z
		rise+=lead*(-.148*p.x+.09*p.y-.038*p.z)
		roll+=lead*(.34*p.y+.15*p.z)
	if fp:
		# Leave enough clearance for the heel below the near camera.
		x-=.019
		y-=.081+.018*arc*drive
		z-=.047 if short else .018
		if low:y-=.105
	if not fp and low:y-=.008
	var off=Vector3(x,y,z).rotated(Vector3.RIGHT,-bias*(.59+.28*drive))
	var target=shoulder+off
	var rot=Basis(UP,yaw)*Basis(Vector3.RIGHT,PI*.5-rise-bias*.52)*Basis(UP,roll)
	# A wall compresses travel instead of letting the arms push through it.
	w*=1.-smoothstep(.28,.925,f.clearance.tuck)
	return Transform3D(base.slerp(rot,w),right.lerp(target,w))
