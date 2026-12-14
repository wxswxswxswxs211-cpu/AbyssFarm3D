extends Node

## 农场系统（autoload）。对应第 3 周 D15—D20：
## 12 块耕地、六种作物、生长阶段、浇水、收获、农具与料理。
## 地块状态由本单例维护，场景中的 farm_plot 节点负责渲染与交互入口。

signal plots_changed
signal crop_selected

const PLOT_COUNT := 12

## 作物定义：key 为作物 id；seed/tool 物品 id 见 ItemDB；days 为成熟所需有效生长日。
const CROPS := {
	"pea": {"name": "豌豆", "seed": "seed_pea", "yield": "crop_pea", "days": 1,
		"color": Color(0.45, 0.62, 0.30), "desc": "1 天成熟，基础口粮与料理材料。"},
	"potato": {"name": "土豆", "seed": "seed_potato", "yield": "crop_potato", "days": 2,
		"color": Color(0.58, 0.46, 0.30), "desc": "2 天成熟，耐饥的块茎。"},
	"tomato": {"name": "番茄", "seed": "seed_tomato", "yield": "crop_tomato", "days": 2,
		"color": Color(0.68, 0.28, 0.22), "desc": "2 天成熟，可恢复生命。"},
	"sunflower": {"name": "向日葵", "seed": "seed_sunflower", "yield": "crop_sunflower", "days": 3,
		"color": Color(0.85, 0.72, 0.22), "desc": "3 天成熟，高价值油料作物。"},
	"pumpkin": {"name": "南瓜", "seed": "seed_pumpkin", "yield": "crop_pumpkin", "days": 4,
		"color": Color(0.75, 0.42, 0.16), "desc": "4 天成熟，产量高。"},
	"moonmushroom": {"name": "月光菇", "seed": "seed_moonmushroom", "yield": "crop_moonmushroom", "days": 3,
		"color": Color(0.55, 0.62, 0.82), "desc": "3 天成熟，末日变异菌类。"},
}
const CROP_IDS: Array[String] = ["pea", "potato", "tomato", "sunflower", "pumpkin", "moonmushroom"]

## 地块状态：wild 荒地 / tilled 已耕 / growing 生长中 / ready 成熟
var plots: Array[Dictionary] = []
var selected_crop := "pea"

func _ready() -> void:
	_init_plots()

func _init_plots() -> void:
	plots.clear()
	for i in range(PLOT_COUNT):
		plots.append({"state": "wild", "crop": "", "growth": 0, "watered": false})

func crop_name(id: String) -> String:
	var def: Dictionary = CROPS.get(id, {})
	return String(def.get("name", id))

func crop_color(id: String) -> Color:
	var def: Dictionary = CROPS.get(id, {})
	return def.get("color", Color(0.4, 0.5, 0.3))

func select_next_crop() -> String:
	var idx := CROP_IDS.find(selected_crop)
	selected_crop = CROP_IDS[(idx + 1) % CROP_IDS.size()]
	crop_selected.emit()
	return selected_crop

func select_crop(id: String) -> bool:
	if not CROPS.has(id):
		return false
	selected_crop = id
	crop_selected.emit()
	return true

func get_plot(index: int) -> Dictionary:
	if index < 0 or index >= plots.size():
		return {}
	return plots[index]

## 地块交互入口，返回给玩家的消息。农具需求：锄头开垦、镰刀收获；水壶浇水（可省略，但加速）。
func interact_plot(index: int) -> String:
	if index < 0 or index >= plots.size():
		return ""
	var plot: Dictionary = plots[index]
	var state: String = String(plot["state"])
	match state:
		"wild":
			if not Inventory.has("hoe"):
				return "需要锄头才能开垦荒地（制作或搜刮获得）。"
			plot["state"] = "tilled"
			plots_changed.emit()
			return "已开垦一块耕地。"
		"tilled":
			var seed_id: String = String(CROPS[selected_crop]["seed"])
			if not Inventory.has(seed_id):
				return "背包里没有%s种子（当前选择：%s，Z 键切换）。" % [crop_name(selected_crop), crop_name(selected_crop)]
			# 遗物「双生种子」：概率不消耗种子（组合「永续」提升到 70%）
			var keep_chance := 0.35
			if PerkManager.combo_active("sustainable"):
				keep_chance = 0.7
			var keep_seed := PerkManager.has_perk("twin_seed") and randf() < keep_chance
			if not keep_seed:
				Inventory.remove(seed_id, 1)
			plot["state"] = "growing"
			plot["crop"] = selected_crop
			plot["growth"] = 0
			plot["watered"] = false
			plots_changed.emit()
			var keep_note := "（双生种子：未消耗种子）" if keep_seed else ""
			return "播下%s，等待生长。%s" % [crop_name(selected_crop), keep_note]
		"growing":
			if bool(plot["watered"]):
				return "这块地今天已经浇过水了。"
			if not Inventory.has("watering_can"):
				return "需要水壶浇水（雨水天气会自动浇灌）。"
			plot["watered"] = true
			plots_changed.emit()
			return "已浇水，生长速度提升。"
		"ready":
			if not Inventory.has("sickle"):
				return "需要镰刀才能收获。"
			var crop: String = String(plot["crop"])
			var out_id: String = String(CROPS[crop]["yield"])
			var amount := 1 + (1 if bool(plot["watered"]) else 0)
			# 遗物「巨型肥料」与组合「丰收」提升产量
			if PerkManager.has_perk("giant_fertilizer"):
				amount += 1
			if PerkManager.combo_active("harvest"):
				amount += 1
			var got := Inventory.add(out_id, amount)
			# 收获有概率返还种子，维持种植循环
			var seed_id: String = String(CROPS[crop]["seed"])
			var seed_back := 1 + (1 if randf() < 0.35 else 0)
			Inventory.add(seed_id, seed_back)
			plot["state"] = "tilled"
			plot["crop"] = ""
			plot["growth"] = 0
			plot["watered"] = false
			plots_changed.emit()
			return "收获%s x%d，返还%s种子 x%d。" % [
				ItemDB.item_name(out_id), got, crop_name(crop), seed_back
			]
	return ""

## 睡眠推进一天：生长中的作物 +1 天，浇水 +1 天（即浇过水相当于 2 天进度）。
func advance_day(raining: bool) -> String:
	var matured := 0
	var watered_count := 0
	for i in range(plots.size()):
		var plot: Dictionary = plots[i]
		if String(plot["state"]) != "growing":
			continue
		var crop: String = String(plot["crop"])
		var need := int(CROPS[crop]["days"])
		var was_watered := bool(plot["watered"]) or raining or PerkManager.has_perk("auto_sprinkler")
		var gain := 2 if was_watered else 1
		# 遗物「肥沃土壤」：每天额外 +1 生长进度
		if PerkManager.has_perk("fertile_soil"):
			gain += 1
		plot["growth"] = int(plot["growth"]) + gain
		if was_watered:
			watered_count += 1
		plot["watered"] = false
		if int(plot["growth"]) >= need:
			plot["state"] = "ready"
			matured += 1
	plots_changed.emit()
	var rain_note := "（雨水已自动浇灌）" if raining else ""
	return "作物生长推进：%d 块成熟，%d 块得到浇灌%s。" % [matured, watered_count, rain_note]

func ready_count() -> int:
	var n := 0
	for plot in plots:
		if String(plot["state"]) == "ready":
			n += 1
	return n

func to_dict() -> Dictionary:
	var out: Array = []
	for plot in plots:
		out.append(plot.duplicate(true))
	return {"plots": out, "selected_crop": selected_crop}

func from_dict(data: Dictionary) -> void:
	var saved: Array = data.get("plots", [])
	_init_plots()
	for i in range(mini(saved.size(), PLOT_COUNT)):
		if saved[i] is Dictionary:
			plots[i] = (saved[i] as Dictionary).duplicate(true)
	selected_crop = String(data.get("selected_crop", "pea"))
	if not CROPS.has(selected_crop):
		selected_crop = "pea"
	plots_changed.emit()
	crop_selected.emit()
