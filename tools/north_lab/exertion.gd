extends RefCounted
# Each source is one intake and release. Pace changes in the gap,
# leaving the pitch and character of a strained exhale intact.
const TAKES={"rise_m":6,"ease_m":4,"rise_w":4,"ease_w":4}
var player:AudioStreamPlayer
var level=0.
var silent=false
var cycles={}
var rng=RandomNumberGenerator.new()
var last={}
var waiting=0.
var phase=""
var in_cycle=false
var gender=""

func setup(host):
	silent=DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--check")
	for key in TAKES:
		cycles[key]=[]
		for i in TAKES[key]:
			var path="res://sfx/gait.%s.%d.ogg"%[key,i+1]
			if not FileAccess.file_exists(path):continue
			var take=AudioStreamOggVorbis.load_from_file(path)
			if take:cycles[key].append(take)
	player=AudioStreamPlayer.new()
	player.name="Exertion"
	if not cycles.ease_m.is_empty():player.stream=cycles.ease_m[0]
	player.volume_db=-80.
	player.bus=preload("res://north_options.gd").AUDIO.steps
	host.add_child(player)
	player.finished.connect(recover)
	player.tree_exiting.connect(shutdown,CONNECT_ONE_SHOT)

func reset():
	level=0.
	waiting=0.
	phase=""
	if in_cycle or player.playing:player.stop()
	in_cycle=false

func shutdown():
	reset()
	player.stream=null
	cycles.clear()

func recover():
	in_cycle=false
	waiting=lerpf(.51,.035,level)*rng.randf_range(.74,1.21)

func choose(kind:String):
	var clips=cycles[kind]
	if clips.is_empty():return null
	var index=rng.randi_range(0,clips.size()-1)
	if index==last.get(kind,-1) and clips.size()>1:
		index=(index+rng.randi_range(1,clips.size()-1))%clips.size()
	last[kind]=index
	return clips[index]

func tick(dt,energy,running,burden,muted):
	if muted:
		reset()
		return
	var role="w" if player.get_parent().female else "m"
	if gender!=role:
		reset()
		gender=role
	var weight=clampf(burden,0.,1.)
	var fatigue=1.-smoothstep(6.,68.+13.*weight,energy)
	var demand=lerpf(.91,1.,weight)*fatigue if running else 0.
	var rate=2.74 if demand>level else .54-.135*weight
	level=lerpf(level,demand,1.-exp(-rate*dt))
	waiting=maxf(0.,waiting-dt)
	if level<.005 and demand==0.:
		level=0.
		return
	if silent:return
	# A quieter trailing cycle can finish after sprint release.
	player.volume_db=-16.5+linear_to_db(maxf(.0001,level))
	# The mixer may go idle a frame before finished is dispatched. Do not
	# replace the stream in that gap or the recovery signal will be lost.
	if in_cycle or waiting>0. or level<.104:return
	phase=("rise_" if running and level>.42 else "ease_")+gender
	var clip=choose(phase)
	if not clip:return
	player.stream=clip
	player.pitch_scale=lerpf(.979,1.016,level)*rng.randf_range(.986,1.014)
	in_cycle=true
	player.play()
