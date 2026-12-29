extends RefCounted
# World, equipment and portraits share the same linear colour transform.
# Canvas text remains outside the 3D camera. The source frame is never
# resampled to a fixed resolution.
static func fit(camera:Camera3D,studio:=false)->MeshInstance3D:
	var material=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code=FileAccess.get_file_as_string("res://north_light.gdshader")
	material.shader=shader
	# The screen capture contains only opaque geometry. Run the grade before
	# any transparent surface so the plate cannot paint over bottles, glass,
	# smoke or rain when their distance to the camera changes.
	material.render_priority=Material.RENDER_PRIORITY_MIN
	material.set_shader_parameter("studio",studio)
	if camera.is_inside_tree():
		var viewport=camera.get_viewport()
		if studio:
			viewport.msaa_3d=Viewport.MSAA_4X
		else:
			# Morphological AA preserves detail without the history of a
			# previous weapon pose or smear when the player turns.
			viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA
			viewport.use_debanding=true
	var plate=MeshInstance3D.new()
	plate.name="NorthLight"
	plate.mesh=QuadMesh.new()
	plate.mesh.size=Vector2(2.,2.)
	plate.material_override=material
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.ignore_occlusion_culling=true
	plate.extra_cull_margin=100.
	camera.add_child(plate)
	plate.position.z=-1.
	return plate

static func studio(room:SubViewport,camera:Camera3D):
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color=Color("bfcedf")
	env.ambient_light_energy=.508
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.785
	camera.environment=env
	camera.near=.012
	for source in [[Vector3(-29,-37,0),"fff0e0",1.17],[Vector3(-31,136,0),"c3d8ef",1.14],[Vector3(-16,33,0),"e5edf5",.371]]:
		var light=DirectionalLight3D.new()
		room.add_child(light)
		light.rotation_degrees=source[0]
		light.light_color=Color(source[1])
		light.light_energy=source[2]
		if source[0].y<0:
			light.shadow_enabled=true
			light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			light.directional_shadow_max_distance=5.72
			light.shadow_normal_bias=.819
			light.shadow_bias=.039
			light.shadow_blur=1.417
			light.shadow_opacity=.47
			light.light_angular_distance=1.68
	fit(camera,true)
