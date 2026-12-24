shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec4 bounds;
uniform bool snow = false;
varying float opacity;

void vertex(){
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 uv = (centre.xz - bounds.xy) / bounds.zw;
	float roof = textureLod(roofs, uv, 0.).r;
	opacity = (1. - roof) * smoothstep(.86, 2.42, distance(centre, CAMERA_POSITION_WORLD));
	vec4 view = VIEW_MATRIX * vec4(centre, 1.);
	vec2 extent = VERTEX.xy * vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	extent.x -= extent.y * .095;
	view.xy += extent;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment(){
	if (opacity < .001) discard;
	ALBEDO = snow ? vec3(.64,.73,.82) : vec3(.43,.56,.68);
	ALPHA = opacity * (snow ? .65 * (1. - smoothstep(.2,.5,length(UV-.5))) : .32);
}
