shader_type spatial;
render_mode depth_draw_never, diffuse_burley, specular_schlick_ggx;
// A thin, lit coat over the original shoe atlas. It follows the shoe,
// so a lifted foot keeps the dirt on the outsole and on the toe box.
uniform vec2 stamp;
uniform vec3 span;
uniform vec3 origin_;
uniform bool hide_upper;
varying vec3 point;
void vertex(){
	point=(VERTEX-origin_)/max(span,vec3(.001));
	VERTEX+=NORMAL*.00019;
}
float earth_hash(vec3 p){
	p=fract(p*vec3(.1231,.1089,.1487));
	p+=dot(p,p.zyx+31.375);
	return fract((p.x+p.z)*p.y);
}
float earth(vec3 pt){
	vec3 a=floor(pt);
	vec3 r=fract(pt);
	r=r*r*(3.-2.*r);
	vec2 y=vec2(0.,1.);
	return mix(mix(mix(earth_hash(a),earth_hash(a+y.yxx),r.x),
		mix(earth_hash(a+y.xyx),earth_hash(a+y.yyx),r.x),r.y),
		mix(mix(earth_hash(a+y.xxy),earth_hash(a+y.yxy),r.x),
		mix(earth_hash(a+y.xyy),earth_hash(a+y.yyy),r.x),r.y),r.z);
}
void fragment(){
	float age=stamp.x;
	vec3 p=point*span*1000.+vec3(stamp.y*57.,12.,stamp.y*11.);
	float dist=clamp(length(fwidth(p))*.61,.3,12.);
	float fade=1.-smoothstep(1.1,6.1,dist);
	float soil=earth(p*.038);
	float grit=mix(.52,earth(p*.388),fade);
	float patch=soil*.53+.251*grit+.219*earth(p*.142);
	float edge=1.-smoothstep(.41,.82,abs(point.x-.5)*1.28);
	float heel=1.-smoothstep(.023,.21,point.z);
	float toe=smoothstep(.70,.982,point.z)*edge;
	float margin=point.y*span.y*1000.+19.*(patch-.34);
	float rim=1.-smoothstep(9.,36.+24.*age,margin);
	float fold=abs(point.z-.748+.036*(point.x-.5));
	float wax=(1.-smoothstep(.008,.026,fold))*smoothstep(.3,.64,point.y);
	float bare=age*(.77*toe+.52*heel+.33*wax)*smoothstep(.41,.61,patch);
	float dirt=rim*age*(.26+.61*smoothstep(.287,.592,patch));
	vec3 dust=mix(vec3(.063,.046,.026),vec3(.171,.137,.102),smoothstep(.13,.827,soil));
	vec3 nap=hide_upper?vec3(.263,.157,.081):vec3(.122,.105,.082);
	ALBEDO=mix(nap,dust,dirt)*(.728+.559*grit);
	ROUGHNESS=clamp(.77+grit*.165-bare*.268,.48,.952);
	ALPHA=clamp(dirt*.749+bare*.831,0.,.87);
}
