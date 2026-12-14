extends Area3D

## 可拾取物资（弹药）。第 7 周：苏式军绿铁皮弹药盒——盒体、盒盖、搭扣、提手与警示色带。

var amount := 12
var _visual: Node3D
var _time := 0.0

func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)

func build_visuals() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	var green := ArtKit.surface_local("paint_green")
	var dark := ArtKit.surface_local("metal_dark")
	var steel := ArtKit.surface_local("metal")
	# 盒体与盒盖（带收分）
	_add(ArtKit.frustum_mesh(Vector2(0.34, 0.20), Vector2(0.36, 0.22), 0.17), Vector3(0, -0.10, 0), green)
	_add(ArtKit.frustum_mesh(Vector2(0.38, 0.24), Vector2(0.34, 0.20), 0.03), Vector3(0, 0.07, 0), dark)
	# 搭扣与提手
	_add(ArtKit.frustum_mesh(Vector2(0.05, 0.02), Vector2(0.04, 0.02), 0.08, -0.04), Vector3(0, 0.02, -0.115), steel)
	_add(ArtKit.prism_mesh(0.012, 0.012, 0.20, 6), Vector3(-0.10, 0.115, 0.0), dark, Vector3(0, 0, -90))
	for sx: float in [-0.10, 0.10]:
		_add(ArtKit.prism_mesh(0.012, 0.012, 0.03, 6), Vector3(sx, 0.10, 0.0), dark)
	# 警示色带与子弹
	var stripe := _add(ArtKit.frustum_mesh(Vector2(0.10, 0.225), Vector2(0.10, 0.225), 0.172),
		Vector3(0, -0.10, 0), ArtKit.glow(ArtKit.color("hazard"), 1.2))
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(3):
		var round_mesh := _add(ArtKit.prism_mesh(0.016, 0.014, 0.07, 6),
			Vector3(-0.12 + float(i) * 0.12, 0.10, 0.0), ArtKit.glow(ArtKit.color("glow_warm"), 1.6),
			Vector3(90, 0, 0))
		round_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add(mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	_visual.add_child(mi)
	return mi

func _process(delta: float) -> void:
	_time += delta
	if _visual != null:
		_visual.rotation.y = _time * 1.4
		_visual.position.y = sin(_time * 2.2) * 0.06

func _on_body_entered(body: Node) -> void:
	if body.has_method("collect_ammo"):
		body.collect_ammo(amount)
		AudioKit.play("pickup", -6.0, 1.1)
		queue_free()
