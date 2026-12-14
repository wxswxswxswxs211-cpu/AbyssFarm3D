extends Node

## 第 6 周音频（autoload）。
## 资源由 tools/gen_audio.py 离线合成；这里负责加载、播放池、循环淡入淡出、环境音与音乐切换。
## 缺失的音频只记录到 missing，不阻断游戏。

const SFX_DIR := "res://assets/sounds/"
const MUSIC_DIR := "res://assets/music/"

## 逻辑名 -> 文件名列表（同一逻辑名的多个文件随机播放）
const SFX := {
	"pistol_shot": ["pistol_shot_1", "pistol_shot_2", "pistol_shot_3"],
	"dry_fire": ["dry_fire"],
	"reload": ["reload"],
	"step_dirt": ["step_dirt_1", "step_dirt_2", "step_dirt_3", "step_dirt_4"],
	"step_hard": ["step_hard_1", "step_hard_2", "step_hard_3", "step_hard_4"],
	"zombie_groan": ["zombie_groan_1", "zombie_groan_2", "zombie_groan_3", "zombie_groan_4"],
	"zombie_attack": ["zombie_attack_1", "zombie_attack_2"],
	"zombie_death": ["zombie_death_1", "zombie_death_2"],
	"zombie_scream": ["zombie_scream"],
	"zombie_spit": ["zombie_spit"],
	"hit_flesh": ["hit_flesh_1", "hit_flesh_2", "hit_flesh_3"],
	"impact_dirt": ["impact_dirt"],
	"impact_metal": ["impact_metal"],
	"impact_wood": ["impact_wood"],
	"pickup": ["pickup"],
	"ui_click": ["ui_click"],
	"ui_open": ["ui_open"],
	"ui_close": ["ui_close"],
	"craft": ["craft"],
	"eat": ["eat"],
	"drink": ["drink"],
	"build_place": ["build_place"],
	"build_hit": ["build_hit"],
	"repair": ["repair"],
	"engine_start": ["engine_start"],
	"engine_loop": ["engine_loop"],
	"engine_stall": ["engine_stall"],
	"crash": ["crash"],
	"door": ["door"],
	"thunder": ["thunder_1", "thunder_2", "thunder_3"],
	"heartbeat": ["heartbeat"],
	"radio_static_loop": ["radio_static_loop"],
	"radio_beep": ["radio_beep"],
	"radio_voice": ["radio_voice"],
	"lightning_zap": ["lightning_zap"],
	"horde_horn": ["horde_horn"],
	"perk_select": ["perk_select"],
	"hurt": ["hurt_1", "hurt_2"],
	"fire_loop": ["fire_loop"],
}

## 环境循环与音乐（立体声）
const AMBIENCE := {
	"wind": "amb_wind_loop",
	"rain": "amb_rain_loop",
	"night": "amb_night_loop",
	"lonely": "music_lonely_loop",
	"tension": "music_tension_loop",
}

const LOOPS := ["engine_loop", "radio_static_loop", "fire_loop", "wind", "rain", "night", "lonely", "tension"]

var music_volume_db := -11.0
var missing: Array[String] = []

var _streams: Dictionary = {}
var _last_pick: Dictionary = {}
var _pool2d: Array[AudioStreamPlayer] = []
var _pool3d: Array[AudioStreamPlayer3D] = []
var _idx2d := 0
var _idx3d := 0
var _loop_players: Dictionary = {}
var _loop3d: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _music_idx := 0
var _music_track := ""
var _heartbeat := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound: String in SFX.keys():
		var list: Array = []
		for file_name: String in SFX[sound]:
			var stream := _load(SFX_DIR + file_name + ".wav", LOOPS.has(sound))
			if stream != null:
				list.append(stream)
		if not list.is_empty():
			_streams[sound] = list
	for sound: String in AMBIENCE.keys():
		var stream := _load(MUSIC_DIR + String(AMBIENCE[sound]) + ".wav", true)
		if stream != null:
			_streams[sound] = [stream]
	for i in range(10):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool2d.append(p)
	for i in range(14):
		var p3 := AudioStreamPlayer3D.new()
		p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p3.unit_size = 7.0
		p3.max_distance = 55.0
		add_child(p3)
		_pool3d.append(p3)
	for i in range(2):
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)

func _load(path: String, looped: bool) -> AudioStream:
	if not ResourceLoader.exists(path):
		missing.append(path)
		return null
	var stream := load(path) as AudioStream
	if stream == null:
		missing.append(path)
		return null
	if looped and stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
	return stream

func has(sound: String) -> bool:
	return _streams.has(sound)

func _pick(sound: String) -> AudioStream:
	var list: Array = _streams.get(sound, [])
	if list.is_empty():
		return null
	var idx := randi() % list.size()
	if list.size() > 1 and idx == int(_last_pick.get(sound, -1)):
		idx = (idx + 1) % list.size()
	_last_pick[sound] = idx
	return list[idx]

## 非定位音效（玩家自身、界面、环境事件）
func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0, pitch_var: float = 0.06) -> void:
	var stream := _pick(sound)
	if stream == null or _pool2d.is_empty():
		return
	var p := _pool2d[_idx2d]
	_idx2d = (_idx2d + 1) % _pool2d.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch + randf_range(-pitch_var, pitch_var), 0.1, 4.0)
	p.play()

## 世界定位音效（丧尸、命中、建造、载具等）
func play_at(sound: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0,
		max_distance: float = 55.0) -> void:
	var stream := _pick(sound)
	if stream == null or _pool3d.is_empty():
		return
	var p := _pool3d[_idx3d]
	_idx3d = (_idx3d + 1) % _pool3d.size()
	p.stream = stream
	p.global_position = pos
	p.volume_db = volume_db
	p.max_distance = max_distance
	p.pitch_scale = clampf(pitch + randf_range(-0.08, 0.08), 0.1, 4.0)
	p.play()

## 循环音：音量平滑过渡，低于 -55dB 自动停止
func loop(sound: String, volume_db: float, pitch: float = 1.0) -> void:
	var list: Array = _streams.get(sound, [])
	if list.is_empty():
		return
	if not _loop_players.has(sound):
		var p := AudioStreamPlayer.new()
		p.stream = list[0]
		p.volume_db = -60.0
		add_child(p)
		_loop_players[sound] = p
	var player: AudioStreamPlayer = _loop_players[sound]
	player.set_meta("target_db", volume_db)
	player.pitch_scale = clampf(pitch, 0.1, 4.0)
	if not player.playing and volume_db > -55.0:
		player.play()

func stop_loop(sound: String) -> void:
	if _loop_players.has(sound):
		(_loop_players[sound] as AudioStreamPlayer).set_meta("target_db", -80.0)

## 世界定位循环音（火堆、引擎、电台静电），按距离自然衰减；音量同样平滑过渡。
func loop_at(sound: String, pos: Vector3, volume_db: float, pitch: float = 1.0,
		max_distance: float = 40.0) -> void:
	var list: Array = _streams.get(sound, [])
	if list.is_empty():
		return
	if not _loop3d.has(sound):
		var p := AudioStreamPlayer3D.new()
		p.stream = list[0]
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 6.0
		p.volume_db = -60.0
		add_child(p)
		_loop3d[sound] = p
	var player: AudioStreamPlayer3D = _loop3d[sound]
	player.global_position = pos
	player.max_distance = max_distance
	player.set_meta("target_db", volume_db)
	player.pitch_scale = clampf(pitch, 0.1, 4.0)
	if not player.playing and volume_db > -55.0:
		player.play()

func stop_loop_at(sound: String) -> void:
	if _loop3d.has(sound):
		(_loop3d[sound] as AudioStreamPlayer3D).set_meta("target_db", -80.0)

## 切换背景音乐（"" 为静音），两路播放器交叉淡化
func set_music(track: String) -> void:
	if track == _music_track:
		return
	_music_track = track
	if track.is_empty() or not _streams.has(track):
		return
	_music_idx = 1 - _music_idx
	var p := _music[_music_idx]
	p.stream = (_streams[track] as Array)[0]
	p.volume_db = -40.0
	p.play()

func update_ambience(daylight: float, weather: int) -> void:
	var night := 1.0 - daylight
	var raining := weather == TimeManager.WEATHER_RAIN
	var foggy := weather == TimeManager.WEATHER_FOG
	var wind_db := -13.0 - night * 4.0
	if raining:
		wind_db -= 5.0
	elif foggy:
		wind_db -= 2.0
	loop("wind", wind_db)
	loop("rain", -7.0 if raining else -80.0)
	if night < 0.5 or raining:
		loop("night", -80.0)
	else:
		loop("night", lerpf(-22.0, -13.0, (night - 0.5) * 2.0))
	var tense := LevelManager.is_active() or _zombies_near(26.0) >= 3
	set_music("tension" if tense else "lonely")

func _zombies_near(radius: float) -> int:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return 0
	var count := 0
	for node in get_tree().get_nodes_in_group("zombie"):
		if node is Node3D and not bool(node.get("dead")):
			if (node as Node3D).global_position.distance_to(player.global_position) < radius:
				count += 1
	return count

func _process(delta: float) -> void:
	for sound: String in _loop_players.keys():
		var p: AudioStreamPlayer = _loop_players[sound]
		var target := float(p.get_meta("target_db", -80.0))
		p.volume_db = move_toward(p.volume_db, target, delta * 55.0)
		if target <= -55.0 and p.volume_db <= -55.0 and p.playing:
			p.stop()
	for sound: String in _loop3d.keys():
		var p3: AudioStreamPlayer3D = _loop3d[sound]
		var target3 := float(p3.get_meta("target_db", -80.0))
		p3.volume_db = move_toward(p3.volume_db, target3, delta * 55.0)
		if target3 <= -55.0 and p3.volume_db <= -55.0 and p3.playing:
			p3.stop()
	for i in range(_music.size()):
		var m := _music[i]
		var want := music_volume_db if (i == _music_idx and not _music_track.is_empty()) else -80.0
		m.volume_db = move_toward(m.volume_db, want, delta * 14.0)
		if want <= -70.0 and m.volume_db <= -70.0 and m.playing:
			m.stop()
	# 低生命心跳
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var ratio := float(player.get("health")) / maxf(1.0, float(player.get("max_health")))
		if ratio < 0.3 and ratio > 0.0:
			_heartbeat -= delta
			if _heartbeat <= 0.0:
				_heartbeat = 0.95
				play("heartbeat", -5.0, 1.0, 0.0)
		else:
			_heartbeat = 0.0
