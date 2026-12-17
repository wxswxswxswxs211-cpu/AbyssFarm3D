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
uniform sampler2D patch_tex : repeat_enable, filter_linear_mipmap;

varying vec3 w_pos;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w_pos.xz;
	// 冻土从雪面下露出。低频决定风积雪的深浅，高频切出不规则雪缘。
	vec2 q = floor(p * 32.0) / 32.0;
	float a = texture(patch_tex, q * patch_scale).r;
	float b = texture(patch_tex, q * .17 + vec2(.37,.11)).r;
	float c = texture(patch_tex, q * .92).r;
	float f = texture(ground_tex,p * tex_scale).r;
	float mixv = .42*a + .33*b + .25*c + (f-.24)*.38;
	float strip = 1.0-smoothstep(.11,.39,abs(abs(p.x)-1.04+b*.22));
	strip *= smoothstep(0.,6.,-p.y);
	float bare = smoothstep(snow_amount-.068,snow_amount+.002,mixv + strip*.095);
	vec3 soil = mix(dirt_color,grass_color,b) * (.46+f*3.8);
	soil = mix(soil,mud_color, smoothstep(.49,.75,c));
	float flakes = texture(snow_tex,p*tex_scale).r;
	vec3 snow = snow_color * (.72 + .22*flakes + .28*b + .15*a);
	snow *= 1.0 - smoothstep(.47,.66,mixv+strip*.095)*.51;
	vec3 col = mix(snow,soil,bare);
	float puddle = smoothstep(.56,.70,a*.6+b*.4) * wetness;
	ALBEDO = mix(col*(1.0-.33*wetness),vec3(.047,.052,.057),puddle*.82);
	ROUGHNESS = mix(roughness,.12,puddle);
	METALLIC = 0.0;
}
