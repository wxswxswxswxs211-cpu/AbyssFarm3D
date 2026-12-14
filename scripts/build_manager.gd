extends Node

## 建造系统（autoload）。对应第 4 周 D22—D26：
## 网格吸附、部件放置/拆除/修复、建筑损坏，以及车库拼装台六槽装配。
## 建筑数据由本单例维护，场景节点由 spawn_piece 统一创建（存档重建也复用）。

signal buildings_changed
signal selection_changed

## 部件定义：cost 材料、hp 耐久、size 尺寸、color 颜色、blocks 是否阻挡。
const PIECES := {
	"wall": {"name": "木墙", "cost": {"wood": 4}, "hp": 120.0,
		"size": Vector3(2.0, 2.5, 0.25), "color": Color(0.36, 0.29, 0.21), "blocks": true},
	"door": {"name": "木门", "cost": {"wood": 3, "scrap": 1}, "hp": 90.0,
		"size": Vector3(1.2, 2.3, 0.2), "color": Color(0.42, 0.32, 0.20), "blocks": true},
	"window": {"name": "窗户", "cost": {"wood": 2, "scrap": 1}, "hp": 70.0,
		"size": Vector3(1.6, 1.2, 0.2), "color": Color(0.34, 0.40, 0.42), "blocks": true},
	"floor": {"name": "木地板", "cost": {"wood": 3}, "hp": 100.0,
		"size": Vector3(2.0, 0.2, 2.0), "color": Color(0.32, 0.26, 0.19), "blocks": false},
	"roof": {"name": "屋顶", "cost": {"wood": 4}, "hp": 100.0,
		"size": Vector3(2.0, 0.22, 2.0), "color": Color(0.28, 0.25, 0.22), "blocks": false},
	"barricade": {"name": "木路障", "cost": {"wood": 5}, "hp": 150.0,
		"size": Vector3(2.2, 1.2, 0.4), "color": Color(0.40, 0.30, 0.18), "blocks": true},
	"spike": {"name": "尖刺陷阱", "cost": {"wood": 2, "scrap": 2}, "hp": 60.0,
		"size": Vector3(1.6, 0.3, 1.6), "color": Color(0.48, 0.42, 0.30), "blocks": false},
	"storage": {"name": "储物箱", "cost": {"wood": 6, "scrap": 2}, "hp": 130.0,
		"size": Vector3(1.4, 0.9, 1.0), "color": Color(0.38, 0.31, 0.22), "blocks": true},
	"garage": {"name": "车库拼装台", "cost": {"wood": 10, "scrap": 8}, "hp": 200.0,
		"size": Vector3(3.0, 0.5, 2.0), "color": Color(0.30, 0.32, 0.33), "blocks": false},
}
const PIECE_IDS: Array[String] = [
	"wall", "door", "window", "floor", "roof",
	"barricade", "spike", "storage", "garage",
]
const GRID := 2.0
const MAX_BUILD_DIST := 12.0

var selected_type := "wall"
var rotation_step := 0
var placed: Array[Dictionary] = []
var _next_id := 1

func _ready() -> void:
	pass

func piece_name(type: String) -> String:
	var def: Dictionary = PIECES.get(type, {})
	return String(def.get("name", type))

func select_type(type: String) -> bool:
	if not PIECES.has(type):
		return false
	selected_type = type
	selection_changed.emit()
	return true

func select_next() -> String:
	var idx := PIECE_IDS.find(selected_type)
	selected_type = PIECE_IDS[(idx + 1) % PIECE_IDS.size()]
	selection_changed.emit()
	return selected_type

func rotate() -> void:
	rotation_step = (rotation_step + 1) % 4
	selection_changed.emit()

func cost_text(type: String) -> String:
	var def: Dictionary = PIECES.get(type, {})
	var cost: Dictionary = def.get("cost", {})
	var parts: Array[String] = []
	for id in cost.keys():
		parts.append("%s x%d" % [ItemDB.item_name(id), int(cost[id])])
	return " + ".join(parts)

func can_afford(type: String) -> bool:
	var def: Dictionary = PIECES.get(type, {})
	var cost: Dictionary = def.get("cost", {})
	for id in cost.keys():
		if not Inventory.has(id, int(cost[id])):
			return false
	return true

## 网格吸附：把世界坐标吸附到 GRID 整数倍（y 保持地面高度）。
func snap(pos: Vector3) -> Vector3:
	return Vector3(
		roundf(pos.x / GRID) * GRID,
		0.0,
		roundf(pos.z / GRID) * GRID
	)

func has_at(cell: Vector3) -> bool:
	for entry in placed:
		var p: Vector3 = _vec(entry["pos"])
		if p.distance_to(cell) < 0.5:
			return true
	return false

## 放置部件：扣材料、生成场景节点、记录数据。返回给玩家的消息。
func place(type: String, cell: Vector3, rot: int) -> String:
	if not PIECES.has(type):
		return "无效的建筑部件。"
	if has_at(cell):
		return "这个位置已有建筑。"
	if not can_afford(type):
		return "材料不足：需要 %s。" % cost_text(type)
	var def: Dictionary = PIECES[type]
	var cost: Dictionary = def["cost"]
	for id in cost.keys():
		var need := int(cost[id])
		# 遗物「旧农夫手套」：木材消耗 -1（最低 1）
		if String(id) == "wood" and PerkManager.has_perk("old_gloves"):
			need = maxi(1, need - 1)
		Inventory.remove(id, need)
	var entry := {
		"id": _next_id,
		"type": type,
		"pos": [cell.x, cell.y, cell.z],
		"rot": rot % 4,
		"hp": float(def["hp"]),
		"max_hp": float(def["hp"]),
	}
	_next_id += 1
	placed.append(entry)
	spawn_piece(entry)
	buildings_changed.emit()
	return "已建造：%s" % String(def["name"])

## 拆除：返还一半材料（向下取整），移除节点。
func dismantle(cell: Vector3) -> String:
	var idx := -1
	for i in range(placed.size()):
		var p: Vector3 = _vec(placed[i]["pos"])
		if p.distance_to(cell) < 0.6:
			idx = i
			break
	if idx < 0:
		return "附近没有可拆除的建筑。"
	var entry: Dictionary = placed[idx]
	var def: Dictionary = PIECES[String(entry["type"])]
	var cost: Dictionary = def["cost"]
	var returned: Array[String] = []
	for id in cost.keys():
		var half := int(cost[id]) / 2
		if half > 0:
			Inventory.add(id, half)
			returned.append("%s x%d" % [ItemDB.item_name(id), half])
	_remove_node(int(entry["id"]))
	placed.remove_at(idx)
	AudioKit.play_at("build_hit", _vec(entry["pos"]) + Vector3(0, 0.8, 0), -6.0, 0.8)
	FXKit.dust_puff(_vec(entry["pos"]) + Vector3(0, 0.3, 0), Color(0.40, 0.33, 0.25, 0.5), 1.3)
	buildings_changed.emit()
	return "已拆除，返还：%s" % ("、".join(returned) if not returned.is_empty() else "无")

## 修复：消耗木材按比例恢复耐久。
func repair(cell: Vector3) -> String:
	var entry := _nearest_entry(cell)
	if entry.is_empty():
		return "附近没有建筑。"
	var hp := float(entry["hp"])
	var max_hp := float(entry["max_hp"])
	if hp >= max_hp:
		return "这座建筑完好，无需修复。"
	if not Inventory.has("wood", 2):
		return "修复需要木材 x2。"
	Inventory.remove("wood", 2)
	entry["hp"] = minf(max_hp, hp + max_hp * 0.5)
	_update_node(int(entry["id"]))
	buildings_changed.emit()
	return "已修复：%s（耐久 %.0f/%.0f）" % [piece_name(String(entry["type"])), float(entry["hp"]), max_hp]

## 建筑受伤：返回是否摧毁。丧尸攻击调用。
func damage_piece(node_id: int, amount: float) -> bool:
	for entry in placed:
		if int(entry["id"]) != node_id:
			continue
		entry["hp"] = maxf(0.0, float(entry["hp"]) - amount)
		_update_node(node_id)
		if float(entry["hp"]) <= 0.0:
			_remove_node(node_id)
			placed.erase(entry)
			buildings_changed.emit()
			return true
		buildings_changed.emit()
		return false
	return false

## 储物箱内容：piece_id -> {item_id: count}
var box_contents: Dictionary = {}

func get_box_items(piece_id: int) -> Dictionary:
	var raw: Dictionary = box_contents.get(piece_id, {})
	return raw.duplicate(true)

func set_box_items(piece_id: int, items: Dictionary) -> void:
	box_contents[piece_id] = items.duplicate(true)
	buildings_changed.emit()

func _nearest_entry(cell: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_dist := 1.0
	for entry in placed:
		var d := _vec(entry["pos"]).distance_to(cell)
		if d < best_dist:
			best_dist = d
			best = entry
	return best

func _vec(arr: Array) -> Vector3:
	if arr.size() < 3:
		return Vector3.ZERO
	return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))

## —— 车库拼装台：六槽装配 ——
const VEHICLE_SLOTS: Array[String] = ["body", "chassis", "engine", "wheel", "tank", "battery"]
var vehicle_installed: Dictionary = {}  # slot -> item_id

func install_part(slot: String) -> String:
	if not VEHICLE_SLOTS.has(slot):
		return "无效槽位。"
	if vehicle_installed.has(slot):
		return "该槽位已安装零件。"
	var part_id: String = String(ItemDB.SLOT_IDS.get(slot, ""))
	if part_id.is_empty() or not Inventory.has(part_id):
		return "背包缺少 %s。" % ItemDB.SLOT_NAMES.get(slot, slot)
	Inventory.remove(part_id, 1)
	vehicle_installed[slot] = part_id
	buildings_changed.emit()
	return "已安装 %s。" % ItemDB.item_name(part_id)

func uninstall_part(slot: String) -> String:
	if not vehicle_installed.has(slot):
		return "该槽位为空。"
	var part_id: String = String(vehicle_installed[slot])
	vehicle_installed.erase(slot)
	Inventory.add(part_id, 1)
	buildings_changed.emit()
	return "已卸下 %s。" % ItemDB.item_name(part_id)

func vehicle_progress() -> int:
	return vehicle_installed.size()

func vehicle_ready() -> bool:
	return vehicle_installed.size() == VEHICLE_SLOTS.size()

func vehicle_status() -> String:
	var parts: Array[String] = []
	for slot in VEHICLE_SLOTS:
		var name: String = String(ItemDB.SLOT_NAMES.get(slot, slot))
		parts.append("%s:%s" % [name, "✔" if vehicle_installed.has(slot) else "空"])
	return " | ".join(parts)

## —— 存档 ——
func to_dict() -> Dictionary:
	var entries: Array = []
	for e in placed:
		entries.append(e.duplicate(true))
	return {
		"placed": entries, "next_id": _next_id,
		"selected_type": selected_type, "rotation": rotation_step,
		"vehicle_installed": vehicle_installed.duplicate(true),
		"box_contents": box_contents.duplicate(true),
	}

func from_dict(data: Dictionary) -> void:
	_clear_nodes()
	placed.clear()
	var saved: Array = data.get("placed", [])
	for e in saved:
		if e is Dictionary:
			var entry := (e as Dictionary).duplicate(true)
			placed.append(entry)
			spawn_piece(entry, true)
	_next_id = maxi(1, int(data.get("next_id", 1)))
	selected_type = String(data.get("selected_type", "wall"))
	if not PIECES.has(selected_type):
		selected_type = "wall"
	rotation_step = int(data.get("rotation", 0)) % 4
	var inst: Dictionary = data.get("vehicle_installed", {})
	vehicle_installed = inst.duplicate(true)
	var boxes: Dictionary = data.get("box_contents", {})
	box_contents = boxes.duplicate(true)
	buildings_changed.emit()

## —— 场景节点管理 ——
func spawn_piece(entry: Dictionary, silent: bool = false) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var type: String = String(entry["type"])
	var def: Dictionary = PIECES.get(type, {})
	if def.is_empty():
		return
	var node := StaticBody3D.new()
	node.name = "Building_%d" % int(entry["id"])
	node.set_script(preload("res://scripts/build_piece.gd"))
	node.piece_id = int(entry["id"])
	node.piece_type = type
	node.set("hp", float(entry["hp"]))
	node.set("max_hp", float(entry["max_hp"]))
	node.set("silent", silent)
	scene.add_child(node)
	var cell := _vec(entry["pos"])
	node.global_position = cell
	node.rotation_degrees.y = float(int(entry["rot"]) * 90)
	node.call("build_visuals")

func _update_node(piece_id: int) -> void:
	var node := _find_node(piece_id)
	if node != null and node.has_method("refresh_visual"):
		node.call("refresh_visual")

func _remove_node(piece_id: int) -> void:
	var node := _find_node(piece_id)
	if node != null:
		node.queue_free()

func _find_node(piece_id: int) -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	for child in scene.get_children():
		if child.name == "Building_%d" % piece_id:
			return child
	return null

func _clear_nodes() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for child in scene.get_children():
		if String(child.name).begins_with("Building_"):
			child.queue_free()
