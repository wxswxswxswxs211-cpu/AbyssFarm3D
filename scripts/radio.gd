extends StaticBody3D

## 小镇电台（第 5 周关卡起点）：E 键启动电台，触发三波尸潮关卡。
## 第 7 周：苏式军用电台——桌布、军绿机身、旋钮、频率窗、话筒、耳机、蓄电瓶与鞭状天线，全部折面低模。

var label_node: Label3D
var player_in_range := false
var _led: MeshInstance3D
var _dial: MeshInstance3D
var _time := 0.0

func _ready() -> void:
	add_to_group("radio")
	_build_visuals()
	label_node = Label3D.new()
	label_node.name = "RadioLabel"
	label_node.position = Vector3(0, 2.2, 0)
	label_node.font_size = 48
	label_node.pixel_size = 0.01
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.outline_size = 10
	label_node.visible = false
	add_child(label_node)
	AudioKit.loop_at("radio_static_loop", global_position + Vector3(0, 1.1, 0), -15.0, 1.0, 15.0)
	_refresh()

func _build_visuals() -> void:
	var wood := ArtKit.surface_local("wood_old")
	var dark := ArtKit.surface_local("wood_dark")
	var green := ArtKit.surface_local("soviet_green")
	var metal := ArtKit.surface_local("metal")
	var dark_metal := ArtKit.surface_local("metal_dark")
	var cloth := ArtKit.surface_local("cloth")
	var rubber := ArtKit.surface_local("rubber")
	var paper := ArtKit.surface_local("paint_white")
	# 桌面、桌腿、桌布
	_frustum(Vector2(1.50, 0.85), Vector2(1.50, 0.85), 0.06, Vector3(0, 0.78, 0), wood)
	for sx: float in [-0.66, 0.66]:
		for sz: float in [-0.34, 0.34]:
			_prism(0.045, 0.035, 0.78, 8, Vector3(sx, 0.0, sz), dark)
	_frustum(Vector2(1.56, 0.91), Vector2(1.50, 0.85), 0.16, Vector3(0, 0.69, 0), cloth)
	# 电台主机：军绿机箱 + 面板 + 喇叭格栅 + 旋钮 + 频率窗
	_frustum(Vector2(0.70, 0.36), Vector2(0.68, 0.34), 0.38, Vector3(-0.22, 0.84, 0.0), green)
	_frustum(Vector2(0.66, 0.02), Vector2(0.66, 0.02), 0.32, Vector3(-0.22, 0.87, -0.19), dark_metal)
	_frustum(Vector2(0.24, 0.02), Vector2(0.24, 0.02), 0.22, Vector3(-0.40, 0.92, -0.20), metal)
	for i in range(3):
		_prism(0.032, 0.028, 0.035, 8, Vector3(-0.14 + float(i) * 0.11, 0.92, -0.20), metal, Vector3(90, 0, 0))
	_dial = _frustum(Vector2(0.24, 0.02), Vector2(0.24, 0.02), 0.06, Vector3(-0.08, 1.08, -0.20),
		ArtKit.glow(ArtKit.color("glow_warm"), 1.6))
	_led = _frustum(Vector2(0.035, 0.03), Vector2(0.035, 0.03), 0.035, Vector3(0.06, 1.14, -0.20),
		ArtKit.glow(ArtKit.color("glow_red"), 3.0))
	# 提手
	_prism(0.015, 0.015, 0.30, 6, Vector3(-0.37, 1.24, 0.0), dark_metal, Vector3(0, 0, -90))
	for sx: float in [-0.37, -0.07]:
		_prism(0.015, 0.015, 0.04, 6, Vector3(sx, 1.20, 0.0), dark_metal)
	# 话筒（底座 + 立杆 + 话筒头）
	_prism(0.07, 0.06, 0.02, 10, Vector3(0.24, 0.84, -0.12), dark_metal)
	_prism(0.012, 0.012, 0.22, 6, Vector3(0.24, 0.86, -0.12), metal)
	_blob(Vector3(0.035, 0.05, 0.035), Vector3(0.24, 1.10, -0.13), dark_metal, Vector3.ZERO, null, 5, 8)
	# 耳机与笔记本
	for sx: float in [-0.09, 0.09]:
		_prism(0.045, 0.045, 0.05, 8, Vector3(0.50 + sx, 0.84, 0.10), rubber, Vector3(0, 0, -90))
	_prism(0.012, 0.012, 0.20, 6, Vector3(0.41, 0.90, 0.10), rubber, Vector3(0, 0, -90))
	_frustum(Vector2(0.30, 0.22), Vector2(0.30, 0.22), 0.02, Vector3(0.44, 0.84, -0.18), paper)
	# 鞭状天线
	_prism(0.016, 0.006, 2.4, 6, Vector3(-0.50, 1.22, 0.10), metal)
	# 蓄电瓶与线缆
	_frustum(Vector2(0.36, 0.26), Vector2(0.34, 0.24), 0.26, Vector3(0.62, 0.0, 0.0), ArtKit.surface_local("paint_blue"))
	for sx: float in [-0.08, 0.08]:
		_prism(0.02, 0.02, 0.04, 6, Vector3(0.62 + sx, 0.26, 0.0), metal)
	_prism(0.012, 0.012, 0.70, 6, Vector3(0.30, 0.80, 0.12), rubber, Vector3(0, 0, 78))
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.5, 0.95, 0.85)
	shape.shape = box_shape
	shape.position = Vector3(0, 0.475, 0)
	add_child(shape)

func _add(mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO,
		parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else self).add_child(mi)
	return mi

func _frustum(bottom: Vector2, top: Vector2, height: float, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, y0: float = 0.0) -> MeshInstance3D:
	return _add(ArtKit.frustum_mesh(bottom, top, height, y0), pos, mat, rot_deg, parent)

func _prism(rb: float, rt: float, height: float, sides: int, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, y0: float = 0.0) -> MeshInstance3D:
	return _add(ArtKit.prism_mesh(rb, rt, height, sides, y0), pos, mat, rot_deg, parent)

func _blob(radius: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO,
		parent: Node3D = null, rings: int = 6, segs: int = 10) -> MeshInstance3D:
	return _add(ArtKit.blob_mesh(radius, rings, segs), pos, mat, rot_deg, parent)

func _process(delta: float) -> void:
	_time += delta
	var active := LevelManager.is_active()
	if _led != null:
		var rate := 6.0 if active else 1.2
		_led.visible = fmod(_time * rate, 1.0) < 0.5
	_refresh()

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	_refresh()

func _refresh() -> void:
	if label_node == null:
		return
	label_node.visible = player_in_range
	if LevelManager.is_active():
		label_node.text = "电台已启动 · 尸潮进行中"
	else:
		label_node.text = "[E] 启动电台（触发尸潮关卡）"

func interact() -> String:
	AudioKit.play("radio_beep", -4.0)
	var msg := LevelManager.start_level()
	if not LevelManager.is_active():
		return msg
	AudioKit.play("radio_voice", -3.0)
	return msg
