extends Node

## 第 6 周粒子与特效（autoload）：弹着、血雾、枪口火焰、尘土、烟柱、火焰、血泊。
## 全部用 CPUParticles3D + 程序化柔边贴图，不依赖外部素材。

var _soft_mat: StandardMaterial3D
var _soft_quad_mesh: QuadMesh
var _fire_quad_mesh: QuadMesh
var _flash_mat: StandardMaterial3D
var _chunk_meshes: Dictionary = {}
var _ramps: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

# ---------------------------------------------------------------- 资源

func _radial_texture() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex

func _soft_material() -> StandardMaterial3D:
	if _soft_mat == null:
		_soft_mat = StandardMaterial3D.new()
		_soft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_soft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_soft_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_soft_mat.vertex_color_use_as_albedo = true
		_soft_mat.albedo_texture = _radial_texture()
		_soft_mat.disable_receive_shadows = true
	return _soft_mat

func _soft_quad() -> QuadMesh:
	if _soft_quad_mesh == null:
		_soft_quad_mesh = QuadMesh.new()
		_soft_quad_mesh.size = Vector2.ONE
		_soft_quad_mesh.material = _soft_material()
	return _soft_quad_mesh

func _fire_quad() -> QuadMesh:
	if _fire_quad_mesh == null:
		var mat := _soft_material().duplicate() as StandardMaterial3D
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_fire_quad_mesh = QuadMesh.new()
		_fire_quad_mesh.size = Vector2.ONE
		_fire_quad_mesh.material = mat
	return _fire_quad_mesh

func _flash_material() -> StandardMaterial3D:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_flash_mat.albedo_color = Color(1.0, 0.86, 0.55)
		_flash_mat.albedo_texture = _radial_texture()
	return _flash_mat

func _chunk_mesh(color: Color, emissive: bool) -> BoxMesh:
	var key := "%s|%s" % [color.to_html(false), str(emissive)]
	if not _chunk_meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		if emissive:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 3.0
		mesh.material = mat
		_chunk_meshes[key] = mesh
	return _chunk_meshes[key]

func _ramp(key: String, colors: Array) -> Gradient:
	if _ramps.has(key):
		return _ramps[key]
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in range(colors.size()):
		offsets.append(float(i) / float(colors.size() - 1))
		cols.append(colors[i])
	g.offsets = offsets
	g.colors = cols
	_ramps[key] = g
	return g

func _fade() -> Gradient:
	return _ramp("fade", [Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])

func _smoke_ramp() -> Gradient:
	return _ramp("smoke", [Color(1, 1, 1, 0), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])

func _fire_ramp() -> Gradient:
	return _ramp("fire", [Color(1.0, 0.85, 0.35, 0.9), Color(1.0, 0.4, 0.08, 0.7), Color(0.25, 0.05, 0.0, 0.0)])

# ---------------------------------------------------------------- 通用爆发

func burst(pos: Vector3, o: Dictionary) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = int(o.get("amount", 8))
	p.lifetime = float(o.get("lifetime", 0.5))
	p.explosiveness = float(o.get("explosiveness", 0.9))
	p.local_coords = false
	var dir: Vector3 = o.get("dir", Vector3.UP)
	p.direction = dir.normalized() if dir.length() > 0.001 else Vector3.UP
	p.spread = float(o.get("spread", 60.0))
	p.initial_velocity_min = float(o.get("speed_min", 1.0))
	p.initial_velocity_max = float(o.get("speed_max", 3.0))
	p.gravity = o.get("gravity", Vector3(0.0, -9.8, 0.0))
	var damping := float(o.get("damping", 0.0))
	p.damping_min = damping
	p.damping_max = damping
	p.scale_amount_min = float(o.get("scale_min", 0.6))
	p.scale_amount_max = float(o.get("scale_max", 1.2))
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.color = o.get("color", Color.WHITE)
	if o.has("ramp"):
		p.color_ramp = o["ramp"]
	if bool(o.get("soft", true)):
		p.mesh = _fire_quad() if bool(o.get("additive", false)) else _soft_quad()
	else:
		p.mesh = _chunk_mesh(o.get("color", Color.WHITE), bool(o.get("emissive", false)))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	scene.add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.5).timeout.connect(p.queue_free)

# ---------------------------------------------------------------- 战斗特效

## 子弹命中：dirt / wood / metal / concrete / flesh
func impact(pos: Vector3, normal: Vector3, kind: String = "dirt") -> void:
	if kind == "flesh":
		blood(pos, normal)
		return
	if kind == "metal":
		burst(pos, {
			"soft": false, "emissive": true, "color": Color(1.0, 0.8, 0.4), "amount": 9,
			"lifetime": 0.35, "dir": normal, "spread": 55.0, "speed_min": 3.0, "speed_max": 8.0,
			"scale_min": 0.02, "scale_max": 0.05,
		})
		burst(pos, {
			"color": Color(0.6, 0.6, 0.6, 0.4), "amount": 4, "lifetime": 0.4, "dir": normal,
			"spread": 30.0, "speed_min": 0.4, "speed_max": 1.2, "scale_min": 0.12, "scale_max": 0.3,
			"gravity": Vector3(0, -0.5, 0), "ramp": _fade(),
		})
		return
	var dust := Color(0.34, 0.30, 0.24, 0.55)
	var chunk := Color(0.25, 0.22, 0.18)
	if kind == "wood":
		dust = Color(0.42, 0.34, 0.25, 0.5)
		chunk = Color(0.33, 0.25, 0.17)
	elif kind == "concrete":
		dust = Color(0.52, 0.52, 0.50, 0.5)
		chunk = Color(0.40, 0.40, 0.38)
	burst(pos, {
		"color": dust, "amount": 7, "lifetime": 0.6, "dir": normal, "spread": 40.0,
		"speed_min": 0.5, "speed_max": 1.9, "scale_min": 0.15, "scale_max": 0.42,
		"gravity": Vector3(0, -1.0, 0), "damping": 2.0, "ramp": _fade(),
	})
	burst(pos, {
		"soft": false, "color": chunk, "amount": 5, "lifetime": 0.6, "dir": normal, "spread": 60.0,
		"speed_min": 1.5, "speed_max": 4.0, "scale_min": 0.02, "scale_max": 0.05,
	})

func blood(pos: Vector3, dir: Vector3) -> void:
	burst(pos, {
		"color": Color(0.38, 0.03, 0.03, 0.9), "amount": 10, "lifetime": 0.45, "dir": dir,
		"spread": 50.0, "speed_min": 1.0, "speed_max": 3.5, "scale_min": 0.05, "scale_max": 0.13,
		"ramp": _fade(),
	})
	burst(pos, {
		"soft": false, "color": Color(0.30, 0.02, 0.02), "amount": 6, "lifetime": 0.5, "dir": dir,
		"spread": 55.0, "speed_min": 1.5, "speed_max": 4.0, "scale_min": 0.015, "scale_max": 0.03,
	})

func blood_pool(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.60
	cyl.height = 0.012
	cyl.radial_segments = 10
	mesh.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.015, 0.015)
	mat.roughness = 0.15
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = Vector3(pos.x, 0.014, pos.z)
	mesh.scale = Vector3(0.2, 1.0, 0.2)
	scene.add_child(mesh)
	var tween := mesh.create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE, 1.6)
	tween.tween_interval(9.0)
	tween.tween_callback(mesh.queue_free)

## 枪口火焰：挂在武器节点下，0.045 秒后自动销毁
func muzzle_flash(parent: Node3D, local_pos: Vector3, scale: float = 1.0) -> void:
	if parent == null:
		return
	var holder := Node3D.new()
	holder.position = local_pos
	parent.add_child(holder)
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.3, 0.3) * scale
	quad.mesh = qm
	quad.material_override = _flash_material()
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(quad)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.5)
	light.light_energy = 2.4
	light.omni_range = 7.0
	light.shadow_enabled = false
	holder.add_child(light)
	var tween := holder.create_tween()
	tween.tween_interval(0.045)
	tween.tween_callback(holder.queue_free)

func dust_puff(pos: Vector3, color: Color = Color(0.36, 0.32, 0.26, 0.5), scale: float = 1.0) -> void:
	burst(pos, {
		"color": color, "amount": 8, "lifetime": 0.8, "dir": Vector3.UP, "spread": 70.0,
		"speed_min": 0.4, "speed_max": 1.4, "scale_min": 0.25 * scale, "scale_max": 0.6 * scale,
		"gravity": Vector3(0, -0.4, 0), "damping": 1.5, "ramp": _fade(),
	})

# ---------------------------------------------------------------- 持续特效

func smoke_column(pos: Vector3, scale: float = 1.0, color: Color = Color(0.12, 0.12, 0.12, 0.5)) -> CPUParticles3D:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6 * scale
	p.direction = Vector3(0.15, 1.0, 0.06)
	p.spread = 8.0
	p.initial_velocity_min = 1.2 * scale
	p.initial_velocity_max = 2.2 * scale
	p.gravity = Vector3(0.22 * scale, 0.25 * scale, 0.0)
	p.scale_amount_min = 3.5 * scale
	p.scale_amount_max = 8.0 * scale
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.color = color
	p.color_ramp = _smoke_ramp()
	p.mesh = _soft_quad()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	scene.add_child(p)
	return p

func fire(pos: Vector3, scale: float = 1.0, with_light: bool = true) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.9
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3 * scale
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.8 * scale
	p.initial_velocity_max = 1.8 * scale
	p.gravity = Vector3(0, 1.0, 0)
	p.scale_amount_min = 0.35 * scale
	p.scale_amount_max = 0.8 * scale
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.color = Color(1.0, 0.6, 0.2, 0.85)
	p.color_ramp = _fire_ramp()
	p.mesh = _fire_quad()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	scene.add_child(p)
	if with_light:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.25)
		light.light_energy = 1.6
		light.omni_range = 8.0 * scale
		light.shadow_enabled = false
		light.position = pos + Vector3(0, 0.6 * scale, 0)
		scene.add_child(light)
		var tween := light.create_tween().set_loops()
		tween.tween_property(light, "light_energy", 1.0, 0.25)
		tween.tween_property(light, "light_energy", 1.9, 0.3)
