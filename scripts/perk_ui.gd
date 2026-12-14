extends CanvasLayer

## 遗物三选一界面（第 5 周 D34，第 6 周套用统一主题）。打开时暂停游戏，可点击或按 1/2/3 选择。

const UITheme = preload("res://scripts/ui/ui_theme.gd")

signal chosen(perk_id: String)

var root: Control
var panel: PanelContainer
var title: Label
var buttons: Array[Button] = []
var choices: Array[String] = []

func _ready() -> void:
	add_to_group("perk_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = UITheme.root(self)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-340, -170)
	panel.custom_minimum_size = Vector2(680, 340)
	panel.visible = false
	root.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	title = UITheme.label("选择一项遗物", 20, UITheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	var hint := UITheme.label("点击或按 1 / 2 / 3", 12, UITheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)
	for i in range(3):
		var button := Button.new()
		button.custom_minimum_size = Vector2(640, 74)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx := i
		button.pressed.connect(func() -> void: _pick(idx))
		vbox.add_child(button)
		buttons.append(button)

func offer(ids: Array[String]) -> void:
	if ids.is_empty():
		return
	choices = ids
	for i in range(buttons.size()):
		if i < ids.size():
			var def: Dictionary = PerkManager.PERKS.get(ids[i], {})
			buttons[i].text = "%d. %s —— %s" % [
				i + 1, String(def.get("name", ids[i])), String(def.get("desc", ""))
			]
			buttons[i].visible = true
		else:
			buttons[i].visible = false
	panel.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioKit.play("ui_open", -6.0)

func _pick(idx: int) -> void:
	if not panel.visible or idx < 0 or idx >= choices.size():
		return
	var id := choices[idx]
	panel.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	PerkManager.add_perk(id)
	AudioKit.play("perk_select", -4.0)
	chosen.emit(id)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", "获得遗物：%s" % PerkManager.perk_name(id))

func _unhandled_input(event: InputEvent) -> void:
	if not panel.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = int(event.physical_keycode)
		if code >= KEY_1 and code <= KEY_3:
			_pick(code - KEY_1)
			get_viewport().set_input_as_handled()
