extends Node

## 时间与天气系统（autoload）。对应第 3 周 D16：日期、昼夜、天气、睡眠推进。
## 现实 1 秒 = 游戏 4.8 分钟，一整天约 5 分钟；睡眠直接推进到次日 07:00。

signal time_changed
signal weather_changed

const WEATHER_CLEAR := 0
const WEATHER_RAIN := 1
const WEATHER_FOG := 2
const WEATHER_NAMES := {
	WEATHER_CLEAR: "晴朗", WEATHER_RAIN: "阴雨", WEATHER_FOG: "浓雾",
}
const HOURS_PER_SECOND := 4.8

var day := 1
var hour := 8.0
var weather := WEATHER_CLEAR

var _emit_timer := 0.0

func _process(delta: float) -> void:
	hour += delta * HOURS_PER_SECOND
	while hour >= 24.0:
		hour -= 24.0
		day += 1
		_roll_weather()
		_notify_new_day(false)
	_emit_timer += delta
	if _emit_timer >= 0.25:
		_emit_timer = 0.0
		time_changed.emit()

func get_day_phase() -> float:
	return clampf(hour / 24.0, 0.0, 1.0)

func is_night() -> bool:
	return hour < 6.0 or hour >= 19.0

func weather_name() -> String:
	return String(WEATHER_NAMES.get(weather, "未知"))

func set_weather(value: int) -> void:
	weather = clampi(value, 0, 2)
	weather_changed.emit()

func _roll_weather() -> void:
	var roll := randf()
	if roll < 0.55:
		set_weather(WEATHER_CLEAR)
	elif roll < 0.82:
		set_weather(WEATHER_RAIN)
	else:
		set_weather(WEATHER_FOG)

## 睡眠：推进一天、恢复疲劳、结算作物生长，并可能更换天气。
## 返回给玩家的结算文本。
func sleep() -> String:
	day += 1
	hour = 7.0
	_roll_weather()
	var summary: String = FarmManager.advance_day(weather == WEATHER_RAIN)
	Survival.fatigue = maxf(0.0, Survival.fatigue - 55.0)
	# 睡眠消耗少量饥饿口渴（过夜代谢）
	Survival.hunger = maxf(0.0, Survival.hunger - 12.0)
	Survival.thirst = maxf(0.0, Survival.thirst - 16.0)
	Survival.bleeding = false
	Survival.stats_changed.emit()
	_notify_new_day(true)
	time_changed.emit()
	return "第 %d 天清晨 · 天气：%s\n%s" % [day, weather_name(), summary]

func _notify_new_day(_by_sleep: bool) -> void:
	# 保留钩子：后续可在此触发事件（如尸潮、NPC 到访）
	pass

func to_dict() -> Dictionary:
	return {"day": day, "hour": hour, "weather": weather}

func from_dict(data: Dictionary) -> void:
	day = maxi(1, int(data.get("day", 1)))
	hour = clampf(float(data.get("hour", 8.0)), 0.0, 24.0)
	weather = clampi(int(data.get("weather", WEATHER_CLEAR)), 0, 2)
	weather_changed.emit()
	time_changed.emit()
