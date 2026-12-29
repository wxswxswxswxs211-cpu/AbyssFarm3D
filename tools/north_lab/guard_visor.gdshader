shader_type spatial;
render_mode cull_disabled,depth_draw_never,blend_mix;
uniform sampler2D scratches:filter_linear_mipmap,repeat_enable;
uniform sampler2D cavities : hint_default_white,filter_linear_mipmap,repeat_disable;
varying vec2 uv;
void vertex(){uv=VERTEX.xy*vec2(3.8,7.3);}
void fragment(){
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float wipe=texture(scratches,uv).b;
	float stripe=.29*exp(-pow(abs(uv.y+.15*uv.x+.008)*22.,2.));
	ALBEDO=vec3(.132,.189,.224)*(.73+.39*wipe);
	ALPHA=clamp(.119+.53*edge+stripe+.055*wipe,.12,.79);
	SPECULAR=.68;
	ROUGHNESS=.095+abs(wipe-.5)*.298;
	EMISSION=vec3(.116,.159,.192)*(edge+stripe);
}
