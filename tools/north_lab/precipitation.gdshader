shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform vec4 bounds;
uniform bool snow = false;
uniform vec4 yards[24];
uniform int yard_count = 0;
uniform vec4 ward_axis;
uniform vec4 ward_roofs[5];
uniform int ward_count = 0;
// World-space particles cross the moving cabin even after they were emitted.
// Evaluate the sloping glass per fragment so long rain streaks stop at it.
uniform bool cabin_active = false;
uniform mat4 world_to_cabin = mat4(1.);
varying vec3 cabin_point;
varying float opacity;

void vertex(){
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 uv = (centre.xz - bounds.xy) / bounds.zw;
	float roof = all(greaterThanEqual(uv,vec2(0.))) && all(lessThan(uv,vec2(1.))) ? textureLod(roofs,uv,0.).r : 0.;
	for(int i=0;i<yard_count;i++){
		if (all(greaterThanEqual(centre.xz,yards[i].xy)) && all(lessThan(centre.xz,yards[i].zw))) roof=1.;
	}
	if(ward_count>0){
		vec2 d=centre.xz-ward_axis.xy;
		vec2 p=vec2(dot(d,ward_axis.zw),dot(d,vec2(-ward_axis.w,ward_axis.z)));
		for(int i=0;i<ward_count;i++){
			if(all(greaterThanEqual(p,ward_roofs[i].xy)) && all(lessThan(p,ward_roofs[i].zw)))roof=1.;
		}
	}
	opacity = (1. - roof) * smoothstep(.86, 2.42, distance(centre, CAMERA_POSITION_WORLD));
	vec4 view = VIEW_MATRIX * vec4(centre, 1.);
	vec2 extent = VERTEX.xy * vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	extent.x -= extent.y * .095;
	vec3 corner = centre + mat3(INV_VIEW_MATRIX) * vec3(extent, 0.);
	cabin_point = (world_to_cabin * vec4(corner, 1.)).xyz;
	view.xy += extent;
	POSITION = PROJECTION_MATRIX * view;
}
void fragment(){
	if (opacity < .001) discard;
	if (cabin_active && cabin_point.y > .28 && cabin_point.y < 1.52) {
		// Follow wagon_body.frame from the belt line to the drip rails.
		float rake = clamp((cabin_point.y - .92) / .54, 0., 1.);
		if (abs(cabin_point.x) < mix(.90, .77, rake)
				&& cabin_point.z > mix(-.99, -.44, rake)
				&& cabin_point.z < mix(2.15, 1.99, rake)) discard;
	}
	ALBEDO = snow ? vec3(.64,.73,.82) : vec3(.43,.56,.68);
	ALPHA = opacity * (snow ? .65 * (1. - smoothstep(.2,.5,length(UV-.5))) : .32);
}
