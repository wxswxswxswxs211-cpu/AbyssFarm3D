shader_type spatial;
render_mode cull_disabled,depth_draw_never,diffuse_burley,specular_schlick_ggx;
uniform sampler2D tufts:filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 pigment:source_color=vec3(.18,.128,.112);
void fragment(){
	vec2 st=fract(UV*8.);
	float lengthwise=st.y;
	float fibre=texture(tufts,UV).b;
	float pixels=fwidth(st.y);
	float mask=1.-smoothstep(.375,.498,abs(st.x-.5));
	float coverage=smoothstep(.014,.56,fibre);
	float opacity=mask*coverage*(.154+.413*COLOR.g)*COLOR.a;
	opacity*=1.-.57*smoothstep(.12,.44,pixels);
	if(opacity<.008)discard;
	vec3 shade=mix(vec3(.046,.022,.016),pigment,.43);
	ALPHA=opacity;
	ALBEDO=shade*(.74+.662*COLOR.r)*(.93+.246*lengthwise+.22*fibre);
	ROUGHNESS=.76-.052*fibre;
	SPECULAR=.193;
	BACKLIGHT=shade*.10;
}
