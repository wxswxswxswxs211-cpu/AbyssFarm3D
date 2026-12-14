extends Node

## 资产审核图册（仅在 `-- --assets` 参数下运行）。
## 把游戏内全部美术资产逐个放进独立摄影棚，渲染正面 3/4 与背面 3/4 两个视角，
## 输出 tests/assets/*.jpg、tests/assets/manifest.json 与 tests/asset_review.html。
## 用途：让用户逐项批准资产；在批准前不改动、不导出、不提交任何美术资产。

const HumanoidScript = preload("res://scripts/art/humanoid.gd")
const WorldBuilderScript = preload("res://scripts/world/world_builder.gd")
const WorldScenesScript = preload("res://scripts/world/world_scenes.gd")
const LootableScript = preload("res://scripts/lootable.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const BedScript = preload("res://scripts/bed.gd")
const RadioScript = preload("res://scripts/radio.gd")
const VehicleScript = preload("res://scripts/vehicle.gd")
const FarmPlotScript = preload("res://scripts/farm_plot.gd")
const BuildPieceScript = preload("res://scripts/build_piece.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const PixelIcons = preload("res://scripts/ui/pixel_icons.gd")

const OUT_DIR := "res://tests/assets"
const HTML_TEMPLATE := "res://tests/asset_review_template.html"
const HTML_OUT := "res://tests/asset_review.html"
## 摄影棚位置：地形 320×320 之外，避免与场景内容互相干扰
const STUDIO := Vector3(0.0, 0.0, 600.0)
const FOV := 30.0
const AZIMUTH_DEG := 28.0
const ELEVATION_DEG := 11.0
const FRAME_MARGIN := 1.05
const SHOT_W := 720
const SHOT_H := 405

## 程序化像素贴图种类（与 art_kit.gd 的 _pattern 分支一一对应）
const TEX_KINDS: Array[String] = [
	"concrete", "plaster", "panel", "brick", "tile", "wallpaper", "rug", "wood", "metal",
	"rust", "paint", "asphalt", "shingle", "corrugated", "snow", "glass", "cloth", "canvas",
	"fur", "leather", "bark", "pine", "ground", "hazard", "camo", "skin", "jacket", "pants",
	"stripes", "plaid", "knit", "rags", "rotten", "generic",
]

const ICON_KINDS: Array[String] = [
	"heart", "drop", "thermo", "bolt", "skull", "star", "food", "water", "medical",
	"material", "ammo", "weapon", "part", "seed", "crop", "tool", "empty",
]

## 资产清单：id / 显示名 / 分组 / 构建方式
const ASSETS := [
	# —— 角色 ——
	{"id": "char_survivor", "name": "幸存者（玩家第三人称）", "group": "角色", "kind": "humanoid", "look": "survivor"},
	{"id": "char_companion", "name": "同伴", "group": "角色", "kind": "humanoid", "look": "companion"},
	{"id": "char_walker", "name": "丧尸·蹒跚者", "group": "角色", "kind": "humanoid", "look": "walker"},
	{"id": "char_runner", "name": "丧尸·疾行者", "group": "角色", "kind": "humanoid", "look": "runner"},
	{"id": "char_fat", "name": "丧尸·臃肿者", "group": "角色", "kind": "humanoid", "look": "fat"},
	{"id": "char_vomiter", "name": "丧尸·呕吐者", "group": "角色", "kind": "humanoid", "look": "vomiter"},
	{"id": "char_climber", "name": "丧尸·攀爬者", "group": "角色", "kind": "humanoid", "look": "climber"},
	{"id": "char_brute", "name": "丧尸·巨汉", "group": "角色", "kind": "humanoid", "look": "brute"},
	{"id": "char_screamer", "name": "丧尸·尖啸者", "group": "角色", "kind": "humanoid", "look": "screamer"},
	# —— 道具 ——
	{"id": "prop_wardrobe", "name": "苏式衣柜（搜刮点）", "group": "道具", "kind": "lootable", "loot_type": "house", "variant": 0},
	{"id": "prop_fridge", "name": "老冰箱（搜刮点）", "group": "道具", "kind": "lootable", "loot_type": "house", "variant": 1},
	{"id": "prop_sideboard", "name": "厨柜（搜刮点）", "group": "道具", "kind": "lootable", "loot_type": "house", "variant": 2},
	{"id": "prop_crate", "name": "补给箱（搜刮点）", "group": "道具", "kind": "lootable", "loot_type": "crate", "variant": 0},
	{"id": "prop_lootcar", "name": "报废轿车（搜刮点）", "group": "道具", "kind": "lootable", "loot_type": "car", "variant": 0},
	{"id": "prop_ammo", "name": "军绿弹药盒（拾取物）", "group": "道具", "kind": "pickup"},
	{"id": "prop_bed", "name": "苏式铁架床", "group": "道具", "kind": "bed"},
	{"id": "prop_radio", "name": "军用电台", "group": "道具", "kind": "radio"},
	# —— 载具 ——
	{"id": "vehicle_car", "name": "拼装车辆", "group": "载具", "kind": "vehicle"},
	# —— 建筑部件 ——
	{"id": "build_wall", "name": "木墙", "group": "建筑部件", "kind": "piece", "piece_type": "wall"},
	{"id": "build_door", "name": "木门", "group": "建筑部件", "kind": "piece", "piece_type": "door"},
	{"id": "build_window", "name": "窗户", "group": "建筑部件", "kind": "piece", "piece_type": "window"},
	{"id": "build_floor", "name": "木地板", "group": "建筑部件", "kind": "piece", "piece_type": "floor"},
	{"id": "build_roof", "name": "屋顶", "group": "建筑部件", "kind": "piece", "piece_type": "roof"},
	{"id": "build_barricade", "name": "木路障", "group": "建筑部件", "kind": "piece", "piece_type": "barricade"},
	{"id": "build_spike", "name": "尖刺陷阱", "group": "建筑部件", "kind": "piece", "piece_type": "spike"},
	{"id": "build_storage", "name": "储物箱", "group": "建筑部件", "kind": "piece", "piece_type": "storage"},
	{"id": "build_garage", "name": "车库拼装台", "group": "建筑部件", "kind": "piece", "piece_type": "garage"},
	# —— 耕地与作物 ——
	{"id": "farm_wild", "name": "耕地·荒地", "group": "耕地与作物", "kind": "plot", "state": "wild", "crop": "", "growth": 0, "watered": false},
	{"id": "farm_tilled", "name": "耕地·已耕", "group": "耕地与作物", "kind": "plot", "state": "tilled", "crop": "", "growth": 0, "watered": false},
	{"id": "farm_pea", "name": "作物·豌豆（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "pea", "growth": 1, "watered": true},
	{"id": "farm_potato", "name": "作物·土豆（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "potato", "growth": 2, "watered": true},
	{"id": "farm_tomato", "name": "作物·番茄（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "tomato", "growth": 2, "watered": false},
	{"id": "farm_sunflower", "name": "作物·向日葵（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "sunflower", "growth": 3, "watered": false},
	{"id": "farm_pumpkin", "name": "作物·南瓜（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "pumpkin", "growth": 4, "watered": true},
	{"id": "farm_moonmushroom", "name": "作物·月光菇（成熟）", "group": "耕地与作物", "kind": "plot", "state": "ready", "crop": "moonmushroom", "growth": 3, "watered": true},
	# —— 场景构件（world_builder）——
	{"id": "env_dead_tree", "name": "枯树", "group": "场景构件", "kind": "world"},
	{"id": "env_pine_tree", "name": "松树（带积雪）", "group": "场景构件", "kind": "world"},
	{"id": "env_rock", "name": "岩石", "group": "场景构件", "kind": "world"},
	{"id": "env_ruin_wall", "name": "断墙残垣", "group": "场景构件", "kind": "world"},
	{"id": "env_power_pole", "name": "电线杆与电线", "group": "场景构件", "kind": "world"},
	{"id": "env_fence_run", "name": "木栅栏", "group": "场景构件", "kind": "world"},
	{"id": "env_picket_fence", "name": "尖桩栅栏", "group": "场景构件", "kind": "world"},
	{"id": "env_sandbags", "name": "沙袋掩体", "group": "场景构件", "kind": "world"},
	{"id": "env_barrel", "name": "油桶", "group": "场景构件", "kind": "world"},
	{"id": "env_tire_stack", "name": "轮胎堆", "group": "场景构件", "kind": "world"},
	{"id": "env_jersey_barrier", "name": "混凝土路障", "group": "场景构件", "kind": "world"},
	{"id": "env_road_sign", "name": "路牌", "group": "场景构件", "kind": "world"},
	{"id": "env_bus_stop", "name": "公交站", "group": "场景构件", "kind": "world"},
	{"id": "env_radar_dish", "name": "雷达天线", "group": "场景构件", "kind": "world"},
	{"id": "env_snow_bank", "name": "路边雪堆", "group": "场景构件", "kind": "world"},
	{"id": "env_wreck_car", "name": "车辆残骸（装饰）", "group": "场景构件", "kind": "world"},
	{"id": "env_rubble", "name": "瓦砾堆", "group": "场景构件", "kind": "world"},
	{"id": "env_panel_block", "name": "面板楼（赫鲁晓夫卡）", "group": "场景构件", "kind": "world"},
	{"id": "env_house_wood", "name": "俄式木屋", "group": "场景构件", "kind": "world"},
	{"id": "env_house_brick", "name": "两层砖楼", "group": "场景构件", "kind": "world"},
	# —— 场景构件（world_scenes 专有）——
	{"id": "scene_greenhouse", "name": "温室", "group": "场景构件", "kind": "scene"},
	{"id": "scene_tractor", "name": "拖拉机", "group": "场景构件", "kind": "scene"},
	{"id": "scene_well", "name": "水井", "group": "场景构件", "kind": "scene"},
	{"id": "scene_scarecrow", "name": "稻草人", "group": "场景构件", "kind": "scene"},
	{"id": "scene_hay_bales", "name": "草垛", "group": "场景构件", "kind": "scene"},
	{"id": "scene_woodpile", "name": "柴堆", "group": "场景构件", "kind": "scene"},
	{"id": "scene_tool_shed", "name": "工具棚", "group": "场景构件", "kind": "scene"},
	{"id": "scene_porch", "name": "门廊", "group": "场景构件", "kind": "scene"},
	{"id": "scene_trough", "name": "水槽", "group": "场景构件", "kind": "scene"},
	{"id": "scene_bus", "name": "公交车残骸", "group": "场景构件", "kind": "scene"},
	{"id": "scene_truck", "name": "卡车", "group": "场景构件", "kind": "scene"},
	{"id": "scene_radio_tower", "name": "无线电塔", "group": "场景构件", "kind": "scene"},
	{"id": "scene_guardrail", "name": "护栏", "group": "场景构件", "kind": "scene"},
	{"id": "scene_lamp_post", "name": "路灯", "group": "场景构件", "kind": "scene"},
	# —— 材质 ——
	{"id": "mat_wall", "name": "材质样本墙（全部表面材质）", "group": "材质", "kind": "swatch"},
]

var main_node: Node3D
var studio: Node3D
var cam: Camera3D
var manifest: Array[Dictionary] = []
var _plot_cursor := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")

# ---------------------------------------------------------------- 主流程

func _run() -> void:
	print("=== ASSETS START ===")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_prepare()
	_build_studio()
	await _frames(4)
	_lock_lighting()
	await _frames(2)

	for def: Dictionary in ASSETS:
		await _shoot_asset(def)

	await _shoot_first_person()
	await _shoot_ui()
	await _shoot_sheets()

	_write_manifest()
	_write_html()
	print("ASSETS_DONE 数量=%d" % manifest.size())
	print("=== ASSETS END ===")
	get_tree().quit()

func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame

## 冻结世界动态、隐藏叠加层，让摄影棚成为唯一画面内容
func _prepare() -> void:
	TimeManager.set_process(false)
	TimeManager.hour = 16.0  # 太阳高度约 42°，正面与顶面都有受光
	TimeManager.set_weather(TimeManager.WEATHER_CLEAR)

	var atmo: Node3D = main_node.get("atmosphere")
	if atmo != null:
		var env: Environment = atmo.get("env")
		if env != null:
			env.fog_enabled = false
			env.volumetric_fog_enabled = false
		var ash: CPUParticles3D = atmo.get("ash")
		if ash != null:
			ash.emitting = false
			ash.visible = false
		var rain: CPUParticles3D = atmo.get("rain")
		if rain != null:
			rain.emitting = false
			rain.visible = false

	var player: Node = main_node.get("player")
	if player != null:
		player.set_process(false)
		player.set_physics_process(false)
	for g: String in ["zombie", "companion", "lootable", "farm_plot", "building", "bed", "radio"]:
		for n in get_tree().get_nodes_in_group(g):
			n.set_process(false)
			n.set_physics_process(false)

	_hide_overlay(true)
	_hide_world_labels()

func _hide_overlay(hide: bool) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = not hide

func _hide_world_labels() -> void:
	for n in get_tree().root.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false

## 摄影棚布光：冻结氛围脚本，改为固定的 3/4 主光 + 略高于游戏内的环境光
## （游戏内白天环境光能量约 0.68；这里提到 1.0，只为看清暗部造型，不改变材质本身）
func _lock_lighting() -> void:
	var atmo: Node3D = main_node.get("atmosphere")
	if atmo == null:
		return
	atmo.set_process(false)
	var sun: DirectionalLight3D = atmo.get("sun")
	if sun != null:
		sun.rotation_degrees = Vector3(-42.0, -15.0, 0.0)
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.light_energy = 1.0
	var moon: DirectionalLight3D = atmo.get("moon")
	if moon != null:
		moon.light_energy = 0.0
	var env: Environment = atmo.get("env")
	if env != null:
		env.ambient_light_color = Color(0.46, 0.48, 0.50)
		env.ambient_light_energy = 1.0
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		env.adjustment_saturation = 0.74
		env.adjustment_contrast = 1.10
	var sky_mat: ShaderMaterial = atmo.get("sky_mat")
	if sky_mat != null and sun != null:
		sky_mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)

func _build_studio() -> void:
	studio = Node3D.new()
	studio.name = "Studio"
	main_node.add_child(studio)
	studio.global_position = STUDIO

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.40, 0.41, 0.40)
	floor_mat.roughness = 0.95
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "StudioFloor"
	floor_mi.mesh = ArtKit.box_mesh(Vector3(160.0, 0.4, 160.0))
	floor_mi.position = Vector3(0.0, -0.2, 0.0)
	floor_mi.material_override = floor_mat
	studio.add_child(floor_mi)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.31, 0.32, 0.32)
	wall_mat.roughness = 0.95
	for i in range(4):
		var wall := MeshInstance3D.new()
		wall.name = "StudioWall%d" % i
		if i < 2:
			wall.mesh = ArtKit.box_mesh(Vector3(160.0, 44.0, 0.6))
			wall.position = Vector3(0.0, 22.0, 78.0 if i == 0 else -78.0)
		else:
			wall.mesh = ArtKit.box_mesh(Vector3(0.6, 44.0, 160.0))
			wall.position = Vector3(78.0 if i == 2 else -78.0, 22.0, 0.0)
		wall.material_override = wall_mat
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		studio.add_child(wall)

	cam = Camera3D.new()
	cam.name = "StudioCamera"
	cam.fov = FOV
	cam.near = 0.05
	cam.far = 400.0
	main_node.add_child(cam)
	cam.make_current()

# ---------------------------------------------------------------- 拍摄

func _shoot_asset(def: Dictionary) -> void:
	var id: String = String(def["id"])
	var node := _build_asset(def)
	if node == null:
		print("ASSET_SKIP ", id)
		return
	_hide_labels(node)
	await _frames(3)
	_freeze(node)
	await _frames(2)

	var images: Array[String] = []
	var views := ["a", "b"]
	var rots := [PI, 0.0]
	for v in range(2):
		node.rotation.y = float(rots[v])
		await _frames(2)
		var box := _aabb_of(node)
		if box.size.length() < 0.001:
			continue
		_aim(box)
		var path := "%s/%s_%s.jpg" % [OUT_DIR, id, String(views[v])]
		await _capture(path, true)
		images.append("assets/%s_%s.jpg" % [id, String(views[v])])

	manifest.append({
		"id": id,
		"name": String(def["name"]),
		"group": String(def["group"]),
		"images": images,
	})
	print("ASSET_OK %s (%d)" % [id, images.size()])
	node.queue_free()
	await _frames(1)

func _aim(box: AABB) -> void:
	var center := box.get_center()
	var radius := box.size.length() * 0.5
	var dist := radius / tan(deg_to_rad(FOV * 0.5)) * FRAME_MARGIN
	var az := deg_to_rad(AZIMUTH_DEG)
	var el := deg_to_rad(ELEVATION_DEG)
	var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	cam.global_position = center + dir * dist
	cam.look_at(center, Vector3.UP)

func _capture(path: String, resize: bool) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex := get_viewport().get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	if resize:
		img.resize(SHOT_W, SHOT_H, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(path, 0.88)

func _aabb_of(node: Node) -> AABB:
	var result := AABB()
	var first := true
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result

func _hide_labels(node: Node) -> void:
	for n in node.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false

func _freeze(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	for n in node.find_children("*", "", true, false):
		n.set_process(false)
		n.set_physics_process(false)

# ---------------------------------------------------------------- 资产构建

func _build_asset(def: Dictionary) -> Node3D:
	var kind: String = String(def["kind"])
	match kind:
		"humanoid":
			return _build_humanoid(String(def["look"]))
		"lootable":
			return _build_lootable(String(def["loot_type"]), int(def.get("variant", 0)))
		"pickup":
			return _build_pickup()
		"bed":
			return _build_bed()
		"radio":
			return _build_radio()
		"vehicle":
			return _build_vehicle()
		"piece":
			return _build_piece(String(def["piece_type"]))
		"plot":
			return _build_plot(def)
		"world":
			return _build_world(String(def["id"]))
		"scene":
			return _build_scene(String(def["id"]))
		"swatch":
			return _build_swatch()
	return null

func _attach(node: Node3D) -> Node3D:
	studio.add_child(node)
	node.position = Vector3.ZERO
	return node

func _build_humanoid(look: String) -> Node3D:
	var node: Node3D = HumanoidScript.create(look)
	return _attach(node)

func _build_lootable(loot_type: String, variant: int) -> Node3D:
	var node := StaticBody3D.new()
	node.set_script(LootableScript)
	node.set("loot_type", loot_type)
	# 家具样式由位置决定（见 lootable.build_visuals）：z=0 衣柜 / 1 冰箱 / 2 厨柜
	node.position = Vector3(0.0, 0.0, float(variant))
	studio.add_child(node)
	node.call("build_visuals")
	node.position = Vector3.ZERO
	return node

func _build_pickup() -> Node3D:
	var node := Area3D.new()
	node.set_script(PickupScript)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.9, 0.9, 0.9)
	shape.shape = box_shape
	node.add_child(shape)
	studio.add_child(node)
	node.position = Vector3(0.0, 0.16, 0.0)
	node.call("build_visuals")
	return node

func _build_bed() -> Node3D:
	var node := StaticBody3D.new()
	node.set_script(BedScript)
	studio.add_child(node)
	node.position = Vector3.ZERO
	node.call("build_visuals")
	return node

func _build_radio() -> Node3D:
	var node := StaticBody3D.new()
	node.set_script(RadioScript)
	studio.add_child(node)
	node.position = Vector3.ZERO
	return node

func _build_vehicle() -> Node3D:
	var node := CharacterBody3D.new()
	node.set_script(VehicleScript)
	studio.add_child(node)
	node.position = Vector3.ZERO
	node.set_physics_process(false)
	node.set_process(false)
	return node

func _build_piece(piece_type: String) -> Node3D:
	var node := StaticBody3D.new()
	node.set_script(BuildPieceScript)
	node.set("piece_type", piece_type)
	node.set("silent", true)
	studio.add_child(node)
	node.position = Vector3.ZERO
	node.call("build_visuals")
	return node

func _build_plot(def: Dictionary) -> Node3D:
	var idx := _plot_cursor
	_plot_cursor = (_plot_cursor + 1) % FarmManager.PLOT_COUNT
	FarmManager.plots[idx] = {
		"state": String(def["state"]),
		"crop": String(def["crop"]),
		"growth": int(def["growth"]),
		"watered": bool(def["watered"]),
	}
	var node := StaticBody3D.new()
	node.set_script(FarmPlotScript)
	node.set("plot_index", idx)
	studio.add_child(node)
	node.position = Vector3.ZERO
	return node

func _build_world(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Asset_" + id
	studio.add_child(root)
	root.position = Vector3.ZERO
	var wb: RefCounted = WorldBuilderScript.new(root, 20261213)
	var g := "G"
	match id:
		"env_dead_tree":
			wb.call("dead_tree", g, Vector3.ZERO, 6.0, 0.22)
		"env_pine_tree":
			wb.call("pine_tree", g, Vector3.ZERO, 7.5)
		"env_rock":
			wb.call("rock", g, Vector3.ZERO, 1.4)
		"env_ruin_wall":
			wb.call("ruin_wall", g, Vector3.ZERO, 6.0, 2.6, 0.0, "brick")
		"env_power_pole":
			wb.call("power_pole", g, Vector3(-6.0, 0.0, 0.0), true)
			wb.call("power_pole", g, Vector3(6.0, 0.0, 0.0), false)
			wb.call("wires", g, Vector3(-6.0, 7.45, 0.0), Vector3(6.0, 7.45, 0.0), 0.9)
		"env_fence_run":
			wb.call("fence_run", g, Vector3(-4.0, 0.0, 0.0), Vector3(4.0, 0.0, 0.0), 0.2)
		"env_picket_fence":
			wb.call("picket_fence", g, Vector3(-4.0, 0.0, 0.0), Vector3(4.0, 0.0, 0.0), 0.2)
		"env_sandbags":
			wb.call("sandbags", g, Vector3(-2.2, 0.0, 0.0), Vector3(2.2, 0.0, 0.0), 3)
		"env_barrel":
			wb.call("barrel", g, Vector3(-0.45, 0.0, 0.0), "rust", false)
			wb.call("barrel", g, Vector3(0.55, 0.0, 0.2), "hazard", true)
		"env_tire_stack":
			wb.call("tire_stack", g, Vector3.ZERO, 3)
		"env_jersey_barrier":
			wb.call("jersey_barrier", g, Vector3.ZERO, 0.0)
		"env_road_sign":
			wb.call("road_sign", g, Vector3.ZERO, 0.0, "hazard")
		"env_bus_stop":
			wb.call("bus_stop", g, Vector3.ZERO, 0.0)
		"env_radar_dish":
			wb.call("radar_dish", g, Vector3.ZERO, 4.0, 0.4, 0.8)
		"env_snow_bank":
			wb.call("snow_bank", g, Vector3(-4.0, 0.0, 0.0), Vector3(4.0, 0.0, 0.0), 1.0)
		"env_wreck_car":
			wb.call("wreck_car", g, Vector3.ZERO, 0.0, "paint_blue")
		"env_rubble":
			wb.call("rubble", g, Vector3.ZERO, 1.8, 16, ["concrete_dark", "wood_dark", "brick"])
		"env_panel_block":
			wb.call("panel_block", g, Vector3.ZERO, 14.0, 9.0, 4, 0.0, false)
		"env_house_wood":
			wb.call("house", g, Vector3.ZERO, 7.0, 6.0, 3.0, {
				"wall": "wood_old", "trim": "paint_blue", "roof": "gable", "roof_mat": "roof_asbestos",
				"door": "s", "enterable": false, "rise": 1.8, "chimney": true,
			})
		"env_house_brick":
			wb.call("house", g, Vector3.ZERO, 6.0, 6.0, 3.0, {
				"wall": "brick", "trim": "paint_white", "roof": "flat", "roof_mat": "roof_slate",
				"door": "s", "floors": 2, "enterable": false,
			})
	wb.call("commit")
	return root

func _build_scene(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Asset_" + id
	studio.add_child(root)
	root.position = Vector3.ZERO
	var ws: RefCounted = WorldScenesScript.new(root, 20261213)
	var g := "G"
	match id:
		"scene_greenhouse":
			ws.call("greenhouse", g, Vector3.ZERO)
		"scene_tractor":
			ws.call("tractor", g, Vector3.ZERO, 0.0)
		"scene_well":
			ws.call("well", g, Vector3.ZERO)
		"scene_scarecrow":
			ws.call("scarecrow", g, Vector3.ZERO)
		"scene_hay_bales":
			ws.call("hay_bales", g, Vector3.ZERO)
		"scene_woodpile":
			ws.call("woodpile", g, Vector3.ZERO)
		"scene_tool_shed":
			ws.call("tool_shed", g, Vector3.ZERO)
		"scene_porch":
			ws.call("porch", g, Vector3.ZERO, 6.0, 1.9)
		"scene_trough":
			ws.call("trough", g, Vector3.ZERO)
		"scene_bus":
			ws.call("bus", g, Vector3.ZERO, 0.0)
		"scene_truck":
			ws.call("truck", g, Vector3.ZERO, 0.0)
		"scene_radio_tower":
			ws.call("radio_tower", g, Vector3.ZERO)
		"scene_guardrail":
			ws.call("guardrail", g, Vector3(-4.0, 0.0, 0.0), Vector3(4.0, 0.0, 0.0))
		"scene_lamp_post":
			ws.call("lamp_post", g, Vector3.ZERO, 0.0)
	ws.call("commit")
	return root

func _build_swatch() -> Node3D:
	var root := Node3D.new()
	root.name = "Asset_mat_wall"
	studio.add_child(root)
	root.position = Vector3.ZERO
	var keys: Array = ArtKit.SURFACES.keys()
	var cols := 8
	for i in range(keys.size()):
		var key: String = String(keys[i])
		var mi := MeshInstance3D.new()
		mi.mesh = ArtKit.box_mesh(Vector3(0.86, 0.86, 0.26))
		var col := i % cols
		var row := int(float(i) / float(cols))
		# 竖直排列成一面样本墙，正对镜头，便于逐块比对
		mi.position = Vector3((float(col) - float(cols - 1) * 0.5) * 0.92, 0.43 + float(row) * 0.92, 0.0)
		mi.material_override = ArtKit.surface(key)
		root.add_child(mi)
	return root

# ---------------------------------------------------------------- 第一人称

func _shoot_first_person() -> void:
	var player: Node = main_node.get("player")
	if player == null:
		return
	player.global_position = STUDIO + Vector3(0.0, 1.2, 0.0)
	player.set("yaw", 0.0)
	player.set("pitch", 0.0)
	player.set("is_first_person", true)
	player.call("_update_camera", 1.0)
	var pc := player.get("camera") as Camera3D
	if pc != null:
		pc.make_current()
	await _frames(4)
	var path := "%s/fp_arms.jpg" % OUT_DIR
	await _capture(path, false)
	manifest.append({
		"id": "fp_arms",
		"name": "第一人称手枪与双臂",
		"group": "第一人称",
		"images": ["assets/fp_arms.jpg"],
	})
	print("ASSET_OK fp_arms")
	cam.make_current()

# ---------------------------------------------------------------- UI

func _shoot_ui() -> void:
	_hide_overlay(false)
	cam.global_position = STUDIO + Vector3(6.0, 2.4, 14.0)
	cam.look_at(STUDIO + Vector3(0.0, 1.4, 0.0), Vector3.UP)
	cam.fov = 62.0
	await _frames(3)

	# 1) HUD
	var player: Node = main_node.get("player")
	if player != null:
		player.set("health", 76.0)
		player.set("ammo", 7)
		player.set("reserve_ammo", 36)
		player.set("hit_flash", 0.0)
	Survival.hunger = 62.0
	Survival.thirst = 48.0
	Survival.fatigue = 30.0
	Survival.set_bleeding(false)
	_fill_inventory()
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", "搜刮：罐头 x1、废金属 x3")
	await _frames(4)
	await _capture("%s/ui_hud.jpg" % OUT_DIR, false)
	manifest.append({"id": "ui_hud", "name": "HUD（生存/弹药/快捷栏/罗盘/目标）", "group": "UI", "images": ["assets/ui_hud.jpg"]})
	print("ASSET_OK ui_hud")

	# 2) 背包与制作
	var inv := get_tree().get_first_node_in_group("inventory_ui")
	if inv != null:
		inv.call("show_panel")
		await _frames(4)
		await _capture("%s/ui_inventory.jpg" % OUT_DIR, false)
		inv.call("hide_panel")
		manifest.append({"id": "ui_inventory", "name": "背包与制作界面", "group": "UI", "images": ["assets/ui_inventory.jpg"]})
		print("ASSET_OK ui_inventory")

	# 3) 储物箱
	var st := get_tree().get_first_node_in_group("storage_ui")
	if st != null:
		BuildManager.set_box_items(1, {"wood": 18, "scrap": 9, "cloth": 4, "food_canned": 2})
		st.call("open_for", 1)
		await _frames(4)
		await _capture("%s/ui_storage.jpg" % OUT_DIR, false)
		st.call("hide_panel")
		manifest.append({"id": "ui_storage", "name": "储物箱界面", "group": "UI", "images": ["assets/ui_storage.jpg"]})
		print("ASSET_OK ui_storage")

	# 4) 车库拼装
	var ga := get_tree().get_first_node_in_group("garage_ui")
	if ga != null:
		BuildManager.vehicle_installed["body"] = ItemDB.SLOT_IDS["body"]
		BuildManager.vehicle_installed["chassis"] = ItemDB.SLOT_IDS["chassis"]
		BuildManager.vehicle_installed["engine"] = ItemDB.SLOT_IDS["engine"]
		ga.call("open")
		await _frames(4)
		await _capture("%s/ui_garage.jpg" % OUT_DIR, false)
		ga.call("hide_panel")
		manifest.append({"id": "ui_garage", "name": "车库拼装台界面", "group": "UI", "images": ["assets/ui_garage.jpg"]})
		print("ASSET_OK ui_garage")

	# 5) 遗物三选一（会暂停场景树，本节点为 ALWAYS 模式）
	var pk := get_tree().get_first_node_in_group("perk_ui")
	if pk != null:
		var ids: Array[String] = ["thunder_core", "frost_dew", "blood_root"]
		pk.call("offer", ids)
		await _frames(4)
		await _capture("%s/ui_perk.jpg" % OUT_DIR, false)
		get_tree().paused = false
		var panel: Control = pk.get("panel")
		if panel != null:
			panel.visible = false
		manifest.append({"id": "ui_perk", "name": "遗物三选一界面", "group": "UI", "images": ["assets/ui_perk.jpg"]})
		print("ASSET_OK ui_perk")

	cam.fov = FOV
	_hide_overlay(true)
	_hide_world_labels()

func _fill_inventory() -> void:
	Inventory.clear()
	var wanted := {
		"food_ration": 3, "food_canned": 2, "water_bottle": 4, "bandage": 5, "painkiller": 2,
		"ammo_pistol": 36, "scrap": 18, "wood": 24, "cloth": 6, "seed_potato": 3,
		"crop_tomato": 2, "hoe": 1, "watering_can": 1, "sickle": 1, "melee_pipe": 1,
		"fuel_can": 1,
	}
	for id: String in wanted.keys():
		if not ItemDB.get_def(id).is_empty():
			Inventory.add(id, int(wanted[id]))

# ---------------------------------------------------------------- 贴图与图标表

func _shoot_sheets() -> void:
	await _shoot_sheet("textures", "%s/sheet_textures.jpg" % OUT_DIR)
	manifest.append({
		"id": "sheet_textures", "name": "程序化像素贴图库（32×32，统一纹素密度 32/m）",
		"group": "贴图与图标", "images": ["assets/sheet_textures.jpg"],
	})
	print("ASSET_OK sheet_textures")

	await _shoot_sheet("icons", "%s/sheet_icons.jpg" % OUT_DIR)
	manifest.append({
		"id": "sheet_icons", "name": "12px 像素图标库",
		"group": "贴图与图标", "images": ["assets/sheet_icons.jpg"],
	})
	print("ASSET_OK sheet_icons")

func _shoot_sheet(kind: String, path: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	main_node.add_child(layer)
	var ctrl := Control.new()
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	layer.add_child(ctrl)
	ctrl.draw.connect(_draw_sheet.bind(ctrl, kind))
	await _frames(2)
	ctrl.queue_redraw()
	await _frames(3)
	await _capture(path, false)
	layer.queue_free()
	await _frames(1)

func _draw_sheet(ci: Control, kind: String) -> void:
	var font: Font = UITheme.font()
	ci.draw_rect(Rect2(0, 0, 1280, 720), Color(0.085, 0.09, 0.085), true)
	if kind == "textures":
		ci.draw_string(font, Vector2(20, 30), "程序化像素贴图库 · 32×32 · 统一纹素密度 32 纹素/米 · 最近邻采样",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.TEXT)
		var cols := 9
		for i in range(TEX_KINDS.size()):
			var name: String = TEX_KINDS[i]
			var col := i % cols
			var row := int(float(i) / float(cols))
			var x := 20.0 + float(col) * 138.0
			var y := 52.0 + float(row) * 166.0
			var tex: Texture2D = ArtKit.pixel(name)
			ci.draw_texture_rect(tex, Rect2(x, y, 128, 128), false)
			ci.draw_rect(Rect2(x, y, 128, 128), UITheme.BORDER, false, 1.0)
			ci.draw_string(font, Vector2(x, y + 146.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT_DIM)
	else:
		ci.draw_string(font, Vector2(20, 30), "12×12 像素图标库 · HUD 与界面共用",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UITheme.TEXT)
		var cols2 := 9
		for i in range(ICON_KINDS.size()):
			var name2: String = ICON_KINDS[i]
			var col2 := i % cols2
			var row2 := int(float(i) / float(cols2))
			var x2 := 20.0 + float(col2) * 138.0
			var y2 := 52.0 + float(row2) * 150.0
			var main := UITheme.ACCENT
			PixelIcons.draw(ci, Vector2(x2, y2), 6.0, name2, main, main.darkened(0.45))
			ci.draw_string(font, Vector2(x2, y2 + 96.0), name2, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT_DIM)
		# 分类配色行 + 多尺寸对照
		var y3 := 372.0
		ci.draw_string(font, Vector2(20, y3 - 8.0), "分类配色（ItemDB 十个分类）", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.TEXT)
		var cats := ["food", "water", "medical", "material", "ammo", "weapon", "part", "seed", "crop", "tool"]
		for i in range(cats.size()):
			var cat: String = cats[i]
			var c := UITheme.category_color(cat)
			var px := 20.0 + float(i) * 124.0
			PixelIcons.draw(ci, Vector2(px, y3 + 8.0), 4.0, PixelIcons.icon_for_category(cat), c, c.darkened(0.45))
			ci.draw_string(font, Vector2(px, y3 + 72.0), cat, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT_DIM)
		var y4 := 480.0
		ci.draw_string(font, Vector2(20, y4 - 8.0), "尺寸对照（px = 2 / 3 / 4 / 6）", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.TEXT)
		var px_list := [2.0, 3.0, 4.0, 6.0]
		var x4 := 20.0
		for p: float in px_list:
			PixelIcons.draw(ci, Vector2(x4, y4 + 10.0), p, "heart", UITheme.HEALTH, UITheme.HEALTH.darkened(0.45))
			PixelIcons.draw(ci, Vector2(x4 + 90.0, y4 + 10.0), p, "ammo", UITheme.ACCENT, UITheme.ACCENT.darkened(0.45))
			x4 += 190.0
		# 界面皮肤样例
		var y5 := 590.0
		ci.draw_string(font, Vector2(20, y5 - 8.0), "界面皮肤（铆钉金属面板 + 分段仪表条）", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.TEXT)
		UITheme.draw_metal(ci, Rect2(20, y5, 420, 96), false)
		UITheme.draw_metal(ci, Rect2(460, y5, 420, 96), true)
		ci.draw_string(font, Vector2(36, y5 + 20), "生命 76 / 100", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.TEXT)
		UITheme.draw_gauge(ci, Rect2(36, y5 + 26, 388, 16), 0.76, UITheme.HEALTH, 8.0)
		ci.draw_string(font, Vector2(36, y5 + 58), "口渴 48 / 100", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UITheme.TEXT)
		UITheme.draw_gauge(ci, Rect2(36, y5 + 64, 388, 16), 0.48, UITheme.WATER, 8.0)
		ci.draw_string(font, Vector2(480, y5 + 34), "选中态面板（高亮描边）", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT)

# ---------------------------------------------------------------- 清单与审核页

func _write_manifest() -> void:
	var data := {
		"generated": Time.get_datetime_string_from_system(),
		"count": manifest.size(),
		"items": manifest,
	}
	var f := FileAccess.open("%s/manifest.json" % OUT_DIR, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

func _write_html() -> void:
	if not FileAccess.file_exists(HTML_TEMPLATE):
		print("ASSET_WARN 缺少模板 ", HTML_TEMPLATE)
		return
	var tf := FileAccess.open(HTML_TEMPLATE, FileAccess.READ)
	if tf == null:
		return
	var html := tf.get_as_text()
	tf.close()
	var json := JSON.stringify({"generated": Time.get_datetime_string_from_system(), "items": manifest})
	html = html.replace("/*__MANIFEST__*/", json)
	var of := FileAccess.open(HTML_OUT, FileAccess.WRITE)
	if of != null:
		of.store_string(html)
		of.close()
		print("ASSET_HTML ", ProjectSettings.globalize_path(HTML_OUT))
