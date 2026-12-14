extends CanvasLayer

## 储物箱界面（第 4 周，第 6 周套用统一主题）：建筑储物箱与背包之间的物品存取。

const UITheme = preload("res://scripts/ui/ui_theme.gd")

var root: Control
var panel: PanelContainer
var box_label: Label
var backpack_list: VBoxContainer
var box_list: VBoxContainer
var current_box_id := -1
var box_items: Dictionary = {}
var is_open := false

func _ready() -> void:
	add_to_group("storage_ui")
	root = UITheme.root(self)
	_build_ui()
	hide_panel()

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(290, 96)
	panel.custom_minimum_size = Vector2(700, 520)
	root.add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	outer.add_child(UITheme.title("储物箱"))
	outer.add_child(UITheme.label("E 关闭 · 点击物品转移", 12, UITheme.TEXT_DIM))
	box_label = UITheme.label("", 14, UITheme.TEXT_DIM)
	outer.add_child(box_label)
	var cols := HBoxContainer.new()
	outer.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(330, 380)
	cols.add_child(left)
	left.add_child(UITheme.section("— 背包（点击存入）—"))
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(330, 340)
	left.add_child(left_scroll)
	backpack_list = VBoxContainer.new()
	backpack_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(backpack_list)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(330, 380)
	cols.add_child(right)
	right.add_child(UITheme.section("— 箱内（点击取出）—"))
	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(330, 340)
	right.add_child(right_scroll)
	box_list = VBoxContainer.new()
	box_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(box_list)

func open_for(box_id: int) -> void:
	current_box_id = box_id
	box_items = BuildManager.get_box_items(box_id)
	is_open = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioKit.play("ui_open", -8.0)
	_refresh()

func hide_panel() -> void:
	if panel != null and panel.visible:
		AudioKit.play("ui_close", -8.0)
	is_open = false
	panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if is_open and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		hide_panel()
		get_viewport().set_input_as_handled()

func _item_button(id: String, count: int, action: String) -> Button:
	var cat := String(ItemDB.get_def(id).get("category", ""))
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.text = "[%s] %s x%d  %s" % [UITheme.category_tag(cat), Inventory.display_name(id), count, action]
	btn.add_theme_color_override("font_color", UITheme.category_color(cat))
	return btn

func _refresh() -> void:
	box_label.text = "负重 %.1f / %.1f kg" % [Inventory.total_weight(), Inventory.capacity]
	for child in backpack_list.get_children():
		child.queue_free()
	for child in box_list.get_children():
		child.queue_free()
	for id in Inventory.items.keys():
		var btn := _item_button(String(id), int(Inventory.items[id]), "→ 存入")
		var captured := String(id)
		btn.pressed.connect(_on_deposit.bind(captured))
		backpack_list.add_child(btn)
	for id in box_items.keys():
		var btn2 := _item_button(String(id), int(box_items[id]), "← 取出")
		var captured2 := String(id)
		btn2.pressed.connect(_on_withdraw.bind(captured2))
		box_list.add_child(btn2)

func _on_deposit(id: String) -> void:
	var moved := Inventory.remove(id, 1)
	if moved > 0:
		box_items[id] = int(box_items.get(id, 0)) + moved
		BuildManager.set_box_items(current_box_id, box_items)
		AudioKit.play("ui_click", -8.0)
	_refresh()

func _on_withdraw(id: String) -> void:
	var have := int(box_items.get(id, 0))
	if have <= 0:
		return
	var added := Inventory.add(id, 1)
	if added > 0:
		box_items[id] = have - 1
		if box_items[id] <= 0:
			box_items.erase(id)
		BuildManager.set_box_items(current_box_id, box_items)
		AudioKit.play("ui_click", -8.0)
	_refresh()
