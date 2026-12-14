extends StaticBody3D

## 耕地节点（第 3 周，第 6 周重制外观）：渲染单块耕地状态，作为 E 键交互入口。
## 数据由 FarmManager 统一维护，本节点仅负责视觉与提示。
## 荒地 = 板结泥土 + 杂草；已耕 = 四道土垄；作物按种类程序化生成并随生长阶段缩放。

@export var plot_index: int = 0

const RIDGE_Z := [-0.78, -0.26, 0.26, 0.78]
const PLANT_X := [-0.55, 0.55]
const STEM := Color(0.22, 0.32, 0.15)
const LEAF := Color(0.27, 0.38, 0.17)
const LEAF_DARK := Color(0.17, 0.25, 0.12)
const STAKE := Color(0.33, 0.26, 0.17)

var label_node: Label3D
var player_in_range := false
var _soil_mat: ShaderMaterial
var _ridges: Array[MeshInstance3D] = []
var _weeds: Node3D
var _snow: Node3D
var _crop_root: Node3D
var _crop_key := ""

func _ready() -> void:
	add_to_group("farm_plot")
	_build_visuals()
	FarmManager.plots_changed.connect(_refresh)
	FarmManager.crop_selected.connect(_refresh)
	_refresh()

func _build_visuals() -> void:
	_soil_mat = ArtKit.surface_local("soil").duplicate() as ShaderMaterial
	var bed := MeshInstance3D.new()
	bed.mesh = ArtKit.box_mesh(Vector3(2.3, 0.05, 2.3))
	bed.position = Vector3(0, 0.025, 0)
	bed.material_override = _soil_mat
	add_child(bed)
	for z: float in RIDGE_Z:
		var ridge := MeshInstance3D.new()
		ridge.mesh = ArtKit.frustum_mesh(Vector2(2.1, 0.40), Vector2(2.0, 0.20), 0.13)
		ridge.position = Vector3(0, 0.05, z)
		ridge.material_override = _soil_mat
		add_child(ridge)
		_ridges.append(ridge)
	# 木板围边（折面棱台）
	var plank := ArtKit.surface_local("wood_old")
	for sz: float in [-1.18, 1.18]:
		var edge := MeshInstance3D.new()
		edge.mesh = ArtKit.frustum_mesh(Vector2(2.42, 0.07), Vector2(2.40, 0.05), 0.11)
		edge.position = Vector3(0, 0.0, sz)
		edge.material_override = plank
		add_child(edge)
	for sx: float in [-1.18, 1.18]:
		var edge2 := MeshInstance3D.new()
		edge2.mesh = ArtKit.frustum_mesh(Vector2(0.07, 2.30), Vector2(0.05, 2.28), 0.11)
		edge2.position = Vector3(sx, 0.0, 0)
		edge2.material_override = plank
		add_child(edge2)

	# 荒地状态下的残雪
	_snow = Node3D.new()
	_snow.name = "Snow"
	add_child(_snow)
	var snow_mat := ArtKit.surface_local("snow")
	var srng := RandomNumberGenerator.new()
	srng.seed = 500 + plot_index * 17
	for i in range(6):
		var patch := MeshInstance3D.new()
		var w := srng.randf_range(0.35, 0.8)
		var d := srng.randf_range(0.30, 0.7)
		patch.mesh = ArtKit.frustum_mesh(Vector2(w, d), Vector2(w * 0.7, d * 0.7), 0.05)
		patch.position = Vector3(srng.randf_range(-0.85, 0.85), 0.05, srng.randf_range(-0.85, 0.85))
		patch.rotation.y = srng.randf() * TAU
		patch.material_override = snow_mat
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_snow.add_child(patch)

	_weeds = Node3D.new()
	_weeds.name = "Weeds"
	add_child(_weeds)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + plot_index * 31
	for i in range(9):
		var tuft := MeshInstance3D.new()
		var h := rng.randf_range(0.10, 0.26)
		tuft.mesh = ArtKit.frustum_mesh(Vector2(0.06, 0.06), Vector2(0.02, 0.02), h)
		tuft.position = Vector3(rng.randf_range(-1.0, 1.0), 0.05, rng.randf_range(-1.0, 1.0))
		tuft.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
		tuft.material_override = ArtKit.char_mat(Color(0.34, 0.33, 0.19).lerp(Color(0.25, 0.28, 0.16), rng.randf()))
		tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_weeds.add_child(tuft)

	_crop_root = Node3D.new()
	_crop_root.name = "Crop"
	_crop_root.visible = false
	add_child(_crop_root)

	label_node = Label3D.new()
	label_node.name = "PlotLabel"
	label_node.position = Vector3(0, 1.7, 0)
	label_node.font_size = 40
	label_node.pixel_size = 0.01
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.outline_size = 10
	label_node.visible = false
	add_child(label_node)

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	label_node.visible = value

func _refresh() -> void:
	if _soil_mat == null:
		return
	var plot: Dictionary = FarmManager.get_plot(plot_index)
	if plot.is_empty():
		return
	var state: String = String(plot.get("state", "wild"))
	var crop: String = String(plot.get("crop", ""))
	var watered := bool(plot.get("watered", false))
	var tilled := state != "wild"
	for ridge in _ridges:
		ridge.visible = tilled
	_weeds.visible = not tilled
	if _snow != null:
		_snow.visible = not tilled
	var base := ArtKit.color("soil") if tilled else ArtKit.color("dirt")
	_soil_mat.set_shader_parameter("albedo", base.darkened(0.38) if watered else base)

	var growing := state == "growing" or state == "ready"
	var key := "%s|%s" % [crop, state]
	if growing and key != _crop_key:
		_rebuild_crop(crop, state == "ready")
	_crop_root.visible = growing
	if growing:
		var need := maxi(1, int(FarmManager.CROPS[crop]["days"]))
		var ratio := clampf(float(plot.get("growth", 0)) / float(need), 0.05, 1.0)
		_crop_root.scale = Vector3(lerpf(0.6, 1.0, ratio), lerpf(0.22, 1.0, ratio), lerpf(0.6, 1.0, ratio))
	label_node.text = _hint_text(state, crop, plot)

func _part(size: Vector3, pos: Vector3, col: Color, rot: Vector3 = Vector3.ZERO, glow_energy: float = 0.0) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = ArtKit.box_mesh(size)
	mesh.position = pos
	mesh.rotation = rot
	if glow_energy > 0.0:
		mesh.material_override = ArtKit.glow(col, glow_energy)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mesh.material_override = ArtKit.char_mat(col)
	_crop_root.add_child(mesh)

func _rebuild_crop(crop: String, ready: bool) -> void:
	_crop_key = "%s|%s" % [crop, "ready" if ready else "growing"]
	for child in _crop_root.get_children():
		child.queue_free()
	var fruit: Color = FarmManager.crop_color(crop)
	for z: float in RIDGE_Z:
		for x: float in PLANT_X:
			var p := Vector3(x, 0.18, z)
			match crop:
				"pea":
					_plant_pea(p, ready, fruit)
				"potato":
					_plant_potato(p, ready, fruit)
				"tomato":
					_plant_tomato(p, ready, fruit)
				"sunflower":
					_plant_sunflower(p, ready, fruit)
				"pumpkin":
					_plant_pumpkin(p, ready, fruit)
				"moonmushroom":
					_plant_mushroom(p, ready, fruit)
				_:
					_plant_potato(p, ready, fruit)

func _plant_pea(p: Vector3, ready: bool, fruit: Color) -> void:
	_part(Vector3(0.03, 0.95, 0.03), p + Vector3(0, 0.45, 0), STAKE)
	_part(Vector3(0.20, 0.42, 0.20), p + Vector3(0, 0.34, 0), LEAF)
	_part(Vector3(0.15, 0.26, 0.15), p + Vector3(0.02, 0.66, 0.01), LEAF_DARK)
	if ready:
		_part(Vector3(0.05, 0.13, 0.05), p + Vector3(0.11, 0.36, 0.04), fruit)
		_part(Vector3(0.05, 0.13, 0.05), p + Vector3(-0.10, 0.52, -0.05), fruit)

func _plant_potato(p: Vector3, ready: bool, fruit: Color) -> void:
	_part(Vector3(0.36, 0.22, 0.34), p + Vector3(0, 0.12, 0), LEAF_DARK)
	_part(Vector3(0.26, 0.20, 0.26), p + Vector3(0.03, 0.30, -0.02), LEAF)
	if ready:
		_part(Vector3(0.13, 0.09, 0.13), p + Vector3(0.16, 0.03, 0.12), fruit)
		_part(Vector3(0.11, 0.08, 0.11), p + Vector3(-0.15, 0.03, -0.10), fruit)

func _plant_tomato(p: Vector3, ready: bool, fruit: Color) -> void:
	_part(Vector3(0.03, 1.05, 0.03), p + Vector3(0, 0.50, 0), STAKE)
	_part(Vector3(0.05, 0.80, 0.05), p + Vector3(0, 0.42, 0), STEM)
	_part(Vector3(0.32, 0.28, 0.30), p + Vector3(0, 0.56, 0), LEAF)
	_part(Vector3(0.22, 0.18, 0.22), p + Vector3(0, 0.82, 0), LEAF_DARK)
	if ready:
		for off: Vector3 in [Vector3(0.15, 0.50, 0.10), Vector3(-0.13, 0.62, -0.09), Vector3(0.04, 0.72, 0.14)]:
			_part(Vector3(0.11, 0.11, 0.11), p + off, fruit)
	else:
		_part(Vector3(0.07, 0.07, 0.07), p + Vector3(0.13, 0.50, 0.09), Color(0.36, 0.48, 0.22))

func _plant_sunflower(p: Vector3, ready: bool, fruit: Color) -> void:
	_part(Vector3(0.05, 1.30, 0.05), p + Vector3(0, 0.65, 0), STEM)
	_part(Vector3(0.26, 0.05, 0.14), p + Vector3(0.13, 0.55, 0), LEAF, Vector3(0, 0, -0.5))
	_part(Vector3(0.26, 0.05, 0.14), p + Vector3(-0.13, 0.82, 0), LEAF, Vector3(0, 0, 0.5))
	if ready:
		_part(Vector3(0.30, 0.30, 0.06), p + Vector3(0, 1.32, -0.03), fruit)
		_part(Vector3(0.14, 0.14, 0.07), p + Vector3(0, 1.32, -0.05), Color(0.20, 0.13, 0.07))
	else:
		_part(Vector3(0.12, 0.12, 0.08), p + Vector3(0, 1.28, 0), LEAF_DARK)

func _plant_pumpkin(p: Vector3, ready: bool, fruit: Color) -> void:
	_part(Vector3(0.56, 0.10, 0.50), p + Vector3(0, 0.06, 0), LEAF_DARK)
	_part(Vector3(0.34, 0.09, 0.30), p + Vector3(0.10, 0.14, -0.06), LEAF)
	if ready:
		_part(Vector3(0.32, 0.25, 0.32), p + Vector3(0.04, 0.18, 0.02), fruit)
		_part(Vector3(0.05, 0.07, 0.05), p + Vector3(0.04, 0.33, 0.02), STEM)
	else:
		_part(Vector3(0.13, 0.11, 0.13), p + Vector3(0.04, 0.13, 0.02), Color(0.40, 0.46, 0.20))

func _plant_mushroom(p: Vector3, ready: bool, fruit: Color) -> void:
	for off: Vector3 in [Vector3(0.0, 0.0, 0.0), Vector3(0.16, 0.0, 0.08), Vector3(-0.13, 0.0, -0.10)]:
		var h := 0.22 if off == Vector3.ZERO else 0.15
		_part(Vector3(0.06, h, 0.06), p + off + Vector3(0, h * 0.5, 0), Color(0.62, 0.60, 0.55))
		var cap_size := Vector3(0.22, 0.09, 0.22) if off == Vector3.ZERO else Vector3(0.15, 0.07, 0.15)
		if ready:
			_part(cap_size, p + off + Vector3(0, h + 0.03, 0), fruit, Vector3.ZERO, 1.4)
		else:
			_part(cap_size * 0.6, p + off + Vector3(0, h + 0.02, 0), Color(0.42, 0.46, 0.56))

func _hint_text(state: String, crop: String, plot: Dictionary) -> String:
	match state:
		"wild":
			return "[E] 开垦荒地"
		"tilled":
			return "[E] 播种 · %s" % FarmManager.crop_name(FarmManager.selected_crop)
		"growing":
			var need := maxi(1, int(FarmManager.CROPS[crop]["days"]))
			return "[E] 浇水 · %s %d/%d 天" % [FarmManager.crop_name(crop), int(plot.get("growth", 0)), need]
		"ready":
			return "[E] 收获 · %s" % FarmManager.crop_name(crop)
	return ""
