extends CharacterBody3D

## 丧尸（第 5 周扩展，第 6 周接入程序化人形模型、动画、音效与特效）。
## 五种普通 + 两种特殊，行为各异：
## 行尸（基础追逐）、奔跑者（高速）、肥胖丧尸（高血高伤）、呕吐者（远程吐酸）、攀爬者（翻越建筑）
## 巨型丧尸（精英，拆建筑伤害 ×3）、尖叫者（精英，召唤同伴）。

const HumanoidScript = preload("res://scripts/art/humanoid.gd")

const TYPES := {
	"walker": {"name": "行尸", "hp": 60.0, "speed": 2.4, "damage": 12.0, "scale": 1.0,
		"color": Color(0.24, 0.30, 0.22), "pitch": 1.0},
	"runner": {"name": "奔跑者", "hp": 42.0, "speed": 5.0, "damage": 9.0, "scale": 0.92,
		"color": Color(0.34, 0.24, 0.22), "pitch": 1.25},
	"fat": {"name": "肥胖丧尸", "hp": 190.0, "speed": 1.6, "damage": 22.0, "scale": 1.35,
		"color": Color(0.30, 0.33, 0.26), "pitch": 0.75},
	"vomiter": {"name": "呕吐者", "hp": 75.0, "speed": 2.1, "damage": 10.0, "scale": 1.05,
		"color": Color(0.33, 0.36, 0.20), "pitch": 0.9},
	"climber": {"name": "攀爬者", "hp": 55.0, "speed": 3.4, "damage": 11.0, "scale": 0.95,
		"color": Color(0.26, 0.28, 0.32), "pitch": 1.15},
	"brute": {"name": "巨型丧尸", "hp": 420.0, "speed": 2.0, "damage": 30.0, "scale": 1.7,
		"color": Color(0.20, 0.22, 0.20), "pitch": 0.55},
	"screamer": {"name": "尖叫者", "hp": 45.0, "speed": 3.0, "damage": 8.0, "scale": 0.9,
		"color": Color(0.40, 0.32, 0.36), "pitch": 1.5},
}

var ztype := "walker"
var max_health := 60.0
var health := 60.0
var speed := 2.4
var damage := 12.0
var attack_timer := 0.0
var special_timer := 6.0
var dead := false
var base_color := Color(0.24, 0.30, 0.22)
var body_scale := 1.0
var voice_pitch := 1.0
## 程序化人形模型（第 6 周）
var model: Node3D = null

var _groan_timer := 4.0
var _death_timer := 0.0

func _ready() -> void:
	add_to_group("zombie")

## 由主场景在创建后调用，按类型写入属性并创建碰撞体与模型。
func setup(type: String) -> void:
	ztype = type if TYPES.has(type) else "walker"
	var def: Dictionary = TYPES[ztype]
	max_health = float(def["hp"])
	health = max_health
	speed = float(def["speed"])
	damage = float(def["damage"])
	base_color = def["color"]
	body_scale = float(def["scale"])
	voice_pitch = float(def["pitch"])
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35 * body_scale
	capsule.height = 1.7 * body_scale
	shape.shape = capsule
	shape.position = Vector3(0, 0.85 * body_scale, 0)
	add_child(shape)
	model = HumanoidScript.create(ztype, {"height": body_scale})
	add_child(model)
	_groan_timer = randf_range(1.0, 6.0)
	special_timer = randf_range(3.0, 7.0)

func _physics_process(delta: float) -> void:
	if dead:
		# 倒地动画播完后再移除
		_death_timer -= delta
		if _death_timer <= 0.0:
			queue_free()
		return
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = 0.0

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var to_player := player.global_position - global_position
		to_player.y = 0.0
		var distance := to_player.length()
		var blocker := _find_blocking_building(to_player)
		# 攀爬者：翻越建筑而不是拆毁
		if blocker != null and ztype == "climber":
			if is_on_floor():
				velocity.y = 9.6
			blocker = null
		var move_speed := speed * (0.8 if PerkManager.has_perk("frost_dew") else 1.0)
		if blocker != null:
			velocity.x = 0.0
			velocity.z = 0.0
			_face((blocker as Node3D).global_position - global_position, delta)
			if attack_timer <= 0.0:
				attack_timer = 1.2
				var mult := 3.0 if ztype == "brute" else 1.5
				_play_attack()
				if blocker.has_method("take_damage"):
					blocker.take_damage(damage * mult)
		elif distance > 1.3:
			var dir := to_player.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
			_face(dir, delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			_face(to_player, delta)
		if blocker == null and distance < 1.7 and attack_timer <= 0.0:
			attack_timer = 1.0
			_play_attack()
			if player.has_method("take_damage"):
				player.take_damage(damage, "zombie")
		_special(delta, player, distance)
		_groan(delta, distance)
	if attack_timer > 0.0:
		attack_timer -= delta
	move_and_slide()

## 平滑转向：模型面向 -Z
func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	var target := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target, clampf(delta * 9.0, 0.0, 1.0))

func _play_attack() -> void:
	if model != null:
		model.call("play_attack")
	AudioKit.play_at("zombie_attack", global_position + Vector3(0, 1.4 * body_scale, 0), -4.0, voice_pitch)

## 间歇呻吟：靠近玩家时才发声
func _groan(delta: float, distance: float) -> void:
	_groan_timer -= delta
	if _groan_timer > 0.0:
		return
	_groan_timer = randf_range(3.5, 9.0)
	if distance < 34.0:
		AudioKit.play_at("zombie_groan", global_position + Vector3(0, 1.4 * body_scale, 0), -7.0, voice_pitch, 45.0)

## 特殊行为：呕吐者远程吐酸、尖叫者召唤同伴。
func _special(delta: float, player: Node3D, distance: float) -> void:
	special_timer -= delta
	if special_timer > 0.0:
		return
	if ztype == "vomiter":
		if distance > 3.5 and distance < 11.0 and player.has_method("take_damage"):
			special_timer = 2.6
			player.call("take_damage", damage * 0.8, "spit")
			if model != null:
				model.call("play_special", "vomit")
			AudioKit.play_at("zombie_spit", global_position + Vector3(0, 1.4, 0), -3.0, voice_pitch)
			_spit_fx(player)
		else:
			special_timer = 0.5
	elif ztype == "screamer":
		special_timer = 14.0
		if distance < 24.0:
			if model != null:
				model.call("play_special", "scream")
			AudioKit.play_at("zombie_scream", global_position + Vector3(0, 1.5, 0), 2.0, 1.0, 90.0)
			var scene := get_tree().current_scene
			if scene != null and scene.has_method("spawn_zombie"):
				for i in range(3):
					var off := Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
					scene.call("spawn_zombie", "runner" if i == 0 else "walker", global_position + off)
			_notify("尖叫者召来了丧尸！")
	else:
		special_timer = 5.0

func _spit_fx(player: Node3D) -> void:
	var from := global_position + Vector3(0, 1.4 * body_scale, 0)
	var dir := (player.global_position + Vector3(0, 1.0, 0) - from).normalized()
	FXKit.burst(from + dir * 0.5, {
		"color": Color(0.45, 0.62, 0.14, 0.85), "amount": 12, "lifetime": 0.55, "dir": dir,
		"spread": 14.0, "speed_min": 5.0, "speed_max": 9.0, "scale_min": 0.08, "scale_max": 0.2,
		"gravity": Vector3(0, -6.0, 0),
	})

## 检测 player 方向上 1.7 米内、且在朝向锥形内的建筑
func _find_blocking_building(to_player: Vector3) -> Node:
	if to_player.length() < 0.01:
		return null
	var dir := to_player.normalized()
	var best: Node = null
	var best_dist := 1.7
	for node in get_tree().get_nodes_in_group("building"):
		if not node is Node3D:
			continue
		var to_b: Vector3 = (node as Node3D).global_position - global_position
		to_b.y = 0.0
		var d := to_b.length()
		if d > best_dist or d < 0.01:
			continue
		if dir.dot(to_b.normalized()) > 0.35:
			best_dist = d
			best = node
	return best

## 受伤：hit_pos / hit_dir 由射击方传入（可选），用于血雾方向。
func take_damage(amount: float, hit_pos: Variant = null, hit_dir: Variant = null) -> void:
	if dead:
		return
	health -= amount
	if model != null:
		model.call("play_hit")
	var pos: Vector3 = hit_pos if hit_pos is Vector3 else global_position + Vector3(0, 1.1 * body_scale, 0)
	var dir: Vector3 = hit_dir if hit_dir is Vector3 else Vector3.UP
	FXKit.blood(pos, dir)
	AudioKit.play_at("hit_flesh", pos, -4.0)
	if health <= 0.0:
		_die(dir)

func _die(dir: Vector3 = Vector3.ZERO) -> void:
	dead = true
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var bonus := 3 if PerkManager.has_perk("greedy_eye") else 0
		if player.has_method("collect_ammo"):
			player.call("collect_ammo", 4 + bonus)
		player.set("kills", int(player.get("kills")) + 1)
		if PerkManager.has_perk("blood_root") and player.has_method("heal"):
			var amount := 8.0 if PerkManager.combo_active("predator") else 5.0
			player.call("heal", amount)
	if model != null:
		# 沿受击方向倒下：子弹朝模型背后（局部 +Z）飞时向后倒
		var local := global_transform.basis.inverse() * dir
		model.call("play_death", 1.0 if local.z >= 0.0 else -1.0)
	AudioKit.play_at("zombie_death", global_position + Vector3(0, 1.0, 0), -2.0, voice_pitch)
	FXKit.blood_pool(global_position)
	# 尸体不再参与碰撞与射线
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	_death_timer = 7.0

func _notify(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)
