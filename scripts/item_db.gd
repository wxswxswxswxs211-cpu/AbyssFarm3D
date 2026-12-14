extends Node

## 物品数据库（数据驱动）。对应 D10 物资表、D12 零件识别、车辆零件槽位。
## 以稳定唯一编号关联，新增同类型内容时复用既有逻辑。

const CATEGORY_FOOD := "food"
const CATEGORY_WATER := "water"
const CATEGORY_MEDICAL := "medical"
const CATEGORY_MATERIAL := "material"
const CATEGORY_AMMO := "ammo"
const CATEGORY_WEAPON := "weapon"
const CATEGORY_PART := "part"
const CATEGORY_SEED := "seed"
const CATEGORY_CROP := "crop"
const CATEGORY_TOOL := "tool"

## 车辆零件槽位（对应计划 6 类：车身/底盘/发动机/车轮/油箱/电池）
const VEHICLE_SLOTS: Array[String] = ["body", "chassis", "engine", "wheel", "tank", "battery"]
const SLOT_NAMES := {
	"body": "车身", "chassis": "底盘", "engine": "发动机",
	"wheel": "车轮", "tank": "油箱", "battery": "电池",
}
const SLOT_IDS := {
	"body": "part_body", "chassis": "part_chassis", "engine": "part_engine",
	"wheel": "part_wheel", "tank": "part_tank", "battery": "part_battery",
}

## 品质系数：破损/磨损/完好
const QUALITY_NAMES := {0: "破损", 1: "磨损", 2: "完好"}
const QUALITY_MULT := [0.55, 0.8, 1.0]

## 物品定义。effect 字段供 Survival / Inventory 使用。
const ITEMS := {
	"food_ration": {
		"name": "压缩口粮", "category": CATEGORY_FOOD, "weight": 0.4, "stack": 10,
		"desc": "恢复 30 点饥饿。", "effect": {"hunger": 30.0},
	},
	"food_canned": {
		"name": "罐头", "category": CATEGORY_FOOD, "weight": 0.6, "stack": 8,
		"desc": "恢复 45 点饥饿，略微补水。", "effect": {"hunger": 45.0, "thirst": 6.0},
	},
	"water_bottle": {
		"name": "瓶装水", "category": CATEGORY_WATER, "weight": 0.5, "stack": 8,
		"desc": "恢复 40 点口渴。", "effect": {"thirst": 40.0},
	},
	"bandage": {
		"name": "绷带", "category": CATEGORY_MEDICAL, "weight": 0.15, "stack": 20,
		"desc": "恢复 25 点生命并止血。", "effect": {"health": 25.0, "stop_bleed": true},
	},
	"painkiller": {
		"name": "止痛药", "category": CATEGORY_MEDICAL, "weight": 0.1, "stack": 10,
		"desc": "恢复 15 点生命，降低疲劳 20。", "effect": {"health": 15.0, "fatigue": 20.0},
	},
	"ammo_pistol": {
		"name": "手枪弹", "category": CATEGORY_AMMO, "weight": 0.03, "stack": 120,
		"desc": "补充 24 发手枪弹药。", "effect": {"ammo": 24},
	},
	"scrap": {
		"name": "废金属", "category": CATEGORY_MATERIAL, "weight": 0.5, "stack": 40,
		"desc": "制作弹药与近战武器的材料。",
	},
	"cloth": {
		"name": "布料", "category": CATEGORY_MATERIAL, "weight": 0.2, "stack": 40,
		"desc": "制作绷带的材料。",
	},
	"wood": {
		"name": "木材", "category": CATEGORY_MATERIAL, "weight": 0.8, "stack": 40,
		"desc": "建造墙体、地板、防御工事的基础材料。",
	},
	"melee_pipe": {
		"name": "铁管", "category": CATEGORY_WEAPON, "weight": 1.2, "stack": 1,
		"desc": "简易近战武器，伤害 18。", "damage": 18.0,
	},
	# —— 第 3 周：六种种子 ——
	"seed_pea": {"name": "豌豆种子", "category": CATEGORY_SEED, "weight": 0.05, "stack": 40, "desc": "1 天成熟的基础作物种子。"},
	"seed_potato": {"name": "土豆种子", "category": CATEGORY_SEED, "weight": 0.08, "stack": 30, "desc": "2 天成熟的块茎种子。"},
	"seed_tomato": {"name": "番茄种子", "category": CATEGORY_SEED, "weight": 0.05, "stack": 40, "desc": "2 天成熟的番茄种子。"},
	"seed_sunflower": {"name": "向日葵种子", "category": CATEGORY_SEED, "weight": 0.05, "stack": 40, "desc": "3 天成熟的油料作物种子。"},
	"seed_pumpkin": {"name": "南瓜种子", "category": CATEGORY_SEED, "weight": 0.08, "stack": 30, "desc": "4 天成熟的高产作物种子。"},
	"seed_moonmushroom": {"name": "月光菇孢子", "category": CATEGORY_SEED, "weight": 0.03, "stack": 40, "desc": "3 天成熟的变异菌类孢子。"},
	# —— 六种作物产物（料理材料）——
	"crop_pea": {"name": "豌豆", "category": CATEGORY_CROP, "weight": 0.2, "stack": 40, "desc": "可制作豌豆浓汤。"},
	"crop_potato": {"name": "土豆", "category": CATEGORY_CROP, "weight": 0.4, "stack": 30, "desc": "可制作烤土豆。"},
	"crop_tomato": {"name": "番茄", "category": CATEGORY_CROP, "weight": 0.25, "stack": 40, "desc": "可制作番茄汤。"},
	"crop_sunflower": {"name": "向日葵籽", "category": CATEGORY_CROP, "weight": 0.15, "stack": 40, "desc": "可交易的高价值作物。"},
	"crop_pumpkin": {"name": "南瓜", "category": CATEGORY_CROP, "weight": 1.5, "stack": 15, "desc": "可制作南瓜派。"},
	"crop_moonmushroom": {"name": "月光菇", "category": CATEGORY_CROP, "weight": 0.15, "stack": 40, "desc": "可制作月光菇炖菜。"},
	# —— 三种农具（耐久工具，不消耗）——
	"hoe": {"name": "锄头", "category": CATEGORY_TOOL, "weight": 1.4, "stack": 1, "desc": "开垦荒地为耕地。"},
	"watering_can": {"name": "水壶", "category": CATEGORY_TOOL, "weight": 1.0, "stack": 1, "desc": "为耕地浇水，加速生长。"},
	"sickle": {"name": "镰刀", "category": CATEGORY_TOOL, "weight": 0.8, "stack": 1, "desc": "收割成熟作物。"},
	# —— 五种料理（独立效果）——
	"dish_pea_soup": {"name": "豌豆浓汤", "category": CATEGORY_FOOD, "weight": 0.5, "stack": 5,
		"desc": "恢复 35 饥饿，短时间内提升射速。", "effect": {"hunger": 35.0, "buff_fire_rate": 20.0}},
	"dish_baked_potato": {"name": "烤土豆", "category": CATEGORY_FOOD, "weight": 0.5, "stack": 5,
		"desc": "恢复 45 饥饿，获得临时护盾 30。", "effect": {"hunger": 45.0, "shield": 30.0}},
	"dish_tomato_soup": {"name": "番茄汤", "category": CATEGORY_FOOD, "weight": 0.5, "stack": 5,
		"desc": "恢复 25 饥饿与 30 生命。", "effect": {"hunger": 25.0, "health": 30.0}},
	"dish_pumpkin_pie": {"name": "南瓜派", "category": CATEGORY_FOOD, "weight": 0.6, "stack": 5,
		"desc": "恢复 40 饥饿，提升生命上限 15。", "effect": {"hunger": 40.0, "max_health": 15.0}},
	"dish_moon_stew": {"name": "月光菇炖菜", "category": CATEGORY_FOOD, "weight": 0.5, "stack": 5,
		"desc": "恢复 30 饥饿，30 秒内持续恢复生命。", "effect": {"hunger": 30.0, "buff_regen": 30.0}},
	"part_body": {"name": "车身", "category": CATEGORY_PART, "weight": 12.0, "stack": 2, "slot": "body", "desc": "车辆车身零件。"},
	"part_chassis": {"name": "底盘", "category": CATEGORY_PART, "weight": 10.0, "stack": 2, "slot": "chassis", "desc": "车辆底盘零件。"},
	"part_engine": {"name": "发动机", "category": CATEGORY_PART, "weight": 8.0, "stack": 2, "slot": "engine", "desc": "车辆发动机零件。"},
	"part_wheel": {"name": "车轮", "category": CATEGORY_PART, "weight": 4.0, "stack": 4, "slot": "wheel", "desc": "车辆车轮零件。"},
	"part_tank": {"name": "油箱", "category": CATEGORY_PART, "weight": 3.0, "stack": 2, "slot": "tank", "desc": "车辆油箱零件。"},
	"part_battery": {"name": "电池", "category": CATEGORY_PART, "weight": 3.5, "stack": 2, "slot": "battery", "desc": "车辆电池零件。"},
	# —— 第 5 周：车辆补给 ——
	"fuel_can": {"name": "汽油桶", "category": CATEGORY_MATERIAL, "weight": 2.0, "stack": 5,
		"desc": "为车辆补充 20 升燃油。"},
	"oil_can": {"name": "机油", "category": CATEGORY_MATERIAL, "weight": 1.0, "stack": 5,
		"desc": "为发动机补充机油。"},
	"coolant": {"name": "冷却液", "category": CATEGORY_MATERIAL, "weight": 1.0, "stack": 5,
		"desc": "为发动机补充冷却液，防止过热抛锚。"},
}

## 制作配方：产物 id 与材料需求。对应 D12。
const RECIPES := {
	"bandage": {"out": 1, "cost": {"cloth": 2}},
	"ammo_pistol": {"out": 24, "cost": {"scrap": 3}},
	"melee_pipe": {"out": 1, "cost": {"scrap": 4}},
	# 第 3 周：农具（废金属 + 布料 / 木材替代物）
	"hoe": {"out": 1, "cost": {"scrap": 2, "cloth": 1}},
	"watering_can": {"out": 1, "cost": {"scrap": 2, "cloth": 1}},
	"sickle": {"out": 1, "cost": {"scrap": 3}},
	# 第 3 周：五种料理
	"dish_pea_soup": {"out": 1, "cost": {"crop_pea": 2, "water_bottle": 1}},
	"dish_baked_potato": {"out": 1, "cost": {"crop_potato": 2}},
	"dish_tomato_soup": {"out": 1, "cost": {"crop_tomato": 2, "water_bottle": 1}},
	"dish_pumpkin_pie": {"out": 1, "cost": {"crop_pumpkin": 1, "crop_pea": 1}},
	"dish_moon_stew": {"out": 1, "cost": {"crop_moonmushroom": 2, "water_bottle": 1}},
}

func get_def(id: String) -> Dictionary:
	var def: Dictionary = ITEMS.get(id, {})
	return def

func item_name(id: String) -> String:
	var def: Dictionary = ITEMS.get(id, {})
	return String(def.get("name", id))

func get_weight(id: String) -> float:
	var def: Dictionary = ITEMS.get(id, {})
	return float(def.get("weight", 0.0))

func get_stack(id: String) -> int:
	var def: Dictionary = ITEMS.get(id, {})
	return int(def.get("stack", 20))

func get_effect(id: String) -> Dictionary:
	var def: Dictionary = ITEMS.get(id, {})
	var effect: Dictionary = def.get("effect", {})
	return effect

func is_part(id: String) -> bool:
	var def: Dictionary = ITEMS.get(id, {})
	return String(def.get("category", "")) == CATEGORY_PART

func slot_of(id: String) -> String:
	var def: Dictionary = ITEMS.get(id, {})
	return String(def.get("slot", ""))

func _ready() -> void:
	pass
