extends Node

## 公路关卡与尸潮（autoload，第 5 周 D29/D33/D34）。
## 目标链：启动小镇电台 → 守住三波尸潮 → 前往公路尽头撤离点 → 结算并三选一遗物。
## 另提供 H 键随时在玩家周围触发一波练习尸潮，用于测试据点防守。

signal level_changed
signal wave_started(index: int)

const STAGE_IDLE := 0
const STAGE_HOLD := 1
const STAGE_EXTRACT := 2
const STAGE_DONE := 3
const WAVES := 3
const EXTRACT_POS := Vector3(0.0, 0.0, -118.0)

const WAVE_COMPOSITION := {
	1: ["walker", "walker", "walker", "walker", "runner", "climber"],
	2: ["walker", "walker", "runner", "runner", "climber", "vomiter", "vomiter", "fat"],
	3: ["runner", "runner", "runner", "climber", "climber", "vomiter", "fat", "fat", "screamer", "brute"],
}

var stage := STAGE_IDLE
var wave := 0
var cleared := 0
var _alive: Array = []
var _pending_wave := false
var _next_wave_timer := 0.0

func _ready() -> void:
	pass

func is_active() -> bool:
	return stage == STAGE_HOLD or stage == STAGE_EXTRACT

func start_level() -> String:
	if is_active():
		return "关卡已在进行中。"
	stage = STAGE_HOLD
	wave = 0
	cleared = 0
	_alive.clear()
	_pending_wave = true
	_next_wave_timer = 2.0
	level_changed.emit()
	return "电台已启动，尸潮正在逼近！守住 %d 波尸潮。" % WAVES

func objective_text() -> String:
	match stage:
		STAGE_HOLD:
			return "尸潮 %d/%d · 剩余 %d" % [wave, WAVES, _alive.size()]
		STAGE_EXTRACT:
			return "目标：前往公路尽头撤离点"
		STAGE_DONE:
			return "关卡已完成 · 可再次启动电台"
		_:
			return "目标：前往小镇电台（E 启动）触发尸潮关卡"

func _process(delta: float) -> void:
	if InputMap.has_action("horde") and Input.is_action_just_pressed("horde"):
		if not is_active():
			var practice: Array = ["walker", "walker", "runner", "climber", "vomiter"]
			var n := spawn_horde(practice)
			_notify("尸潮来袭：%d 只丧尸正在逼近！" % n)

	_alive = _alive.filter(func(n: Variant) -> bool:
		return is_instance_valid(n) and not bool(n.get("dead"))
	)

	if stage == STAGE_HOLD:
		if _pending_wave:
			_next_wave_timer -= delta
			if _next_wave_timer <= 0.0:
				_pending_wave = false
				wave += 1
				var comp: Array = WAVE_COMPOSITION.get(wave, WAVE_COMPOSITION[WAVES])
				var n := spawn_horde(comp)
				wave_started.emit(wave)
				_notify("第 %d 波尸潮：%d 只丧尸！" % [wave, n])
		elif _alive.is_empty():
			cleared = wave
			if wave >= WAVES:
				stage = STAGE_EXTRACT
				level_changed.emit()
				_notify("尸潮已击退！前往公路尽头的撤离点。")
			else:
				_pending_wave = true
				_next_wave_timer = 4.0
	elif stage == STAGE_EXTRACT:
		var player := get_tree().get_first_node_in_group("player") as Node3D
		if player != null and player.global_position.distance_to(EXTRACT_POS) < 5.0:
			_complete()

## 在玩家周围环形生成一批丧尸，返回生成数量。
func spawn_horde(composition: Array) -> int:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("spawn_zombie"):
		return 0
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return 0
	var count := 0
	for i in range(composition.size()):
		var angle := TAU * float(i) / float(maxi(1, composition.size()))
		var dist := 15.0 + float(i % 3) * 3.0
		var p := player.global_position + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
		p.x = clampf(p.x, -150.0, 150.0)
		p.z = clampf(p.z, -150.0, 150.0)
		var z: Node = scene.call("spawn_zombie", String(composition[i]), p)
		if z != null:
			_alive.append(z)
			count += 1
	if count > 0:
		AudioKit.play("horde_horn", -5.0, 1.0, 0.02)
	return count

func _complete() -> void:
	stage = STAGE_DONE
	level_changed.emit()
	Inventory.add("fuel_can", 1)
	Inventory.add("scrap", 6)
	Inventory.add("food_canned", 2)
	_notify("撤离成功！获得：汽油桶 x1、废金属 x6、罐头 x2")
	var ui := get_tree().get_first_node_in_group("perk_ui")
	if ui != null and ui.has_method("offer"):
		ui.call("offer", PerkManager.roll_choices(3))

func _notify(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)

func to_dict() -> Dictionary:
	return {"stage": stage, "wave": wave, "cleared": cleared}

func from_dict(data: Dictionary) -> void:
	stage = clampi(int(data.get("stage", STAGE_IDLE)), 0, 3)
	if stage == STAGE_HOLD:
		stage = STAGE_IDLE
	wave = int(data.get("wave", 0))
	cleared = int(data.get("cleared", 0))
	_alive.clear()
	_pending_wave = false
	level_changed.emit()
