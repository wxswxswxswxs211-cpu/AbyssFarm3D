extends Node

## 车辆状态管理（autoload，第 5 周 D30—D32）。
## 负责油量、机油、冷却液、车况、里程，以及加油/加注/维修与抛锚判定。
## 拼装进度仍由 BuildManager 的六槽数据决定。

signal vehicle_changed

const MAX_FUEL := 60.0
const MAX_OIL := 100.0
const MAX_COOLANT := 100.0
const MAX_CONDITION := 100.0
const FUEL_PER_CAN := 20.0

var fuel := 10.0
var oil := 80.0
var coolant := 80.0
var condition := 85.0
var pos := Vector3(24.0, 0.0, 6.0)
var yaw := 0.0
var odometer := 0.0

func _ready() -> void:
	pass

func reset() -> void:
	fuel = 10.0
	oil = 80.0
	coolant = 80.0
	condition = 85.0
	odometer = 0.0
	vehicle_changed.emit()

func assembled() -> bool:
	return BuildManager.vehicle_ready()

## 返回空字符串表示可行驶，否则返回抛锚原因。
func stall_reason() -> String:
	if not assembled():
		return "车辆尚未拼装完成（车库拼装台 %d/6）。" % BuildManager.vehicle_progress()
	if fuel <= 0.0:
		return "油箱空了，需要汽油桶。"
	if oil <= 0.0:
		return "发动机缺机油。"
	if coolant <= 0.0:
		return "发动机过热（缺冷却液）。"
	if condition <= 0.0:
		return "车辆严重损坏，需要维修。"
	return ""

func can_drive() -> bool:
	return stall_reason().is_empty()

## 行驶消耗：throttle 0..1，speed 米/秒（带符号）。
func tick(delta: float, throttle: float, speed: float) -> void:
	var spd := absf(speed)
	if spd > 0.05 or throttle > 0.05:
		fuel = maxf(0.0, fuel - (0.16 + throttle * 0.30) * delta)
		oil = maxf(0.0, oil - 0.035 * delta)
		coolant = maxf(0.0, coolant - 0.045 * delta)
		condition = maxf(0.0, condition - 0.012 * delta * (1.0 + spd / 10.0))
		odometer += spd * delta
		vehicle_changed.emit()

func damage(amount: float) -> void:
	condition = maxf(0.0, condition - amount)
	vehicle_changed.emit()

func refuel() -> String:
	if not Inventory.has("fuel_can"):
		return "背包里没有汽油桶。"
	if fuel >= MAX_FUEL - 0.5:
		return "油箱已满。"
	Inventory.remove("fuel_can", 1)
	fuel = minf(MAX_FUEL, fuel + FUEL_PER_CAN)
	vehicle_changed.emit()
	return "已加油：%.0f / %.0f" % [fuel, MAX_FUEL]

func add_oil() -> String:
	if not Inventory.has("oil_can"):
		return "背包里没有机油。"
	Inventory.remove("oil_can", 1)
	oil = minf(MAX_OIL, oil + 60.0)
	vehicle_changed.emit()
	return "已加机油：%.0f%%" % oil

func add_coolant() -> String:
	if not Inventory.has("coolant"):
		return "背包里没有冷却液。"
	Inventory.remove("coolant", 1)
	coolant = minf(MAX_COOLANT, coolant + 60.0)
	vehicle_changed.emit()
	return "已加冷却液：%.0f%%" % coolant

func repair() -> String:
	if condition >= MAX_CONDITION - 0.5:
		return "车况良好，无需维修。"
	if not Inventory.has("scrap", 3):
		return "维修需要废金属 x3。"
	Inventory.remove("scrap", 3)
	condition = minf(MAX_CONDITION, condition + 35.0)
	vehicle_changed.emit()
	return "已维修：车况 %.0f%%" % condition

## 玩家在车旁按 R 时的快捷补给：按缺口自动选择油/机油/冷却液/维修。
func service() -> String:
	var before := "油量 %.0f · 机油 %.0f%% · 冷却液 %.0f%% · 车况 %.0f%%" % [
		fuel, oil, coolant, condition
	]
	var done: Array[String] = []
	if fuel < MAX_FUEL - 1.0 and Inventory.has("fuel_can"):
		done.append(refuel())
	if oil < MAX_OIL - 1.0 and Inventory.has("oil_can"):
		done.append(add_oil())
	if coolant < MAX_COOLANT - 1.0 and Inventory.has("coolant"):
		done.append(add_coolant())
	if condition < MAX_CONDITION - 1.0 and Inventory.has("scrap", 3):
		done.append(repair())
	if done.is_empty():
		return "无需补给（%s）。缺少汽油桶/机油/冷却液/废金属 x3 时无法补充。" % before
	return "车辆补给完成：\n" + "\n".join(done)

func status_text() -> String:
	return "油量 %.0f/%.0f · 机油 %.0f%% · 冷却液 %.0f%% · 车况 %.0f%% · 里程 %.0f m" % [
		fuel, MAX_FUEL, oil, coolant, condition, odometer
	]

func to_dict() -> Dictionary:
	return {
		"fuel": fuel, "oil": oil, "coolant": coolant, "condition": condition,
		"pos": [pos.x, pos.y, pos.z], "yaw": yaw, "odometer": odometer,
	}

func from_dict(data: Dictionary) -> void:
	fuel = clampf(float(data.get("fuel", 10.0)), 0.0, MAX_FUEL)
	oil = clampf(float(data.get("oil", 80.0)), 0.0, MAX_OIL)
	coolant = clampf(float(data.get("coolant", 80.0)), 0.0, MAX_COOLANT)
	condition = clampf(float(data.get("condition", 85.0)), 0.0, MAX_CONDITION)
	var p: Array = data.get("pos", [24.0, 0.0, 6.0])
	if p.size() >= 3:
		pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
	yaw = float(data.get("yaw", 0.0))
	odometer = float(data.get("odometer", 0.0))
	vehicle_changed.emit()
