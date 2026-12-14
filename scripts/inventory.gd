extends Node

## 背包系统（autoload）。对应 D11 负重/堆叠/快捷栏/丢弃。
## 数据为 item_id -> 数量；车辆零件额外用 part_quality 字典记录品质等级。

signal inventory_changed

const BASE_CAPACITY := 30.0
var items: Dictionary = {}
var part_quality: Dictionary = {}  # item_id -> 品质索引 0/1/2
var capacity := BASE_CAPACITY
var selected_slot := 0
const QUICK_SLOTS: Array[String] = ["food_ration", "water_bottle", "bandage", "ammo_pistol", "painkiller"]

func _ready() -> void:
	pass

func clear() -> void:
	items.clear()
	part_quality.clear()
	inventory_changed.emit()

func add(id: String, count: int = 1, quality: int = -1) -> int:
	if count <= 0 or not ItemDB.ITEMS.has(id):
		return 0
	var stack := ItemDB.get_stack(id)
	var added := 0
	while count > 0:
		var current := int(items.get(id, 0))
		if current >= stack:
			break
		var room := stack - current
		var take := mini(room, count)
		items[id] = current + take
		count -= take
		added += take
	if added > 0:
		if ItemDB.is_part(id) and quality < 0:
			quality = 1
		if ItemDB.is_part(id) and not part_quality.has(id):
			part_quality[id] = clampi(quality, 0, 2)
		inventory_changed.emit()
	return added

func remove(id: String, count: int = 1) -> int:
	if not items.has(id):
		return 0
	var have := int(items[id])
	var take := mini(have, count)
	have -= take
	if have <= 0:
		items.erase(id)
		part_quality.erase(id)
	else:
		items[id] = have
	if take > 0:
		inventory_changed.emit()
	return take

func has(id: String, count: int = 1) -> bool:
	return int(items.get(id, 0)) >= count

func count(id: String) -> int:
	return int(items.get(id, 0))

func total_weight() -> float:
	var total := 0.0
	for id in items.keys():
		total += ItemDB.get_weight(id) * int(items[id])
	return total

func load_ratio() -> float:
	return total_weight() / capacity

## 负重系数：0 负载为 1.0，满载约 0.55，超载继续下降但有下限。
func speed_multiplier() -> float:
	var ratio := load_ratio()
	return clampf(1.0 - ratio * 0.45, 0.4, 1.0)

func get_quality(id: String) -> int:
	return int(part_quality.get(id, 1))

func quality_label(id: String) -> String:
	if not ItemDB.is_part(id):
		return ""
	return ItemDB.QUALITY_NAMES.get(get_quality(id), "磨损")

func display_name(id: String) -> String:
	if ItemDB.is_part(id):
		return "%s（%s）" % [ItemDB.item_name(id), quality_label(id)]
	return ItemDB.item_name(id)

func quick_item(slot: int) -> String:
	if slot < 0 or slot >= QUICK_SLOTS.size():
		return ""
	return QUICK_SLOTS[slot]

## 使用物品，返回效果字典；材料/武器类不可直接使用。
func use(id: String) -> Dictionary:
	if not has(id):
		return {}
	var effect := ItemDB.get_effect(id)
	if effect.is_empty():
		return {}
	remove(id, 1)
	return effect

func drop(id: String, count: int = 1) -> int:
	return remove(id, count)

func can_craft(recipe_id: String) -> bool:
	if not ItemDB.RECIPES.has(recipe_id):
		return false
	var cost: Dictionary = ItemDB.RECIPES[recipe_id]["cost"]
	for id in cost.keys():
		if not has(id, int(cost[id])):
			return false
	return true

func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe: Dictionary = ItemDB.RECIPES[recipe_id]
	var cost: Dictionary = recipe["cost"]
	for id in cost.keys():
		remove(id, int(cost[id]))
	var quality := -1
	if ItemDB.is_part(recipe_id):
		quality = get_quality(recipe_id)
	add(recipe_id, int(recipe["out"]), quality)
	return true

func to_dict() -> Dictionary:
	return {
		"items": items.duplicate(true),
		"part_quality": part_quality.duplicate(true),
		"selected_slot": selected_slot,
	}

func from_dict(data: Dictionary) -> void:
	items = data.get("items", {}).duplicate(true)
	part_quality = data.get("part_quality", {}).duplicate(true)
	selected_slot = int(data.get("selected_slot", 0))
	inventory_changed.emit()
