extends CharacterBody3D

## 玩家控制器：移动、跳跃、冲刺、蹲伏、双视角、手枪射击。
## 对应开发计划 D02（移动与视角）与 D05（射击与战斗）。
## 第 6 周：第三人称人形模型、第一人称手臂与枪、脚步/射击/换弹/受伤音效、枪口火焰、弹着、镜头后坐与震动。

const HumanoidScript = preload("res://scripts/art/humanoid.gd")

const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.5
const CROUCH_SPEED := 2.6
const JUMP_VELOCITY := 4.6
const GRAVITY := 16.0
const FIRE_INTERVAL := 0.22
const RELOAD_TIME := 1.4
const MAG_SIZE := 12
const BASE_FOV := 75.0
const SPRINT_FOV := 82.0

var max_health := 100.0
var health := 100.0
var is_first_person := true
var ammo := MAG_SIZE
var reserve_ammo := 48
var kills := 0
var fire_timer := 0.0
var reload_timer := 0.0
var yaw := 0.0
var pitch := 0.0
var hit_flash := 0.0
var near_loot: Node = null
## 输入锁定：建造模式 / 界面打开时为 true，此时不响应移动、射击与交互输入
var input_locked := false
## 驾驶中：由 vehicle.gd 接管输入与相机
var driving := false
## 料理增益（第 3 周）
var shield := 0.0
var fire_rate_buff := 0.0
var regen_buff := 0.0
var regen_timer := 0.0

var camera: Camera3D
var head: Node3D
var weapon_view: Node3D
## 第三人称身体（第 6 周）
var body_model: Node3D = null

var _recoil := 0.0
var _shake := 0.0
var _bob := 0.0
var _gun_kick := 0.0
var _step_dist := 0.0

func _ready() -> void:
	add_to_group("player")
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = BASE_FOV
	camera.near = 0.05
	# 相机使用全局变换：玩家节点自身已按 yaw 旋转，若再用局部变换会叠加两次偏航
	camera.top_level = true
	add_child(camera)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.6, 0)
	add_child(head)

	_build_first_person_arms()
	_build_body_model()

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera(1.0)

## 第一人称：手枪与双臂（挂在相机下）。全部为折面低模，不使用纯方块。
func _build_first_person_arms() -> void:
	weapon_view = Node3D.new()
	weapon_view.name = "WeaponView"
	camera.add_child(weapon_view)
	var gun_mat := ArtKit.char_mat(Color(0.20, 0.20, 0.22), 0.55, 0.25, "paint")
	var steel_mat := ArtKit.char_mat(Color(0.44, 0.45, 0.47), 0.45, 0.25, "paint")
	var grip_mat := ArtKit.char_mat(Color(0.32, 0.20, 0.13), 0.7, 0.15, "wood")
	var sleeve_mat := ArtKit.char_mat(Color(0.40, 0.44, 0.32), 0.85, 0.3, "canvas")
	var glove_mat := ArtKit.char_mat(Color(0.22, 0.21, 0.19), 0.8, 0.2, "leather")

	var gun := Node3D.new()
	gun.name = "Gun"
	gun.position = Vector3(0.16, -0.145, -0.42)
	gun.rotation_degrees = Vector3(2.0, 4.0, 0.0)
	weapon_view.add_child(gun)

	# 套筒、枪身、枪管、准星、握把、扳机护圈（长度方向沿 -Z）
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.032, 0.030), Vector2(0.028, 0.026), 0.20),
		Vector3(0, 0.004, 0.02), gun_mat, Vector3(-90, 0, 0))
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.030, 0.026), Vector2(0.028, 0.024), 0.17),
		Vector3(0, -0.022, 0.02), steel_mat, Vector3(-90, 0, 0))
	_fp_mesh(gun, ArtKit.prism_mesh(0.010, 0.009, 0.03, 6), Vector3(0, 0.004, -0.18), steel_mat,
		Vector3(-90, 0, 0))
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.006, 0.010), Vector2(0.004, 0.008), 0.008),
		Vector3(0, 0.020, -0.17), steel_mat)
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.020, 0.010), Vector2(0.018, 0.008), 0.008),
		Vector3(0, 0.020, 0.0), steel_mat)
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.028, 0.050), Vector2(0.030, 0.055), 0.105, -0.105),
		Vector3(0, -0.030, 0.035), grip_mat, Vector3(-18, 0, 0))
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.010, 0.045), Vector2(0.010, 0.040), 0.030, -0.030),
		Vector3(0, -0.030, -0.02), steel_mat)

	# 照门、抛壳窗、击锤、扳机、弹匣底板
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.018, 0.010), Vector2(0.014, 0.008), 0.010),
		Vector3(0, 0.020, 0.075), steel_mat)
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.006, 0.040), Vector2(0.006, 0.036), 0.008),
		Vector3(0.017, 0.006, -0.06), ArtKit.char_mat(Color(0.07, 0.07, 0.08), 0.6, 0.1, "paint"))
	_fp_mesh(gun, ArtKit.prism_mesh(0.007, 0.005, 0.018, 5), Vector3(0, 0.010, 0.098), steel_mat,
		Vector3(-60, 0, 0))
	_fp_mesh(gun, ArtKit.prism_mesh(0.004, 0.004, 0.026, 5), Vector3(0, -0.038, -0.012), steel_mat,
		Vector3(-20, 0, 0))
	_fp_mesh(gun, ArtKit.frustum_mesh(Vector2(0.032, 0.054), Vector2(0.034, 0.058), 0.010, -0.010),
		Vector3(0, -0.136, 0.040), steel_mat, Vector3(-18, 0, 0))

	# 右手握枪：手掌 + 四指绕握把 + 拇指 + 袖管
	_fp_mesh(gun, ArtKit.blob_mesh(Vector3(0.034, 0.045, 0.048), 5, 8), Vector3(0.0, -0.065, 0.045), glove_mat)
	for i in range(4):
		_fp_mesh(gun, ArtKit.prism_mesh(0.0105, 0.0095, 0.056, 5),
			Vector3(0.004, -0.034 - float(i) * 0.021, 0.014), glove_mat, Vector3(-90, 0, 0))
	_fp_mesh(gun, ArtKit.prism_mesh(0.011, 0.010, 0.050, 5), Vector3(-0.020, -0.030, 0.030), glove_mat,
		Vector3(-80, -20, 0))
	_fp_limb(gun, Vector3(0.07, -0.22, 0.36), Vector3(0.005, -0.085, 0.075), 0.052, 0.042, sleeve_mat)
	# 左手托枪：手掌 + 四指 + 袖管
	_fp_mesh(gun, ArtKit.blob_mesh(Vector3(0.036, 0.040, 0.046), 5, 8), Vector3(-0.015, -0.095, 0.01), glove_mat)
	for i in range(4):
		_fp_mesh(gun, ArtKit.prism_mesh(0.0105, 0.0095, 0.052, 5),
			Vector3(-0.030 + float(i) * 0.012, -0.100, -0.020), glove_mat, Vector3(-70, 0, 0))
	_fp_limb(gun, Vector3(-0.22, -0.26, 0.32), Vector3(-0.02, -0.105, 0.03), 0.052, 0.042, sleeve_mat)

func _fp_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## 沿 from → to 方向摆放一段收分棱台（手臂）
func _fp_limb(parent: Node3D, from: Vector3, to: Vector3, r0: float, r1: float, mat: Material) -> MeshInstance3D:
	var dir := to - from
	var mi := MeshInstance3D.new()
	mi.mesh = ArtKit.prism_mesh(r0, r1, dir.length(), 8)
	mi.position = from
	mi.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## 第三人称身体：与丧尸同一套骨架
func _build_body_model() -> void:
	body_model = HumanoidScript.create("survivor")
	body_model.name = "BodyModel"
	add_child(body_model)
	body_model.set("aim_weight", 1.0)
	body_model.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0022
		pitch = clampf(pitch - event.relative.y * 0.0022, -1.25, 1.25)

func _physics_process(delta: float) -> void:
	if driving:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	# 建造模式等锁定状态下不读取移动输入，避免 WASD 同时驱动玩家与建造预览
	var input_vec := Vector2.ZERO
	if not input_locked:
		input_vec = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY
	var speed := WALK_SPEED
	if Input.is_action_pressed("sprint") and not Input.is_action_pressed("crouch"):
		speed = SPRINT_SPEED
	if Input.is_action_pressed("crouch"):
		speed = CROUCH_SPEED
	# 负重与生存状态影响移速（D09/D11）
	speed *= Inventory.speed_multiplier() * Survival.speed_multiplier()
	# 遗物「胆小的心脏」：低生命时移速提升
	if PerkManager.has_perk("coward_heart") and health < max_health * 0.35:
		speed *= 1.25
	var direction := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()
	_footsteps(delta, speed)

## 脚步声：按移动距离触发，公路/室内为硬地面
func _footsteps(delta: float, speed: float) -> void:
	var hs := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or hs < 0.6:
		return
	_step_dist += hs * delta
	var stride := 2.0 if speed < 6.0 else 2.5
	if _step_dist < stride:
		return
	_step_dist = 0.0
	var hard := absf(global_position.x) < 4.2 and global_position.z > -140.0 and global_position.z < 50.0
	AudioKit.play("step_hard" if hard else "step_dirt", -11.0 if speed < 6.0 else -8.0, 1.0, 0.1)

func _process(delta: float) -> void:
	_process_feedback(delta)
	if Input.is_action_just_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# 鼠标可见时点击重新捕获；建造模式与界面打开时不捕获（否则会打断建造操作）
	if Input.is_action_just_pressed("attack") and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not input_locked:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if driving:
		if body_model != null:
			body_model.visible = false
		weapon_view.visible = false
		return
	if Input.is_action_just_pressed("view_toggle") and not input_locked:
		is_first_person = not is_first_person
	if Input.is_action_just_pressed("vehicle") and not input_locked:
		_try_enter_vehicle()

	rotation.y = yaw
	head.rotation.x = pitch
	_update_camera(clampf(delta * 12.0, 0.0, 1.0))

	if fire_timer > 0.0:
		fire_timer -= delta
	if reload_timer > 0.0:
		reload_timer -= delta
		if reload_timer <= 0.0:
			var need := MAG_SIZE - ammo
			var take := mini(need, reserve_ammo)
			ammo += take
			reserve_ammo -= take
	if hit_flash > 0.0:
		hit_flash -= delta
	# 料理增益计时（第 3 周）
	if fire_rate_buff > 0.0:
		fire_rate_buff = maxf(0.0, fire_rate_buff - delta)
	if regen_buff > 0.0:
		regen_buff = maxf(0.0, regen_buff - delta)
		regen_timer += delta
		if regen_timer >= 1.0:
			regen_timer -= 1.0
			heal(2.0)

	if input_locked:
		return

	if Input.is_action_just_pressed("crop_select"):
		var next := FarmManager.select_next_crop()
		AudioKit.play("ui_click", -8.0)
		_show_message("当前播种作物：" + FarmManager.crop_name(next))

	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_pressed("attack") and fire_timer <= 0.0 and reload_timer <= 0.0:
		_shoot()

	_update_interaction()
	_update_quick_slots()

## 查找最近的可交互对象（搜刮点 / 耕地 / 床）并处理 E 键交互
func _update_interaction() -> void:
	var nearest: Node = null
	var nearest_kind := ""
	var nearest_dist := 3.2
	for node in get_tree().get_nodes_in_group("lootable"):
		if not node is Node3D:
			continue
		var d := global_position.distance_to(node.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = node
			nearest_kind = "loot"
	for node in get_tree().get_nodes_in_group("farm_plot"):
		if not node is Node3D:
			continue
		var d := global_position.distance_to(node.global_position)
		if d < 2.5 and d < nearest_dist:
			nearest_dist = d
			nearest = node
			nearest_kind = "plot"
	for node in get_tree().get_nodes_in_group("bed"):
		if not node is Node3D:
			continue
		var d := global_position.distance_to(node.global_position)
		if d < 3.0 and d < nearest_dist:
			nearest_dist = d
			nearest = node
			nearest_kind = "bed"
	for node in get_tree().get_nodes_in_group("radio"):
		if not node is Node3D:
			continue
		var d := global_position.distance_to(node.global_position)
		if d < 3.2 and d < nearest_dist:
			nearest_dist = d
			nearest = node
			nearest_kind = "radio"
	for node in get_tree().get_nodes_in_group("building"):
		if not node is Node3D:
			continue
		var d := global_position.distance_to(node.global_position)
		if d < 2.8 and d < nearest_dist:
			nearest_dist = d
			nearest = node
			nearest_kind = "building"
	# 控制各对象标签显隐
	for group_name in ["lootable", "farm_plot", "bed", "building", "radio"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node.has_method("set_player_in_range"):
				node.call("set_player_in_range", node == nearest)
	near_loot = nearest
	if nearest != null and Input.is_action_just_pressed("interact"):
		match nearest_kind:
			"loot":
				_do_search(nearest)
			"plot":
				_do_farm(nearest)
			"bed":
				_do_sleep()
			"building", "radio":
				var msg: String = String(nearest.call("interact"))
				if not msg.is_empty():
					_show_message(msg)

func _do_farm(node: Node) -> void:
	var index := int(node.get("plot_index"))
	var before := String(FarmManager.get_plot(index).get("state", "wild"))
	var msg := FarmManager.interact_plot(index)
	if msg.is_empty():
		return
	match before:
		"wild":
			AudioKit.play("impact_dirt", -6.0, 0.8)
			FXKit.dust_puff((node as Node3D).global_position + Vector3(0, 0.2, 0))
		"tilled":
			AudioKit.play("pickup", -8.0, 0.9)
		"growing":
			AudioKit.play("drink", -6.0, 1.2)
		"ready":
			AudioKit.play("pickup", -6.0, 1.1)
	_show_message(msg)

func _do_sleep() -> void:
	AudioKit.play("door", -6.0)
	var msg := TimeManager.sleep()
	_show_message(msg)

func _do_search(node: Node) -> void:
	if not node.has_method("search"):
		return
	var results: Array = node.call("search")
	if results.is_empty():
		_show_message("这里已经没有可搜刮的物资了。")
		return
	AudioKit.play("pickup", -5.0)
	var lines: Array[String] = []
	for entry in results:
		var id: String = entry["id"]
		var count := int(entry["count"])
		lines.append("%s x%d" % [Inventory.display_name(id), count])
	_show_message("搜刮获得：" + "、".join(lines))

## 数字键 1-5 使用快捷栏物品
func _update_quick_slots() -> void:
	for i in range(5):
		if Input.is_action_just_pressed("slot_%d" % (i + 1)):
			var id := Inventory.quick_item(i)
			if Inventory.has(id):
				use_item(id)

func _show_message(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)

func _update_camera(t: float) -> void:
	var desired := _desired_camera_transform()
	var basis := desired.basis
	if _recoil > 0.0005:
		basis = basis * Basis(Vector3.RIGHT, _recoil)
	if _shake > 0.001:
		basis = basis * Basis(Vector3.RIGHT, randf_range(-1.0, 1.0) * _shake * 0.022) \
			* Basis(Vector3.UP, randf_range(-1.0, 1.0) * _shake * 0.022)
	var origin := desired.origin
	if t <= 0.0:
		camera.global_transform = Transform3D(basis, origin)
	else:
		camera.global_transform = Transform3D(basis, camera.global_position.lerp(origin, t))

func _desired_camera_transform() -> Transform3D:
	var hs := Vector2(velocity.x, velocity.z).length()
	if is_first_person:
		var bob := Vector3.ZERO
		if is_on_floor() and hs > 0.6 and not driving:
			_bob += hs * get_process_delta_time() * 1.9
			bob = Vector3(0.0, sin(_bob * 2.0) * 0.035, 0.0)
		var xform := Transform3D.IDENTITY
		xform.origin = head.global_position + bob
		var basis := Basis().rotated(Vector3.UP, yaw) * Basis().rotated(Vector3.RIGHT, pitch)
		xform.basis = basis
		weapon_view.visible = true
		weapon_view.position = Vector3(0.0, sin(_bob * 2.0) * 0.008, _gun_kick * 0.05)
		weapon_view.rotation.x = _gun_kick * 0.16
		if body_model != null:
			body_model.visible = false
		return xform
	var back := Vector3(0.0, 0.0, 3.4).rotated(Vector3.UP, yaw)
	var target := head.global_position + back + Vector3(0.0, 0.55, 0.0)
	var basis3 := Basis().rotated(Vector3.UP, yaw) * Basis().rotated(Vector3.RIGHT, pitch)
	weapon_view.visible = false
	if body_model != null:
		body_model.visible = true
		body_model.set("aim_pitch", pitch)
	return Transform3D(basis3, target)

func _process_feedback(delta: float) -> void:
	_recoil = maxf(0.0, _recoil - delta * 0.22)
	_shake = maxf(0.0, _shake - delta * 2.4)
	_gun_kick = maxf(0.0, _gun_kick - delta * 9.0)
	var hs := Vector2(velocity.x, velocity.z).length()
	var want_fov := SPRINT_FOV if (hs > 6.0 and is_on_floor()) else BASE_FOV
	camera.fov = lerpf(camera.fov, want_fov, clampf(delta * 6.0, 0.0, 1.0))

func _shoot() -> void:
	if ammo <= 0:
		if reserve_ammo <= 0 and fire_timer <= 0.0:
			AudioKit.play("dry_fire", -6.0)
			fire_timer = 0.3
		_reload()
		return
	ammo -= 1
	fire_timer = FIRE_INTERVAL * (0.6 if fire_rate_buff > 0.0 else 1.0)
	AudioKit.play("pistol_shot", -3.0)
	_recoil = minf(0.12, _recoil + 0.042)
	_shake = maxf(_shake, 0.35)
	_gun_kick = 1.0
	if is_first_person:
		FXKit.muzzle_flash(weapon_view, Vector3(0.16, -0.14, -0.64), 1.0)
	elif body_model != null:
		var joints: Dictionary = body_model.get("joints")
		if joints.has("fore_r"):
			FXKit.muzzle_flash(joints["fore_r"], Vector3(0, -0.48, -0.02), 1.3)
		body_model.call("play_attack")
	var from := camera.global_position
	# 生存状态影响散布（D09）： penalties 越大偏移越大
	var penalty := Survival.aim_penalty()
	var spread := Vector3(
		(randf() - 0.5) * penalty * 0.08,
		(randf() - 0.5) * penalty * 0.08,
		0.0
	)
	var to := from - camera.global_transform.basis.z * 90.0 + spread
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var space := get_world_3d().direct_space_state
	var result := space.intersect_ray(query)
	var end_point := to
	if not result.is_empty():
		end_point = result.position
		var collider: Object = result.collider
		var kind := _surface_kind(collider)
		var shot_dir := (to - from).normalized()
		FXKit.impact(end_point, result.normal, kind)
		if kind != "flesh":
			AudioKit.play_at("impact_metal" if kind == "metal" else ("impact_wood" if kind == "wood" else "impact_dirt"),
				end_point, -7.0)
		if collider.has_method("take_damage"):
			if collider is Node and (collider as Node).is_in_group("zombie"):
				collider.take_damage(34.0, end_point, shot_dir)
				_hit_marker()
			else:
				collider.take_damage(34.0)
	_spawn_tracer(from, end_point)
	# 遗物「雷电果核」：命中后概率触发连锁闪电（组合「风暴」提升概率与伤害）
	if PerkManager.has_perk("thunder_core") and not result.is_empty():
		var chance := 0.35 if PerkManager.combo_active("storm") else 0.2
		if randf() < chance:
			_chain_lightning(end_point)

## 根据被击中的对象判断材质，用于弹着粒子与音效
func _surface_kind(collider: Object) -> String:
	if collider is Node:
		var n := collider as Node
		if n.is_in_group("zombie"):
			return "flesh"
		if n.is_in_group("vehicle"):
			return "metal"
		if n.is_in_group("building"):
			return "wood"
		if n.is_in_group("lootable"):
			return "metal" if String(n.get("loot_type")) == "car" else "wood"
		if n.is_in_group("farm_plot") or n.is_in_group("bed") or n.is_in_group("radio"):
			return "wood"
		if n.name == "Ground":
			return "dirt"
	return "concrete"

func _hit_marker() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("hit_marker"):
		hud.call("hit_marker")

## 上车：靠近车辆按 F
func _try_enter_vehicle() -> void:
	for node in get_tree().get_nodes_in_group("vehicle"):
		if not node is Node3D or not node.has_method("try_enter"):
			continue
		var d := global_position.distance_to((node as Node3D).global_position)
		if d <= 4.0:
			node.call("try_enter", self)
			return

## 连锁闪电：对落点 10 米内最多 3 只丧尸造成伤害
func _chain_lightning(origin: Vector3) -> void:
	var dmg := 37.5 if PerkManager.combo_active("storm") else 25.0
	var hits := 0
	AudioKit.play("lightning_zap", -5.0)
	for node in get_tree().get_nodes_in_group("zombie"):
		if hits >= 3:
			break
		if not node is Node3D or not node.has_method("take_damage") or bool(node.get("dead")):
			continue
		var pos := (node as Node3D).global_position
		if pos.distance_to(origin) <= 10.0:
			node.call("take_damage", dmg, pos + Vector3(0, 1.1, 0), (pos - origin).normalized())
			_spawn_tracer(origin + Vector3(0, 1.0, 0), pos + Vector3(0, 1.0, 0), Color(0.6, 0.85, 1.0))
			FXKit.burst(pos + Vector3(0, 1.1, 0), {
				"additive": true, "color": Color(0.6, 0.85, 1.0, 0.9), "amount": 8, "lifetime": 0.25,
				"dir": Vector3.UP, "spread": 180.0, "speed_min": 1.0, "speed_max": 3.0,
				"scale_min": 0.1, "scale_max": 0.25, "gravity": Vector3.ZERO,
			})
			hits += 1

func _reload() -> void:
	if reload_timer > 0.0 or ammo >= MAG_SIZE or reserve_ammo <= 0:
		return
	reload_timer = RELOAD_TIME
	AudioKit.play("reload", -5.0)

func _spawn_tracer(from: Vector3, to: Vector3, color: Color = Color(1.0, 0.82, 0.45)) -> void:
	var line := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.012
	cyl.bottom_radius = 0.012
	cyl.height = maxf(from.distance_to(to), 0.01)
	cyl.radial_segments = 5
	line.mesh = cyl
	line.material_override = ArtKit.glow(color, 2.6)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().root.add_child(line)
	line.global_position = (from + to) * 0.5
	var dir := to - from
	if dir.length() > 0.001:
		line.global_transform.basis = Basis().rotated(Vector3.RIGHT, acos(clampf(dir.normalized().y, -1.0, 1.0)))
	if dir.z < 0.0:
		line.global_transform.basis = line.global_transform.basis.rotated(Vector3.UP, PI)
	var tween := create_tween()
	tween.tween_property(line, "scale", Vector3.ZERO, 0.08)
	tween.tween_callback(line.queue_free)

func take_damage(amount: float, cause: String = "") -> void:
	if amount <= 0.0:
		return
	# 护盾优先吸收（烤土豆料理）
	if shield > 0.0:
		var absorbed: float = minf(shield, amount)
		shield -= absorbed
		amount -= absorbed
	if amount <= 0.0:
		return
	health -= amount
	hit_flash = 0.35
	if amount >= 1.0:
		AudioKit.play("hurt", -4.0, 1.0, 0.1)
		_shake = maxf(_shake, 0.6)
	# 丧尸攻击有概率造成流血（D09）
	if cause == "zombie" and not Survival.bleeding and randf() < 0.25:
		Survival.set_bleeding(true)
	if health <= 0.0:
		health = 0.0
		_die()

func heal(amount: float) -> void:
	health = minf(max_health, health + amount)

func _die() -> void:
	# 死亡：复活并重置生存数值（计划中失败有损失，此处原型先保证可继续）
	health = max_health
	global_position = Vector3(0.0, 1.2, 8.0)
	velocity = Vector3.ZERO
	ammo = MAG_SIZE
	Survival.reset()
	_show_message("你倒下了……在农场醒来。")

func collect_ammo(amount: int) -> void:
	reserve_ammo += amount

## 使用背包物品（快捷栏 / 背包界面调用）
func use_item(item_id: String) -> bool:
	if not Inventory.has(item_id):
		return false
	var effect := Inventory.use(item_id)
	if effect.is_empty():
		return false
	if effect.has("hunger"):
		AudioKit.play("eat", -5.0)
	elif effect.has("thirst"):
		AudioKit.play("drink", -5.0)
	elif effect.has("ammo"):
		AudioKit.play("reload", -6.0, 1.15)
	else:
		AudioKit.play("craft", -8.0)
	if effect.has("ammo"):
		reserve_ammo += int(effect["ammo"])
	if effect.has("shield"):
		shield = minf(100.0, shield + float(effect["shield"]))
	if effect.has("max_health"):
		max_health += float(effect["max_health"])
		health += float(effect["max_health"])
	if effect.has("buff_fire_rate"):
		fire_rate_buff = maxf(fire_rate_buff, float(effect["buff_fire_rate"]))
	if effect.has("buff_regen"):
		regen_buff = maxf(regen_buff, float(effect["buff_regen"]))
	Survival.apply_effect(effect)
	return true
