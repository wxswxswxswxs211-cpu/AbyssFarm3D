shader_type spatial;
render_mode cull_disabled;
uniform sampler2D summer_tex : source_color, filter_nearest_mipmap;
uniform sampler2D bare_tex : source_color, filter_nearest_mipmap;
uniform float depth_m;
uniform int season;
uniform bool pine;
uniform bool has_bare;
uniform float wet;
uniform float storm;
varying float variation;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	variation=sin(dot(centre.xz,vec2(.813,.62)));
	if (season<2 && depth_m<.04) {
		float crown=smoothstep(.1,pine ? 7.0 : 3.8,world.y-centre.y);
		float air=TIME*1.38-dot(world.xz,vec2(.63,.21));
		float gust=sin(air)+.31*sin(air*2.31+.76*world.y);
		vec3 bend=vec3(.064,-.009,.018)*crown*gust*(.65+storm);
		VERTEX+=inverse(mat3(MODEL_MATRIX))*bend*(pine ? .46 : 1.);
	}
}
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
	float fresh=season<2 ? 1.-cover : 0.;
	// Each tree keeps its own shade as the camera moves.
	vec3 tint=season==1 ? vec3(.15,.09,-.105) : vec3(.18,.12,.06);
	c*=1.+tint*(variation*fresh);
	c*=1.-.23*wet*fresh;
	ALBEDO=c;
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	ROUGHNESS=.97-.35*wet*fresh;
}
