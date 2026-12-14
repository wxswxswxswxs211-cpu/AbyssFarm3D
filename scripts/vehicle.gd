extends CharacterBody3D

## 拼装车辆（第 5 周 D31，第 6 周重制外观与音效）。采用简化街机物理（计划中已注明规避 Godot VehicleBody3D 调参风险）：
## 油门/刹车/转向/手刹、驾驶舱与追尾双视角、车灯、撞击丧尸与建筑损耗。
## 车辆仅在车库六槽装齐后由主场景生成。

const MAX_SPEED := 21.0
const REVERSE_SPEED := 7.0
const ACCEL := 8.5
const BRAKE := 17.0
const DRAG := 2.6
const TURN_RATE := 1.7
const ENTER_DIST := 4.0
const WHEEL_RADIUS := 0.38

var speed := 0.0
var heading := 0.0
var driver: Node = null
var first_person := true
var camera: Camera3D
var headlight: SpotLight3D
var _light_on := false
var _hit_cooldown := 0.0
var _wheels: Array[MeshInstance3D] = []
var _headlight_meshes: Array[MeshInstance3D] = []
var _stalled := false
var _smoke_timer := 0.0

func _ready() -> void:
	add_to_group("vehicle")
	heading = VehicleManager.yaw
	_build_body()
	camera = Camera3D.new()
	camera.fov = 78.0
	camera.near = 0.05
	add_child(camera)
	headlight = SpotLight3D.new()
	headlight.spot_range = 40.0
	headlight.spot_angle = 32.0
	headlight.light_energy = 0.0
	headlight.light_color = Color(1.0, 0.93, 0.78)
	headlight.position = Vector3(0, 0.95, -2.1)
	add_child(headlight)
	_update_camera()

func _exit_tree() -> void:
	AudioKit.stop_loop_at("engine_loop")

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

## 拼装车辆外观（第 7 周重做）：苏式两厢越野车——收分车身、梯形座舱、圆管保险杠、
## 车顶行李架（油桶 / 备胎 / 铺盖卷）、挡泥板、牌照，以及第一人称可见的仪表台与方向盘。
func _build_body() -> void:
	var paint := ArtKit.surface_local("paint_blue")
	var rust := ArtKit.surface_local("rust")
	var dark := ArtKit.surface_local("metal_dark")
	var steel := ArtKit.surface_local("metal")
	var glass := ArtKit.surface_local("glass_dark")
	var rubber := ArtKit.surface_local("rubber")
	var cloth := ArtKit.surface_local("cloth")
	var hazard := ArtKit.surface_local("hazard")
	# 底盘与车身（带收分）
	_frustum(Vector2(1.86, 4.20), Vector2(1.92, 4.28), 0.24, Vector3(0, 0.36, 0), dark)
	_frustum(Vector2(1.92, 4.28), Vector2(1.86, 4.20), 0.34, Vector3(0, 0.60, 0), paint)
	# 发动机盖与后备箱盖
	_frustum(Vector2(1.80, 1.28), Vector2(1.66, 1.16), 0.13, Vector3(0, 0.94, -1.42), paint)
	_frustum(Vector2(1.80, 0.92), Vector2(1.70, 0.84), 0.13, Vector3(0, 0.94, 1.62), paint)
	# 梯形座舱（顶窄底宽）+ 车顶
	_frustum(Vector2(1.74, 2.10), Vector2(1.50, 1.70), 0.52, Vector3(0, 0.94, 0.15), glass)
	_frustum(Vector2(1.58, 1.78), Vector2(1.50, 1.68), 0.07, Vector3(0, 1.46, 0.15), paint)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-0.86, 1.16]:
			_frustum(Vector2(0.10, 0.10), Vector2(0.08, 0.08), 0.54, Vector3(sx * 0.80, 0.93, sz), paint)
	# 圆管保险杠、进气格栅、车灯、牌照
	_prism(0.07, 0.07, 1.96, 8, Vector3(-0.98, 0.52, -2.16), steel, Vector3(0, 0, -90))
	_prism(0.07, 0.07, 1.96, 8, Vector3(-0.98, 0.52, 2.16), steel, Vector3(0, 0, -90))
	_frustum(Vector2(1.10, 0.05), Vector2(1.06, 0.05), 0.22, Vector3(0, 0.70, -2.10), dark)
	for sx: float in [-1.0, 1.0]:
		var lamp := _blob(Vector3(0.14, 0.10, 0.06), Vector3(sx * 0.64, 0.86, -2.10),
			ArtKit.glow(ArtKit.color("glow_warm"), 0.2), Vector3.ZERO, null, 5, 8)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_headlight_meshes.append(lamp)
		var tail := _frustum(Vector2(0.22, 0.04), Vector2(0.20, 0.04), 0.12, Vector3(sx * 0.66, 0.78, 2.10),
			ArtKit.glow(ArtKit.color("glow_red"), 1.4))
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# 挡泥板
		_frustum(Vector2(0.30, 0.03), Vector2(0.26, 0.03), 0.26, Vector3(sx * 0.92, 0.14, 1.86), rubber)
	_frustum(Vector2(0.52, 0.02), Vector2(0.50, 0.02), 0.12, Vector3(0, 0.60, 2.14), ArtKit.surface_local("paint_white"))
	# 车顶行李架：两条纵梁 + 横梁 + 油桶 + 备胎 + 铺盖卷
	for sx: float in [-0.60, 0.60]:
		_prism(0.022, 0.022, 1.50, 6, Vector3(sx, 1.58, -0.55), dark, Vector3(90, 0, 0))
	for sz: float in [-0.55, 0.15, 0.85]:
		_prism(0.022, 0.022, 1.24, 6, Vector3(-0.62, 1.58, sz), dark, Vector3(0, 0, -90))
	_frustum(Vector2(0.34, 0.20), Vector2(0.30, 0.18), 0.42, Vector3(-0.40, 1.60, 0.10), hazard)
	_prism(0.03, 0.03, 0.05, 6, Vector3(-0.40, 2.02, 0.10), dark)
	_prism(0.34, 0.34, 0.20, 12, Vector3(0.34, 1.60, 0.62), rubber)
	_prism(0.16, 0.16, 0.21, 10, Vector3(0.34, 1.60, 0.62), steel)
	_prism(0.11, 0.11, 0.80, 8, Vector3(-0.44, 1.70, -0.50), cloth, Vector3(0, 0, -90))
	# 车内：座椅、仪表台、方向盘（第一人称可见）
	_frustum(Vector2(0.52, 0.50), Vector2(0.46, 0.44), 0.16, Vector3(-0.38, 0.66, 0.20), cloth)
	_frustum(Vector2(0.46, 0.12), Vector2(0.40, 0.10), 0.52, Vector3(-0.38, 0.82, 0.48), cloth)
	_frustum(Vector2(0.52, 0.50), Vector2(0.46, 0.44), 0.16, Vector3(0.38, 0.66, 0.20), cloth)
	_frustum(Vector2(0.46, 0.12), Vector2(0.40, 0.10), 0.52, Vector3(0.38, 0.82, 0.48), cloth)
	_frustum(Vector2(1.56, 0.26), Vector2(1.50, 0.18), 0.22, Vector3(0, 0.94, -0.62), dark)
	_prism(0.19, 0.19, 0.03, 12, Vector3(-0.38, 1.10, -0.36), rubber, Vector3(65, 0, 0))
	_prism(0.03, 0.03, 0.22, 6, Vector3(-0.38, 1.00, -0.46), dark, Vector3(65, 0, 0))
	# 车轮（挂在转向节节点下，便于滚动）
	for off: Vector3 in [Vector3(-0.95, 0.38, -1.35), Vector3(0.95, 0.38, -1.35),
			Vector3(-0.95, 0.38, 1.35), Vector3(0.95, 0.38, 1.35)]:
		var pivot := Node3D.new()
		pivot.position = off
		pivot.rotation_degrees = Vector3(0, 0, 90)
		add_child(pivot)
		var wheel := MeshInstance3D.new()
		wheel.mesh = ArtKit.prism_mesh(WHEEL_RADIUS, WHEEL_RADIUS, 0.26, 12)
		wheel.material_override = rubber
		pivot.add_child(wheel)
		# 轮毂（多棱柱，转动时能看出滚动）
		var hub := MeshInstance3D.new()
		hub.mesh = ArtKit.prism_mesh(0.20, 0.20, 0.28, 6)
		hub.material_override = steel
		wheel.add_child(hub)
		var cap := MeshInstance3D.new()
		cap.mesh = ArtKit.prism_mesh(0.09, 0.09, 0.30, 6)
		cap.material_override = rust
		wheel.add_child(cap)
		_wheels.append(wheel)

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.9, 1.5, 4.2)
	shape.shape = box_shape
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	else:
		velocity.y = 0.0
	if _hit_cooldown > 0.0:
		_hit_cooldown -= delta

	var throttle := 0.0
	var steer := 0.0
	var handbrake := false
	if driver != null:
		if Input.is_action_just_pressed("vehicle"):
			_exit()
			return
		if Input.is_action_just_pressed("view_toggle"):
			first_person = not first_person
		if Input.is_action_just_pressed("headlight"):
			_set_headlight(not _light_on)
			_notify("车灯：" + ("开" if _light_on else "关"))
		if Input.is_action_just_pressed("reload"):
			_notify(VehicleManager.service())
		throttle = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
		steer = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
		handbrake = Input.is_action_pressed("jump")
		if not VehicleManager.can_drive():
			if not _stalled:
				_stalled = true
				AudioKit.play("engine_stall", -4.0)
				AudioKit.stop_loop_at("engine_loop")
			if Input.is_action_just_pressed("move_forward"):
				_notify(VehicleManager.stall_reason())
			throttle = 0.0
		elif _stalled:
			_stalled = false

	if throttle > 0.05:
		if speed < 0.0:
			speed += BRAKE * delta
		else:
			speed = minf(MAX_SPEED, speed + ACCEL * throttle * delta)
	elif throttle < -0.05:
		if speed > 0.0:
			speed = maxf(0.0, speed - BRAKE * delta)
		else:
			speed = maxf(-REVERSE_SPEED, speed + ACCEL * 0.7 * throttle * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	if handbrake:
		speed = move_toward(speed, 0.0, 24.0 * delta)

	if absf(speed) > 0.4:
		heading += steer * TURN_RATE * delta * clampf(speed / 6.0, -1.0, 1.0)
	rotation.y = heading
	var forward := Vector3(0, 0, -1).rotated(Vector3.UP, heading)
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	_handle_collisions()
	VehicleManager.tick(delta, absf(throttle), speed)
	VehicleManager.pos = global_position
	VehicleManager.yaw = heading
	_update_camera()
	_update_feedback(delta, absf(throttle))

## 引擎声、车轮滚动与车况受损冒烟
func _update_feedback(delta: float, throttle: float) -> void:
	if driver != null and not _stalled:
		var pitch := 0.62 + absf(speed) / MAX_SPEED * 0.9 + throttle * 0.08
		AudioKit.loop_at("engine_loop", global_position + Vector3(0, 1.0, -1.2), -11.0 + throttle * 5.0, pitch, 70.0)
	for wheel in _wheels:
		wheel.rotation.y -= speed * delta / WHEEL_RADIUS
	if VehicleManager.condition < 40.0:
		_smoke_timer -= delta
		if _smoke_timer <= 0.0:
			_smoke_timer = 0.35
			FXKit.dust_puff(global_position + forward_point() * 1.5 + Vector3(0, 1.1, 0),
				Color(0.10, 0.10, 0.10, 0.55), 1.1)

func forward_point() -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.UP, heading)

func _set_headlight(on: bool) -> void:
	_light_on = on
	headlight.light_energy = 2.6 if on else 0.0
	for lamp in _headlight_meshes:
		lamp.material_override = ArtKit.glow(ArtKit.color("glow_warm"), 3.2 if on else 0.2)

func _handle_collisions() -> void:
	if absf(speed) < 3.0 or _hit_cooldown > 0.0:
		return
	var count := get_slide_collision_count()
	for i in range(count):
		var col := get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider == null or not (collider is Node):
			continue
		var node := collider as Node
		if node.is_in_group("zombie"):
			if node.has_method("take_damage"):
				var hit_pos := col.get_position() + Vector3(0, 0.9, 0)
				node.call("take_damage", absf(speed) * 7.0, hit_pos, -forward_point())
			VehicleManager.damage(1.2)
			_hit_cooldown = 0.25
			speed *= 0.85
			AudioKit.play_at("crash", col.get_position(), -6.0, 1.2)
		elif absf(speed) > 6.0 and not node.is_in_group("player"):
			VehicleManager.damage(absf(speed) * 0.5)
			_hit_cooldown = 0.4
			speed *= 0.3
			AudioKit.play_at("crash", col.get_position(), -2.0, 0.9)
			FXKit.burst(col.get_position(), {
				"soft": false, "emissive": true, "color": Color(1.0, 0.8, 0.4), "amount": 10,
				"lifetime": 0.35, "dir": Vector3.UP, "spread": 70.0, "speed_min": 3.0, "speed_max": 8.0,
				"scale_min": 0.02, "scale_max": 0.05,
			})
			_notify("撞击！车况受损（%.0f%%）。" % VehicleManager.condition)

func _update_camera() -> void:
	if camera == null:
		return
	if first_person:
		camera.position = Vector3(0, 1.45, -0.15)
		camera.rotation = Vector3(-0.05, 0, 0)
	else:
		camera.position = Vector3(0, 3.4, 7.0)
		camera.rotation = Vector3(-0.22, 0, 0)

func try_enter(player: Node) -> bool:
	if driver != null or player == null:
		return false
	if not VehicleManager.can_drive():
		_notify(VehicleManager.stall_reason())
		return false
	driver = player
	speed = 0.0
	_stalled = false
	player.set("driving", true)
	player.set("input_locked", true)
	player.set_physics_process(false)
	camera.make_current()
	AudioKit.play("door", -6.0)
	AudioKit.play("engine_start", -4.0)
	_notify("已上车：W/S 油门刹车 · A/D 转向 · 空格手刹 · L 车灯 · V 视角 · R 补给 · F 下车")
	return true

func _exit() -> void:
	if driver == null:
		return
	var player := driver
	driver = null
	speed = 0.0
	var left := Vector3(-1, 0, 0).rotated(Vector3.UP, heading)
	player.global_position = global_position + left * 2.4 + Vector3(0, 0.6, 0)
	player.set("driving", false)
	player.set("input_locked", false)
	player.set_physics_process(true)
	var pcam: Camera3D = player.get("camera")
	if pcam != null:
		pcam.make_current()
	AudioKit.stop_loop_at("engine_loop")
	AudioKit.play("door", -6.0, 0.9)
	_notify("已下车")

func _notify(text: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("show_message"):
		hud.call("show_message", text)
