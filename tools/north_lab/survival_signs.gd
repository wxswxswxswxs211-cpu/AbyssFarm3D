extends RefCounted
# Body cues are local to the live survivor, not the creator mannequin.
const Health=preload("res://thermal_strain.gd")
const Limb=preload("res://living_stance.gd")
var g
var illness=Health.new()
var eyes=preload("res://focal_response.gd").new()
var mist=preload("res://exhale_mist.gd").new()
var runoff=preload("res://runoff.gd").new()
var voice:AudioStreamPlayer
var samples={}
var previous={}
var track=""
var variant=0
var silent=true
var clock=0.
var anim=""
var elapsed=0.
var voiced=false
var glottis=0.
var cough=0.
var ache=0.
var sweep=0.
var reach=0.
var recover=0.
var cycle=.143
var inhale=0.
var shift=0.
var scan=0.
var idle=0.
var shiver=0.
var body_mix=0.
var hands_clear=false
var glance_only=true
var clock_scale=1.
var near_skin:MeshInstance3D
var moisture=-1.
var last_flush=-1.
var washed=0.
var scan_at=3.
var scan_span=0.
var scan_target=0.
var active_hand=false
var paused=false
var rng=RandomNumberGenerator.new()

func setup(host):
	g=host
	silent=DisplayServer.get_name()=="headless" or g.running_tests
	mist.setup(host)
	voice=AudioStreamPlayer.new()
	voice.name="SurvivorVoice"
	voice.bus=g.Pref.AUDIO.steps
	g.add_child(voice)
	voice.tree_exiting.connect(shutdown,CONNECT_ONE_SHOT)

func install(grip,sk,near:bool):
	runoff.forget()
	if not near:
		mist.bind(sk)
		eyes.dirty=true
		moisture=-1.;last_flush=-1.;recover=-1.
	# World stance drives the shoulders, then the grip can correct contact.
	# The view rig already uses camera space. Keep its primary solver first.
	if near:
		near_skin=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
		grip.bind(g,sk,near)
	Limb.new().mount(self,sk,near,grip)
	if not near:grip.bind(g,sk,near)

func shutdown():
	if is_instance_valid(voice):
		voice.stop()
		voice.stream=null
	samples.clear()

func hold(value:bool):
	if paused==value:return
	paused=value
	if is_instance_valid(voice):voice.stream_paused=value
	if value:
		mist.clear()
		eyes.suspend(g.looks)
		if recover>0.:
			g.looks.expression("close_lids",0.)
			g.looks.expression("strain",0.)
			recover=-1.

func sample(key):
	if not samples.has(key):
		var clip=AudioStreamOggVorbis.load_from_file("res://sfx/"+key+".ogg")
		if not clip:return null
		samples[key]=clip
	return samples[key]

func pick(kind):
	var pool=kind+("_f" if g.female else "_m")
	var count=3 if kind=="cold" else 2
	var last=int(previous.get(pool,-1))
	var next=rng.randi_range(0,count-1)
	if next==last:next=(next+1+rng.randi_range(0,count-2))%count
	previous[pool]=next
	return pool+str(next)

func speak():
	voiced=true
	var shielded=mist.shield(g)
	if not silent:
		var take=sample(track)
		if take:
			voice.stop()
			voice.stream=take
			voice.pitch_scale=rng.randf_range(.97,1.017)
			voice.volume_db=(-9.3 if anim=="cold" else -13.)-(5. if g.mask.visible else 2.6 if shielded else 0.)
			voice.play()
	# Acoustic landmarks are independent of the player's audio settings.
	if anim=="cold" and not g.motor.sheltered_cabin():
		g.encounter.service_noise(g.pawn.position,4.2 if g.mask.visible else 7.2 if shielded else 9.5,"cough")

func reading():
	var temp=g.kit.temperature
	# Preserve genuine cold/heat emergencies. The thermometer can read a
	# residual fever after the chilled character has warmed up again.
	var fever=illness.flush*smoothstep(34.6,36.63,temp)
	return lerpf(temp,maxf(temp,38.45),fever)

func caption()->String:
	if illness.phase!=Health.WELL:return Health.NAMES[illness.phase]
	if illness.sweat>.51:return "出汗"
	if g.kit.temperature<35.45:return "失温"
	return ""

func brow_clear():
	# The knitted cap is soft. Recovered peaked hats, helmets and
	# the chef's headdress all occupy the brow path.
	return not g.mask.visible and g.kit.equipped("head") in ["","cap"]

func contact_allowed(kind):
	if not hands_clear or g.mask.visible:return false
	if kind=="wipe":return brow_clear()
	return kind=="cold" and not mist.shield(g)

func begin(kind):
	anim=kind
	elapsed=0.
	voiced=false
	active_hand=contact_allowed(kind)
	if kind=="wipe":
		track=""
		glottis=0.
		return
	track=pick(kind)
	variant=int(track.right(1))
	glottis=.29 if kind=="cold" and active_hand else .073

func time_gate(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

func impulse(t,at):
	return time_gate(t,at-.103,at,at+.038,at+.238)

func performance(dt):
	if anim=="":return
	elapsed+=dt
	var t=elapsed-glottis
	if anim!="wipe" and not voiced and t>=0.:speak()
	var length=0.
	var lift=0.
	# If the visor is lowered during a cough the torso and voice
	# continue. Never restart a raised hand midway through a phrase.
	if active_hand and not contact_allowed(anim):active_hand=false
	match anim:
		"cold":
			match variant:
				0:cough=impulse(t,.072)
				1:cough=maxf(impulse(t,.153 if g.female else .257),.74*impulse(t,.419 if g.female else .657))
				2:cough=.65*impulse(t,.158)+.69*impulse(t,.768)+(.0 if g.female else .4*impulse(t,.422))
			var last=[.224,.735,1.022][variant]
			lift=time_gate(elapsed,0.,.321,last+glottis,last+.447+glottis)
			length=last+.482+glottis
		"feverish":
			var phrase=1.1 if g.female or variant==1 else 1.437
			ache=time_gate(elapsed,0.,.397,phrase*.59,phrase+.57)
			length=phrase+.613
		"wipe":
			sweep=smoothstep(.505,1.248,elapsed)
			lift=time_gate(elapsed,0.,.52,1.247,1.804)
			if active_hand and hands_clear and elapsed>=.79 and elapsed-dt<.79:washed=.83
			length=1.862
	reach=lift if active_hand else 0.
	if elapsed>=length:finish()

func finish():
	anim=""
	ache=0.;cough=0.;reach=0.;sweep=0.
	elapsed=0.;active_hand=false

func expression(dt):
	washed=maxf(0.,washed-dt*.103)
	var damp=illness.sweat*(1.-washed)
	var face=g.looks.face_mat
	if absf(damp-moisture)>.003 or (damp==0. and moisture!=0.):
		moisture=damp
		face.set_shader_parameter("perspiration",damp)
	if absf(illness.flush-last_flush)>.003 or (illness.flush==0. and last_flush!=0.):
		last_flush=illness.flush
		face.set_shader_parameter("fever",illness.flush)
	var blink=clampf(.946*cough+.481*ache+.124*reach,.0,.985)*body_mix
	if blink!=recover or recover<0.:
		recover=blink
		g.looks.expression("close_lids",blink)
		g.looks.expression("strain",minf(1.,cough+ache*.78)*body_mix)

func tick(dt):
	hold(false)
	var warm=g.kit.hearth_close
	var sheltered=g.kit.indoors_now
	var air=g.kit.air_here
	var core=g.kit.temperature
	var active=Vector2(g.pawn.velocity.x,g.pawn.velocity.z).length()
	var still=active<.19 and not g.run and not g.jumped
	var resting=g.rest_seat.sitting
	var before=illness.phase
	var wet=0.
	for id in g.kit.wet:
		if g.slots[id] in g.kit.WORN:wet=maxf(wet,float(g.kit.wet[id]))
	illness.update(dt,core,wet,air,warm,sheltered,resting,g.hydration>=24 and g.food>=20,g.kit.heat_stress)
	if before!=illness.phase:
		if illness.phase==Health.FEVER:g.notify("发冷、发烧    换干衣服，找个暖和的地方休息",4.)
		elif illness.phase==Health.WELL:g.notify("呼吸顺畅了",2.3)
		elif before==Health.WELL:g.notify("开始咳嗽    找干燥暖和的地方休息",3.5)
		else:g.notify("烧退了，仍有些咳嗽",2.8)
	clock+=dt
	runoff.tick(g,self,dt)
	# Feet and weapon alignment always have priority. A moving character
	# can cough without losing aim or interrupting the selected action.
	var open=g.lock=="" and not g.focus and not g.play.guarding and g.play.knife_guard<=0. and not g.guns.ads and g.guns.r_time<0.
	open=open and g.motor.seat<0 and not resting and not g.toss.bearing() and not g.toss.returning(g)
	open=open and not g.placing.pending() and not g.region.port.freight.carrying and g.play.stance!=2
	open=open and not g.jumped and not g.Sea.swimming(g)
	hands_clear=open and not g.run and g.active.is_empty() and g.guns.equipped<0 and not is_instance_valid(g.held)
	var target=float(open and g.guns.equipped<0)
	body_mix=move_toward(body_mix,target,dt*6.5) if open else 0.
	idle=move_toward(idle,float(still and open and hands_clear),dt*(2.4 if still else 4.8))
	glance_only=body_mix<=.0001
	var pace=clampf(maxf(g.breath.level,float(g.run)*.82),0.,1.)
	clock_scale=(.253+.318*pace+.033*illness.flush)*(1.+.041*sin(.688*clock))
	cycle=fposmod(cycle+dt*clock_scale,1.)
	inhale=-cos(TAU*cycle)
	shift=sin(clock*.89)*.61+sin(clock*.44+.2)*.39
	scan_at-=dt
	if scan_at<=0.:
		scan_span=rng.randf_range(1.49,2.69)
		scan_target=rng.randf_range(.54,1.)*(1. if scan_target<=0. else -1.)
		scan_at=scan_span+rng.randf_range(3.74,7.)
	var delta=scan_span-scan_at
	scan=scan_target*time_gate(delta,0.,.66,scan_span*.654,scan_span) if delta>0. else 0.
	if anim=="":
		var kind=illness.next_event(hands_clear and still and (illness.sweat<.51 or brow_clear()))
		if kind!="":begin(kind)
	performance(dt)
	# A cold character occasionally draws the shoulders inward. The
	# pulse belongs to the idle spine, never the view camera or grip.
	var chill=1.-smoothstep(34.92,36.34,core)
	var bout=smoothstep(.32,.95,sin(.987*clock)+.21*sin(clock*1.54))
	var flutter=.63+.28*sin(30.*clock)+.09*sin(51.*clock)
	shiver=chill*bout*flutter*idle if hands_clear and still and not anim and not warm else .0
	expression(dt)
	eyes.update(g,self,dt)
	if g.breath.player and g.breath.player.playing and voice.playing:
		g.breath.player.volume_db=minf(-31.,g.breath.player.volume_db)

func show(dt):
	mist.tick(g,dt,cycle,g.kit.air_here,cough)
	var gesture=g.first and hands_clear and reach>.001 and not g.active and not g.carry and g.guns.equipped<0
	# The near and field rigs keep their own bind through every gesture.
	if gesture:
		var arms=g.hand_view.get_child(0)
		var anim_player=arms.find_children("*","AnimationPlayer",true,false)[0]
		if anim_player.assigned_animation!="idle":
			anim_player.play("idle",0.)
			anim_player.seek(.08,true)
			anim_player.pause()
		arms.position=Vector3(0.,-1.642,0.)
		arms.rotation.y=PI
		g.hand_view.show()

func restore(d):
	runoff.reset()
	illness.restore(d)
	finish()
	hold(false)
	mist.clear()
	if is_instance_valid(voice):voice.stop()
	moisture=-1.;last_flush=-1.;recover=-1.;washed=0.
	glance_only=true
	idle=0.;body_mix=0.;shiver=0.
	if is_instance_valid(near_skin):runoff.publish(g,self)
	clock=0.;scan_at=3.;scan_span=0.;scan_target=0.;scan=0.
	eyes.reset(int(g.female)+2*g.identity.portrait_key())
	eyes.suspend(g.looks)
	cycle=.143
	expression(0.)
