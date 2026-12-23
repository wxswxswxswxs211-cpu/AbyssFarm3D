shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 ceiling : source_color;
uniform float light;

float cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.109, .103, .097));
	q += dot(q, q.yzx + 31.3);
	return fract((q.x + q.y) * q.z);
}
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(cell(i), cell(i + vec2(1, 0)), f.x),
	           mix(cell(i + vec2(0, 1)), cell(i + vec2(1, 1)), f.x), f.y);
}
void sky() {
	float y = max(EYEDIR.y, 0.);
	vec2 p = 2.2 * EYEDIR.xz / (.17 + y);
	float n = .6 * cloud(p) + .27 * cloud(p * 2.4) + .13 * cloud(p * 5.1);
	vec3 base = mix(horizon, ceiling, smoothstep(.025, .88, y));
	COLOR = base * (light + smoothstep(.04, .36, y) * (n - .5) * .73);
}
