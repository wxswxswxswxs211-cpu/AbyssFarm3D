shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// 第 7 周枯草着色器：根部压暗 + 随风摆动。颜色由 uniform 给定（不依赖实例颜色）。

uniform float sway_strength = 0.12;
uniform float sway_speed = 1.3;
uniform float roughness : hint_range(0.0, 1.0) = 0.95;
uniform vec3 base_color : source_color = vec3(0.10, 0.09, 0.07);
uniform vec3 tip_color : source_color = vec3(0.24, 0.22, 0.15);

varying float v_h;

void vertex() {
	v_h = clamp(VERTEX.y / 0.5, 0.0, 1.0);
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = world_origin.x * 0.35 + world_origin.z * 0.27;
	float sway = sin(TIME * sway_speed + phase) + 0.5 * sin(TIME * sway_speed * 2.3 + phase * 1.7);
	VERTEX.x += sway * sway_strength * v_h * v_h;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + phase) * sway_strength * 0.6 * v_h * v_h;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = mix(base_color, tip_color, v_h);
	ROUGHNESS = roughness;
}
