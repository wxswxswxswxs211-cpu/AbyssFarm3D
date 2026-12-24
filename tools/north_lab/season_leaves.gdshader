shader_type spatial;
render_mode cull_disabled;
uniform sampler2D summer_tex : source_color, filter_nearest_mipmap;
uniform sampler2D bare_tex : source_color, filter_nearest_mipmap;
uniform float depth_m;
uniform int season;
uniform bool pine;
uniform bool has_bare;
void fragment(){
	bool winter = season==3;
	vec4 tex=texture(summer_tex,UV);
	if (winter && has_bare) tex=texture(bare_tex,UV);
	float tone=dot(tex.rgb,vec3(.33,.53,.14));
	float cover=smoothstep(.002,.137,depth_m);
	vec3 color=vec3(.87,1.,.44);
	if (season==1) color=vec3(.51,.85,.34);
	if (season==2) color=vec3(1.35,.59,.206);
	if (winter) color=vec3(.66,.52,.4);
	vec3 c=mix(color*tone,tex.rgb,.12);
	if(pine){
		// The supplied pine atlas has bright baked snow. Keep its needle
		// silhouettes and recover cool dark foliage before the first freeze.
		c=mix(vec3(.011,.018,.018)+vec3(.108,.182,.119)*tone,tex.rgb*.87,cover);
	} else if(winter && has_bare){
		c=tex.rgb*1.15+vec3(.032,.037,.039)*cover;
	} else {
		c=mix(c,vec3(.67,.69,.68)*tone,cover*.72);
	}
	ALBEDO=c;
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	ROUGHNESS=.97;
}
