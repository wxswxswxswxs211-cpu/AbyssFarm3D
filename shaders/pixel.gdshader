shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 第 7 周统一像素着色器：全游戏（场景 / 建筑 / 道具 / 载具 / 角色）唯一的表面着色器。
// 统一规则：
//   1. 贴图全部来自 ArtKit 的 32×32 像素库，最近邻过滤 + mipmap；
//   2. 统一纹素密度（tex_scale 由 ArtKit 按 TEXELS_PER_METER 统一设置）；
//   3. 统一主轴三平面投影（不做混合），旋转物体不会出现两套投影叠出的斜纹；
//   4. 统一像素化污渍遮罩（wear）与墙脚积灰（仅世界坐标）；
//   5. flash / tint 为 instance uniform，角色受击闪白与道具染色共用同一套机制。

uniform sampler2D tex : source_color, repeat_enable, filter_nearest_mipmap;
uniform float tex_scale = 1.0;
uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 wear_color : source_color = vec3(0.3, 0.2, 0.14);
uniform float wear_amount : hint_range(0.0, 1.0) = 0.3;
uniform float wear_scale = 0.28;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform bool world_space = true;
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float ground_grime : hint_range(0.0, 1.0) = 0.35;
uniform float vshade : hint_range(0.0, 1.0) = 0.0;
uniform float shade_range = 0.6;
uniform float rim : hint_range(0.0, 1.0) = 0.0;
uniform vec3 rim_color : source_color = vec3(0.6, 0.65, 0.6);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform sampler2D wear_tex : repeat_enable, filter_nearest;

instance uniform float flash = 0.0;
instance uniform vec3 flash_color : source_color = vec3(0.9, 0.2, 0.15);
instance uniform vec3 tint : source_color = vec3(1.0);

// 像素贴图只做明暗调制（库内均值约 0.55），统一拉回 1.0 附近；高光截到 1.25
const float TEX_GAIN = 1.75;

varying vec3 v_pos;
varying vec3 v_nrm;

void vertex() {
	if (world_space) {
		v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		v_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	} else {
		v_pos = VERTEX;
		v_nrm = NORMAL;
	}
}

void fragment() {
	vec3 n = normalize(v_nrm);
	vec3 an = abs(n);
	vec3 p = v_pos * tex_scale;

	// 主轴投影（不混合）：纹素锐利，旋转物体无斜纹
	vec2 uv = p.xy;
	if (an.x > an.y && an.x > an.z) {
		uv = p.zy;
	} else if (an.y > an.z) {
		uv = p.xz;
	}
	vec3 raw = texture(tex, uv).rgb;
	float lum = dot(raw, vec3(0.299, 0.587, 0.114));
	vec3 c = clamp(raw * TEX_GAIN, 0.0, 1.25);

	// 像素化污渍：位置先吸附到统一纹素网格（每米 32 格），再按主轴投影取遮罩，
	// 污渍边界呈像素阶梯，且不会出现跨面的斜向拖影
	vec3 q = floor(v_pos * 32.0) / 32.0;
	vec2 wuv;
	if (an.x > an.y && an.x > an.z) {
		wuv = q.zy * wear_scale + vec2(0.13, 0.57);
	} else if (an.y > an.z) {
		wuv = q.xz * wear_scale + vec2(0.41, 0.29);
	} else {
		wuv = q.xy * wear_scale + vec2(0.71, 0.83);
	}
	float m = texture(wear_tex, wuv).r;
	float wear = smoothstep(1.0 - wear_amount - 0.06, 1.0 - wear_amount + 0.06, m);

	vec3 col = c * albedo;
	col = mix(col, wear_color * (0.55 + lum), wear);

	// 墙脚积灰（仅世界坐标的静态场景）
	float low = world_space ? smoothstep(1.1, 0.0, v_pos.y) : 0.0;
	col *= mix(1.0, 0.66, low * ground_grime);

	// 纵向明暗（角色与道具的体积感）
	if (vshade > 0.0) {
		float sh = mix(0.88, 1.12, clamp(v_pos.y / shade_range * 0.5 + 0.5, 0.0, 1.0));
		col *= mix(1.0, sh, vshade);
	}

	col = mix(col, col * 0.70, wetness * 0.6);

	ALBEDO = clamp(col, 0.0, 1.0) * tint;
	ROUGHNESS = mix(roughness, roughness * 0.45, wetness);
	METALLIC = metallic;

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	EMISSION = flash_color * flash * 1.6 + rim_color * fres * rim + emission_color * emission_energy;
}
