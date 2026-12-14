shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 第 7 周地面着色器：像素泥土贴图 + 方块化斑块（枯草 / 泥泞 / 积雪）+ 雨天积水。
// 贴图采样设置与 pixel.gdshader 完全一致：32×32 像素库、最近邻 + mipmap、统一纹素密度。

uniform vec3 dirt_color : source_color = vec3(0.17, 0.15, 0.13);
uniform vec3 grass_color : source_color = vec3(0.21, 0.22, 0.15);
uniform vec3 mud_color : source_color = vec3(0.10, 0.09, 0.08);
uniform vec3 snow_color : source_color = vec3(0.80, 0.83, 0.86);
uniform float snow_amount : hint_range(0.0, 1.0) = 0.42;
uniform float roughness : hint_range(0.0, 1.0) = 0.95;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float patch_scale = 0.03;
uniform float tex_scale = 1.0;
uniform sampler2D ground_tex : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D snow_tex : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D patch_tex : repeat_enable, filter_nearest;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w_pos.xz;
	// 斑块遮罩吸附到 0.25 米方格，边界呈像素阶梯
	vec2 q = floor(p * 4.0) / 4.0;
	float a = texture(patch_tex, q * patch_scale).r;
	float b = texture(patch_tex, q * patch_scale * 2.7 + vec2(0.37, 0.11)).r;
	float mixv = a * 0.6 + b * 0.4;
	// 雪为底，裸露泥土/枯草/泥泞按遮罩透出；snow_amount 即"泥土裸露阈值"
	float bare = smoothstep(snow_amount - 0.03, snow_amount + 0.03, mixv);
	float grass = smoothstep(0.30, 0.26, mixv);
	float mud = smoothstep(0.22, 0.18, mixv);

	vec3 gt = texture(ground_tex, p * tex_scale).rgb;
	vec3 soil = mix(dirt_color, grass_color, grass);
	soil = mix(soil, mud_color, mud * 0.85);
	soil *= gt.r * 2.0;

	vec3 sn = texture(snow_tex, p * tex_scale).rgb;
	// 雪面：像素颗粒 + 大尺度明暗起伏（吸附到 1 米方格）
	float macro = texture(patch_tex, floor(p) * 0.021 + vec2(0.13, 0.71)).r;
	vec3 snow = snow_color * (0.48 + 0.34 * sn.r) * mix(0.84, 1.08, macro);
	vec3 col = mix(snow, soil, bare);

	float puddle = smoothstep(0.70, 0.80, texture(patch_tex, p * 0.11 + vec2(0.5, 0.2)).r) * wetness;
	col = mix(col, col * 0.5, wetness * 0.6);
	col = mix(col, vec3(0.045, 0.05, 0.055), puddle * 0.85);

	ALBEDO = col;
	ROUGHNESS = mix(mix(roughness, 0.55, wetness * 0.7), 0.08, puddle);
	METALLIC = 0.0;
}
