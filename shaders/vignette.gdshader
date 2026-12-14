shader_type canvas_item;

// 第 6 周 HUD 受伤/低生命暗角。strength 由玩家受击驱动，pulse 为低生命脉动。

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.55, 0.02, 0.02);

void fragment() {
	vec2 uv = UV - 0.5;
	float d = length(uv * vec2(1.0, 0.82)) * 2.0;
	float v = smoothstep(0.62, 1.32, d);
	COLOR = vec4(tint, clamp(v * (strength + pulse), 0.0, 0.72));
}
