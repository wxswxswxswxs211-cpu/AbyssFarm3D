shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Each plume has one phase and an anchored foot. UV.y is distance up
// the plume. A continuous clock keeps fast sparks in step with the flame.
void vertex() {
	float t = TIME;
	float phase = UV.x * 6.283185;
	float v = UV.y;
	float sway = 6.6 * t + phase;
	if (v < 0.0) {
		float rise = fract(t * (0.76 + 0.58 * UV.x) + 3.7 * UV.x);
		VERTEX.y += rise * 0.42;
		VERTEX.xz += vec2(sin(sway),cos(sway*0.8)) * rise * 0.082;
	} else {
		float flicker = sin(sway * 1.8) * 0.16 + cos(sway * 2.71) * 0.085;
		VERTEX.y = 0.035 + (VERTEX.y - 0.035) * (0.92 + flicker);
		VERTEX.xz += v * v * 0.064 * vec2(sin(sway-v*4.3),cos(sway*1.17-v*3.6));
	}
}

void fragment() {
	float v = UV.y;
	float warmth = 1.0 - v + 0.12 * sin(32.0 * UV.x + TIME*8.33);
	float band = clamp(warmth,0.0,1.0);
	vec3 fire = mix(vec3(0.66,0.048,0.01), vec3(1.48,0.36,0.035),smoothstep(0.0,0.65,band));
	fire = mix(fire,vec3(2.2,1.31,0.39),smoothstep(0.58,1.0,band));
	ALBEDO = v < 0.0 ? vec3(2.42,0.67,0.044) : fire*1.62;
	ALPHA = v < .0 ? .91 : mix(.88,.21,smoothstep(.42,.98,v));
}
