extends CharacterBody3D

## AI 同伴（第 5 周 D33，第 6 周接入人形模型与音效）：跟随玩家并自动射击射程内最近的丧尸。
## 遗物「不安分的鸡蛋」可强化其伤害与射速。

const HumanoidScript = preload("res://scripts/art/humanoid.gd")

const FOLLOW_SPEED := 4.4
const FOLLOW_DIST := 3.5
const RANGE := 18.0

var fire_timer := 0.0
var model: Node3D = null

func _ready() -> void:
	add_to_group("companion")
	var shape := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.32
	capsule_shape.height = 1.65
	shape.shape = capsule_shape
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)
	model = HumanoidScript.create("companion")
	model.name = "BodyModel"
	add_child(model)
	# 与玩家不互相阻挡
	collision_layer = 2
	collision_mask = 1

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = 0.0

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var to := player.global_position - global_position
		to.y = 0.0
		if to.length() > FOLLOW_DIST:
			var dir := to.normalized()
			velocity.x = dir.x * FOLLOW_SPEED
			velocity.z = dir.z * FOLLOW_SPEED
			_face(dir, delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()

	var target := _nearest_zombie()
	if model != null:
		model.set("aim_weight", 1.0 if target != null else 0.0)
	if fire_timer > 0.0:
		fire_timer -= delta
	if fire_timer <= 0.0 and target != null:
		var boosted := PerkManager.has_perk("restless_egg")
		var from := global_position + Vector3(0, 1.35, 0)
		var to_target := target.global_position + Vector3(0, 1.0, 0)
		var dir2 := (to_target - from).normalized()
		_face(Vector3(dir2.x, 0.0, dir2.z), 1.0)
		target.call("take_damage", 18.0 * (1.6 if boosted else 1.0), to_target, dir2)
		fire_timer = 0.55 if boosted else 0.85
		if model != null:
			model.call("play_attack")
			var joints: Dictionary = model.get("joints")
			if joints.has("fore_r"):
				FXKit.muzzle_flash(joints["fore_r"], Vector3(0, -0.48, -0.02), 1.2)
		AudioKit.play_at("pistol_shot", from, -5.0, 1.05)
		_tracer(to_target)

## 平滑转向：模型面向 -Z
func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 9.0, 0.0, 1.0))

func _nearest_zombie() -> Node3D:
	var best: Node3D = null
	var best_dist := RANGE
	for node in get_tree().get_nodes_in_group("zombie"):
		if not node is Node3D or bool(node.get("dead")):
			continue
		var d := global_position.distance_to((node as Node3D).global_position)
		if d < best_dist:
			best_dist = d
			best = node as Node3D
	return best

func _tracer(to: Vector3) -> void:
	var from := global_position + Vector3(0, 1.3, 0)
	var line := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.012
	cyl.bottom_radius = 0.012
	cyl.height = maxf(from.distance_to(to), 0.01)
	cyl.radial_segments = 5
	line.mesh = cyl
	line.material_override = ArtKit.glow(Color(0.55, 0.85, 1.0), 2.4)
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
