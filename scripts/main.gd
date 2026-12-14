extends Node3D

## 第 6 周主场景：成型废土场景（WorldScenes）、光照氛围（Atmosphere）、角色与玩法对象。
## 玩法坐标沿用第 1—5 周；本文件负责组装、命令行自检与截图。

const PlayerScript = preload("res://scripts/player.gd")
const ZombieScript = preload("res://scripts/zombie.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const HudScript = preload("res://scripts/hud.gd")
const LootableScript = preload("res://scripts/lootable.gd")
const InventoryUIScript = preload("res://scripts/inventory_ui.gd")
const FarmPlotScript = preload("res://scripts/farm_plot.gd")
const BedScript = preload("res://scripts/bed.gd")
const BuildControllerScript = preload("res://scripts/build_controller.gd")
const StorageUIScript = preload("res://scripts/storage_ui.gd")
const GarageUIScript = preload("res://scripts/garage_ui.gd")
const VehicleScript = preload("res://scripts/vehicle.gd")
const CompanionScript = preload("res://scripts/companion.gd")
const RadioScript = preload("res://scripts/radio.gd")
const PerkUIScript = preload("res://scripts/perk_ui.gd")
const WorldScenesScript = preload("res://scripts/world/world_scenes.gd")
const AtmosphereScript = preload("res://scripts/world/atmosphere.gd")
const HumanoidScript = preload("res://scripts/art/humanoid.gd")

## 搜刮点：房屋内柜子（可进入房屋的东北角）、废弃车辆、补给箱
const LOOT_CONFIGS := [
	{"type": "house", "pos": Vector3(-9.6, 0, 11.7), "yaw": PI * 0.75},
	{"type": "house", "pos": Vector3(-37.1, 0, -32.3), "yaw": PI * 0.75},
	{"type": "house", "pos": Vector3(20.4, 0, -54.3), "yaw": PI * 0.75},
	{"type": "house", "pos": Vector3(56.4, 0, 3.7), "yaw": PI * 0.75},
	{"type": "car", "pos": Vector3(6.0, 0, -16.0), "yaw": 0.35},
	{"type": "car", "pos": Vector3(-4.0, 0, -38.0), "yaw": -0.3},
	{"type": "car", "pos": Vector3(35.5, 0, -23.5), "yaw": 1.2},
	{"type": "crate", "pos": Vector3(3.0, 0, 2.0), "yaw": 0.4},
	{"type": "crate", "pos": Vector3(-4.0, 0, -8.0), "yaw": -0.3},
	{"type": "crate", "pos": Vector3(22.5, 0, 40.0), "yaw": 0.2},
]
const PICKUP_SPOTS := [
	Vector3(1.2, 0.9, -2.5), Vector3(-6.0, 0.9, -10.0),
	Vector3(6.0, 0.9, -24.0), Vector3(-2.0, 0.9, -40.0),
]
## 需要避开散布物（枯树/岩石/草丛）的玩法点位
const RESERVED_POINTS := [
	Vector3(35.5, 0, -23.5), Vector3(22.5, 0, 40.0), Vector3(24.0, 0, 6.0),
	Vector3(1.2, 0, -2.5), Vector3(-6.0, 0, -10.0), Vector3(6.0, 0, -24.0),
	Vector3(-2.0, 0, -40.0), Vector3(0, 0, 8.0), Vector3(2.0, 0, 9.0),
]

var day_time := 0.35
var world  # WorldScenes 实例（RefCounted，动态调用）
var atmosphere: Node3D
var player: CharacterBody3D
var vehicle_node: Node3D = null
var _beacons: Array[Dictionary] = []
var _clock := 0.0

func _ready() -> void:
	var input_setup := Node.new()
	input_setup.set_script(preload("res://scripts/input_setup.gd"))
	add_child(input_setup)

	_build_world()
	_setup_atmosphere()
	_build_beacons()
	# 特效节点依赖 current_scene，延后一帧创建
	call_deferred("_build_ambient_fx")
	_spawn_player()
	_spawn_pickups()
	_spawn_zombies()
	_spawn_companion()
	_spawn_lootables()
	_spawn_farm_plots()
	_spawn_bed()
	_spawn_radio()
	_setup_hud()
	_setup_inventory_ui()
	_setup_build_systems()
	_setup_perk_ui()
	_grant_starter_kit()
	SaveManager.loaded.connect(_on_save_loaded)
	# 命令行参数：内置自检与截图。引擎参数与 `--` 之后的用户参数都要识别。
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if args.has("--selftest"):
		call_deferred("_run_selftest")
	elif args.has("--screenshot"):
		call_deferred("_run_screenshot")
	elif args.has("--diagnose"):
		call_deferred("_run_diagnose")
	elif args.has("--assets"):
		call_deferred("_run_assets")

# ---------------------------------------------------------------- 场景

func _build_world() -> void:
	var root := Node3D.new()
	root.name = "World"
	add_child(root)
	world = WorldScenesScript.new(root, 20261213)
	world.terrain()
	world.farm()
	world.town()
	world.road()
	world.level()
	for p: Vector3 in RESERVED_POINTS:
		world.reserve_point(p, 1.6)
	world.backdrop()
	world.scatter()
	world.grass(2600)
	world.commit()

func _setup_atmosphere() -> void:
	atmosphere = Node3D.new()
	atmosphere.name = "Atmosphere"
	atmosphere.set_script(AtmosphereScript)
	atmosphere.set("lamp_lights", world.lamp_lights)
	atmosphere.set("night_glow", world.night_glow)
	add_child(atmosphere)

## 无线电塔红灯与撤离点绿灯：夜间与远距离的方位提示
func _build_beacons() -> void:
	_add_beacon(world.beacon_red, ArtKit.color("glow_red"), 1.6, 0.9)
	_add_beacon(world.beacon_green, ArtKit.color("glow_green"), 2.4, 1.0)
	var label := Label3D.new()
	label.text = "撤离点"
	label.position = world.beacon_green + Vector3(0, 0.6, 0)
	label.font_size = 64
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.65, 1.0, 0.72)
	label.outline_size = 10
	add_child(label)

func _add_beacon(pos: Vector3, color: Color, period: float, duty: float) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.26, 0.26, 0.26)
	mesh.mesh = box
	mesh.material_override = ArtKit.glow(color, 3.0)
	mesh.position = pos
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 16.0
	light.light_energy = 2.0
	light.shadow_enabled = false
	light.position = pos
	add_child(light)
	_beacons.append({"mesh": mesh, "light": light, "period": period, "duty": duty})

## 远景烟柱、撤离点信号火与检查站火桶
func _build_ambient_fx() -> void:
	for spot: Vector3 in [Vector3(-118, 0, -96), Vector3(126, 0, -70), Vector3(96, 0, 118)]:
		FXKit.smoke_column(spot + Vector3(0, 2.0, 0), 2.6, Color(0.09, 0.09, 0.09, 0.55))
	FXKit.smoke_column(Vector3(5.2, 1.4, -117.5), 0.7, Color(0.30, 0.55, 0.34, 0.5))
	FXKit.fire(Vector3(5.2, 1.0, -117.5), 0.9, true)
	AudioKit.loop_at("fire_loop", Vector3(5.2, 1.0, -117.5), -8.0, 1.0, 28.0)
	FXKit.fire(Vector3(-9.0, 0.95, -40.0), 0.7, true)
	AudioKit.loop_at("fire_loop", Vector3(-9.0, 0.95, -40.0), -8.0, 1.08, 24.0)

# ---------------------------------------------------------------- 角色与玩法对象

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.2, 8)
	# 胶囊碰撞体：半径 0.35，高 1.8，底部对齐角色脚部
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	player.add_child(shape)
	add_child(player)

func _spawn_pickups() -> void:
	for pos: Vector3 in PICKUP_SPOTS:
		var pickup := Area3D.new()
		pickup.set_script(PickupScript)
		pickup.position = pos
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = Vector3(0.9, 0.9, 0.9)
		shape.shape = box_shape
		pickup.add_child(shape)
		add_child(pickup)
		pickup.call("build_visuals")

func _spawn_zombies() -> void:
	var spots := [
		Vector3(2, 1.2, -12), Vector3(-3, 1.2, -18), Vector3(4, 1.2, -26),
		Vector3(-5, 1.2, -34), Vector3(1, 1.2, -44), Vector3(-8, 1.2, -50),
	]
	var types := ["walker", "walker", "runner", "walker", "climber", "fat"]
	for i in range(spots.size()):
		spawn_zombie(types[i], spots[i])

## 按类型生成丧尸（第 5 周）。碰撞体与模型由 zombie.gd 的 setup 创建。
func spawn_zombie(ztype: String, pos: Vector3) -> Node:
	var zombie := CharacterBody3D.new()
	zombie.set_script(ZombieScript)
	zombie.position = pos
	add_child(zombie)
	zombie.call("setup", ztype)
	return zombie

## 新档起始物资：基础农具 + 少量种子，保证种植循环立即成立。
func _grant_starter_kit() -> void:
	if SaveManager.has_save():
		return
	Inventory.add("hoe", 1)
	Inventory.add("watering_can", 1)
	Inventory.add("sickle", 1)
	Inventory.add("wood", 30)
	Inventory.add("scrap", 15)
	for id in FarmManager.CROP_IDS:
		var seed_id: String = String(FarmManager.CROPS[id]["seed"])
		Inventory.add(seed_id, 2)

func _spawn_farm_plots() -> void:
	for i in range(FarmManager.PLOT_COUNT):
		var col := i % 4
		var row := i / 4
		var plot := StaticBody3D.new()
		plot.set_script(FarmPlotScript)
		plot.plot_index = i
		plot.position = Vector3(-8.0 + float(col) * 4.0, 0.03, 6.0 + float(row) * 4.0)
		add_child(plot)

## 床放在农舍门廊上（门偏西，避开床位）
func _spawn_bed() -> void:
	var bed := StaticBody3D.new()
	bed.set_script(BedScript)
	bed.position = Vector3(-12.0, 0.06, 10.05)
	add_child(bed)
	bed.call("build_visuals")

func _spawn_radio() -> void:
	var radio := StaticBody3D.new()
	radio.set_script(RadioScript)
	radio.position = Vector3(22, 0, -46)
	add_child(radio)

func _setup_hud() -> void:
	var hud := CanvasLayer.new()
	hud.set_script(HudScript)
	add_child(hud)
	hud.player = player

func _setup_inventory_ui() -> void:
	var ui := CanvasLayer.new()
	ui.set_script(InventoryUIScript)
	add_child(ui)

func _setup_build_systems() -> void:
	var controller := Node3D.new()
	controller.set_script(BuildControllerScript)
	add_child(controller)
	var storage_ui := CanvasLayer.new()
	storage_ui.set_script(StorageUIScript)
	add_child(storage_ui)
	var garage_ui := CanvasLayer.new()
	garage_ui.set_script(GarageUIScript)
	add_child(garage_ui)

## 遗物三选一界面（第 5 周）
func _setup_perk_ui() -> void:
	var ui := CanvasLayer.new()
	ui.set_script(PerkUIScript)
	add_child(ui)

## AI 同伴（第 5 周）
func _spawn_companion() -> void:
	var ally := CharacterBody3D.new()
	ally.set_script(CompanionScript)
	ally.position = Vector3(2.0, 1.2, 9.0)
	add_child(ally)

## 车辆节点：车库六槽装齐后生成；零件被卸下则移除。
func _update_vehicle_node() -> void:
	if BuildManager.vehicle_ready():
		if vehicle_node == null:
			vehicle_node = CharacterBody3D.new()
			vehicle_node.name = "Vehicle"
			vehicle_node.set_script(VehicleScript)
			add_child(vehicle_node)
			vehicle_node.global_position = VehicleManager.pos
	elif vehicle_node != null:
		if vehicle_node.get("driver") != null:
			vehicle_node.call("_exit")
		vehicle_node.queue_free()
		vehicle_node = null

func _on_save_loaded() -> void:
	if vehicle_node != null:
		vehicle_node.global_position = VehicleManager.pos
		vehicle_node.set("heading", VehicleManager.yaw)
		vehicle_node.set("speed", 0.0)

## 生成三类搜刮点：房屋柜子、废弃车辆、补给箱。
func _spawn_lootables() -> void:
	for cfg: Dictionary in LOOT_CONFIGS:
		var node := StaticBody3D.new()
		node.set_script(LootableScript)
		node.loot_type = cfg["type"]
		node.position = cfg["pos"]
		node.rotation.y = float(cfg["yaw"])
		add_child(node)
		node.call("build_visuals")

# ---------------------------------------------------------------- 运行时

## 供 Survival 查询当前环境温度目标（夜间偏冷）
func get_temperature_target() -> float:
	var daylight := 1.0
	if atmosphere != null:
		daylight = float(atmosphere.get("daylight"))
	return 35.4 + daylight * 1.2

func get_day_time() -> float:
	return day_time

func set_day_time(value: float) -> void:
	day_time = clampf(value, 0.0, 1.0)

func _process(delta: float) -> void:
	_update_vehicle_node()
	day_time = TimeManager.get_day_phase()
	_clock += delta
	for b in _beacons:
		var period := float(b["period"])
		var duty := float(b["duty"])
		var on := fmod(_clock, period) < period * duty
		(b["mesh"] as MeshInstance3D).visible = on
		(b["light"] as OmniLight3D).light_energy = 2.2 if on else 0.0

# ---------------------------------------------------------------- 自检

## 内置自检，仅在 --selftest 参数下调用。
func _run_selftest() -> void:
	print("=== SELFTEST START ===")
	# 自检的存读档走隔离路径，不覆盖正式存档
	SaveManager.set_test_mode(true)
	# —— 第 6 周：美术/音频/特效资源 ——
	print("SELFTEST 音频: 缺失=%d %s" % [AudioKit.missing.size(), str(AudioKit.missing)])
	var batch_count := 0
	for node in get_node("World").get_children():
		for child in node.get_children():
			if child is MeshInstance3D:
				batch_count += 1
	print("SELFTEST 场景: 合批网格=%d 路灯=%d 氛围=%s" % [
		batch_count, world.lamp_lights.size(), str(atmosphere != null)
	])
	var h0 := Survival.hunger
	var t0 := Survival.thirst
	await get_tree().create_timer(1.0).timeout
	var h1 := Survival.hunger
	var t1 := Survival.thirst
	print("SELFTEST 生存: 饥饿 %.1f->%.1f 口渴 %.1f->%.1f" % [h0, h1, t0, t1])

	Inventory.clear()
	var added := Inventory.add("cloth", 5)
	var craft_ok := Inventory.craft("bandage")
	print("SELFTEST 背包/制作: 添加=%d 制作=%s 布料=%d 绷带=%d" % [
		added, str(craft_ok), Inventory.count("cloth"), Inventory.count("bandage")
	])

	Survival.hunger = 50.0
	Inventory.add("food_ration", 1)
	if player != null:
		player.call("use_item", "food_ration")
	print("SELFTEST 进食: 饥饿=%.1f" % Survival.hunger)

	var lootables := get_tree().get_nodes_in_group("lootable")
	var loot_results: Array = []
	if lootables.size() > 0:
		loot_results = lootables[0].call("search")
	print("SELFTEST 搜刮: 点数=%d 产出=%d" % [lootables.size(), loot_results.size()])

	# —— 第 3 周：农场完整链路 ——
	Inventory.add("hoe", 1)
	Inventory.add("watering_can", 1)
	Inventory.add("sickle", 1)
	FarmManager.select_crop("potato")
	Inventory.add("seed_potato", 2)
	var m1 := FarmManager.interact_plot(0)  # wild -> tilled
	var m2 := FarmManager.interact_plot(0)  # tilled -> growing
	var m3 := FarmManager.interact_plot(0)  # 浇水
	var day1 := TimeManager.day
	var grow_msg := FarmManager.advance_day(false)  # +1 生长（浇水+1=2 达标）
	var state_before: String = String(FarmManager.get_plot(0)["state"])
	var m4 := FarmManager.interact_plot(0)  # ready -> 收获
	var potato_got := Inventory.count("crop_potato")
	print("SELFTEST 农场: 开垦=%s 播种=%s 浇水=%s" % [m1, m2, m3])
	print("SELFTEST 生长: %s 状态=%s 收获=%s 土豆=%d" % [grow_msg, state_before, m4, potato_got])
	# 料理：土豆 x2 制作烤土豆
	Inventory.add("crop_potato", 2)
	var craft_food := Inventory.craft("dish_baked_potato")
	Survival.hunger = 50.0
	player.call("use_item", "dish_baked_potato")
	print("SELFTEST 料理: 制作=%s 饥饿=%.1f 护盾=%.1f" % [
		str(craft_food), Survival.hunger, float(player.get("shield"))
	])
	# 睡眠推进日期
	var before_sleep := TimeManager.day
	var sleep_msg := TimeManager.sleep()
	print("SELFTEST 睡眠: 天数 %d->%d 天气=%s" % [before_sleep, TimeManager.day, TimeManager.weather_name()])

	# —— 第 4 周：建造与车库装配 ——
	Inventory.add("wood", 40)
	Inventory.add("scrap", 20)
	var wood_before := Inventory.count("wood")
	var build_msg := BuildManager.place("wall", Vector3(20, 0, 20), 0)
	var wall_built := BuildManager.placed.size()
	var blocked_msg := BuildManager.place("wall", Vector3(20, 0, 20), 0)
	var wood_after := Inventory.count("wood")
	# 建筑受损与修复
	BuildManager.damage_piece(int(BuildManager.placed[0]["id"]), 50.0)
	var hp_damaged := float(BuildManager.placed[0]["hp"])
	var repair_msg := BuildManager.repair(Vector3(20, 0, 20))
	var hp_repaired := float(BuildManager.placed[0]["hp"])
	var dismantle_msg := BuildManager.dismantle(Vector3(20, 0, 20))
	var wall_after := BuildManager.placed.size()
	print("SELFTEST 建造: %s 数量=%d 重叠拦截=%s 木材 %d->%d" % [
		build_msg, wall_built, blocked_msg, wood_before, wood_after
	])
	print("SELFTEST 损坏/修复: 耐久 %.0f->%.0f 修复=%s 拆除=%s 数量=%d" % [
		hp_damaged, hp_repaired, repair_msg, dismantle_msg, wall_after
	])
	# 车库六槽装配
	var slots_ok := 0
	for slot in BuildManager.VEHICLE_SLOTS:
		var pid: String = String(ItemDB.SLOT_IDS[slot])
		Inventory.add(pid, 1)
		var m: String = BuildManager.install_part(slot)
		if m.begins_with("已安装"):
			slots_ok += 1
	print("SELFTEST 车库: 安装槽位=%d/6 完成=%s 进度=%d" % [
		slots_ok, str(BuildManager.vehicle_ready()), BuildManager.vehicle_progress()
	])

	# —— 第 5 周：车辆、遗物、尸潮关卡 ——
	Inventory.add("fuel_can", 2)
	Inventory.add("oil_can", 1)
	Inventory.add("coolant", 1)
	var fuel_before := VehicleManager.fuel
	var refuel_msg := VehicleManager.refuel()
	var fuel_after := VehicleManager.fuel
	VehicleManager.tick(3.0, 1.0, 12.0)
	var fuel_used := fuel_after - VehicleManager.fuel
	VehicleManager.condition = 40.0
	var veh_repair_msg := VehicleManager.repair()
	print("SELFTEST 车辆: 可行驶=%s %s 油量 %.0f->%.0f 3秒消耗=%.2f %s" % [
		str(VehicleManager.can_drive()), refuel_msg, fuel_before, fuel_after, fuel_used, veh_repair_msg
	])
	# 驾驶上/下车链路（车辆节点由 _process 生成，此处显式同步一次）
	_update_vehicle_node()
	if vehicle_node != null:
		var entered: bool = vehicle_node.call("try_enter", player)
		var was_driving := bool(player.get("driving"))
		vehicle_node.call("_exit")
		print("SELFTEST 驾驶: 上车=%s 驾驶中=%s 下车后驾驶=%s" % [
			str(entered), str(was_driving), str(bool(player.get("driving")))
		])
	var choices := PerkManager.roll_choices(3)
	PerkManager.add_perk("thunder_core")
	PerkManager.add_perk("frost_dew")
	PerkManager.add_perk("greedy_eye")
	PerkManager.add_perk("blood_root")
	var test_zombie := spawn_zombie("walker", Vector3(40, 1.2, 30))
	player.global_position = Vector3(40, 1.2, 40)
	player.call("_chain_lightning", Vector3(40, 1.2, 30))
	var zombie_hp := float(test_zombie.get("health")) if is_instance_valid(test_zombie) else 0.0
	print("SELFTEST 遗物: 三选一=%d 风暴=%s 掠食者=%s 闪电后丧尸生命=%.1f" % [
		choices.size(), str(PerkManager.combo_active("storm")),
		str(PerkManager.combo_active("predator")), zombie_hp
	])
	var level_msg := LevelManager.start_level()
	var horde_n := LevelManager.spawn_horde(["walker", "runner", "fat", "vomiter"])
	print("SELFTEST 关卡: %s 阶段=%d 尸潮=%d" % [level_msg, LevelManager.stage, horde_n])

	# —— 第 6 周：角色模型与特效 ——
	var model_ok := 0
	for z in get_tree().get_nodes_in_group("zombie"):
		if z.get("model") != null:
			model_ok += 1
	var body_ok := player.get("body_model") != null
	print("SELFTEST 角色: 带模型丧尸=%d 玩家第三人称模型=%s 同伴模型=%s" % [
		model_ok, str(body_ok), str(get_tree().get_first_node_in_group("companion").get("model") != null)
	])
	FXKit.impact(Vector3(0, 1, 0), Vector3.UP, "dirt")
	FXKit.blood(Vector3(0, 1, 0), Vector3.UP)
	AudioKit.play("pistol_shot")
	AudioKit.play_at("zombie_groan", Vector3(0, 1, 0))
	print("SELFTEST 特效: 弹着/血雾/枪声/呻吟 已触发")

	Survival.hunger = 33.3
	Inventory.add("bandage", 3)
	var saved := SaveManager.save_game()
	Survival.hunger = 99.9
	Inventory.clear()
	var loaded := SaveManager.load_game()
	var plot_state: String = String(FarmManager.get_plot(0)["state"])
	var vehicle_after_load := BuildManager.vehicle_progress()
	print("SELFTEST 存档: 保存=%s 读取=%s 饥饿=%.1f 绷带=%d 天数=%d 地块0=%s 车辆槽=%d 油量=%.1f 遗物=%d 关卡阶段=%d" % [
		str(saved), str(loaded), Survival.hunger, Inventory.count("bandage"),
		TimeManager.day, plot_state, vehicle_after_load,
		VehicleManager.fuel, PerkManager.owned.size(), LevelManager.stage
	])
	print("=== SELFTEST END ===")
	get_tree().quit()

# ---------------------------------------------------------------- 截图

func _capture(path: String) -> void:
	_clean_player()
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var texture := get_viewport().get_texture()
	if texture != null:
		texture.get_image().save_png(path)
		print("SCREENSHOT_SAVED ", path)

func _view(pos: Vector3, yaw: float, pitch: float, third_person: bool = true) -> void:
	if player == null:
		return
	player.global_position = pos
	player.set("yaw", yaw)
	player.set("pitch", pitch)
	player.set("is_first_person", not third_person)
	player.call("_update_camera", 0.0)

## 游戏进程内多视角截图（第 6 周美术验收）。
func _run_screenshot() -> void:
	TimeManager.set_process(false)  # 冻结时间，逐张手动设定小时与天气
	TimeManager.hour = 10.0
	TimeManager.set_weather(TimeManager.WEATHER_CLEAR)
	# 样例：展示不同生长阶段的作物
	FarmManager.plots[0] = {"state": "ready", "crop": "pumpkin", "growth": 4, "watered": true}
	FarmManager.plots[1] = {"state": "ready", "crop": "tomato", "growth": 2, "watered": false}
	FarmManager.plots[2] = {"state": "growing", "crop": "potato", "growth": 1, "watered": true}
	FarmManager.plots[4] = {"state": "growing", "crop": "sunflower", "growth": 2, "watered": false}
	FarmManager.plots[5] = {"state": "tilled", "crop": "", "growth": 0, "watered": false}
	FarmManager.plots[6] = {"state": "ready", "crop": "moonmushroom", "growth": 3, "watered": true}
	FarmManager.plots_changed.emit()
	# 样例建筑
	Inventory.add("wood", 60)
	Inventory.add("scrap", 30)
	BuildManager.place("wall", Vector3(-14, 0, 18), 1)
	BuildManager.place("wall", Vector3(-14, 0, 16), 1)
	BuildManager.place("barricade", Vector3(14, 0, 18), 0)
	BuildManager.place("storage", Vector3(16, 0, 16), 0)
	BuildManager.place("garage", Vector3(18, 0, 20), 0)
	for slot in BuildManager.VEHICLE_SLOTS:
		BuildManager.vehicle_installed[slot] = ItemDB.SLOT_IDS[slot]
	VehicleManager.pos = Vector3(9, 0, 15)
	spawn_zombie("runner", Vector3(-5, 1.2, 14))
	spawn_zombie("fat", Vector3(4, 1.2, 12))
	spawn_zombie("brute", Vector3(-1, 1.2, 11))
	spawn_zombie("screamer", Vector3(2, 1.2, 13))
	# 立即冻结丧尸与同伴逻辑（保留姿态动画），并让丧尸面向镜头，避免截图期间被攻击
	await get_tree().create_timer(0.25).timeout
	var view_pos := Vector3(0, 1.2, 22.0)
	for z in get_tree().get_nodes_in_group("zombie"):
		z.set_physics_process(false)
		z.set_process(false)
		var to := view_pos - (z as Node3D).global_position
		if z.has_method("_face"):
			z.call("_face", Vector3(to.x, 0.0, to.z).normalized(), 1.0)
	for c in get_tree().get_nodes_in_group("companion"):
		c.set_physics_process(false)
		c.set_process(false)

	# 1) 农场全景（第三人称）
	_view(Vector3(0, 1.2, 22.0), 0.0, -0.14)
	await get_tree().create_timer(1.2).timeout
	await _capture("res://tests/week6_farm.png")
	# 2) 丧尸近景
	_view(Vector3(1.5, 1.2, 17.5), 0.05, -0.05)
	await get_tree().create_timer(0.6).timeout
	await _capture("res://tests/week6_zombies.png")
	# 3) 小镇街景
	_view(Vector3(-6.0, 1.2, -34.0), 1.1, -0.02)
	await get_tree().create_timer(0.8).timeout
	await _capture("res://tests/week6_town.png")
	# 4) 公路与无线电塔
	_view(Vector3(0.0, 1.2, -20.0), 0.0, 0.05)
	await get_tree().create_timer(0.8).timeout
	await _capture("res://tests/week6_road.png")
	# 5) 夜间路灯
	TimeManager.hour = 22.0
	_view(Vector3(-2.0, 1.2, -24.0), 0.25, -0.02)
	await get_tree().create_timer(1.4).timeout
	await _capture("res://tests/week6_night.png")
	# 6) 雨天
	TimeManager.hour = 15.0
	TimeManager.set_weather(TimeManager.WEATHER_RAIN)
	_view(Vector3(6.0, 1.2, 4.0), 0.6, -0.08)
	await get_tree().create_timer(2.0).timeout
	await _capture("res://tests/week6_rain.png")
	# 7) 角色与丧尸近景（第 7 周美术验收）：一排七类丧尸 + 幸存者模型，隐藏 HUD 与 3D 标签
	TimeManager.hour = 10.0
	TimeManager.set_weather(TimeManager.WEATHER_CLEAR)
	var lineup := ["walker", "runner", "fat", "vomiter", "climber", "brute", "screamer"]
	var lineup_nodes: Array[Node] = []
	for i in range(lineup.size()):
		lineup_nodes.append(spawn_zombie(lineup[i], Vector3(-3.0 + float(i) * 1.0, 1.2, -62.0)))
	var dummy: Node3D = HumanoidScript.create("survivor")
	add_child(dummy)
	dummy.global_position = Vector3(-4.5, 0.0, -61.6)
	dummy.rotation.y = PI
	await get_tree().create_timer(0.25).timeout
	for z in lineup_nodes:
		z.set_physics_process(false)
		z.set_process(false)
		if z.has_method("_face"):
			z.call("_face", Vector3(0, 0, 1), 1.0)
	_hide_overlay()
	_view(Vector3(-0.5, 1.4, -58.2), 0.0, -0.04, false)
	await get_tree().create_timer(0.8).timeout
	await _capture("res://tests/week7_characters.png")
	# 8) 幸存者与丧尸特写
	_view(Vector3(-3.6, 1.45, -60.0), 0.10, -0.03, false)
	await get_tree().create_timer(0.5).timeout
	await _capture("res://tests/week7_closeup.png")
	# 9) 道具阵列（第 7 周美术验收）：衣柜 / 冰箱 / 厨柜 / 补给箱 / 弹药盒 / 床 / 电台
	_spawn_prop_lineup()
	await _shot_camera(Vector3(-4.2, 1.35, -68.0), Vector3(-4.2, 0.85, -72.0), "res://tests/week7_furniture.png")
	await _shot_camera(Vector3(2.2, 1.35, -67.4), Vector3(2.2, 0.70, -72.0), "res://tests/week7_props.png")
	# 10) 拼装车辆近景
	await _shot_camera(Vector3(8.8, 1.75, -66.0), Vector3(12.0, 0.80, -71.0), "res://tests/week7_vehicle.png")
	get_tree().quit()

## 美术验收：在公路开阔处摆一排道具（正面朝 +Z 面向镜头）
func _spawn_prop_lineup() -> void:
	# 家具样式由位置决定（见 lootable.build_visuals）：0 衣柜 / 1 冰箱 / 2 厨柜
	var items := [
		[Vector3(-6.0, 0.0, -72.0), "house"],
		[Vector3(-4.2, 0.0, -71.7), "house"],
		[Vector3(-2.4, 0.0, -71.8), "house"],
		[Vector3(-0.6, 0.0, -72.0), "crate"],
	]
	for it: Array in items:
		var node := StaticBody3D.new()
		node.set_script(LootableScript)
		node.loot_type = it[1]
		node.position = it[0]
		node.rotation.y = PI
		add_child(node)
		node.call("build_visuals")
	var pickup := Area3D.new()
	pickup.set_script(PickupScript)
	pickup.position = Vector3(0.9, 0.75, -72.0)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.9, 0.9, 0.9)
	shape.shape = box_shape
	pickup.add_child(shape)
	add_child(pickup)
	pickup.call("build_visuals")
	var bed := StaticBody3D.new()
	bed.set_script(BedScript)
	bed.position = Vector3(2.9, 0.06, -72.0)
	bed.rotation.y = PI * 0.5
	add_child(bed)
	bed.call("build_visuals")
	var radio := StaticBody3D.new()
	radio.set_script(RadioScript)
	radio.position = Vector3(5.0, 0.0, -72.0)
	radio.rotation.y = PI
	add_child(radio)
	if vehicle_node != null:
		VehicleManager.pos = Vector3(12.0, 0.0, -71.0)
		vehicle_node.global_position = VehicleManager.pos
		vehicle_node.set("heading", PI * 0.8)
		vehicle_node.rotation.y = PI * 0.8

## 独立验收相机：绕开玩家模型与第一人称手臂，直接对准目标拍摄
func _shot_camera(pos: Vector3, target: Vector3, path: String, fov: float = 62.0) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	add_child(cam)
	cam.global_position = pos
	cam.look_at(target, Vector3.UP)
	cam.current = true
	await get_tree().create_timer(0.7).timeout
	await _capture(path)
	cam.queue_free()
	var pc := player.get("camera") as Camera3D
	if pc != null:
		pc.current = true

## 美术验收截图：隐藏 HUD 与场景内的 3D 提示标签
func _hide_overlay() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = false
	for n in get_tree().root.find_children("*", "Label3D", true, false):
		(n as Label3D).visible = false

## 截图前把玩家恢复到干净状态（满血、无流血、无受击暗角）
func _clean_player() -> void:
	if player == null:
		return
	player.set("health", float(player.get("max_health")))
	player.set("hit_flash", 0.0)
	Survival.set_bleeding(false)

## 资产审核图册（--assets）：逐个资产在独立摄影棚内渲染，输出 tests/assets/ 与 tests/asset_review.html
func _run_assets() -> void:
	var gallery := Node.new()
	gallery.name = "AssetGallery"
	gallery.set_script(preload("res://scripts/asset_gallery.gd"))
	gallery.set("main_node", self)
	add_child(gallery)

func _run_diagnose() -> void:
	await get_tree().create_timer(1.0).timeout
	print("=== DIAGNOSE ===")
	var cam: Camera3D = null
	if player != null:
		cam = player.get_node_or_null("Camera3D") as Camera3D
	if cam != null:
		print("相机位置: %s, 朝向: %s" % [str(cam.global_position), str(-cam.global_transform.basis.z)])
	print("MeshInstance3D 总数: %d" % _count_meshes(self))
	get_tree().quit()

func _count_meshes(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D:
		count += 1
	for child in node.get_children():
		count += _count_meshes(child)
	return count
