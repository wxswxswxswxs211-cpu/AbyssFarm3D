extends Node

## 遗物/道具系统（autoload，第 5 周 D34）。
## 12 件以撒式增益 + 4 组组合效果；关卡结算时三选一。效果直接挂接在既有系统上，无需额外状态。

signal perks_changed

const PERKS := {
	"fertile_soil": {"name": "肥沃土壤", "desc": "作物每天额外 +1 生长进度。"},
	"auto_sprinkler": {"name": "自动洒水器", "desc": "每天自动为所有耕地浇灌。"},
	"giant_fertilizer": {"name": "巨型肥料", "desc": "每次收获产量 +1。"},
	"twin_seed": {"name": "双生种子", "desc": "播种时 35% 概率不消耗种子。"},
	"lucky_seed": {"name": "幸运种子", "desc": "每次搜刮额外多产出一件物资。"},
	"greedy_eye": {"name": "贪婪眼球", "desc": "击杀丧尸额外掉落 3 发弹药。"},
	"coward_heart": {"name": "胆小的心脏", "desc": "生命低于 35% 时移动速度 +25%。"},
	"old_gloves": {"name": "旧农夫手套", "desc": "建造部件木材消耗 -1（最低 1）。"},
	"frost_dew": {"name": "冰霜露水", "desc": "所有丧尸移动速度 -20%。"},
	"thunder_core": {"name": "雷电果核", "desc": "射击命中后 20% 概率触发连锁闪电。"},
	"blood_root": {"name": "吸血根须", "desc": "每次击杀恢复 5 点生命。"},
	"restless_egg": {"name": "不安分的鸡蛋", "desc": "同伴伤害 +60%，射击间隔缩短。"},
}
const PERK_IDS: Array[String] = [
	"fertile_soil", "auto_sprinkler", "giant_fertilizer", "twin_seed",
	"lucky_seed", "greedy_eye", "coward_heart", "old_gloves",
	"frost_dew", "thunder_core", "blood_root", "restless_egg",
]

const COMBOS := [
	{"id": "harvest", "name": "丰收", "needs": ["fertile_soil", "giant_fertilizer"],
		"desc": "收获产量再 +1。"},
	{"id": "sustainable", "name": "永续", "needs": ["auto_sprinkler", "twin_seed"],
		"desc": "播种不消耗种子的概率提升到 70%。"},
	{"id": "storm", "name": "风暴", "needs": ["frost_dew", "thunder_core"],
		"desc": "连锁闪电概率提升到 35%，伤害 +50%。"},
	{"id": "predator", "name": "掠食者", "needs": ["greedy_eye", "blood_root"],
		"desc": "击杀回血提升到 8 点。"},
]

var owned: Array[String] = []

func _ready() -> void:
	pass

func has_perk(id: String) -> bool:
	return owned.has(id)

func add_perk(id: String) -> bool:
	if not PERKS.has(id) or owned.has(id):
		return false
	owned.append(id)
	perks_changed.emit()
	return true

func clear() -> void:
	owned.clear()
	perks_changed.emit()

## 从尚未获得的遗物中随机抽 count 个（不足则返回全部剩余）。
func roll_choices(count: int = 3) -> Array[String]:
	var pool: Array[String] = []
	for id in PERK_IDS:
		if not owned.has(id):
			pool.append(id)
	pool.shuffle()
	var out: Array[String] = []
	for i in range(mini(count, pool.size())):
		out.append(pool[i])
	return out

func combo_active(combo_id: String) -> bool:
	for combo in COMBOS:
		if String(combo["id"]) != combo_id:
			continue
		var needs: Array = combo["needs"]
		var all := true
		for need in needs:
			if not owned.has(String(need)):
				all = false
				break
		return all
	return false

func active_combos() -> Array[String]:
	var out: Array[String] = []
	for combo in COMBOS:
		if combo_active(String(combo["id"])):
			out.append(String(combo["name"]))
	return out

func perk_name(id: String) -> String:
	var def: Dictionary = PERKS.get(id, {})
	return String(def.get("name", id))

func list_text() -> String:
	if owned.is_empty():
		return "无"
	var names: Array[String] = []
	for id in owned:
		names.append(perk_name(id))
	var text := "、".join(names)
	var combos := active_combos()
	if not combos.is_empty():
		text += "（组合：" + "、".join(combos) + "）"
	return text

func to_dict() -> Dictionary:
	return {"owned": owned.duplicate()}

func from_dict(data: Dictionary) -> void:
	owned.clear()
	var saved: Array = data.get("owned", [])
	for id in saved:
		var sid := String(id)
		if PERKS.has(sid) and not owned.has(sid):
			owned.append(sid)
	perks_changed.emit()
