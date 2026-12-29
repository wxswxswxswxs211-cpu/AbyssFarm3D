extends RefCounted
# Sole, surface and loose fabric are short one-shots on actual contacts.
# Cloth and tread have their own preroll to avoid stacking three attacks.
const NAME="res://sfx/gait.%s.%d.ogg"
const LAYERS=["ground","boot","cloth"]
const TRIM={"Grass":-4.3,"Dirt":-1.7,"Stone":-.8,"Gravel":-2.4,"Stairs":-.9,"Metal":-1.6,"Wood":-.3}
const QUIET={"stride/walk":-17.5,"stride/crouch":-22.,"stride/crawl":-27.5}
var space=preload("res://step_space.gd").new()
var bank={}
var voices={}
var recent={}
var cursor=0
var rng=RandomNumberGenerator.new()
var events=0
var last_ground=""
var last_motion=""
var last_factor=1.
var last_load=0.
const REACH={"stride/sprint":9.,"stride/jog":5.,"stride/walk":2.7,"stride/crouch":1.75,"stride/crawl":1.,"stride/land":9.8}
const GROUND={"Concrete":1.,"Stone":1.02,"Dirt":.86,"Grass":.74,"Gravel":1.18,"Wood":1.08,"Stairs":1.12,"Metal":1.24}

static func noise_scale(ground:String,snow:float)->float:
	var blanket=0. if ground in ["Wood","Stairs","Metal"] else clampf(snow/.19,0.,1.)
	return GROUND.get(ground,1.)*lerpf(1.,.72,blanket)

func reach(clip:String,weight:float)->float:
	return REACH.get(clip,0.)*last_factor*lerpf(1.,1.32,clampf(weight,0.,1.))


func load_pool(k:String,count:int)->Array:
	var takes=[]
	for i in count:
		var name=NAME%[k,i+1]
		if FileAccess.file_exists(name):
			var take=AudioStreamOggVorbis.load_from_file(name)
			if take:takes.append(take)
	return takes

func setup(parent,sets):
	space.mount()
	parent.tree_exiting.connect(space.release,CONNECT_ONE_SHOT)
	# Keep the old object knocks in district.audio, independent of shoes.
	for ground in sets:
		var key=ground.to_lower()
		var brisk=load_pool("run_"+key,4 if ground=="Stone" else 6)
		var light=load_pool("walk_"+key,4)
		if not brisk.is_empty():sets[ground]=brisk
		bank["brisk_"+key]=sets[ground]
		bank["light_"+key]=light if not light.is_empty() else sets[ground]
		bank[ground]=sets[ground]+light
	for k in TRACKS:
		bank[k]=load_pool(k,TRACKS[k])
	bank.boot=load_pool("boot",7)
	bank.cloth=load_pool("cloth",4)
	for k in LAYERS+["weather"]:
		var players=weather_voices if k=="weather" else []
		if k!="weather":voices[k]=players
		for i in 3:
			var player=AudioStreamPlayer.new()
			player.name="Stride_%s_%d"%[k,i]
			player.bus=preload("res://north_options.gd").AUDIO.steps
			parent.add_child(player)
			players.append(player)

func layer(k,pool,db,pitch):
	var clips=bank.get(pool,[])
	if clips.is_empty():return
	var history=recent.get(pool,[])
	var i=rng.randi_range(0,clips.size()-1)
	while i in history:i=(i+1)%clips.size()
	history.append(i)
	if history.size()>=mini(3,clips.size()):history.pop_front()
	recent[pool]=history
	var p=(weather_voices if k=="weather" else voices[k])[cursor]
	p.volume_db=db+rng.randf_range(-.65,.55)
	p.pitch_scale=pitch*rng.randf_range(.977,1.023)
	p.stream=clips[i]
	p.play()

const SOLES={"sneakers":"shoe","boots":"boot","wraps":"wrap"}
const TONES={"bare":.76,"wrap":.68,"shoe":.94,"boot":1.}
const TRACKS={"bare":4,"wrap":6,"shoe":6,"powder":4,"wade":4}
var last_sole=""
var last_weather=""
var weather_voices=[]
func worn(g):
	var id=g.kit.equipped("feet")
	if not id:return "bare"
	return SOLES.get(g.WORLD[id][1],"shoe")

func touch(g,ground,clip,beat):
	var p=g.pawn.position
	var shelter=g.kit.covered_pixel(p) or g.inside() or g.life.enclosed()
	var s=g.zone.shift
	var snow=0. if shelter or ground in ["Wood","Stairs","Metal"] else g.region.powder(g)
	var water=0.
	if g.Sea.depth(g)>.04:
		water=1.;snow=0.
	elif not shelter and s.air>0. and snow<.02 and s.ice<.18:
		water=smoothstep(.31,.89,s.wetness)*(.47 if ground in ["Metal","Concrete","Stone"] else .28)
	space.listen(g,ground,shelter,snow)
	contact(ground,clip,beat,g.burden.factor,snow,worn(g),water)

func contact(ground,clip,beat,load_ratio,snow,sole="",water=0.):
	# Hearing uses the same measured contact regardless of the audio bus.
	events+=1
	last_ground=ground
	last_motion=clip
	var crawl=clip=="stride/crawl"
	last_sole="" if crawl else sole
	last_weather=""
	last_factor=noise_scale(ground,snow)*TONES.get(last_sole,1.)*(1.+water*.18)
	last_load=load_ratio
	if voices.is_empty():return
	cursor=(cursor+1)%3
	var pitch=(.994 if beat==0 else 1.006)*lerpf(1.01,.974,clampf(load_ratio,0.,1.))
	var powder=clampf(snow/.19,0.,1.)
	var sprint=clip=="stride/sprint"
	var land=clip=="stride/land"
	var jog=clip=="stride/jog"
	var forceful=land or sprint or jog
	var gain=-8. if land else -10.6 if sprint else QUIET.get(clip,-14.)
	var pace="brisk_" if land or sprint or (jog and rng.randf()<.67) else "light_"
	var layer_id=pace+ground.to_lower()
	# On soft ground a larger share comes from the surface. A bare sole
	# and foot wraps should not inherit the boot thump on a hard floor.
	var soft=ground in ["Grass","Dirt","Gravel"]
	var trim={"bare":-6.7,"wrap":-8.,"shoe":-1.6}.get(last_sole,0.)
	if soft:trim*=.57
	var cover=maxf(water,powder)
	var tone=pitch*(.94 if land else 1.01 if sprint else .98)*(1.-.08*powder)
	if crawl:
		layer("ground","cloth",gain,pitch*.88)
	else:
		layer("ground",layer_id,gain+TRIM.get(ground,0.)+trim-11.*powder-6.*water,tone)
	if not crawl and (forceful or sole!=""):
		var weight=clampf(load_ratio,0.,1.)
		var balance={"bare":-2.1,"wrap":-3.7,"shoe":-4.6}.get(sole,-5.2)
		var heel=gain+balance-(1.2 if soft else 0.)-8.*powder-4.8*water+weight*1.25
		layer("boot",sole if sole else "boot",heel,pitch*(.935 if land else 1.01 if sprint else .99))
	if forceful:
		var rustle=-24. if land else -26. if sprint else -31.
		layer("cloth","cloth",rustle+clampf(load_ratio,0.,1.)*4.5,pitch*(1.08 if sprint else .985))
	if sole!="" and cover>.095:
		last_weather="wade" if water>powder else "powder"
		var amount=-5.6 if last_weather=="wade" else -3.6
		layer("weather",last_weather,gain+amount+linear_to_db(cover),tone)

func silence():
	space.silence()
	for pool in voices.values()+[weather_voices]:
		for p in pool:
			if is_instance_valid(p):
				p.stop()
				p.stream=null
