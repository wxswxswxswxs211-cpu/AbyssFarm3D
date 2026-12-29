shader_type spatial;
render_mode cull_disabled, unshaded, skip_vertex_transform, depth_draw_never;
varying float px;
varying float fade;
void vertex(){
	vec3 here=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 axis=(MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz;
	vec2 along=axis.xy*here.z-here.xy*axis.z;
	vec2 side=vec2(along.y,-along.x)*inversesqrt(max(dot(along,along),.000001));
	float step_m=max(.00001,-2.*here.z/(VIEWPORT_SIZE.y*PROJECTION_MATRIX[1][1]));
	px=UV.y/step_m;
	fade=1.-smoothstep(94.,155.,length(here));
	here.xy+=side*UV.x*(UV.y+.84*step_m);
	VERTEX=here;
}
void fragment(){
	float radius=abs(UV.x)*(px+.84);
	float coverage=clamp(px+.59-radius,0.,1.)-clamp(.59-px-radius,0.,1.);
	ALBEDO=vec3(.014,.016,.014);
	ALPHA=fade*coverage;
}
