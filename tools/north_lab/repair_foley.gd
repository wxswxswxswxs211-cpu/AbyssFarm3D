extends RefCounted

# Short menu feedback. Do not claim the walking or character voice player.
# The settings bus does the attenuation, including mute.
var emitter:AudioStreamPlayer
var shelf={}
var wheel=[0,0]
var count=0
var current=""

func sample(key):
	if not shelf.has(key):
		var ogg=AudioStreamOggVorbis.load_from_file("res://sfx/"+key+".ogg")
		if not ogg:return null
		ogg.loop=false
		shelf[key]=ogg
	return shelf[key]

func stop():
	if is_instance_valid(emitter):
		emitter.stop()
		emitter.stream=null
	current=""

func strike(g,metal:bool):
	var i=int(metal)
	var clip=("brushkit" if metal else "tailor")+str(wheel[i])
	wheel[i]=(wheel[i]+1)%3
	current=clip
	count+=1
	if DisplayServer.get_name()=="headless":return
	var ogg=sample(clip)
	if not ogg:return
	if not is_instance_valid(emitter):
		emitter=AudioStreamPlayer.new()
		emitter.name="BenchTools"
		emitter.bus=g.Pref.AUDIO.steps
		emitter.volume_db=-4.8
		g.add_child(emitter)
		emitter.tree_exiting.connect(stop,CONNECT_ONE_SHOT)
	emitter.stop()
	emitter.stream=ogg
	emitter.play()
