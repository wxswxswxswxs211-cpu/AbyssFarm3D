shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D glaze : repeat_enable, filter_linear_mipmap;
uniform vec4 outside; // day, damp, sub-zero, overcast
uniform vec3 skyline : source_color;
varying vec3 world;
varying vec2 metres;
void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	metres=abs(VERTEX.xy)*2.;
}
void fragment() {
	// One pane, two visible faces. Condensation clings to the putty and
	// clears towards the middle. Rivulets follow gravity on every facade.
	vec2 p=vec2(world.x+world.z,world.y);
	vec3 soft=texture(glaze,p*vec2(.236,.174)).rgb;
	float trail=texture(glaze,p*vec2(.692,.039)+vec2(.008*soft.g,.017*TIME)).g;
	float bleed=smoothstep(.517,.74,trail)*smoothstep(.39,.84,soft.b);
	vec2 edge=min(UV,1.-UV)*metres;
	float putty=1.-smoothstep(.0,.177,min(edge.x,edge.y)+.073*(soft.r-.5));
	float frost=outside.z*putty*smoothstep(.183,.681,soft.g+.12*bleed);
	float damp=(.39*putty+.55*bleed+.106*soft.b)*outside.y;
	float angle=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	float reflection=.198+.52*angle+.076*soft.r;
	float mood=.78-.18*outside.w;
	vec3 cold=mix(vec3(.068,.126,.141),vec3(.22,.299,.297),soft.b);
	ALBEDO=mix(cold,vec3(.664,.75,.781),frost);
	EMISSION=skyline*reflection*mood*(.137+.465*outside.x);
	ALPHA=clamp(.117+.161*putty+.281*damp+.445*frost+.32*angle,.114,.788);
	ROUGHNESS=.224+.24*putty+.061*soft.r-damp*.127;
	SPECULAR=.29;
}
