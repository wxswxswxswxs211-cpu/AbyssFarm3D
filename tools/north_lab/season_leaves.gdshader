shader_type spatial;
render_mode cull_disabled;
// Retain the original fern, reed and park tree textures as silhouettes.
// Average out bright baked edges while keeping the dark veins in the leaf.
uniform sampler2D summer_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float depth_m;
uniform int season;
uniform float wet;
uniform float storm;
varying float variation;
varying float crown;
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	variation=sin(dot(centre.xz,vec2(.813,.62)));
	crown=smoothstep(.1,3.8,world.y-centre.y);
	float air=TIME*1.38-dot(world.xz,vec2(.63,.21));
	float gust=sin(air)+.31*sin(air*2.31+.76*world.y);
	vec3 bend=vec3(.053,-.009,.018)*crown*gust*(.45+storm)*(1.-smoothstep(.007,.115,depth_m));
	VERTEX+=inverse(mat3(MODEL_MATRIX))*bend;
}
void fragment(){
	vec4 tex=texture(summer_tex,UV);
	float tone=dot(tex.rgb,vec3(.33,.53,.14));
	float cover=smoothstep(.002,.137,depth_m);
	vec3 color=vec3(.67,.869,.284);
	if (season==1) color=vec3(.51,.691,.239);
	if (season==2) color=mix(vec3(1.26,.724,.139),vec3(.892,.363,.124),variation*.5+.5);
	if (season==3) color=vec3(.493,.368,.269);
	vec3 c=mix(color*tone,tex.rgb,.092)*(.73+.23*crown);
	c=mix(c,vec3(.71,.756,.771)*(.63*tone+.35),cover*smoothstep(.029,.46,tone));
	c*=1.+vec3(.148,.09,-.082)*variation*(1.-cover);
	c*=1.-.23*wet*(1.-cover);
	ALBEDO=c;
	ALPHA=tex.a;
	ALPHA_SCISSOR_THRESHOLD=season==3?.622:.42;
	ROUGHNESS=.97-.35*wet*(1.-cover);
}
