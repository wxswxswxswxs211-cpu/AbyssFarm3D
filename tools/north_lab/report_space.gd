extends RefCounted
# Non-musical North Shore effects. The dry shot never waits for a reflection.
# Only the committed shot notifies nearby characters, in firearms.fire().
const Book=preload("res://arsenal_book.gd")
const Land=preload("res://coast_plan.gd")
const BED=["room","hall","street","timber","open"]
const TIMBRE=["pistol","hand","rifle","buck","carbine","scope","heavy","low"]
const ATTACKS=["rim","auto","duty","wheel","signal","eagle","eagle2","smg","short",
	"ak","ar","battle","hunting","single","double","marks","long","heavy","smp","smh","smr","sml","smb","arrow"]
const HUSH={"quiet_patrol":"smp","quiet_armory":"smr","quiet_e":"smh","quiet_a":"sml","quiet_b":"smb"}
const LEVEL={"rim":-16.1,"side":-13.7,"wheel":-12.9,"signal":-15.6,"arrow":-15.9,
	"short":-14.,"heavy":-10.4,"scope":-10.7,"heavy_scope":-9.6,"long":-11.2,"rifle":-12.4}
const RETURN={"room":-2.8,"hall":-2.3,"street":-3.4,"timber":-5.6,"open":-6.2}
const VOICES=9
var dry={}
var tails={}
var reflections=[]
var next=0
var plays=0
var last={}
var random=RandomNumberGenerator.new()

func setup(f):
	random.randomize()
	for name in ATTACKS:
		dry[name]=AudioStreamOggVorbis.load_from_file("res://sfx/space.attack."+name+".ogg")
	for family in TIMBRE:
		tails[family]={}
		for place in BED:
			tails[family][place]=AudioStreamOggVorbis.load_from_file("res://sfx/space."+family+"."+place+".ogg")
	for i in VOICES:
		var player=AudioStreamPlayer.new()
		player.name="LandscapeReturn"+str(i)
		player.bus=f.sound.bus
		f.add_child(player)
		reflections.append(player)
	f.reports[0]=dry.ar;f.reports[1]=dry.single
	for part in HUSH:f.quiet.reports[part]=dry[HUSH[part]]

func silence():
	for player in reflections:
		player.stop()
		player.stream=null
	last={};next=0

# Choose the acoustic location from the survivor's ear, not the free camera.
# Use the same forest field, waterline and snow cover as the visible map.
func woods(g,p):
	if p.y>497. or p.y<Land.SEA+.1 or Land.clear_land(p.x,p.z):return false
	if not g.region.grove.cover:return false
	return g.region.grove.cover.get_noise_2d(p.x,p.z)>.09

func sample(g):
	var ear=g.street.leaning_eye()
	var pos=g.pawn.position
	var roof=g.cast(ear,ear+Vector3.UP*10.2)
	var ceiling=ear.distance_to(roof.position) if roof and roof.normal.y<-.44 else INF
	var rise=pos.y-g.region.ground_at(pos.x,pos.z)
	# Several weather footprints cover a whole block in XZ only. A rooftop
	# or a hillside above one has an open horizon unless a real roof is hit.
	var sheltered_column=rise<3.22 or is_finite(ceiling)
	var shelter=sheltered_column and (g.inside() or g.life.enclosed() or g.region.covered(pos))
	var close=0
	var facades=0
	var trunks=0
	var near=99.
	var hardness=.0
	var openness=.0
	for i in 8:
		var dir=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.)
		var hit=g.cast(ear,ear+dir*29.)
		if not hit or absf(hit.normal.y)>.69:continue
		var material=hit.collider.get_meta("surface","stone")
		if material in ["earth","boundary","leaves","snow"]:continue
		var d=hit.position.distance_to(ear)
		if material=="wood" and hit.collider.is_in_group("grove_trunks"):
			trunks+=1;continue
		if d<10.5:
			close+=1
			near=minf(d,near)
			hardness+=.63 if material in ["wood","textile"] else 1.
		facades+=1
		openness+=minf(d/29.,1.)
	var field=woods(g,pos)
	var place="open"
	if (shelter and (close>=2 or is_finite(ceiling))) or (is_finite(ceiling) and close>=4):
		place="room" if (ceiling<3.3 or (shelter and not is_finite(ceiling))) and close>=4 else "hall"
	elif field and facades<5 or trunks>=3:
		place="timber"
	elif facades>=2 or near<4. or shelter or is_finite(ceiling):
		place="street"
	var outside=place not in ["room","hall"]
	var snow=clampf(g.region.powder_at(g,pos)/.24,0.,1.) if outside else 0.
	var ratio=openness/maxi(1,facades)
	var lift=clampf(hardness*.19-.6*ratio,-1.25,1.2)-snow*4.1
	var scale=1.041-.113*ratio+float(close)*.006
	return {"place":place,"gain":lift,"size":scale,"walls":close,"overhead":is_finite(ceiling),
		"shelter":shelter,"trunks":trunks,"dense":field,"damping":snow}

static func pair(profile,second):
	var id=profile.gun
	match profile.family:
		"heavy":return ["eagle2" if second else "eagle","hand"]
		"heavy_scope":return ["heavy","heavy"]
		"signal":return ["signal","pistol"]
		"rim":return ["rim","pistol"]
		"side":return ["duty" if second else "auto","pistol"]
		"wheel":return ["wheel","hand"]
		"short":return ["smg","carbine"]
		"arrow":return ["arrow",""]
		"scope","long":
			if profile.action=="marks":return ["marks","scope"]
			if profile.action=="battle":return ["battle","rifle"]
			if profile.action in ["single","lever","field"]:return ["hunting","scope"]
			return ["long","scope"]
		"slug","buck","bird":
			return ["double" if id.begins_with("double12") or profile.action=="twin" else "single","buck"]
	if id in Book.GUNS and Book.span(id)<.711:return ["short","carbine"]
	if profile.action in ["bolt","single","lever","field"]:return ["hunting","scope"]
	if profile.action=="ak":return ["ak","rifle"]
	return ["ar","rifle"]

static func pitch(profile):
	var id=profile.gun
	if id in Book.GUNS:
		var ray=Book.GUNS[id]
		var length=Book.span(id)
		var mass=ray[Book.KG]
		var spring=Book.fire_rate(id)
		var center=1.11 if Book.hand(id) else 1.175
		return clampf(center-.087*length-.032*mass-.095*spring,.836,1.126)
	return {"barrett":.904,"awm":.948,"sling1":1.012,"sling2":.921,"eagle":.986,
		"pistol_duty":.947}.get(id,1.)

func fire(f,profile,part):
	var pick=pair(profile,plays%2!=0)
	var env=sample(f.g)
	var room=env.place
	var origin=pick[0]
	var tail=pick[1]
	var volume=LEVEL.get(profile.family,-11.6)
	var field=part==f.quiet.FIELD
	var stream=dry[origin]
	if part:
		origin="improvised" if field else HUSH[part]
		stream=f.quiet.reports[part]
		volume-=6. if field else 10.
		tail="low"
	var variation=pitch(profile)*random.randf_range(.986,1.014)
	if f.sound.stream!=stream:f.sound.stream=stream
	f.sound.volume_db=volume
	f.sound.pitch_scale=variation
	f.sound.play()
	plays+=1
	last={"id":profile.gun,"family":profile.family,"attack":origin,"ground":env,"tail":tail,
		"pitch":variation,"level":volume,"return":-100.,"voice":-1}
	if tail.is_empty():return
	# Never replace a ringing shot at a doorway. Only the oldest of nine
	# tails is retired in a continuous burst. A fully damped shot still
	# has a very short reflection when fired in an enclosed space.
	var voice=reflections[next]
	voice.stop()
	voice.stream=tails[tail][room]
	voice.pitch_scale=clampf(env.size*lerpf(1.,variation,.43)*(1.16 if part else 1.),.806,1.36)
	var gain=RETURN[room]+env.gain
	if part:gain-=2.6 if field else 7.6
	if profile.family in ["rim","signal"]:gain-=2.4
	voice.volume_db=volume+gain
	voice.play()
	last["return"]=voice.volume_db
	last.voice=next
	next=(next+1)%VOICES
