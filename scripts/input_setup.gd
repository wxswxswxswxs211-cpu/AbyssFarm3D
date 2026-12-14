extends Node
## 注册游戏输入动作。在 main 场景 _ready 最前面调用一次。

const ACTIONS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"crouch": [KEY_C],
	"interact": [KEY_E],
	"use_item": [KEY_Q],
	"inventory": [KEY_B],
	"build_menu": [KEY_G],
	"map": [KEY_M],
	"perks": [KEY_TAB],
	"vehicle": [KEY_F],
	"headlight": [KEY_L],
	"horde": [KEY_H],
	"reload": [KEY_R],
	"view_toggle": [KEY_V],
	"crop_select": [KEY_Z],
	"pause": [KEY_ESCAPE],
}

func _ready() -> void:
	_register_keys()

func _register_keys() -> void:
	for action: String in ACTIONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: int in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
	# 快捷栏数字键 1-5
	for i in range(5):
		var action := "slot_%d" % (i + 1)
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_1 + i
		InputMap.action_add_event(action, ev)
	# 鼠标左右键单独注册
	_register_mouse("attack", MOUSE_BUTTON_LEFT)
	_register_mouse("aim", MOUSE_BUTTON_RIGHT)
	# 关闭输入法（IME）：中文输入法激活时会拦截 WASD 等按键，导致角色无法移动。
	# Godot 无法可靠识别输入法状态，因此统一关闭，游戏内不需要中文输入。
	if DisplayServer.has_method("window_set_ime_active"):
		DisplayServer.window_set_ime_active(false)

func _register_mouse(action: String, button: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
