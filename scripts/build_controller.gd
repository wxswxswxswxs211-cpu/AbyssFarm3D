extends Node3D

## 建造模式控制器（第 4 周）：G 键切换，网格吸附预览，放置/拆除/旋转。
## 第 5 周修复：
##   1. WASD 改为「步进式」移动预览（原先每帧连续滑动，60 格/秒完全无法控制）。
##   2. 建造模式激活时锁定玩家移动输入（原先 WASD 同时驱动玩家与预览，角色乱走）。
##   3. 统一使用 physical_keycode（原先用 keycode，非 QWERTY 布局或输入法下失配）。
##   4. 左键放置后标记事件已处理，避免玩家脚本把鼠标重新捕获。

const STEP_INTERVAL := 0.16

var active := false
var preview: MeshInstance3D
var preview_cell := Vector3.ZERO
var player: Node3D
var _step_cooldown := 0.0

func _ready() -> void:
	add_to_group("build_controller")
	player = get_tree().get_first_node_in_group("player")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = int(event.physical_keycode)
		if code == KEY_G:
			_toggle()
			get_viewport().set_input_as_handled()
			return
		if not active:
			return
		if code >= KEY_1 and code <= KEY_9:
			var idx: int = code - KEY_1
			if idx < BuildManager.PIECE_IDS.size():
				BuildManager.select_type(BuildManager.PIECE_IDS[idx])
				_refresh_preview()
			get_viewport().set_input_as_handled()
		elif code == KEY_R:
			BuildManager.rotate()
			_refresh_preview()
			get_viewport().set_input_as_handled()
		elif code == KEY_F:
			var msg := BuildManager.dismantle(preview_cell)
			_notify(msg)
			_refresh_preview()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and active:
		var msg := BuildManager.place(BuildManager.selected_type, preview_cell, BuildManager.rotation_step)
		_notify(msg)
		_refresh_preview()
		get_viewport().set_input_as_handled()

func _toggle() -> void:
	active = not active
	if player != null:
		player.set("input_locked", active)
	if active:
		# 预览起点：玩家前方 6 米，网格吸附
		var from := Vector3(0, 0, -6.0)
		if player != null:
			from = Vector3(0, 0, -6.0).rotated(Vector3.UP, float(player.get("yaw")))
			preview_cell = BuildManager.snap(player.global_position + from)
		else:
			preview_cell = BuildManager.snap(from)
		_create_preview()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_notify("建造模式：WASD 移动预览 · 1-9 选部件 · R 旋转 · 左键放置 · F 拆除 · G 退出")
	else:
		if preview != null:
			preview.queue_free()
			preview = null
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_notify("已退出建造模式")

func _create_preview() -> void:
	if preview != null:
		preview.queue_free()
	preview = MeshInstance3D.new()
	preview.name = "BuildPreview"
	add_child(preview)
	_refresh_preview()

func _refresh_preview() -> void:
	if preview == null:
		return
	var def: Dictionary = BuildManager.PIECES.get(BuildManager.selected_type, {})
	if def.is_empty():
		return
	var box := BoxMesh.new()
	box.size = def["size"]
	preview.mesh = box
	var mat := StandardMaterial3D.new()
	var blocked := BuildManager.has_at(preview_cell) or not BuildManager.can_afford(BuildManager.selected_type)
	mat.albedo_color = Color(0.85, 0.30, 0.25, 0.5) if blocked else Color(0.35, 0.75, 0.45, 0.5)
	mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	preview.material_override = mat
	var size: Vector3 = def["size"]
	preview.global_position = preview_cell + Vector3(0, size.y * 0.5, 0)
	preview.rotation_degrees.y = float(BuildManager.rotation_step * 90)

## 步进式预览移动：按下立即移动一格，按住后每 STEP_INTERVAL 秒再移动一格。
func _process(delta: float) -> void:
	if not active or player == null:
		return
	_step_cooldown = maxf(0.0, _step_cooldown - delta)
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if move.length() < 0.5:
		_step_cooldown = 0.0
		return
	if _step_cooldown > 0.0:
		return
	_step_cooldown = STEP_INTERVAL
	var yaw := float(player.get("yaw"))
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)
	var right := Vector3(1, 0, 0).rotated(Vector3.UP, yaw)
	var step := right * signf(move.x) + fwd * -signf(move.y)
	var candidate := BuildManager.snap(preview_cell + step * BuildManager.GRID)
	if candidate.distance_to(player.global_position) <= BuildManager.MAX_BUILD_DIST:
		preview_cell = candidate
		_refresh_preview()

func _notify(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)
