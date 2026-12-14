extends StaticBody3D

## 建筑节点（第 4 周，第 6 周重制外观）：渲染部件、耐久、碰撞；处理修复/拆除/储物箱/车库交互。
## 数据由 BuildManager 维护，本节点负责视觉与交互入口。
## 材质来自 ArtKit；受损越重越偏暗偏红，并伴随木屑飞溅与敲击声。

@export var piece_id: int = 0
@export var piece_type: String = "wall"

var hp := 100.0
var max_hp := 100.0
var label_node: Label3D
var player_in_range := false
## 读档重建时不播放放置音效
var silent := false
var _size := Vector3.ONE
var _tint_mats: Array[Dictionary] = []

func _ready() -> void:
	add_to_group("building")
	add_to_group("interactable")

func build_visuals() -> void:
	var def: Dictionary = BuildManager.PIECES.get(piece_type, {})
	if def.is_empty():
		return
	_size = def["size"]
	match piece_type:
		"wall":
			_build_wall()
		"door":
			_build_door()
		"window":
			_build_window()
		"floor":
			_build_floor()
		"roof":
			_build_roof()
		"barricade":
			_build_barricade()
		"spike":
			_build_spike()
		"storage":
			_build_storage()
		"garage":
			_build_garage()
		_:
			_box(_size, Vector3(0, _size.y * 0.5, 0), _main("wood_old"))

	# 实体碰撞（门/窗/墙/路障/储物箱阻挡；地板/屋顶/尖刺/车库可穿越）
	if bool(def.get("blocks", true)):
		_collider(_size, Vector3(0, _size.y * 0.5, 0))
	elif piece_type == "floor" or piece_type == "roof":
		# 非阻挡部件仍保留薄碰撞，防止玩家掉入地板
		_collider(Vector3(_size.x, 0.2, _size.z), Vector3(0, _size.y * 0.5, 0))

	label_node = Label3D.new()
	label_node.name = "BuildLabel"
	label_node.position = Vector3(0, _size.y + 0.5, 0)
	label_node.font_size = 36
	label_node.pixel_size = 0.01
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.outline_size = 10
	label_node.visible = false
	add_child(label_node)
	refresh_visual()
	if not silent:
		AudioKit.play_at("build_place", global_position + Vector3(0, 0.8, 0), -4.0)
		FXKit.dust_puff(global_position + Vector3(0, 0.2, 0), Color(0.40, 0.33, 0.25, 0.5), 1.2)

# ---------------------------------------------------------------- 部件外观

func _main(key: String) -> ShaderMaterial:
	var mat := ArtKit.surface_local(key).duplicate() as ShaderMaterial
	var def: Dictionary = ArtKit.SURFACES.get(key, {})
	var base: Color = Color.WHITE
	if def.has("tint"):
		base = ArtKit.color(String(def["tint"]))
	base = base * ArtKit.GAIN_COMP
	_tint_mats.append({"mat": mat, "base": base})
	return mat

func _box(size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = ArtKit.box_mesh(size)
	mesh.position = pos
	mesh.rotation = rot
	mesh.material_override = mat
	add_child(mesh)
	return mesh

func _collider(size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = pos
	add_child(shape)

func _build_wall() -> void:
	var main := _main("wood_old")
	var frame := ArtKit.surface_local("wood_dark")
	_box(Vector3(2.0, 2.5, 0.12), Vector3(0, 1.25, 0), main)
	for sx: float in [-0.94, 0.0, 0.94]:
		_box(Vector3(0.12, 2.5, 0.25), Vector3(sx, 1.25, 0), frame)
	for y: float in [0.35, 1.25, 2.15]:
		_box(Vector3(2.0, 0.10, 0.25), Vector3(0, y, 0), frame)
	# 斜向加固
	_box(Vector3(0.09, 2.2, 0.20), Vector3(-0.47, 1.25, 0.0), frame, Vector3(0, 0, 0.55))
	_box(Vector3(0.09, 2.2, 0.20), Vector3(0.47, 1.25, 0.0), frame, Vector3(0, 0, -0.55))

func _build_door() -> void:
	var main := _main("wood")
	var frame := ArtKit.surface_local("wood_dark")
	_box(Vector3(1.1, 2.2, 0.10), Vector3(0, 1.15, 0), main)
	_box(Vector3(1.2, 0.10, 0.20), Vector3(0, 2.25, 0), frame)
	for sx: float in [-0.56, 0.56]:
		_box(Vector3(0.08, 2.3, 0.20), Vector3(sx, 1.15, 0), frame)
	_box(Vector3(1.0, 0.09, 0.14), Vector3(0, 0.75, 0), frame)
	_box(Vector3(1.0, 0.09, 0.14), Vector3(0, 1.60, 0), frame)
	_box(Vector3(0.06, 0.16, 0.08), Vector3(0.40, 1.10, -0.08), ArtKit.surface_local("metal"))

func _build_window() -> void:
	var frame := ArtKit.surface_local("wood_dark")
	_box(Vector3(1.6, 1.2, 0.05), Vector3(0, 0.6, 0), ArtKit.surface_local("glass_dark"))
	for y: float in [0.04, 1.16]:
		_box(Vector3(1.6, 0.08, 0.20), Vector3(0, y, 0), frame)
	for sx: float in [-0.76, 0.0, 0.76]:
		_box(Vector3(0.08, 1.2, 0.20), Vector3(sx, 0.6, 0), frame)
	# 封窗木板
	_box(Vector3(1.7, 0.16, 0.05), Vector3(0, 0.45, -0.12), _main("wood_old"), Vector3(0, 0, 0.08))
	_box(Vector3(1.7, 0.16, 0.05), Vector3(0, 0.85, -0.12), _main("wood_old"), Vector3(0, 0, -0.06))

func _build_floor() -> void:
	var main := _main("wood_old")
	for i in range(5):
		_box(Vector3(0.38, 0.14, 2.0), Vector3(-0.8 + float(i) * 0.4, 0.10, 0), main)
	_box(Vector3(2.0, 0.06, 0.10), Vector3(0, 0.03, -0.9), ArtKit.surface_local("wood_dark"))
	_box(Vector3(2.0, 0.06, 0.10), Vector3(0, 0.03, 0.9), ArtKit.surface_local("wood_dark"))

func _build_roof() -> void:
	var main := _main("roof_slate")
	_box(Vector3(2.1, 0.12, 2.1), Vector3(0, 0.16, 0), main, Vector3(0.08, 0, 0))
	_box(Vector3(2.0, 0.10, 0.12), Vector3(0, 0.06, -0.8), ArtKit.surface_local("wood_dark"))
	_box(Vector3(2.0, 0.10, 0.12), Vector3(0, 0.06, 0.8), ArtKit.surface_local("wood_dark"))

func _build_barricade() -> void:
	var main := _main("wood_old")
	var frame := ArtKit.surface_local("wood_dark")
	_box(Vector3(2.2, 0.16, 0.34), Vector3(0, 0.30, 0), main)
	_box(Vector3(2.2, 0.16, 0.34), Vector3(0, 0.92, 0), main)
	for sx: float in [-0.85, 0.0, 0.85]:
		_box(Vector3(0.14, 1.25, 0.14), Vector3(sx, 0.62, 0.12), frame, Vector3(-0.35, 0, 0))
		_box(Vector3(0.12, 1.30, 0.12), Vector3(sx * 0.8, 0.60, -0.14), frame, Vector3(0.42, 0, 0))
	_box(Vector3(2.0, 0.10, 0.10), Vector3(0, 0.60, 0.0), frame, Vector3(0, 0, 0.22))

func _build_spike() -> void:
	var main := _main("wood")
	var tips := ArtKit.surface_local("metal")
	_box(Vector3(1.6, 0.06, 1.6), Vector3(0, 0.03, 0), ArtKit.surface_local("wood_dark"))
	for i in range(4):
		for j in range(4):
			var pos := Vector3(-0.6 + float(i) * 0.4, 0.15, -0.6 + float(j) * 0.4)
			_box(Vector3(0.07, 0.34, 0.07), pos, main, Vector3(0.3 * (1.0 if (i + j) % 2 == 0 else -1.0), 0, 0.25))
			_box(Vector3(0.035, 0.08, 0.035), pos + Vector3(0, 0.17, 0), tips)

func _build_storage() -> void:
	var main := _main("wood_old")
	var band := ArtKit.surface_local("metal_dark")
	_box(Vector3(1.4, 0.62, 1.0), Vector3(0, 0.31, 0), main)
	_box(Vector3(1.44, 0.10, 1.04), Vector3(0, 0.67, 0), _main("wood_dark"))
	for sx: float in [-0.55, 0.55]:
		_box(Vector3(0.08, 0.74, 1.04), Vector3(sx, 0.37, 0), band)
	_box(Vector3(0.16, 0.14, 0.05), Vector3(0, 0.58, -0.53), band)

func _build_garage() -> void:
	var main := _main("metal_dark")
	_box(Vector3(3.0, 0.14, 2.0), Vector3(0, 0.07, 0), _main("wood_old"))
	for sx: float in [-1.42, 1.42]:
		for sz: float in [-0.92, 0.92]:
			_box(Vector3(0.10, 1.9, 0.10), Vector3(sx, 0.95, sz), main)
		_box(Vector3(0.08, 0.08, 1.9), Vector3(sx, 1.86, 0), main)
	for sz: float in [-0.92, 0.92]:
		_box(Vector3(2.9, 0.08, 0.08), Vector3(0, 1.86, sz), main)
	# 工具架与零件箱
	_box(Vector3(0.5, 0.3, 0.4), Vector3(-0.9, 0.29, 0.5), ArtKit.surface_local("paint_red"))
	_box(Vector3(0.06, 1.3, 0.06), Vector3(1.1, 0.79, -0.7), ArtKit.surface_local("metal"))
	_box(Vector3(0.34, 0.05, 0.05), Vector3(1.1, 1.42, -0.7), ArtKit.surface_local("metal"))

# ---------------------------------------------------------------- 状态与交互

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	label_node.visible = value

func sync_from_data() -> void:
	for entry in BuildManager.placed:
		if int(entry["id"]) == piece_id:
			hp = float(entry["hp"])
			max_hp = float(entry["max_hp"])
			return

func refresh_visual() -> void:
	sync_from_data()
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	# 损坏越多越偏暗偏红
	for entry in _tint_mats:
		var mat: ShaderMaterial = entry["mat"]
		var base: Color = entry["base"]
		mat.set_shader_parameter("albedo", base.lerp(Color(0.32, 0.16, 0.14), (1.0 - ratio) * 0.6))
	if label_node != null:
		label_node.text = _hint_text()

func _hint_text() -> String:
	var name: String = BuildManager.piece_name(piece_type)
	var hp_text := " [%.0f/%.0f]" % [hp, max_hp]
	var action := ""
	if hp < max_hp:
		action = " · E修复(木x2)"
	elif piece_type == "storage":
		action = " · E存取"
	elif piece_type == "garage":
		action = " · E装配车辆"
	else:
		action = " · F拆除"
	return "[E] %s%s%s" % [name, hp_text, action]

## 玩家交互：修复 / 储物箱 / 车库 / 无操作提示
func interact() -> String:
	if hp < max_hp:
		var msg := BuildManager.repair(global_position)
		if msg.begins_with("已修复"):
			AudioKit.play_at("repair", global_position + Vector3(0, 0.8, 0), -4.0)
		return msg
	if piece_type == "storage":
		var ui := get_tree().get_first_node_in_group("storage_ui")
		if ui != null and ui.has_method("open_for"):
			ui.call("open_for", piece_id)
			return ""
		return "储物箱界面暂不可用。"
	if piece_type == "garage":
		var ui := get_tree().get_first_node_in_group("garage_ui")
		if ui != null and ui.has_method("open"):
			ui.call("open")
			return ""
		return "车库界面暂不可用。"
	return "%s 状态良好，按 F 可拆除。" % BuildManager.piece_name(piece_type)

func take_damage(amount: float) -> void:
	if hp <= 0.0:
		return
	AudioKit.play_at("build_hit", global_position + Vector3(0, _size.y * 0.5, 0), -5.0)
	FXKit.impact(global_position + Vector3(0, _size.y * 0.5, 0), Vector3.UP, "wood")
	BuildManager.damage_piece(piece_id, amount)
