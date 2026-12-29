shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color;
uniform bool denied;

void vertex() {
	// Lift only the tint pass by a fraction of a pixel.
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	POSITION.z += .00006 * POSITION.w;
}

void fragment() {
	float rim = abs(dot(normalize(NORMAL),normalize(VIEW)));
	float stripes = mod(floor(FRAGCOORD.y)+floor(FRAGCOORD.x),6.);
	if (rim > .29 && stripes >= (denied ? 2. : 1.)) {discard;}
	ALBEDO=tint.rgb * (rim>.29 ? .61 : 1.);
}
