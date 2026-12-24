extends Node3D

# Shared samples, individual positional playback. Urgent attacks can interrupt idle.
static var samples: Dictionary = {}
var channel: AudioStreamPlayer3D
var last_ms := -10000
var previous := ""

func play(kind: int, cue: String) -> void:
	var now := Time.get_ticks_msec()
	if now - last_ms < (4800 if cue == "idle" else 440) and cue != "dead":
		return
	var group := 0 if cue in ["idle", "dead"] else (1 if cue in ["alert", "hurt"] else 2)
	var number: int = [[10,15],[6,7],[1,3]][group][(kind + int(cue==previous)) % 2]
	var clip := "monster.%d"%number
	if not samples.has(clip):
		var path := "res://sfx/" + clip + ".ogg"
		if not FileAccess.file_exists(path):
			return
		samples[clip] = AudioStreamOggVorbis.load_from_file(path)
	if not channel:
		channel = AudioStreamPlayer3D.new()
		channel.unit_size = 3.0
		channel.max_distance = 28.0
		channel.max_db = -4.0
		add_child(channel)
	channel.pitch_scale = [0.93,1.10,0.76,0.88,1.17,1.04][clampi(kind,0,5)] * (0.79 if cue == "dead" else 1.0) * (1.045 if previous == cue else 1.0)
	channel.stream = samples[clip]
	channel.volume_db = -12.0 if cue == "idle" else -6.0
	channel.play()
	previous = cue
	last_ms = now

func _exit_tree():
	if channel:
		channel.stop()
		channel.stream=null
