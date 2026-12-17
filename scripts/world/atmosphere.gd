extends Node3D

## 第 6 周：光照与氛围。
## 程序化天空、昼夜色温、雾、SSAO/辉光、天气（雨/雾/闪电）、夜间路灯、飘灰。
## 由 main.gd 创建并注入路灯与夜间发光分组。

const SKY_SHADER := preload("res://shaders/sky.gdshader")
const VOLUMETRIC_FOG := true

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var rain: CPUParticles3D
var ash: CPUParticles3D
var lamp_lights: Array = []
var night_glow: Node3D
var daylight := 1.0

var _flash := 0.0
var _second_flash := false
var _lightning_timer := 14.0
var _thunder_delay := -1.0
var _wet := 0.0
var _wet_applied := -1.0
var _lamp_on := -1.0
var _amb_timer := 0.0

func _ready() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.light_angular_distance = 0.6
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = false
	moon.light_color = Color(0.55, 0.66, 0.90)
	moon.rotation_degrees = Vector3(-48.0, 215.0, 0.0)
	moon.light_energy = 0.0
	add_child(moon)

	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky_mat.set_shader_parameter("cloud_tex", ArtKit.texture("cloud"))
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.74
	env.adjustment_contrast = 1.10
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	env.ssao_power = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0085
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.1
	env.fog_sun_scatter = 0.15
	if VOLUMETRIC_FOG:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.016
		env.volumetric_fog_length = 90.0
		env.volumetric_fog_albedo = Color(0.82, 0.84, 0.82)
		env.volumetric_fog_anisotropy = 0.35
		env.volumetric_fog_gi_inject = 0.0
		env.volumetric_fog_ambient_inject = 0.4
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	_build_rain()
	_build_ash()

func _build_rain() -> void:
	rain = CPUParticles3D.new()
	rain.name = "Rain"
	rain.emitting = false
	rain.amount = 1400
	rain.lifetime = 0.75
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(10.0, 0.5, 10.0)
	rain.direction = Vector3(0.08, -1.0, 0.03)
	rain.spread = 2.0
	rain.gravity = Vector3(0.0, -6.0, 0.0)
	rain.initial_velocity_min = 15.0
	rain.initial_velocity_max = 19.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.014, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.78, 0.84, 0.26)
	# 贴近镜头的雨丝按距离淡出，避免糊成粗白条
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	mat.distance_fade_min_distance = 1.2
	mat.distance_fade_max_distance = 3.5
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	rain.mesh = quad
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func _build_ash() -> void:
	ash = CPUParticles3D.new()
	ash.name = "Ash"
	ash.emitting = true
	ash.amount = 140
	ash.lifetime = 7.0
	ash.preprocess = 7.0
	ash.local_coords = false
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(12.0, 0.5, 12.0)
	ash.direction = Vector3(0.3, -1.0, 0.1)
	ash.spread = 25.0
	ash.gravity = Vector3(0.0, -0.25, 0.0)
	ash.initial_velocity_min = 0.3
	ash.initial_velocity_max = 0.8
	ash.angle_min = 0.0
	ash.angle_max = 360.0
	ash.angular_velocity_min = -40.0
	ash.angular_velocity_max = 40.0
	ash.scale_amount_min = 0.5
	ash.scale_amount_max = 1.6
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.62, 0.62, 0.60, 0.55)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	ash.mesh = quad
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ash)

func _process(delta: float) -> void:
	var phase := TimeManager.get_day_phase()
	var sun_h := sin((phase - 0.25) * TAU)
	daylight = smoothstep(-0.12, 0.35, sun_h)
	var night := 1.0 - daylight
	var weather := TimeManager.weather
	var rain_w := 1.0 if weather == TimeManager.WEATHER_RAIN else 0.0
	var fog_w := 1.0 if weather == TimeManager.WEATHER_FOG else 0.0
	var dusk := clampf(1.0 - absf(sun_h) * 3.0, 0.0, 1.0) * (1.0 - rain_w * 0.7)
	var weather_light := lerpf(1.0, 0.5, rain_w) * lerpf(1.0, 0.68, fog_w)

	# —— 太阳与月亮 ——
	var elev := maxf(sun_h, 0.06) * 72.0 + 6.0
	sun.rotation_degrees = Vector3(-elev, 40.0 + (phase - 0.5) * 120.0, 0.0)
	sun.light_color = Color(1.0, 0.60, 0.36).lerp(Color(1.0, 0.95, 0.86), daylight)
	sun.light_energy = daylight * 0.79 * weather_light + _flash * 2.0
	moon.light_energy = night * 0.42 * weather_light
	sky_mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
	sky_mat.set_shader_parameter("moon_dir", moon.global_transform.basis.z)

	# —— 环境光与雾 ——
	var ambient := Color(0.19, 0.24, 0.31).lerp(Color(0.64, 0.68, 0.72), daylight)
	ambient = ambient.lerp(Color(0.50, 0.40, 0.33), dusk * 0.35)
	env.ambient_light_color = ambient
	env.ambient_light_energy = (0.60 + daylight * 0.08) * weather_light + _flash * 1.5
	var fog_col := Color(0.18, 0.22, 0.28).lerp(Color(0.55, 0.57, 0.59), daylight)
	fog_col = fog_col.lerp(Color(0.48, 0.36, 0.27), dusk * 0.5)
	fog_col = fog_col.lerp(Color(0.30, 0.32, 0.33), rain_w * 0.6)
	fog_col = fog_col.lerp(Color(0.50, 0.52, 0.50) * (0.25 + 0.75 * daylight), fog_w * 0.7)
	fog_col = fog_col.lerp(Color(0.75, 0.8, 0.95), _flash * 0.5)
	env.fog_light_color = fog_col
	env.fog_density = 0.0032 * (1.0 + rain_w * 1.6 + fog_w * 4.2)
	if VOLUMETRIC_FOG:
		env.volumetric_fog_density = 0.003 + fog_w * 0.03 + rain_w * 0.006

	# —— 天空 ——
	var top := Color(0.03, 0.045, 0.08).lerp(Color(0.41, 0.44, 0.48), daylight)
	top = top.lerp(Color(0.20, 0.22, 0.25), dusk * 0.4)
	var hor := Color(0.07, 0.09, 0.13).lerp(Color(0.78, 0.77, 0.73), daylight)
	hor = hor.lerp(Color(0.62, 0.42, 0.28), dusk * 0.6)
	hor = hor.lerp(Color(0.28, 0.30, 0.31), rain_w * 0.7 * daylight)
	if _flash > 0.01:
		top = top.lerp(Color(0.80, 0.85, 1.0), _flash * 0.6)
		hor = hor.lerp(Color(0.80, 0.85, 1.0), _flash * 0.4)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", hor)
	sky_mat.set_shader_parameter("sun_color", sun.light_color)
	sky_mat.set_shader_parameter("sun_energy", daylight)
	sky_mat.set_shader_parameter("cloud_cover", clampf(0.29 + daylight * 0.38 + rain_w * 0.25 + fog_w * 0.25, 0.0, 1.0))
	sky_mat.set_shader_parameter("cloud_dark", 0.45 + rain_w * 0.35)
	sky_mat.set_shader_parameter("star_amount", night * (1.0 - rain_w) * (1.0 - fog_w * 0.8))

	# —— 天气：雨、地面湿润、闪电 ——
	rain.emitting = rain_w > 0.5
	_wet = move_toward(_wet, rain_w, delta * (0.18 if rain_w > 0.5 else 0.05))
	if absf(_wet - _wet_applied) > 0.004:
		_wet_applied = _wet
		ArtKit.set_wetness(_wet)
	if rain_w > 0.5:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(9.0, 24.0)
			_flash = 1.0
			_second_flash = false
			_thunder_delay = randf_range(0.3, 2.2)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.5)
		if not _second_flash and _flash < 0.55:
			_second_flash = true
			_flash = 0.8
	if _thunder_delay >= 0.0:
		_thunder_delay -= delta
		if _thunder_delay < 0.0:
			AudioKit.play("thunder", -3.0, 1.0, 0.12)

	# —— 夜间路灯 ——
	var lamp_on := clampf((0.45 - daylight) / 0.25, 0.0, 1.0)
	if absf(lamp_on - _lamp_on) > 0.01:
		_lamp_on = lamp_on
		if night_glow != null:
			night_glow.visible = lamp_on > 0.05
		for light in lamp_lights:
			if is_instance_valid(light):
				light.light_energy = lamp_on * 1.7

	# —— 跟随相机：雨与飘灰 ——
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		rain.global_position = cam.global_position + Vector3(0.0, 9.0, 0.0)
		ash.global_position = cam.global_position + Vector3(0.0, 5.0, 0.0)

	# —— 低生命去饱和 ——
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var ratio := clampf(float(player.get("health")) / maxf(1.0, float(player.get("max_health"))), 0.0, 1.0)
		env.adjustment_saturation = lerpf(0.25, 0.74, clampf(ratio * 2.5, 0.0, 1.0))

	# —— 环境音 ——
	_amb_timer -= delta
	if _amb_timer <= 0.0:
		_amb_timer = 0.4
		AudioKit.update_ambience(daylight, weather)
