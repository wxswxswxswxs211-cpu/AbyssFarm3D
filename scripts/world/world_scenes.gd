extends "res://scripts/world/world_builder.gd"

## 第 7 周场景内容：苏式核灾废土——木屋（izba）、面板楼、砖楼、公交站、尖桩栅栏、
## 松林与积雪。继承 world_builder.gd 的合批几何工具；所有玩法坐标沿用第 1—5 周。

const TOWN_HOUSES := [
	{"pos": Vector3(-40, 0, -30), "w": 7.0, "d": 6.0, "floors": 1, "wall": "wood_old", "trim": "paint_blue",
		"roof": "gable", "door": "e", "enterable": true, "chimney": true, "rise": 1.8},
	{"pos": Vector3(-22, 0, -46), "w": 6.0, "d": 5.0, "floors": 2, "wall": "brick", "trim": "paint_white",
		"roof": "flat", "door": "e"},
	{"pos": Vector3(18, 0, -52), "w": 6.0, "d": 6.0, "floors": 2, "wall": "brick", "trim": "paint_white",
		"roof": "flat", "door": "w", "enterable": true},
	{"pos": Vector3(42, 0, -28), "w": 8.0, "d": 6.0, "floors": 1, "wall": "plaster_dirty", "trim": "wood_dark",
		"roof": "collapsed", "door": "w"},
	{"pos": Vector3(54, 0, 6), "w": 6.0, "d": 6.0, "floors": 2, "wall": "panel", "trim": "paint_white",
		"roof": "flat", "door": "w", "enterable": true},
	{"pos": Vector3(-52, 0, 10), "w": 7.0, "d": 5.0, "floors": 1, "wall": "wood_old", "trim": "paint_white",
		"roof": "gable", "door": "e", "chimney": true, "rise": 1.7},
	{"pos": Vector3(-30, 0, 34), "w": 6.0, "d": 6.0, "floors": 1, "wall": "brick", "trim": "wood_dark",
		"roof": "gable", "door": "e", "chimney": true, "rise": 1.6},
	{"pos": Vector3(28, 0, 40), "w": 8.0, "d": 6.0, "floors": 2, "wall": "plaster_dirty", "trim": "paint_white",
		"roof": "flat", "door": "w"},
]

## 镇外装饰性面板楼（不可进入，仅构成天际线与街区感）
const PANEL_BLOCKS := [
	{"pos": Vector3(-74, 0, -62), "w": 16.0, "d": 9.0, "floors": 5, "yaw": 0.15},
	{"pos": Vector3(76, 0, -44), "w": 14.0, "d": 9.0, "floors": 5, "yaw": -0.1},
	{"pos": Vector3(-70, 0, 44), "w": 14.0, "d": 8.0, "floors": 4, "yaw": 0.0},
	{"pos": Vector3(72, 0, 48), "w": 16.0, "d": 9.0, "floors": 5, "yaw": 0.2},
	{"pos": Vector3(-20, 0, -82), "w": 18.0, "d": 9.0, "floors": 5, "yaw": 1.57},
	{"pos": Vector3(24, 0, -86), "w": 16.0, "d": 9.0, "floors": 4, "yaw": 1.57},
]

## 无线电塔红灯与撤离点绿灯的位置（由 main.gd 创建信标节点）
var beacon_red := Vector3(26.5, 16.4, -50.5)
var beacon_green := Vector3(0.0, 3.4, -118.0)

var _reserved: Array[Rect2] = []

func _reserve(center: Vector3, size: Vector2, margin: float = 1.0) -> void:
	_reserved.append(Rect2(center.x - size.x * 0.5 - margin, center.z - size.y * 0.5 - margin,
		size.x + margin * 2.0, size.y + margin * 2.0))

func reserve_point(pos: Vector3, radius: float = 1.5) -> void:
	_reserve(pos, Vector2(radius * 2.0, radius * 2.0), 0.0)

func _blocked(p: Vector3, margin: float = 0.0) -> bool:
	var pt := Vector2(p.x, p.z)
	for r in _reserved:
		if r.grow(margin).has_point(pt):
			return true
	return false

func build_all() -> void:
	terrain()
	farm()
	town()
	road()
	level()
	backdrop()
	scatter()
	grass(1400)
	commit()

# ---------------------------------------------------------------- 地形

func terrain() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.collision_layer = 1
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(320, 320)
	mesh.mesh = plane
	mesh.material_override = ArtKit.ground()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(320, 0.2, 320)
	shape.shape = box_shape
	shape.position = Vector3(0, -0.1, 0)
	ground.add_child(shape)
	root.add_child(ground)

	# 外围大地（纯视觉），让地平线延伸到雾里
	var outer := MeshInstance3D.new()
	var outer_plane := PlaneMesh.new()
	outer_plane.size = Vector2(2800, 2800)
	outer.mesh = outer_plane
	outer.position = Vector3(0, -0.04, 0)
	outer.material_override = ArtKit.ground()
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(outer)

	# 地图边界空气墙：防止走出地面后无限坠落
	for side: float in [-1.0, 1.0]:
		collider("Bounds", Vector3(side * 160.5, 20.0, 0), Vector3(1.0, 40.0, 322.0))
		collider("Bounds", Vector3(0, 20.0, side * 160.5), Vector3(322.0, 40.0, 1.0))
	_reserve(Vector3(0, 0, -45), Vector2(13.0, 196.0), 0.0)

# ---------------------------------------------------------------- 农场

func farm() -> void:
	var g := "Farm"
	_reserve(Vector3(0, 0, 12), Vector2(27.0, 23.0), 0.5)
	box(g, "dirt", Vector3(0, 0.015, 12), Vector3(26, 0.03, 22))
	# 农舍：俄式木屋，门朝北（-Z），可进入；门偏西，避开门前 porch 上的床
	house(g, Vector3(-12, 0, 14), 6.0, 6.0, 2.9, {
		"wall": "wood_old", "trim": "paint_blue", "roof": "gable", "roof_mat": "roof_asbestos",
		"door": "n", "door_offset": -1.6, "enterable": true, "rise": 1.8, "chimney": true,
	})
	porch(g, Vector3(-12, 0, 11.0), 6.0, 1.9)
	tool_shed(g, Vector3(9, 0, 12))
	trough(g, Vector3(-9, 0, 19))
	well(g, Vector3(-5, 0, 21))
	scarecrow(g, Vector3(-2, 0, 17.8))
	hay_bales(g, Vector3(7.5, 0, 20.5))
	greenhouse(g, Vector3(10, 0, 18.5))
	tractor(g, Vector3(-9.6, 0, 4.6), 0.45)
	barrel(g, Vector3(11, 0, 6), "paint_blue")
	barrel(g, Vector3(11.7, 0, 6.5), "rust")
	collider(g, Vector3(11.3, 0.45, 6.2), Vector3(1.3, 0.9, 1.2))
	woodpile(g, Vector3(-15.9, 0, 14))
	# 尖桩栅栏（北侧留出大门）
	picket_fence(g, Vector3(-13.4, 0, 0.6), Vector3(-2.6, 0, 0.6), 0.35)
	picket_fence(g, Vector3(2.6, 0, 0.6), Vector3(13.4, 0, 0.6), 0.35)
	picket_fence(g, Vector3(13.4, 0, 0.6), Vector3(13.4, 0, 23.4), 0.3)
	picket_fence(g, Vector3(13.4, 0, 23.4), Vector3(-13.4, 0, 23.4), 0.3)
	picket_fence(g, Vector3(-13.4, 0, 23.4), Vector3(-13.4, 0, 0.6), 0.3)
	# 通往公路的土路
	box(g, "soil", Vector3(0, 0.012, -2.6), Vector3(2.8, 0.024, 6.8))

func porch(g: String, c: Vector3, width: float, depth: float) -> void:
	box(g, "wood_old", Vector3(c.x, 0.03, c.z - depth * 0.5), Vector3(width + 0.3, 0.06, depth))
	for sx: float in [-1.0, 1.0]:
		for k: float in [0.1, 0.94]:
			box(g, "wood_post", Vector3(c.x + sx * (width * 0.5 + 0.05), 1.2, c.z - depth * k),
				Vector3(0.12, 2.4, 0.12))
	box_rot(g, "roof_asbestos", Vector3(c.x, 2.52, c.z - depth * 0.5), Vector3(width + 0.8, 0.1, depth + 0.6),
		Basis(Vector3.RIGHT, -0.18))
	box_rot(g, "snow", Vector3(c.x, 2.62, c.z - depth * 0.5), Vector3(width + 0.5, 0.10, depth + 0.3),
		Basis(Vector3.RIGHT, -0.18))

func tool_shed(g: String, c: Vector3) -> void:
	box(g, "wood_old", c + Vector3(0.6, 1.0, 0), Vector3(0.08, 2.0, 3.0))
	box(g, "wood_old", c + Vector3(0, 1.0, -1.5), Vector3(1.2, 2.0, 0.08))
	box(g, "wood_old", c + Vector3(0, 1.0, 1.5), Vector3(1.2, 2.0, 0.08))
	box_rot(g, "roof_asbestos", c + Vector3(-0.1, 2.12, 0), Vector3(1.8, 0.08, 3.4), Basis(Vector3.BACK, 0.22))
	box_rot(g, "snow", c + Vector3(-0.1, 2.22, 0), Vector3(1.6, 0.09, 3.2), Basis(Vector3.BACK, 0.22))
	box(g, "wood_dark", c + Vector3(0.42, 1.2, 0), Vector3(0.3, 0.05, 2.6))
	box(g, "rust", c + Vector3(0.42, 1.32, -0.8), Vector3(0.2, 0.2, 0.2))
	box(g, "paint_blue", c + Vector3(0.42, 1.34, 0.5), Vector3(0.18, 0.24, 0.18))
	beam(g, "wood_post", c + Vector3(-0.35, 0.0, -0.8), c + Vector3(0.35, 1.6, -0.8), 0.025, 5)
	box_rot(g, "metal_dark", c + Vector3(0.36, 1.6, -0.8), Vector3(0.06, 0.22, 0.2), Basis(Vector3.BACK, -0.4))
	beam(g, "wood_post", c + Vector3(-0.35, 0.0, 0.6), c + Vector3(0.35, 1.4, 0.6), 0.025, 5)
	box_rot(g, "metal_dark", c + Vector3(0.37, 1.42, 0.6), Vector3(0.05, 0.3, 0.22), Basis(Vector3.BACK, -0.45))
	collider(g, c + Vector3(0, 1.0, 0), Vector3(1.3, 2.0, 3.1))

func trough(g: String, c: Vector3) -> void:
	box(g, "wood_old", c + Vector3(0, 0.25, 0.7), Vector3(3.0, 0.5, 0.1))
	box(g, "wood_old", c + Vector3(0, 0.25, -0.7), Vector3(3.0, 0.5, 0.1))
	box(g, "wood_old", c + Vector3(1.45, 0.25, 0), Vector3(0.1, 0.5, 1.5))
	box(g, "wood_old", c + Vector3(-1.45, 0.25, 0), Vector3(0.1, 0.5, 1.5))
	box(g, "glass_dark", c + Vector3(0, 0.36, 0), Vector3(2.8, 0.04, 1.3))
	box(g, "snow", c + Vector3(0, 0.40, 0), Vector3(2.6, 0.05, 1.1))
	collider(g, c + Vector3(0, 0.25, 0), Vector3(3.0, 0.5, 1.5))

func well(g: String, c: Vector3) -> void:
	cyl(g, "stone", c, 0.95, 0.75, 10)
	cyl(g, "glass_dark", c + Vector3(0, 0.70, 0), 0.72, 0.06, 10)
	cyl(g, "snow", c + Vector3(0, 0.74, 0), 0.70, 0.05, 10)
	for sx: float in [-1.0, 1.0]:
		box(g, "wood_post", c + Vector3(sx * 0.85, 1.25, 0), Vector3(0.12, 2.5, 0.12))
	box(g, "wood_post", c + Vector3(0, 2.3, 0), Vector3(1.9, 0.1, 0.1))
	box_rot(g, "wood_old", c + Vector3(0, 2.62, 0.32), Vector3(2.2, 0.06, 0.95), Basis(Vector3.RIGHT, 0.6))
	box_rot(g, "wood_old", c + Vector3(0, 2.62, -0.32), Vector3(2.2, 0.06, 0.95), Basis(Vector3.RIGHT, -0.6))
	box_rot(g, "snow", c + Vector3(0, 2.70, 0.32), Vector3(2.0, 0.07, 0.85), Basis(Vector3.RIGHT, 0.6))
	box_rot(g, "snow", c + Vector3(0, 2.70, -0.32), Vector3(2.0, 0.07, 0.85), Basis(Vector3.RIGHT, -0.6))
	cyl(g, "wood_post", c + Vector3(-0.7, 2.05, 0), 0.07, 1.4, 6, -1.0, Basis(Quaternion(Vector3.UP, Vector3.RIGHT)))
	collider(g, c + Vector3(0, 0.4, 0), Vector3(1.7, 0.8, 1.7))

func scarecrow(g: String, c: Vector3) -> void:
	box(g, "wood_post", c + Vector3(0, 1.0, 0), Vector3(0.09, 2.0, 0.09))
	box(g, "wood_post", c + Vector3(0, 1.45, 0), Vector3(1.5, 0.07, 0.07))
	sculpt(g,"khaki",T(c+Vector3.UP*1.24),ArtKit.blob_mesh(Vector3(.31,.42,.19)))
	for side:float in [-1.,1.]:
		beam(g,"khaki",c+Vector3(.12*side,1.47,0),c+Vector3(.63*side,1.41,0),.14,7,.08)
		beam(g,"cloth",c+Vector3(.55*side,1.41,0),c+Vector3(.58*side,1.41,0),.097)
		sculpt(g,"rubber",T(c+Vector3(.056*side,1.82,-.155)),ArtKit.blob_mesh(Vector3(.027,.019,.017)))
	sculpt(g,"cloth",T(c+Vector3.UP*1.78),ArtKit.blob_mesh(Vector3(.17,.21,.17)))
	cyl(g,"paint_red",c+Vector3.UP*1.57,.16,.09,9)
	beam(g,"paint_red",c+Vector3(.14,1.61,-.09),c+Vector3(.21,1.23,-.18),.05,4)
	cyl(g,"wood_dark",c+Vector3.UP*1.916,.29,.036,12,.26)
	cyl(g,"wood_dark",c+Vector3.UP*1.948,.162,.16,10,.119)
	cyl(g,"snow",c+Vector3.UP*2.096,.127,.032,10,.098)

func hay_bales(g: String, c: Vector3) -> void:
	var lying := Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	cyl(g, "khaki", c + Vector3(-0.55, 0.55, -0.6), 0.55, 1.1, 10, -1.0, lying)
	cyl(g, "khaki", c + Vector3(-0.55, 0.55, 0.6), 0.55, 1.1, 10, -1.0, lying)
	cyl(g, "khaki", c + Vector3(0.6, 0.55, 0.0), 0.55, 1.1, 10, -1.0, lying)
	cyl(g, "khaki", c + Vector3(0.0, 1.5, 0.0), 0.55, 1.1, 10, -1.0, lying)
	for x:float in [.2,.83]:
		cyl(g,"wood_old",c+Vector3(x,1.50,0),.558,.041,10,-1.,lying)
		for z:float in [-.6,.6]:
			cyl(g,"wood_old",c+Vector3(x-.55,.55,z),.558,.041,10,-1.,lying)
	sculpt(g,"snow",T(c+Vector3(.53,2,0)),ArtKit.blob_mesh(Vector3(.61,.10,.34)))
	collider(g, c + Vector3(0, 0.55, 0), Vector3(2.4, 1.1, 2.4))

func greenhouse(g: String, c: Vector3) -> void:
	var w := 3.2
	var d := 4.6
	var h := 2.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			box(g, "metal_dark", c + Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.06, h, 0.06))
		box(g, "metal_dark", c + Vector3(sx * w * 0.5, h, 0), Vector3(0.06, 0.06, d))
	box(g, "metal_dark", c + Vector3(0, h + 0.8, 0), Vector3(0.06, 0.06, d))
	for sz: float in [-1.0, 0.0, 1.0]:
		beam(g, "metal_dark", c + Vector3(-w * 0.5, h, sz * d * 0.5), c + Vector3(0, h + 0.8, sz * d * 0.5), 0.03, 4)
		beam(g, "metal_dark", c + Vector3(w * 0.5, h, sz * d * 0.5), c + Vector3(0, h + 0.8, sz * d * 0.5), 0.03, 4)
	box(g, "glass_dark", c + Vector3(-w * 0.5, h * 0.5, -d * 0.25), Vector3(0.03, h - 0.2, d * 0.45))
	box(g, "glass_dark", c + Vector3(w * 0.5, h * 0.5, d * 0.25), Vector3(0.03, h - 0.2, d * 0.45))
	box(g, "soil", c + Vector3(0, 0.2, 0), Vector3(w - 0.8, 0.4, d - 1.2))
	collider(g, c + Vector3(0, 0.2, 0), Vector3(w - 0.8, 0.4, d - 1.2))
	box_rot(g, "metal_dark", c + Vector3(w * 0.5 + 0.5, 0.4, -d * 0.3), Vector3(0.06, 2.0, 0.06), Basis(Vector3.BACK, -1.2))

func tractor(g: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	box_b(g, "paint_green", xf * T(Vector3(0, 1.0, 0.2)), Vector3(1.0, 0.75, 1.9))
	box_b(g, "paint_green", xf * T(Vector3(0, 1.15, -1.2)), Vector3(0.8, 0.5, 1.2))
	box_b(g, "metal_dark", xf * T(Vector3(0, 0.7, -1.85)), Vector3(0.9, 0.6, 0.1))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.2, 1.0]:
			box_b(g, "metal_dark", xf * T(Vector3(sx * 0.5, 1.9, sz)), Vector3(0.06, 1.1, 0.06))
	box_b(g, "rust", xf * T(Vector3(0, 2.48, 0.4)), Vector3(1.2, 0.06, 1.4))
	box_b(g, "snow", xf * T(Vector3(0, 2.55, 0.4)), Vector3(1.1, 0.07, 1.3))
	box_b(g, "rubber", xf * T(Vector3(0, 1.5, 0.95)), Vector3(0.5, 0.5, 0.1))
	cyl(g, "metal_dark", xf * Vector3(0.3, 1.4, -1.5), 0.045, 0.9, 6)
	var wheel_basis := xf.basis * Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	for sx: float in [-1.0, 1.0]:
		cyl(g, "rubber", xf * Vector3(sx * 0.75 - 0.18, 0.72, 0.75), 0.72, 0.36, 12, -1.0, wheel_basis)
		cyl(g, "rubber", xf * Vector3(sx * 0.6 - 0.13, 0.42, -1.45), 0.42, 0.26, 10, -1.0, wheel_basis)
	collider_b(g, xf * T(Vector3(0, 1.0, -0.2)), Vector3(1.9, 2.0, 3.6))

func woodpile(g: String, c: Vector3) -> void:
	var lying := Basis(Quaternion(Vector3.UP, Vector3.BACK))
	for row in range(4):
		for col in range(6):
			cyl(g, "bark", c + Vector3(float(col) * 0.27 + float(row % 2) * 0.13, 0.13 + float(row) * 0.24, -0.5),
				0.13, 1.0, 6, -1.0, lying)
	box(g, "snow", c + Vector3(0.75, 1.02, 0), Vector3(1.7, 0.08, 0.9))
	collider(g, c + Vector3(0.75, 0.5, 0), Vector3(1.8, 1.0, 1.0))

# ---------------------------------------------------------------- 小镇

func town() -> void:
	var g := "Town"
	for cfg: Dictionary in TOWN_HOUSES:
		var pos: Vector3 = cfg["pos"]
		var w: float = cfg["w"]
		var d: float = cfg["d"]
		var opts := cfg.duplicate()
		if not opts.has("roof_mat"):
			opts["roof_mat"] = "roof_asbestos" if String(cfg["roof"]) == "gable" else "roof_slate"
		house(g, pos, w, d, 3.0, opts)
		_reserve(pos, Vector2(w, d), 2.0)
		rubble(g, pos + Vector3(w * 0.5 + 1.2, 0, d * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0)), 1.6, 9,
			[String(cfg["wall"]), "concrete_dark", "wood_dark"])
		plank(g, pos + Vector3(-w * 0.5 - 1.0, 0, rng.randf_range(-2.0, 2.0)), 1.6, rng.randf() * TAU)
		# 两层楼加阳台
		if int(cfg["floors"]) == 2:
			balcony(g, Transform3D(Basis.IDENTITY, pos + Vector3(w * 0.2, 0, d * 0.5)), 3.0)
			balcony(g, Transform3D(Basis(Vector3.UP, PI), pos + Vector3(-w * 0.2, 0, -d * 0.5)), 3.0)
	# 镇外面板楼
	for blk: Dictionary in PANEL_BLOCKS:
		var bp: Vector3 = blk["pos"]
		panel_block(g, bp, float(blk["w"]), float(blk["d"]), int(blk["floors"]), float(blk["yaw"]))
		_reserve(bp, Vector2(float(blk["w"]) + 2.0, float(blk["d"]) + 2.0), 1.0)
	# 路灯（夜间点亮）：沿公路两侧交替
	var lamp_z := [-68.0, -50.0, -26.0, 4.0]
	for i in range(lamp_z.size()):
		var sx := 4.9 if i % 2 == 0 else -4.9
		lamp_post(g, Vector3(sx, 0, lamp_z[i]), -PI * 0.5 if sx > 0.0 else PI * 0.5)
	# 公交车残骸与公交站
	bus(g, Vector3(-13.5, 0, -22.0), 0.5)
	_reserve(Vector3(-13.5, 0, -22.0), Vector2(4.0, 10.0), 1.0)
	bus_stop(g, Vector3(9.6, 0, -44.0), -PI * 0.5)
	_reserve(Vector3(9.6, 0, -44.0), Vector2(4.0, 4.0), 0.5)
	# 断墙
	ruin_wall(g, Vector3(30, 0, -12), 6.0, 2.6, 0.3, "brick")
	ruin_wall(g, Vector3(-16, 0, 19), 5.0, 2.2, 1.2, "concrete")
	ruin_wall(g, Vector3(13, 0, 27), 7.0, 2.8, -0.4, "plaster_dirty")
	ruin_wall(g, Vector3(36, 0, 22), 4.5, 2.0, 2.0, "brick")
	ruin_wall(g, Vector3(-34, 0, -8), 5.5, 2.4, -1.0, "concrete")
	for p: Vector3 in [Vector3(30, 0, -12), Vector3(-16, 0, 19), Vector3(13, 0, 27), Vector3(36, 0, 22), Vector3(-34, 0, -8)]:
		_reserve(p, Vector2(7.0, 7.0), 0.5)
	# 检查站杂物
	tire_stack(g, Vector3(9.5, 0, -34.0), 3)
	barrel(g, Vector3(10.6, 0, -33.0), "rust")
	barrel(g, Vector3(-9.0, 0, -40.0), "hazard")
	barrel(g, Vector3(-9.8, 0, -40.8), "rust", true)
	jersey_barrier(g, Vector3(8.5, 0, -24.0), 0.3)
	jersey_barrier(g, Vector3(-9.5, 0, -12.0), -0.2)
	picket_fence(g, Vector3(24, 0, -20), Vector3(34, 0, -20), 0.45)
	picket_fence(g, Vector3(-26, 0, -14), Vector3(-26, 0, -4), 0.45)

func bus(g: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	box_b(g, "paint_white", xf * T(Vector3(0, 1.55, 0)), Vector3(2.5, 2.3, 9.0))
	box_b(g, "glass_dark", xf * T(Vector3(1.26, 1.95, 0)), Vector3(0.04, 0.8, 8.0))
	box_b(g, "glass_dark", xf * T(Vector3(-1.26, 1.95, 0)), Vector3(0.04, 0.8, 8.0))
	box_b(g, "glass_dark", xf * T(Vector3(0, 1.95, -4.51)), Vector3(2.2, 0.9, 0.04))
	box_b(g, "rust", xf * T(Vector3(0, 0.75, 0)), Vector3(2.52, 0.5, 9.02))
	box_b(g, "hazard", xf * T(Vector3(0, 1.25, 0)), Vector3(2.54, 0.12, 9.04))
	box_b(g, "snow", xf * T(Vector3(0, 2.76, 0)), Vector3(2.3, 0.12, 8.6))
	var wheel_basis := xf.basis * Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-3.0, 2.6]:
			cyl(g, "rubber", xf * Vector3(sx * 1.15 - 0.14, 0.5, sz), 0.5, 0.28, 10, -1.0, wheel_basis)
	for s:float in [-1.,1.]:
		for j in 9:
			box_b(g,"metal",xf*T(Vector3(s*1.283,1.95,j-4)),Vector3(.065,.87,.07))
		box_b(g,"metal_dark",xf*T(Vector3(s*.84,.98,-4.54)),Vector3(.45,.24,.08))
		box_b(g,"paint_white",xf*T(Vector3(s*.84,.99,-4.59)),Vector3(.35,.14,.04))
		for z:float in [-3.,2.6]:
			cyl(g,"rust",xf*Vector3(s*1.15-.16,.5,z),.295,.32,12,-1.,wheel_basis)
	box_b(g,"metal",xf*T(Vector3(0,1.93,-4.55)),Vector3(.11,.97,.07))
	for j in 6:
		box_b(g,"metal_dark",xf*T(Vector3(0,.65+j*.08,-4.54)),Vector3(.97,.048,.084))
	collider_b(g, xf * T(Vector3(0, 1.35, 0)), Vector3(2.5, 2.7, 9.0))

func _lamp_light(pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.5)
	light.omni_range = 15.0
	light.light_energy = 0.0
	light.shadow_enabled = false
	light.position = pos
	group("Lamps").add_child(light)
	lamp_lights.append(light)

## 独立路灯：灯臂沿局部 +Z 伸出，灯头在夜间发光
func lamp_post(g: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	cyl(g, "metal_dark", c, 0.07, 5.2, 7, 0.05)
	box_b(g, "metal_dark", xf * T(Vector3(0, 5.15, 0.55)), Vector3(0.06, 0.06, 1.2))
	box_b(g, "metal_dark", xf * T(Vector3(0, 5.1, 1.1)), Vector3(0.24, 0.1, 0.4))
	box_b(g, "snow", xf * T(Vector3(0, 5.17, 1.1)), Vector3(0.22, 0.05, 0.36))
	box_b("nightglow", "glow:glow_warm", xf * T(Vector3(0, 5.03, 1.1)), Vector3(0.2, 0.04, 0.32))
	_lamp_light(xf * Vector3(0, 4.8, 1.1))

# ---------------------------------------------------------------- 公路

func road() -> void:
	var g := "Road"
	box(g, "asphalt", Vector3(0, 0.02, -45), Vector3(8.0, 0.04, 190.0))
	for sx: float in [-3.7, 3.7]:
		box(g, "road_line", Vector3(sx, 0.045, -45), Vector3(0.14, 0.012, 190.0))
	for i in range(24):
		box(g, "road_line", Vector3(0, 0.045, -138.0 + float(i) * 8.0), Vector3(0.18, 0.012, 3.2))
	for i in range(28):
		var z := rng.randf_range(-138.0, 48.0)
		var x := rng.randf_range(-3.5, 3.5)
		box_rot(g, "concrete_dark", Vector3(x, 0.043, z),
			Vector3(rng.randf_range(0.04, 0.09), 0.01, rng.randf_range(0.8, 3.0)),
			Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)))
	for i in range(9):
		box(g, "#1b1b1c", Vector3(rng.randf_range(-2.6, 2.6), 0.042, rng.randf_range(-136.0, 46.0)),
			Vector3(rng.randf_range(1.0, 2.6), 0.01, rng.randf_range(1.5, 4.0)))
	# 路肩雪堆
	for i in range(12):
		var z0 := -138.0 + float(i) * 15.5
		if absf(z0 - 12.0) < 14.0:
			continue
		snow_bank(g, Vector3(4.5, 0, z0), Vector3(4.5, 0, z0 + 13.0), 1.0)
		snow_bank(g, Vector3(-4.5, 0, z0), Vector3(-4.5, 0, z0 + 13.0), 1.0)
	guardrail(g, Vector3(4.6, 0, -100), Vector3(4.6, 0, -66))
	guardrail(g, Vector3(-4.6, 0, -40), Vector3(-4.6, 0, -6))
	var prev := Vector3.ZERO
	for i in range(8):
		var z := -132.0 + float(i) * 25.0
		var base := Vector3(5.8, 0, z)
		power_pole(g, base)
		if i > 0:
			wires(g, prev + Vector3(0, 7.45, 0), base + Vector3(0, 7.45, 0), 0.9)
		prev = base
	road_sign(g, Vector3(4.9, 0, -7.0), PI * 0.5)
	road_sign(g, Vector3(-4.9, 0, 30.0), -PI * 0.5, "paint_white")
	road_sign(g, Vector3(4.9, 0, -106.0), PI * 0.5, "paint_green")
	# 公路检查站
	jersey_barrier(g, Vector3(-2.3, 0, -84.0), 0.15)
	jersey_barrier(g, Vector3(2.5, 0, -86.0), -0.1)
	tire_stack(g, Vector3(3.4, 0, -83.0), 3)
	barrel(g, Vector3(-3.5, 0, -86.2), "rust")
	barrel(g, Vector3(-3.0, 0, -87.4), "hazard", true)

func guardrail(g: String, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	var dir := d / length
	var count := maxi(1, int(length / 3.0))
	for i in range(count + 1):
		var p := a + dir * (length * float(i) / float(count))
		box(g, "metal_dark", p + Vector3(0, 0.35, 0), Vector3(0.08, 0.7, 0.08))
		if i < count and rng.randf() > 0.12:
			var mid := p + dir * (length / float(count) * 0.5)
			box_rot(g, "metal", mid + Vector3(0, 0.58, 0),
				Vector3(length / float(count), 0.26, 0.05), Basis(Vector3.UP, atan2(-dir.z, dir.x)))

# ---------------------------------------------------------------- 关卡地标

func level() -> void:
	var g := "Level"
	_reserve(Vector3(22, 0, -46), Vector2(5.0, 5.0), 0.5)
	_reserve(Vector3(26.5, 0, -50.5), Vector2(3.0, 3.0), 0.5)
	radio_tower(g, Vector3(26.5, 0, -50.5))
	var e := Vector3(0, 0, -118)
	_reserve(e, Vector2(20.0, 14.0), 0.0)
	sandbags(g, e + Vector3(-4.2, 0, 2.6), e + Vector3(-1.3, 0, 3.7), 3)
	sandbags(g, e + Vector3(1.3, 0, 3.7), e + Vector3(4.2, 0, 2.6), 3)
	truck(g, Vector3(-7.0, 0, -121.0), 0.35)
	box(g, "metal_dark", e + Vector3(0, 1.6, 0), Vector3(0.12, 3.2, 0.12))
	box(g, "hazard", e + Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5))
	barrel(g, e + Vector3(5.2, 0, 0.5), "paint_green")
	crate_prop(g, e + Vector3(4.6, 0, -1.2), 0.4)
	crate_prop(g, e + Vector3(-3.6, 0, -2.6), -0.3)

func radio_tower(g: String, c: Vector3) -> void:
	var h := 14.0
	var b := 1.0
	var t := 0.28
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for cv in corners:
		beam(g, "rust", c + Vector3(cv.x * b, 0, cv.y * b), c + Vector3(cv.x * t, h, cv.y * t), 0.06, 5)
	var levels := 6
	for i in range(1, levels + 1):
		var u := float(i) / float(levels)
		var r := lerpf(b, t, u)
		var y := h * u
		var u0 := float(i - 1) / float(levels)
		var r0 := lerpf(b, t, u0)
		var y0 := h * u0
		for k in range(4):
			var a0 := corners[k]
			var a1 := corners[(k + 1) % 4]
			beam(g, "rust", c + Vector3(a0.x * r, y, a0.y * r), c + Vector3(a1.x * r, y, a1.y * r), 0.035, 4)
			beam(g, "rust", c + Vector3(a0.x * r0, y0, a0.y * r0), c + Vector3(a1.x * r, y, a1.y * r), 0.025, 4)
	cyl(g, "metal_dark", c + Vector3(0, h, 0), 0.05, 2.4, 6)
	collider(g, c + Vector3(0, 3.0, 0), Vector3(1.6, 6.0, 1.6))

func truck(g: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	box_b(g, "metal_dark", xf * T(Vector3(0, 0.62, -0.3)), Vector3(1.0, 0.3, 7.0))
	box_b(g, "soviet_green", xf * T(Vector3(0, 1.35, -2.6)), Vector3(2.2, 1.6, 1.8))
	box_b(g, "soviet_green", xf * T(Vector3(0, 0.98, -4.0)), Vector3(2.0, 0.9, 1.3))
	box_b(g, "glass_dark", xf * T(Vector3(0, 1.75, -3.51)), Vector3(1.9, 0.6, 0.04))
	box_b(g, "tarp", xf * T(Vector3(0, 1.75, 1.1)), Vector3(2.3, 1.7, 4.4))
	box_b(g, "metal_dark", xf * T(Vector3(0, 0.95, 1.1)), Vector3(2.34, 0.2, 4.44))
	box_b(g, "snow", xf * T(Vector3(0, 2.66, 1.1)), Vector3(2.1, 0.12, 4.2))
	box_b(g, "snow", xf * T(Vector3(0, 2.20, -2.6)), Vector3(2.0, 0.10, 1.6))
	var wheel_basis := xf.basis * Basis(Quaternion(Vector3.UP, Vector3.RIGHT))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-3.6, 0.6, 2.0]:
			cyl(g, "rubber", xf * Vector3(sx * 1.05 - 0.16, 0.5, sz), 0.5, 0.32, 10, -1.0, wheel_basis)
	for s:float in [-1.,1.]:
		box_b(g,"glass_dark",xf*T(Vector3(1.1*s,1.75,-2.75)),Vector3(.052,.59,1.14))
		box_b(g,"metal_dark",xf*T(Vector3(1.1*s,1.28,-2.31)),Vector3(.086,.055,.22))
		box_b(g,"metal",xf*T(Vector3(.80*s,1.09,-4.66)),Vector3(.24,.24,.05))
		for j in 6:
			box_b(g,"cloth",xf*T(Vector3(s*1.155,1.83,-.89+j*.794)),Vector3(.07,1.55,.075))
		for z:float in [-3.6,.6,2.]:
			cyl(g,"metal_dark",xf*Vector3(s*1.05-.18,.5,z),.30,.36,12,-1.,wheel_basis)
			cyl(g,"rust",xf*Vector3(s*1.05-.19,.5,z),.16,.38,10,-1.,wheel_basis)
	for j in 11:
		box_b(g,"metal_dark",xf*T(Vector3(-.49+j*.098,1.05,-4.68)),Vector3(.064,.58,.072))
	box_b(g,"metal",xf*T(Vector3(0,.60,-4.68)),Vector3(2.26,.22,.18))
	collider_b(g, xf * T(Vector3(0, 1.3, -0.6)), Vector3(2.4, 2.6, 7.4))

func crate_prop(g: String, c: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), c)
	box_b(g, "wood_old", xf * T(Vector3(0, 0.3, 0)), Vector3(0.8, 0.6, 0.8))
	box_b(g, "wood_dark", xf * T(Vector3(0, 0.62, 0)), Vector3(0.84, 0.05, 0.84))
	box_b(g, "snow", xf * T(Vector3(0, 0.67, 0)), Vector3(0.7, 0.05, 0.7))
	collider_b(g, xf * T(Vector3(0, 0.3, 0)), Vector3(0.8, 0.6, 0.8))

# ---------------------------------------------------------------- 远景与散布

func backdrop() -> void:
	var g := "Backdrop"
	for i in range(16):
		var ang := TAU * float(i) / 16.0 + rng.randf_range(-0.12, 0.12)
		var dist := rng.randf_range(260.0, 340.0)
		hill(g, Vector3(cos(ang) * dist, 0, sin(ang) * dist), rng.randf_range(70.0, 130.0), rng.randf_range(28.0, 75.0))
	# 远景面板楼群（不参与碰撞）
	for i in range(6):
		var ang := TAU * (float(i) + 0.5) / 6.0 + rng.randf_range(-0.2, 0.2)
		var dist := rng.randf_range(190.0, 230.0)
		var tangent := Vector3(-sin(ang), 0, cos(ang))
		var yaw := atan2(-tangent.z, tangent.x)
		var base := Vector3(cos(ang) * dist, 0, sin(ang) * dist)
		var x := -14.0
		while x < 14.0:
			var w := rng.randf_range(9.0, 14.0)
			panel_block(g, base + tangent * (x + w * 0.5), w, rng.randf_range(7.0, 9.0),
				rng.randi_range(3, 6), yaw, false)
			x += w + rng.randf_range(1.5, 5.0)
	# 远景雷达天线
	radar_dish(g, Vector3(-120.0, 0, -150.0), 9.0, 0.6, 0.9)
	radar_dish(g, Vector3(140.0, 0, -120.0), 7.0, -0.8, 1.0)

func scatter() -> void:
	var g := "Scatter"
	var placed := 0
	var tries := 0
	while placed < 46 and tries < 800:
		tries += 1
		var p := Vector3(rng.randf_range(-150.0, 150.0), 0, rng.randf_range(-150.0, 150.0))
		if _blocked(p, 2.5):
			continue
		if rng.randf() < 0.6:
			pine_tree(g, p, rng.randf_range(5.0, 10.0))
		else:
			dead_tree(g, p, rng.randf_range(3.5, 7.5), rng.randf_range(0.14, 0.30))
		placed += 1
	for cluster: Vector3 in [Vector3(105, 0, -95), Vector3(-110, 0, 95), Vector3(110, 0, 100), Vector3(-100, 0, -110)]:
		for i in range(16):
			var p2 := cluster + Vector3(rng.randf_range(-22.0, 22.0), 0, rng.randf_range(-22.0, 22.0))
			if _blocked(p2, 2.0):
				continue
			if rng.randf() < 0.75:
				pine_tree(g, p2, rng.randf_range(6.0, 12.0))
			else:
				dead_tree(g, p2, rng.randf_range(4.0, 8.5), rng.randf_range(0.16, 0.34))
	placed = 0
	tries = 0
	while placed < 36 and tries < 600:
		tries += 1
		var p3 := Vector3(rng.randf_range(-150.0, 150.0), 0, rng.randf_range(-150.0, 150.0))
		if _blocked(p3, 1.5):
			continue
		rock(g, p3, rng.randf_range(0.5, 1.6))
		box(g, "snow", p3 + Vector3(0, rng.randf_range(0.55, 0.75), 0), Vector3(0.7, 0.1, 0.6), rng.randf() * TAU)
		placed += 1
	placed = 0
	tries = 0
	while placed < 40 and tries < 600:
		tries += 1
		var p4 := Vector3(rng.randf_range(-150.0, 150.0), 0, rng.randf_range(-150.0, 150.0))
		if _blocked(p4, 0.5):
			continue
		plank(g, p4, rng.randf_range(0.8, 2.2), rng.randf() * TAU)
		placed += 1

# ---------------------------------------------------------------- 枯草丛

func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades := 5
	for i in range(blades):
		var yaw := TAU * float(i) / float(blades) + rng.randf_range(-0.4, 0.4)
		var lean := rng.randf_range(0.05, 0.22)
		var h := rng.randf_range(0.28, 0.5)
		var w := rng.randf_range(0.02, 0.035)
		var basis := Basis(Vector3.UP, yaw)
		var origin := Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08))
		var bl := origin + basis * Vector3(-w, 0, 0)
		var br := origin + basis * Vector3(w, 0, 0)
		var tl := origin + basis * Vector3(-w * 0.5 + lean, h, 0)
		var tr := origin + basis * Vector3(w * 0.5 + lean, h, 0)
		for v: Vector3 in [bl, tr, br, bl, tl, tr]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()

func grass(count: int) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft_mesh()
	mm.instance_count = count
	var placed := 0
	var tries := 0
	while placed < count and tries < count * 8:
		tries += 1
		var p := Vector3(rng.randf_range(-158.0, 158.0), 0, rng.randf_range(-158.0, 158.0))
		if _blocked(p, 0.2):
			continue
		var s := rng.randf_range(0.7, 1.5)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.4), s))
		mm.set_instance_transform(placed, Transform3D(basis, p))
		var col := Color(0.20, 0.19, 0.12).lerp(Color(0.13, 0.14, 0.09), rng.randf())
		var k := rng.randf_range(0.8, 1.15)
		mm.set_instance_color(placed, Color(col.r * k, col.g * k, col.b * k))
		placed += 1
	mm.visible_instance_count = placed
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	var inst := MultiMeshInstance3D.new()
	inst.name = "GrassTufts"
	inst.multimesh = mm
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group("Grass").add_child(inst)
