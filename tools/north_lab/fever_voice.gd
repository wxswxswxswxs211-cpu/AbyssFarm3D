extends Node3D

# The six sets are different recordings. Pitch only supplies variation *within*
# an individual, not the distinction between kinds. 0 breath, 1 attack, 2+
# eccentric calls (the amputee's double breath and the crawler's teeth).
const TAKES=[2,2,2,3,4,2]
const TRIM=[[0.,0.],[-2.,-2.],[-2.8,-3.],[1.,0.,1.],[0.,2.,1.,2.],[0.,-3.]]
const CUES={
	"idle":[0,1.,-15.,2.25],
	"alert":[1,1.12,-9.5,3.6],
	"hurt":[2,1.22,-11.,2.8],
	"strike":[3,.98,-7.,3.5],
	"howl":[3,.896,-6.5,4.6],
	"rafter":[3,1.,-5.8,4.57],
	"hammer":[3,1.,-6.4,4.87],
	"mirth_low":[3,1.,-5.7,5.8],"mirth_high":[3,1.,-6.4,5.4],
	"dead":[4,.78,-12.,3.1]}
const POOL=[[0,1,0,1,0],[0,1,0,1,0],[0,1,0,1,0],[0,2,0,1,2],[0,2,3,1,0],[0,1,0,1,0]]
static var samples:Dictionary={}
var channel:AudioStreamPlayer3D
var last_ms=-10000
var previous=""
var sequence=0
var timbre=1.
var last_clip=""
var strength=-1
var motor_db=0.
var mix_db=.0
var attack_db=.0

func bind(point):
	timbre=.946+.102*fposmod(sin(point.x*.39+point.z*.695)*945.84,1.)

const SPECIFIC=["mirth_low","mirth_high","rafter","hammer"]
func clip_for(kind:int,cue:String):
	if cue in SPECIFIC:return "fever."+cue
	if cue=="howl":return "fever.keening"
	return "fever.%d.%d"%[kind,POOL[kind][CUES[cue][0]]]

static func fetch(clip:String):
	if not samples.has(clip):
		var path="res://sfx/"+clip+".ogg"
		if not FileAccess.file_exists(path):return null
		var take=AudioStreamOggVorbis.load_from_file(path)
		if not take:return null
		samples[clip]=take
	return samples[clip]

func audible():
	return channel!=null and channel.playing and channel.stream!=null

# A single animal's attack must never lose to its own warning bark, even
# if both states start on the same tick. Repeated footsteps and calls
# must not reset the stream to the beginning of a syllable either.
func play(kind:int,cue:String,load_db:=.0)->bool:
	if kind<0 or kind>=TAKES.size() or cue not in CUES:return false
	var now=Time.get_ticks_msec()
	var spec=CUES[cue]
	var priority=spec[0]
	var gap=now-last_ms
	if gap<4800 and cue=="idle":return false
	if gap<440 and priority<=strength:return false
	if audible() and priority<strength and gap<710:return false
	var clip=clip_for(kind,cue)
	var take=fetch(clip)
	if take==null:return false
	if not channel:
		channel=AudioStreamPlayer3D.new()
		channel.name="Larynx"
		channel.max_distance=28.
		channel.max_db=-5.
		channel.panning_strength=1.25
		channel.bus=preload("res://north_options.gd").AUDIO.voices
		add_child(channel)
	channel.stop()
	channel.unit_size=spec[3]
	channel.max_distance=39. if cue in SPECIFIC else 28.
	channel.stream=take
	channel.pitch_scale=timbre*spec[1]*[1.,1.041,.969,1.018,.982][sequence%5]
	if cue in SPECIFIC:channel.pitch_scale=clampf(timbre,.976,1.022)
	attack_db=spec[2]+(.0 if cue=="howl" or cue in SPECIFIC else TRIM[kind][POOL[kind][priority]])
	mix_db=load_db
	channel.volume_db=attack_db+mix_db+motor_db
	channel.play()
	previous=cue
	strength=priority
	last_ms=now
	last_clip=clip
	sequence+=1
	return true

func update_mix(enclosed:bool,dt:float):
	motor_db=move_toward(motor_db,-9. if enclosed else .0,36.*dt)
	if not channel:return
	channel.attenuation_filter_cutoff_hz=lerpf(12600.,2100.,-motor_db/9.)
	channel.volume_db=attack_db+mix_db+motor_db

func stop():
	if channel:
		channel.stop()
		channel.stream=null
	previous=""
	strength=-1
	last_ms=-10000

func _exit_tree():
	stop()
