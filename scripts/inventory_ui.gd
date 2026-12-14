extends CanvasLayer

## 背包与制作界面（D11/D12，第 6 周套用统一主题）。B 键打开，显示堆叠物品、负重、快捷栏、制作配方。

const UITheme = preload("res://scripts/ui/ui_theme.gd")

var root: Control
var panel: PanelContainer
var item_list: VBoxContainer
var recipe_list: VBoxContainer
var info_label: Label
var is_open := false

func _ready() -> void:
	add_to_group("inventory_ui")
	root = UITheme.root(self)
	_build_ui()
	Inventory.inventory_changed.connect(_refresh)
	hide_panel()

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(300, 96)
	panel.custom_minimum_size = Vector2(680, 520)
	root.add_child(panel)

	var outer := VBoxContainer.new()
	panel.add_child(outer)
	outer.add_child(UITheme.title("背包 / 制作"))
	outer.add_child(UITheme.label("B 关闭 · 点击物品使用 · 点击配方制作", 12, UITheme.TEXT_DIM))
	info_label = UITheme.label("", 14, UITheme.TEXT_DIM)
	outer.add_child(info_label)

	var columns := HBoxContainer.new()
	outer.add_child(columns)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(320, 380)
	columns.add_child(left)
	left.add_child(UITheme.section("— 物品 —"))
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(320, 340)
	left.add_child(left_scroll)
	item_list = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(item_list)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(320, 380)
	columns.add_child(right)
	right.add_child(UITheme.section("— 制作 —"))
	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(320, 340)
	right.add_child(right_scroll)
	recipe_list = VBoxContainer.new()
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(recipe_list)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
		is_open = not is_open
		if is_open:
			show_panel()
		else:
			hide_panel()
		get_viewport().set_input_as_handled()

func show_panel() -> void:
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioKit.play("ui_open", -8.0)
	_refresh()

func hide_panel() -> void:
	if panel != null and panel.visible:
		AudioKit.play("ui_close", -8.0)
	panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _refresh() -> void:
	if panel == null or not panel.visible:
		return
	var weight := Inventory.total_weight()
	info_label.text = "负重 %.1f / %.1f kg（移速系数 %.0f%%）" % [
		weight, Inventory.capacity, Inventory.speed_multiplier() * 100.0
	]
	for child in item_list.get_children():
		child.queue_free()
	for child in recipe_list.get_children():
		child.queue_free()

	if Inventory.items.is_empty():
		item_list.add_child(UITheme.label("背包为空，去废墟搜刮物资。", 13, UITheme.TEXT_DIM))
	for id in Inventory.items.keys():
		var count := int(Inventory.items[id])
		var cat := String(ItemDB.get_def(id).get("category", ""))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "[%s] %s  x%d  %.1fkg" % [
			UITheme.category_tag(cat), Inventory.display_name(id), count, ItemDB.get_weight(id) * float(count)
		]
		btn.add_theme_color_override("font_color", UITheme.category_color(cat))
		var captured := String(id)
		btn.pressed.connect(_on_use_item.bind(captured))
		item_list.add_child(btn)

	for recipe_id in ItemDB.RECIPES.keys():
		var recipe: Dictionary = ItemDB.RECIPES[recipe_id]
		var cost_parts: Array[String] = []
		for cid in recipe["cost"].keys():
			cost_parts.append("%s x%d" % [ItemDB.item_name(cid), int(recipe["cost"][cid])])
		var out_cat := String(ItemDB.get_def(recipe_id).get("category", ""))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "[%s] %s x%d  ←  %s" % [
			UITheme.category_tag(out_cat), ItemDB.item_name(recipe_id), int(recipe["out"]), " + ".join(cost_parts)
		]
		btn.add_theme_color_override("font_color", UITheme.category_color(out_cat))
		btn.disabled = not Inventory.can_craft(recipe_id)
		var captured := String(recipe_id)
		btn.pressed.connect(_on_craft.bind(captured))
		recipe_list.add_child(btn)

func _on_use_item(id: String) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("use_item"):
		player.call("use_item", id)
	_refresh()

func _on_craft(recipe_id: String) -> void:
	if Inventory.craft(recipe_id):
		AudioKit.play("craft", -6.0)
		show_message("制作完成：" + ItemDB.item_name(recipe_id))
	_refresh()

func show_message(text: String) -> void:
	info_label.text = text
