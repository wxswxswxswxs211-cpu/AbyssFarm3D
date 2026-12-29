shader_type spatial;
render_mode cull_disabled,depth_draw_never,specular_schlick_ggx;
uniform sampler2D surface_map : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float sky=smoothstep(-.22,.46,ray.y);
	vec3 stain=texture(surface_map,vec2(.5,.21)+UV*vec2(.171,.105)).rgb;
	float hedge=texture(surface_map,vec2(.5+ray.x*.182+ray.z*.273,.241+ray.y*.086)).r;
	float horizon=smoothstep(.035,.058,ray.y+.224*hedge-.108);
	vec3 tint=mix(vec3(.023,.044,.042),vec3(.28,.336,.387),horizon*(.94+.06*hedge));
	tint+=vec3(.145,.185,.221)*smoothstep(.25,.884,ray.y)*(.83+.26*hedge);
	ALBEDO=tint*(.751+stain.g*.235);
	ALPHA=clamp(.463+.287*edge+.051*stain.r+.076*stain.b,.22,.831)*(FRONT_FACING?1.:.135);
	ROUGHNESS=.118+.186*stain.r;
	METALLIC=.162;
	SPECULAR=.678;
}
