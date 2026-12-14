extends StaticBody3D

## 搜刮点（D10）：房屋家具 / 废弃车辆 / 补给箱三类，E 键交互，物资表与随机刷新。
## 产出食物、水、医疗、弹药、材料与车辆零件。
## 第 7 周：按 MISERY 风格重做模型——苏式衣柜 / 冰箱 / 厨柜、军绿补给箱、报废轿车，
## 全部为折面低模（棱台 / 多棱柱 / 椭球），搜空后呈现打开状态。

const TYPE_HOUSE := "house"
const TYPE_CAR := "car"
const TYPE_CRATE := "crate"

@export var loot_type: String = TYPE_CRATE
@export var search_time: float = 1.5
@export var max_searches: int = 2

var searches_left := 2
var refill_timer := 0.0
var player_in_range := false
var label_node: Label3D
## 搜空后打开的部件（柜门 / 箱盖 / 引擎盖）
var _open_node: Node3D
var _open_axis := Vector3.UP
var _open_angle := 0.0
## 未搜刮时门扇保持微敞角度（废弃感）
var _ajar := 0.0

## 物资表：类型 -> [物品id, 最小数量, 最大数量, 权重]
const LOOT_TABLE := {
	TYPE_HOUSE: [
		["food_ration", 1, 2, 3], ["food_canned", 1, 1, 2],
		["water_bottle", 1, 2, 3], ["cloth", 1, 3, 2],
		["bandage", 1, 1, 1], ["scrap", 1, 2, 2],
		["seed_pea", 1, 3, 2], ["seed_potato", 1, 2, 2],
		["seed_tomato", 1, 2, 2], ["hoe", 1, 1, 1],
		["watering_can", 1, 1, 1], ["sickle", 1, 1, 1],
		["wood", 2, 5, 4],
	],
	TYPE_CAR: [
		["scrap", 1, 3, 3], ["ammo_pistol", 1, 2, 2],
		["part_wheel", 1, 1, 2], ["part_battery", 1, 1, 1],
		["part_tank", 1, 1, 1], ["part_engine", 1, 1, 1],
		["cloth", 1, 2, 1], ["seed_sunflower", 1, 2, 1],
		["seed_pumpkin", 1, 2, 1], ["wood", 1, 3, 2],
		["fuel_can", 1, 1, 3], ["oil_can", 1, 1, 2], ["coolant", 1, 1, 2],
	],
	TYPE_CRATE: [
		["food_ration", 1, 2, 2], ["water_bottle", 1, 1, 2],
		["bandage", 1, 1, 2], ["ammo_pistol", 1, 2, 2],
		["scrap", 1, 2, 1], ["seed_moonmushroom", 1, 2, 1],
		["seed_pea", 1, 2, 1], ["wood", 2, 4, 2],
	],
}

func _ready() -> void:
	add_to_group("lootable")
	searches_left = max_searches

func _process(delta: float) -> void:
	if searches_left < max_searches:
		refill_timer += delta
		if refill_timer >= 90.0:
			refill_timer = 0.0
			searches_left = max_searches
			_update_label()
			_refresh_open()
	if label_node != null:
		label_node.visible = player_in_range

func build_visuals() -> void:
	match loot_type:
		TYPE_HOUSE:
			# 按位置决定家具样式：0 苏式衣柜 / 1 老冰箱 / 2 厨柜
			var variant := int(absf(position.x * 3.0 + position.z * 7.0)) % 3
			match variant:
				1:
					_build_fridge()
				2:
					_build_sideboard()
				_:
					_build_wardrobe()
		TYPE_CAR:
			_build_car()
		_:
			_build_crate()
	label_node = Label3D.new()
	label_node.name = "LootLabel"
	label_node.position = Vector3(0, 2.0 if loot_type == TYPE_HOUSE else 1.7, 0)
	label_node.font_size = 48
	label_node.pixel_size = 0.01
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.outline_size = 10
	label_node.visible = false
	add_child(label_node)
	_update_label()
	_refresh_open()

# ---------------------------------------------------------------- 折面低模部件

func _add(mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO,
		parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	(parent if parent != null else self).add_child(mi)
	return mi

## 小型方块部件（合页、把手、插销等细件）
func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO,
		parent: Node3D = null) -> MeshInstance3D:
	return _add(ArtKit.box_mesh(size), pos, mat, rot_deg, parent)

func _frustum(bottom: Vector2, top: Vector2, height: float, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, y0: float = 0.0) -> MeshInstance3D:
	return _add(ArtKit.frustum_mesh(bottom, top, height, y0), pos, mat, rot_deg, parent)

func _prism(rb: float, rt: float, height: float, sides: int, pos: Vector3, mat: Material,
		rot_deg: Vector3 = Vector3.ZERO, parent: Node3D = null, y0: float = 0.0,
		squash: Vector2 = Vector2.ONE) -> MeshInstance3D:
	return _add(ArtKit.prism_mesh(rb, rt, height, sides, y0, squash), pos, mat, rot_deg, parent)

func _blob(radius: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO,
		parent: Node3D = null, rings: int = 6, segs: int = 10) -> MeshInstance3D:
	return _add(ArtKit.blob_mesh(radius, rings, segs), pos, mat, rot_deg, parent)

func _collider(size: Vector3, pos: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	shape.position = pos
	add_child(shape)

# ---------------------------------------------------------------- 房屋家具（正面朝 -Z）

## 苏式绿漆衣柜：四条腿 + 底座 + 收分柜体 + 斜面顶冠 + 柜顶杂物 + 两扇门（左门微敞、可开）+ 内部隔板
func _build_wardrobe() -> void:
	var green := ArtKit.surface_local("soviet_green")
	var dark := ArtKit.surface_local("wood_dark")
	var old := ArtKit.surface_local("wood_old")
	var metal := ArtKit.surface_local("metal")
	var glass := ArtKit.surface_local("glass_dark")
	var cloth := ArtKit.surface_local("cloth")
	var leather := ArtKit.pixel_mat("leather", Color(0.34, 0.22, 0.14), 1.0, true)
	# 四条腿 + 底座
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_prism(0.045, 0.034, 0.12, 6, Vector3(sx * 0.42, 0.0, 0.03 + sz * 0.18), dark)
	_frustum(Vector2(1.00, 0.52), Vector2(0.97, 0.49), 0.08, Vector3(0, 0.10, 0.03), dark)
	# 柜体（上下收分）+ 斜面顶冠
	_frustum(Vector2(0.95, 0.46), Vector2(0.92, 0.43), 1.48, Vector3(0, 0.18, 0.03), green)
	_frustum(Vector2(1.00, 0.50), Vector2(0.84, 0.36), 0.10, Vector3(0, 1.66, 0.03), dark)
	# 柜顶杂物：旧皮箱 + 毯卷
	_frustum(Vector2(0.54, 0.30), Vector2(0.50, 0.27), 0.15, Vector3(-0.12, 1.76, 0.03), leather)
	_box(Vector3(0.10, 0.03, 0.03), Vector3(-0.12, 1.84, -0.13), metal)
	_prism(0.085, 0.085, 0.60, 8, Vector3(0.40, 1.84, 0.06), cloth, Vector3(0, 0, 90))
	# 右门（固定）+ 玻璃嵌板 + 合页
	_frustum(Vector2(0.45, 0.04), Vector2(0.44, 0.04), 1.38, Vector3(0.235, 0.22, -0.20), green)
	_box(Vector3(0.26, 0.50, 0.02), Vector3(0.235, 1.10, -0.225), glass)
	_box(Vector3(0.03, 0.12, 0.03), Vector3(0.06, 0.86, -0.235), metal)
	for hy: float in [0.42, 1.38]:
		_box(Vector3(0.03, 0.08, 0.03), Vector3(0.455, hy, -0.215), metal)
	# 左门（可开）
	_open_node = Node3D.new()
	_open_node.position = Vector3(-0.46, 0.22, -0.20)
	add_child(_open_node)
	_frustum(Vector2(0.45, 0.04), Vector2(0.44, 0.04), 1.38, Vector3(0.225, 0.0, 0.0), green, Vector3.ZERO, _open_node)
	_box(Vector3(0.26, 0.50, 0.02), Vector3(0.225, 0.88, -0.025), glass, Vector3.ZERO, _open_node)
	_box(Vector3(0.03, 0.12, 0.03), Vector3(0.40, 0.64, -0.035), metal, Vector3.ZERO, _open_node)
	_open_axis = Vector3.UP
	_open_angle = 1.9
	_ajar = 0.16
	_open_node.rotation = _open_axis * _ajar
	# 柜内隔板与杂物
	_box(Vector3(0.86, 0.03, 0.40), Vector3(0, 1.02, 0.03), old)
	_box(Vector3(0.86, 0.03, 0.40), Vector3(0, 0.52, 0.03), old)
	_prism(0.07, 0.06, 0.16, 8, Vector3(-0.22, 1.05, 0.0), ArtKit.surface_local("paint_white"))
	_frustum(Vector2(0.26, 0.20), Vector2(0.22, 0.18), 0.12, Vector3(0.18, 0.55, 0.0), cloth)
	_collider(Vector3(0.95, 1.76, 0.52), Vector3(0, 0.88, 0.03))

## 老式冰箱：四脚 + 压缩机底座 + 收分机身 + 顶部倒角 + 顶部杂物 + 上下两扇门（下门微敞、可开）+ 内部搁架
func _build_fridge() -> void:
	var white := ArtKit.surface_local("paint_white")
	var dark := ArtKit.surface_local("metal_dark")
	var metal := ArtKit.surface_local("metal")
	var rust := ArtKit.surface_local("rust")
	var glass := ArtKit.surface_local("glass_dark")
	var old := ArtKit.surface_local("wood_old")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_prism(0.04, 0.03, 0.09, 6, Vector3(sx * 0.30, 0.0, 0.02 + sz * 0.24), dark)
	_frustum(Vector2(0.70, 0.58), Vector2(0.72, 0.60), 0.13, Vector3(0, 0.08, 0.02), dark)
	_frustum(Vector2(0.60, 0.04), Vector2(0.60, 0.04), 0.07, Vector3(0, 0.11, -0.28), metal)
	# 机身（略收分）+ 顶部倒角
	_frustum(Vector2(0.72, 0.60), Vector2(0.70, 0.58), 1.24, Vector3(0, 0.21, 0.02), white)
	_frustum(Vector2(0.70, 0.58), Vector2(0.60, 0.48), 0.09, Vector3(0, 1.45, 0.02), white)
	# 顶部杂物：铁锅 + 纸箱
	_prism(0.15, 0.17, 0.07, 10, Vector3(-0.14, 1.54, 0.02), rust)
	_frustum(Vector2(0.26, 0.20), Vector2(0.24, 0.18), 0.15, Vector3(0.16, 1.54, 0.05), old)
	# 上门（冷冻室，固定）
	_frustum(Vector2(0.68, 0.05), Vector2(0.67, 0.05), 0.36, Vector3(0, 1.08, -0.30), white)
	_box(Vector3(0.04, 0.20, 0.04), Vector3(0.27, 1.18, -0.34), metal)
	# 下门（可开，铰链在左）
	_open_node = Node3D.new()
	_open_node.position = Vector3(-0.35, 0.24, -0.30)
	add_child(_open_node)
	_frustum(Vector2(0.68, 0.05), Vector2(0.67, 0.05), 0.80, Vector3(0.34, 0.0, 0.0), white, Vector3.ZERO, _open_node)
	_box(Vector3(0.04, 0.24, 0.04), Vector3(0.60, 0.52, -0.04), metal, Vector3.ZERO, _open_node)
	_box(Vector3(0.62, 0.74, 0.01), Vector3(0.34, 0.40, 0.03), ArtKit.surface_local("rubber"), Vector3.ZERO, _open_node)
	_open_axis = Vector3.UP
	_open_angle = 1.7
	_ajar = 0.10
	_open_node.rotation = _open_axis * _ajar
	# 内部：深色内胆 + 搁架 + 瓶子
	_box(Vector3(0.60, 0.76, 0.02), Vector3(0, 0.66, -0.28), glass)
	_box(Vector3(0.58, 0.02, 0.05), Vector3(0, 0.52, -0.30), metal)
	_box(Vector3(0.58, 0.02, 0.05), Vector3(0, 0.80, -0.30), metal)
	_prism(0.045, 0.04, 0.20, 8, Vector3(-0.14, 0.54, -0.30), ArtKit.surface_local("paint_green"))
	# 锈蚀斑
	_box(Vector3(0.26, 0.18, 0.01), Vector3(-0.16, 0.34, -0.335), rust)
	# 废弃感：整体轻微倾斜
	rotation.z = 0.03
	_collider(Vector3(0.76, 1.60, 0.64), Vector3(0, 0.80, 0.02))

## 厨柜：四条腿 + 收分柜体 + 台面 + 炉头与铁锅 + 瓷砖挡板 + 带托架的上层搁板 + 抽屉柜门
func _build_sideboard() -> void:
	var white := ArtKit.surface_local("paint_white")
	var dark := ArtKit.surface_local("metal_dark")
	var old := ArtKit.surface_local("wood_old")
	var tile := ArtKit.surface_local("tile")
	var metal := ArtKit.surface_local("metal")
	var rust := ArtKit.surface_local("rust")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_prism(0.04, 0.03, 0.10, 6, Vector3(sx * 0.42, 0.0, 0.03 + sz * 0.20), dark)
	_frustum(Vector2(0.95, 0.50), Vector2(0.93, 0.48), 0.74, Vector3(0, 0.10, 0.03), white)
	_frustum(Vector2(1.02, 0.56), Vector2(1.00, 0.54), 0.06, Vector3(0, 0.84, 0.03), dark)
	# 炉头与铁锅
	_prism(0.11, 0.10, 0.02, 10, Vector3(-0.24, 0.90, 0.0), rust)
	_prism(0.09, 0.08, 0.02, 10, Vector3(0.22, 0.90, 0.05), rust)
	_prism(0.10, 0.12, 0.09, 10, Vector3(-0.24, 0.92, 0.0), dark)
	# 瓷砖挡板与上层搁板（带托架）
	_frustum(Vector2(1.00, 0.04), Vector2(0.98, 0.04), 0.44, Vector3(0, 0.90, 0.27), tile)
	_frustum(Vector2(0.90, 0.22), Vector2(0.88, 0.20), 0.04, Vector3(0, 1.34, 0.16), old)
	for sx: float in [-0.36, 0.36]:
		_prism(0.02, 0.02, 0.20, 6, Vector3(sx, 1.16, 0.20), metal, Vector3(30, 0, 0))
	_prism(0.06, 0.055, 0.16, 8, Vector3(-0.28, 1.38, 0.16), ArtKit.surface_local("paint_green"))
	_prism(0.05, 0.05, 0.12, 8, Vector3(-0.12, 1.38, 0.18), ArtKit.surface_local("paint_white"))
	_frustum(Vector2(0.16, 0.14), Vector2(0.14, 0.12), 0.10, Vector3(0.24, 1.38, 0.16), rust)
	# 抽屉 + 右门（固定）
	_frustum(Vector2(0.45, 0.04), Vector2(0.44, 0.04), 0.15, Vector3(0.235, 0.66, -0.22), white)
	_box(Vector3(0.10, 0.025, 0.03), Vector3(0.235, 0.73, -0.25), metal)
	_frustum(Vector2(0.45, 0.04), Vector2(0.44, 0.04), 0.52, Vector3(0.235, 0.12, -0.22), white)
	_box(Vector3(0.03, 0.10, 0.03), Vector3(0.06, 0.38, -0.25), metal)
	# 左门（可开）
	_open_node = Node3D.new()
	_open_node.position = Vector3(-0.46, 0.12, -0.22)
	add_child(_open_node)
	_frustum(Vector2(0.45, 0.04), Vector2(0.44, 0.04), 0.52, Vector3(0.225, 0.0, 0.0), white, Vector3.ZERO, _open_node)
	_box(Vector3(0.03, 0.10, 0.03), Vector3(0.40, 0.26, -0.03), metal, Vector3.ZERO, _open_node)
	_box(Vector3(0.84, 0.03, 0.42), Vector3(0, 0.44, 0.03), old)
	_open_axis = Vector3.UP
	_open_angle = 1.8
	_ajar = 0.22
	_open_node.rotation = _open_axis * _ajar
	_collider(Vector3(0.98, 1.42, 0.58), Vector3(0, 0.71, 0.03))

# ---------------------------------------------------------------- 废弃车辆（车头朝 -Z）

func _build_car() -> void:
	var paints := ["rust", "paint_blue", "paint_white", "paint_green", "paint_red"]
	var paint := ArtKit.surface_local(paints[randi() % paints.size()])
	var dark := ArtKit.surface_local("metal_dark")
	var steel := ArtKit.surface_local("metal")
	var glass := ArtKit.surface_local("glass_dark")
	var rubber := ArtKit.surface_local("rubber")
	var snow := ArtKit.surface_local("snow")
	# 底盘与车身（带收分）
	_frustum(Vector2(1.72, 4.16), Vector2(1.80, 4.22), 0.30, Vector3(0, 0.42, 0), dark)
	_frustum(Vector2(1.80, 4.22), Vector2(1.74, 4.14), 0.28, Vector3(0, 0.72, 0), paint)
	# 发动机舱（引擎盖掀开后可见）
	_frustum(Vector2(1.40, 1.00), Vector2(1.40, 1.00), 0.26, Vector3(0, 0.74, -1.55), dark)
	_box(Vector3(0.34, 0.20, 0.24), Vector3(-0.42, 0.96, -1.60), ArtKit.surface_local("paint_blue"))
	# 引擎盖（铰链在后沿，可掀开）
	_open_node = Node3D.new()
	_open_node.position = Vector3(0, 1.00, -1.05)
	add_child(_open_node)
	_frustum(Vector2(1.64, 1.12), Vector2(1.56, 1.06), 0.06, Vector3(0, 0.0, -0.56), paint, Vector3.ZERO, _open_node)
	_open_axis = Vector3.RIGHT
	_open_angle = 0.9
	# 驾驶舱：梯形座舱（顶窄底宽）
	_frustum(Vector2(1.66, 1.90), Vector2(1.42, 1.56), 0.46, Vector3(0, 1.00, 0.30), glass)
	_frustum(Vector2(1.46, 1.60), Vector2(1.40, 1.52), 0.06, Vector3(0, 1.46, 0.30), paint)
	_frustum(Vector2(1.40, 1.50), Vector2(1.30, 1.36), 0.06, Vector3(0, 1.52, 0.30), snow)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.58, 1.18]:
			_frustum(Vector2(0.09, 0.09), Vector2(0.08, 0.08), 0.48, Vector3(sx * 0.78, 0.99, sz), paint)
	# 后备箱盖与积雪
	_frustum(Vector2(1.66, 0.92), Vector2(1.60, 0.86), 0.08, Vector3(0, 1.00, 1.62), paint)
	_frustum(Vector2(1.50, 0.78), Vector2(1.36, 0.66), 0.07, Vector3(0, 1.08, 1.62), snow)
	# 保险杠、进气格栅、车灯
	_prism(0.07, 0.07, 1.86, 8, Vector3(-0.93, 0.46, -2.14), steel, Vector3(0, 0, -90))
	_prism(0.07, 0.07, 1.86, 8, Vector3(-0.93, 0.46, 2.14), steel, Vector3(0, 0, -90))
	_frustum(Vector2(1.10, 0.05), Vector2(1.06, 0.05), 0.22, Vector3(0, 0.66, -2.10), dark)
	for sx: float in [-1.0, 1.0]:
		_blob(Vector3(0.12, 0.09, 0.05), Vector3(sx * 0.62, 0.80, -2.11), glass, Vector3.ZERO, null, 5, 8)
		_box(Vector3(0.22, 0.10, 0.04), Vector3(sx * 0.64, 0.82, 2.10), ArtKit.surface_local("paint_red"))
	# 车轮（部分缺失或瘪胎）
	for sx: float in [-0.9, 0.9]:
		for sz: float in [-1.35, 1.35]:
			if randf() < 0.25:
				continue
			var flat := randf() < 0.4
			var r := 0.28 if flat else 0.34
			_prism(r, r, 0.24, 12, Vector3(sx - 0.12, r, sz), rubber, Vector3(0, 0, -90))
			_prism(r * 0.55, r * 0.55, 0.26, 10, Vector3(sx - 0.13, r, sz), steel, Vector3(0, 0, -90))
	_collider(Vector3(1.8, 1.5, 4.2), Vector3(0, 0.75, 0))

# ---------------------------------------------------------------- 补给箱

func _build_crate() -> void:
	var paints := ["paint_green", "paint_green", "wood_old", "paint_blue"]
	var body_mat := ArtKit.surface_local(paints[randi() % paints.size()])
	var dark := ArtKit.surface_local("wood_dark")
	var old := ArtKit.surface_local("wood_old")
	var metal := ArtKit.surface_local("metal_dark")
	var rope := ArtKit.surface_local("cloth")
	_frustum(Vector2(0.88, 0.88), Vector2(0.92, 0.92), 0.52, Vector3(0, 0.06, 0), body_mat)
	# 底枕与包角
	for sz: float in [-0.3, 0.3]:
		_frustum(Vector2(0.94, 0.10), Vector2(0.94, 0.10), 0.06, Vector3(0, 0.0, sz), dark)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_frustum(Vector2(0.07, 0.07), Vector2(0.07, 0.07), 0.58, Vector3(sx * 0.44, 0.02, sz * 0.44), dark)
		# 绳提手
		_prism(0.018, 0.018, 0.22, 6, Vector3(sx * 0.48, 0.30, -0.11), rope, Vector3(-90, 0, 0))
	# 箱内（开盖后可见）
	_box(Vector3(0.80, 0.02, 0.80), Vector3(0, 0.585, 0), dark)
	_prism(0.07, 0.065, 0.12, 8, Vector3(-0.18, 0.58, 0.10), ArtKit.surface_local("paint_red"))
	_frustum(Vector2(0.26, 0.18), Vector2(0.24, 0.16), 0.08, Vector3(0.16, 0.59, -0.12), ArtKit.surface_local("cloth"))
	# 箱盖（铰链在后沿）
	_open_node = Node3D.new()
	_open_node.position = Vector3(0, 0.58, 0.45)
	add_child(_open_node)
	_frustum(Vector2(0.94, 0.94), Vector2(0.90, 0.90), 0.07, Vector3(0, 0.0, -0.45), old, Vector3.ZERO, _open_node)
	for sz: float in [-0.20, -0.70]:
		_frustum(Vector2(0.94, 0.09), Vector2(0.92, 0.08), 0.03, Vector3(0, 0.07, sz), dark, Vector3.ZERO, _open_node)
	_box(Vector3(0.14, 0.10, 0.03), Vector3(0, 0.03, -0.93), metal, Vector3.ZERO, _open_node)
	_open_axis = Vector3.RIGHT
	_open_angle = 1.25
	_collider(Vector3(0.94, 0.68, 0.94), Vector3(0, 0.34, 0))

# ---------------------------------------------------------------- 状态与交互

func _refresh_open() -> void:
	if _open_node == null:
		return
	var target := _open_angle if searches_left <= 0 else _ajar
	_open_node.rotation = _open_axis * target

func set_player_in_range(value: bool) -> void:
	player_in_range = value
	_update_label()

func _update_label() -> void:
	if label_node == null:
		return
	var type_name: String = String({"house": "房屋家具", "car": "废弃车辆", "crate": "补给箱"}.get(loot_type, "资源点"))
	label_node.text = "[E] 搜刮 %s（剩余 %d）" % [type_name, searches_left]

func setup_label() -> void:
	# 兼容旧调用：仅补建标签
	if label_node == null:
		label_node = Label3D.new()
		label_node.name = "LootLabel"
		label_node.position = Vector3(0, 1.9, 0)
		label_node.font_size = 48
		label_node.pixel_size = 0.01
		label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label_node.visible = false
		add_child(label_node)
	_update_label()

func search() -> Array:
	if searches_left <= 0:
		return []
	searches_left -= 1
	refill_timer = 0.0
	_update_label()
	_refresh_open()
	AudioKit.play_at("door", global_position + Vector3(0, 0.8, 0), -9.0, 1.25)
	var results: Array = []
	var table: Array = LOOT_TABLE.get(loot_type, [])
	var picks := 2 + randi() % 2
	if PerkManager.has_perk("lucky_seed"):
		picks += 1
	for i in range(picks):
		var entry := _weighted_pick(table)
		if entry.is_empty():
			continue
		var id: String = entry[0]
		var min_c: int = entry[1]
		var max_c: int = entry[2]
		var count := min_c + randi() % (max_c - min_c + 1)
		var quality := 1 + randi() % 2
		var added := Inventory.add(id, count, quality)
		if added > 0:
			results.append({"id": id, "count": added, "quality": quality})
	return results

func _weighted_pick(table: Array) -> Array:
	if table.is_empty():
		return []
	var total := 0
	for entry in table:
		total += int(entry[3])
	if total <= 0:
		return []
	var roll := randi() % total
	for entry in table:
		roll -= int(entry[3])
		if roll < 0:
			return entry
	return table[0]
