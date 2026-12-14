extends SceneTree

## 第 2 周自动化验证：生存数值、搜刮、背包、制作、存档。
## 通过节点路径访问 autoload 单例（--script 模式不支持编译期 autoload 标识符）。

var survival: Node
var inventory: Node
var save_manager: Node
var item_db: Node

func _init() -> void:
	print("=== 第2周系统测试 ===")
	var scene_res: PackedScene = load("res://scenes/main.tscn")
	var instance := scene_res.instantiate()
	root.add_child(instance)
	for i in range(20):
		await process_frame

	survival = root.get_node_or_null("Survival")
	inventory = root.get_node_or_null("Inventory")
	save_manager = root.get_node_or_null("SaveManager")
	item_db = root.get_node_or_null("ItemDB")
	print("单例就绪: survival=%s inventory=%s save=%s itemdb=%s" % [
		str(survival != null), str(inventory != null), str(save_manager != null), str(item_db != null)
	])
	assert(survival != null and inventory != null and save_manager != null, "autoload 单例未加载")

	# 生存数值衰减
	var h0 := float(survival.get("hunger"))
	var t0 := float(survival.get("thirst"))
	for i in range(60):
		await process_frame
	var h1 := float(survival.get("hunger"))
	var t1 := float(survival.get("thirst"))
	print("生存: 饥饿 %.1f->%.1f 口渴 %.1f->%.1f" % [h0, h1, t0, t1])
	assert(h1 < h0 and t1 < t0, "生存数值未衰减")

	# 背包添加与堆叠
	var added: int = inventory.call("add", "cloth", 5)
	var cloth_count: int = inventory.call("count", "cloth")
	print("背包添加布料: %d, 数量=%d" % [added, cloth_count])
	assert(added == 5 and cloth_count == 5, "背包添加失败")

	# 制作绷带（cloth x2 -> bandage x1）
	var crafted: bool = inventory.call("craft", "bandage")
	var after_cloth: int = inventory.call("count", "cloth")
	var bandages: int = inventory.call("count", "bandage")
	print("制作绷带: %s, 布料 %d->%d, 绷带=%d" % [str(crafted), cloth_count, after_cloth, bandages])
	assert(crafted and after_cloth == cloth_count - 2, "制作消耗错误")

	# 使用物品效果
	survival.set("hunger", 50.0)
	var player := get_first_node_in_group("player")
	inventory.call("add", "food_ration", 1)
	if player != null:
		player.call("use_item", "food_ration")
	var hunger_after := float(survival.get("hunger"))
	print("使用口粮后饥饿: %.1f" % hunger_after)
	assert(hunger_after > 50.0, "进食未恢复饥饿")

	# 搜刮点
	var lootables := get_nodes_in_group("lootable")
	print("搜刮点数量: %d" % lootables.size())
	assert(lootables.size() >= 6, "搜刮点不足")
	if lootables.size() > 0:
		var results: Array = lootables[0].call("search")
		print("搜刮结果条目数: %d, 剩余次数=%d" % [results.size(), int(lootables[0].get("searches_left"))])
		assert(results.size() > 0, "搜刮无产出")

	# 存档与读取
	survival.set("hunger", 33.3)
	inventory.call("add", "bandage", 3)
	var saved: bool = save_manager.call("save_game")
	print("存档: %s" % str(saved))
	assert(saved, "存档失败")
	survival.set("hunger", 99.9)
	inventory.call("clear")
	var loaded: bool = save_manager.call("load_game")
	var hunger_loaded := float(survival.get("hunger"))
	var bandage_loaded: int = inventory.call("count", "bandage")
	print("读档: %s, 饥饿=%.1f, 绷带=%d" % [str(loaded), hunger_loaded, bandage_loaded])
	assert(loaded, "读档失败")
	assert(absf(hunger_loaded - 33.3) < 0.01, "读档生存数值不一致")
	assert(bandage_loaded >= 3, "读档背包不一致")

	print("=== 全部测试通过 ===")
	quit()
