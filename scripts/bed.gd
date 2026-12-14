extends StaticBody3D

## 床交互点（第 3 周）：农场门廊上的睡眠点，E 键推进一天。
## 第 7 周：苏式铁架床——圆管床头、钢丝床网、床垫、几何纹毛毯与枕头，全部为折面低模。

var label_node: Label3D
var player_in_range := false

func _ready() -> void:
	add_to_group("bed")
	label_node = Label3D.new()
	label_node.name = "BedLabel"
	label_node.position = Vector3(0, 1.5, 0)
	label_node.font_size = 44
	label_node.pixel_size = 0.01
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.outline_size = 10
	label_node.text = "[E] 睡觉 · 推进到次日清晨"
	label_node.visible = false
	add_child(label_node)

func build_visuals() -> void:
	var iron := ArtKit.surface_local("metal_dark")
	var steel := ArtKit.surface_local("metal")
	var cloth := ArtKit.surface_local("cloth")
	var rug := ArtKit.surface_local("rug")
	var white := ArtKit.surface_local("paint_white")
	var khaki := ArtKit.surface_local("khaki")
	# 床架：两侧圆管 + 四条腿
	for sx: float in [-0.72, 0.72]:
		_prism(0.03, 0.03, 2.0, 8, Vector3(sx, 0.32, 1.0), iron, Vector3(90, 0, 0))
		for sz: float in [-0.98, 0.98]:
			_prism(0.032, 0.028, 0.32, 8, Vector3(sx, 0.0, sz), iron)
	# 床头：两根立柱 + 拱形横梁 + 竖栅
	for sx: float in [-0.72, 0.72]:
		_prism(0.032, 0.028, 0.92, 8, Vector3(sx, 0.0, 1.0), iron)
	_prism(0.03, 0.03, 1.44, 8, Vector3(-0.72, 0.90, 1.0), iron, Vector3(0, 0, -90))
	for i in range(5):
		_prism(0.016, 0.016, 0.56, 6, Vector3(-0.48 + float(i) * 0.24, 0.34, 1.0), steel)
	# 床尾
	for sx: float in [-0.72, 0.72]:
		_prism(0.032, 0.028, 0.60, 8, Vector3(sx, 0.0, -1.0), iron)
	_prism(0.03, 0.03, 1.44, 8, Vector3(-0.72, 0.58, -1.0), iron, Vector3(0, 0, -90))
	for i in range(4):
		_prism(0.016, 0.016, 0.26, 6, Vector3(-0.36 + float(i) * 0.24, 0.32, -1.0), steel)
	# 钢丝床网
	_frustum(Vector2(1.40, 1.92), Vector2(1.40, 1.92), 0.03, Vector3(0, 0.31, 0), iron)
	# 床垫、毯子、枕头
	_frustum(Vector2(1.36, 1.86), Vector2(1.30, 1.80), 0.14, Vector3(0, 0.34, 0), cloth)
	_frustum(Vector2(1.40, 1.24), Vector2(1.34, 1.18), 0.08, Vector3(0, 0.47, -0.28), rug)
	_frustum(Vector2(0.92, 0.30), Vector2(0.86, 0.26), 0.10, Vector3(0, 0.54, -0.84), khaki)
	_blob(Vector3(0.32, 0.07, 0.20), Vector3(0, 0.54, 0.66), white, Vector3.ZERO, null, 5, 8)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.5, 0.6, 2.0)
	shape.shape = box_shape
	shape.position = Vector3(0, 0.3, 0)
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

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	label_node.visible = value
