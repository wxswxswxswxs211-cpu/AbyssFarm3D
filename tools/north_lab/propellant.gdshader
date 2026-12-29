shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform float cycle = 0.0;
uniform float release = 0.0;
uniform float spacing = 20.0;
varying vec3 plume;

float grit(vec3 p) {
	p = fract(p * vec3(.0973,.1099,.1041));
	p += dot(p, p.yzx + 26.47);
	return fract((p.x + p.y) * p.z);
}

float curl(vec3 p) {
	vec3 cell = floor(p);
	vec3 w = fract(p);
	w = w * w * (3.0 - 2.0 * w);
	vec3 x = vec3(1.,0.,0.), y = vec3(0.,1.,0.), z = vec3(0.,0.,1.);
	return mix(
		mix(mix(grit(cell),grit(cell+x),w.x),mix(grit(cell+y),grit(cell+x+y),w.x),w.y),
		mix(mix(grit(cell+z),grit(cell+x+z),w.x),mix(grit(cell+y+z),grit(cell+x+y+z),w.x),w.y),
		w.z
	);
}

void vertex() {
	plume=VERTEX*spacing;
}

void fragment() {
	vec3 sample_at=plume+vec3(cycle,release*1.36,-cycle*.71);
	float vapor=.6*curl(sample_at)+.3*curl(sample_at*2.57)+.1*curl(sample_at*5.3);
	float heat=smoothstep(.19,.81,vapor+COLOR.a*.39);
	ALBEDO=COLOR.rgb*mix(vec3(1.,.32,.155),vec3(1.25,1.03,.79),heat);
	ALPHA=COLOR.a*(.13+heat*.98);
}
