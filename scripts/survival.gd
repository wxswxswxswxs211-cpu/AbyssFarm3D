extends Node

## 生存数值系统（autoload）。对应 D08 饥饿口渴、D09 体温伤病疲劳。
## 数值随时间衰减，低于阈值时影响移动/瞄准，极端时持续掉血。

signal stats_changed

const HUNGER_RATE := 0.9       # 每秒饥饿下降
const THIRST_RATE := 1.3       # 每秒口渴下降
const FATIGUE_RECOVER := 3.5   # 静止时疲劳恢复/秒
const FATIGUE_SPRINT := 7.0    # 冲刺时疲劳消耗/秒
const BLEED_DAMAGE := 3.0      # 流血每秒伤害
const STARVE_DAMAGE := 2.0     # 饥饿/口渴归零每秒伤害

var hunger := 100.0
var thirst := 100.0
var temperature := 36.6
var fatigue := 0.0
var bleeding := false

var _dirty_timer := 0.0

func _ready() -> void:
	pass

func reset() -> void:
	hunger = 100.0
	thirst = 100.0
	temperature = 36.6
	fatigue = 0.0
	bleeding = false
	stats_changed.emit()

func _process(delta: float) -> void:
	hunger = maxf(0.0, hunger - HUNGER_RATE * delta)
	thirst = maxf(0.0, thirst - THIRST_RATE * delta)

	var player := get_tree().get_first_node_in_group("player")
	var sprinting := false
	if player != null and player is CharacterBody3D:
		var cb := player as CharacterBody3D
		sprinting = cb.velocity.length() > 6.0
	if sprinting:
		fatigue = minf(100.0, fatigue + FATIGUE_SPRINT * delta)
	else:
		fatigue = maxf(0.0, fatigue - FATIGUE_RECOVER * delta)

	# 体温：受昼夜与主场景环境光影响，夜间偏冷
	var main := get_tree().current_scene
	if main != null and main.has_method("get_temperature_target"):
		var target := float(main.call("get_temperature_target"))
		temperature += (target - temperature) * minf(delta * 0.15, 1.0)
	else:
		temperature += (36.6 - temperature) * minf(delta * 0.15, 1.0)

	# 极端状态扣血
	var damage := 0.0
	if bleeding:
		damage += BLEED_DAMAGE
	if hunger <= 0.0:
		damage += STARVE_DAMAGE
	if thirst <= 0.0:
		damage += STARVE_DAMAGE
	if temperature < 34.0:
		damage += 2.0
	if damage > 0.0 and player != null and player.has_method("take_damage"):
		player.call("take_damage", damage * delta)

	_dirty_timer += delta
	if _dirty_timer >= 0.25:
		_dirty_timer = 0.0
		stats_changed.emit()

## 移动速度系数（叠加负重后由玩家计算）：低饥饿/疲劳/失温减速。
func speed_multiplier() -> float:
	var mult := 1.0
	if hunger < 25.0:
		mult -= (25.0 - hunger) / 25.0 * 0.25
	if thirst < 25.0:
		mult -= (25.0 - thirst) / 25.0 * 0.20
	if fatigue > 60.0:
		mult -= (fatigue - 60.0) / 40.0 * 0.20
	if temperature < 35.5:
		mult -= (35.5 - temperature) / 2.0 * 0.20
	return clampf(mult, 0.35, 1.0)

## 瞄准散布惩罚：低口渴/高疲劳/流血增大散布。
func aim_penalty() -> float:
	var penalty := 0.0
	if thirst < 30.0:
		penalty += (30.0 - thirst) / 30.0 * 0.4
	if fatigue > 50.0:
		penalty += (fatigue - 50.0) / 50.0 * 0.5
	if bleeding:
		penalty += 0.3
	return clampf(penalty, 0.0, 1.5)

func apply_effect(effect: Dictionary) -> void:
	if effect.has("hunger"):
		hunger = clampf(hunger + float(effect["hunger"]), 0.0, 100.0)
	if effect.has("thirst"):
		thirst = clampf(thirst + float(effect["thirst"]), 0.0, 100.0)
	if effect.has("fatigue"):
		fatigue = clampf(fatigue - float(effect["fatigue"]), 0.0, 100.0)
	if effect.has("health"):
		var player := get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("heal"):
			player.call("heal", float(effect["health"]))
	if effect.get("stop_bleed", false):
		bleeding = false
	stats_changed.emit()

func set_bleeding(value: bool) -> void:
	bleeding = value
	stats_changed.emit()

func to_dict() -> Dictionary:
	return {
		"hunger": hunger, "thirst": thirst, "temperature": temperature,
		"fatigue": fatigue, "bleeding": bleeding,
	}

func from_dict(data: Dictionary) -> void:
	hunger = clampf(float(data.get("hunger", 100.0)), 0.0, 100.0)
	thirst = clampf(float(data.get("thirst", 100.0)), 0.0, 100.0)
	temperature = clampf(float(data.get("temperature", 36.6)), 30.0, 42.0)
	fatigue = clampf(float(data.get("fatigue", 0.0)), 0.0, 100.0)
	bleeding = bool(data.get("bleeding", false))
	stats_changed.emit()
