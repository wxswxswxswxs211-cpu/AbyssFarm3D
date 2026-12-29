shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tar : source_color, repeat_enable, filter_linear_mipmap;
// @field_blend
uniform float ice;
uniform float wetness;
uniform float depth_m;
varying vec2 world_xz;
void vertex(){
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 p=world_xz;
	// Pick up the street paint from the source atlas. Paving underneath
	// is the very same stone, binder and moisture as the regional roads.
	vec3 marks=texture(tar,UV).rgb;
	bool across=(abs(p.y-12.15)<3.64||p.y< -216.25);
	float lane=across ? p.y-(p.y>0.?12.15:-219.85):p.x-6.5;
	float along=across ? p.x:p.y;
	float span=abs(lane+.05*sin(.87*along));
	float track=smoothstep(.11,.367,abs(abs(span-1.55)-.68));
	vec3 mass=land_map(p*.0691);
	float low=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	vec3 asphalt_n,frost_n;
	float pool;
	vec3 asphalt=paved(p,mass,1.-track,wetness,ice,low,asphalt_n,pool);
	float white=smoothstep(.19,.48,dot(marks,vec3(.294,.595,.111)));
	asphalt=mix(asphalt,marks*(1.-.33*wetness),white);
	vec3 snow=snow_bed(p,mass,frost_n);
	float dust=.28*land_map(vec2(lane*.571,along*.088)).r+.32*mass.z+.4*land_map(p*.327).b;
	float pack=smoothstep(.0,.174,depth_m)*smoothstep(.24,.67,dust+.19*track);
	pack*=.017+.19*track+smoothstep(2.28,3.72,span)*.63;
	vec3 r=mix(asphalt_n,frost_n,pack);
	ALBEDO=mix(asphalt,snow,pack);
	NORMAL=bed_normal(NORMAL,r.xy,mat3(VIEW_MATRIX));
	ROUGHNESS=r.b;
	SPECULAR=.246+.24*pool;
}
