extends RefCounted

# A complete breath per clip: the player can change pace in the silence
# between breaths, without chopping the exhale or looping a noise sample.
const RATE=16000
var player:AudioStreamPlayer
var level=0.
var silent=false
var cycles=[]
var rng=RandomNumberGenerator.new()

func setup(host):
	silent=DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--check")
	rng.seed=1703
	cycles=[make_breath(.60,1.76),make_breath(.55,1.68)]
	player=AudioStreamPlayer.new()
	player.name="Exertion"
	player.stream=cycles[0]
	player.volume_db=-80.
	host.add_child(player)
	player.tree_exiting.connect(shutdown,CONNECT_ONE_SHOT)

func shutdown():
	player.stop()
	player.stream=null
	cycles.clear()
	level=0.

func make_breath(split,duration):
	var stream=AudioStreamWAV.new()
	stream.mix_rate=RATE
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	var count=roundi(RATE*duration)
	var data=PackedByteArray()
	data.resize(2*count)
	var low=0.
	var mid=0.
	var high=0.
	var flutter=0.
	var air=0.
	for i in count:
		var t=float(i)/RATE
		var noise=rng.randf_range(-1.,1.)
		# The narrower intake whistles slightly higher. The released air
		# is centred lower, with a brief push followed by a long tail.
		low=lerpf(low,noise,.045)
		mid=lerpf(mid,noise,.24)
		high=lerpf(high,noise,.62)
		flutter=lerpf(flutter,noise,.004)
		var inhale=smoothstep(.028,.23,t)*(1.-smoothstep(.30,split,t))
		var exhale=smoothstep(split+.039,split+.155,t)*(1.-smoothstep(split+.23,duration-.057,t))
		var hiss=(high-mid)*.86+(mid-low)*.43
		var body=(mid-low)*1.37+(high-mid)*.13
		air=lerpf(air,(hiss*inhale+body*exhale)*(1.+2.3*flutter),.57)
		data.encode_s16(i*2,roundi(clampf(air,-.98,.98)*32760.))
	stream.data=data
	return stream

func tick(dt,energy,running,burden,muted):
	if muted:
		level=0.
		if player.playing:player.stop()
		return
	var weight=clampf(burden,0.,1.)
	var fatigue=1.-smoothstep(5.,43.+12.*weight,energy)
	var demand=fatigue*(.90+.10*weight) if running else 0.
	var rate=2.9 if demand>level else .83-.18*weight
	level=lerpf(level,demand,1.-exp(-rate*dt))
	if level<.005 and demand==0.:
		level=0.
		if player.playing:player.stop()
		return
	if silent:return
	player.volume_db=-13.5+linear_to_db(maxf(level,.0001))
	if not player.playing and level>.045:
		player.stream=cycles[rng.randi_range(0,1)]
		player.pitch_scale=lerpf(.86,1.13,level)*rng.randf_range(.967,1.036)
		player.play()
