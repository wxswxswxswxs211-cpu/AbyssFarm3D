extends CanvasLayer

## 车库装配界面（第 4 周，第 6 周套用统一主题）：六槽位逐槽安装车辆零件，显示装配进度。

const UITheme = preload("res://scripts/ui/ui_theme.gd")

var root: Control
var panel: PanelContainer
var status_label: Label
var progress_bar: ProgressBar
var slot_list: VBoxContainer
var is_open := false

func _ready() -> void:
	add_to_group("garage_ui")
	root = UITheme.root(self)
	_build_ui()
	hide_panel()

func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(350, 110)
	panel.custom_minimum_size = Vector2(580, 470)
	root.add_child(panel)
	var outer := VBoxContainer.new()
	panel.add_child(outer)
	outer.add_child(UITheme.title("车库拼装台"))
	outer.add_child(UITheme.label("E 关闭 · 六个槽位装齐后车辆出现在拼装台旁", 12, UITheme.TEXT_DIM))
	status_label = UITheme.label("", 14, UITheme.TEXT_DIM)
	outer.add_child(status_label)
	progress_bar = ProgressBar.new()
	progress_bar.min_value = 0.0
	progress_bar.max_value = 6.0
	progress_bar.show_percentage = false
	progress_bar.custom_minimum_size = Vector2(0, 10)
	outer.add_child(progress_bar)
	slot_list = VBoxContainer.new()
	outer.add_child(slot_list)

func open() -> void:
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

func _refresh() -> void:
	var progress := BuildManager.vehicle_progress()
	progress_bar.value = float(progress)
	status_label.text = "装配进度 %d/6%s" % [progress, " · 车辆已可驾驶！" if BuildManager.vehicle_ready() else ""]
	for child in slot_list.get_children():
		child.queue_free()
	for slot in BuildManager.VEHICLE_SLOTS:
		var slot_name: String = String(ItemDB.SLOT_NAMES.get(slot, slot))
		var installed: bool = BuildManager.vehicle_installed.has(slot)
		var row := HBoxContainer.new()
		var label := UITheme.label("%s：%s" % [slot_name, "已安装" if installed else "空"], 15,
			UITheme.GOOD if installed else UITheme.TEXT_DIM)
		label.custom_minimum_size = Vector2(180, 0)
		row.add_child(label)
		var btn := Button.new()
		if installed:
			btn.text = "卸下"
			btn.pressed.connect(_on_uninstall.bind(slot))
		else:
			btn.text = "安装（需%s）" % ItemDB.item_name(String(ItemDB.SLOT_IDS.get(slot, "")))
			btn.disabled = not Inventory.has(String(ItemDB.SLOT_IDS.get(slot, "")))
			btn.pressed.connect(_on_install.bind(slot))
		row.add_child(btn)
		slot_list.add_child(row)

func _on_install(slot: String) -> void:
	var msg := BuildManager.install_part(slot)
	if msg.begins_with("已安装"):
		AudioKit.play("repair", -5.0)
	else:
		AudioKit.play("ui_click", -8.0)
	status_label.text = msg
	_refresh()

func _on_uninstall(slot: String) -> void:
	var msg := BuildManager.uninstall_part(slot)
	AudioKit.play("ui_click", -8.0)
	status_label.text = msg
	_refresh()
