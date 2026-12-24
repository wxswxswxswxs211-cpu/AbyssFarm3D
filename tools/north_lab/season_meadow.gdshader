shader_type spatial;
render_mode cull_disabled;
uniform bool summer;
uniform float growth;
uniform float storm;
uniform float wet;
varying vec3 flora;

void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float seed=INSTANCE_CUSTOM.r;
	float kind=UV.x;
	float height=VERTEX.y;
	float distance_m=distance(p,CAMERA_POSITION_WORLD);
	float scale=growth*(1.-smoothstep(30.,49.,distance_m));
	if(kind>.5 && kind<1.5 && seed>(summer ? .12 : .42)) scale=0.;
	if(kind>1.5 && (!summer || seed<.22)) scale=0.;
	VERTEX.y*=summer ? 1.07 : .72;
	// Move whole patches in phase along the road without sliding the roots.
	float phase=dot(p.xz,vec2(.63,.21));
	float air=TIME*1.38-phase;
	float gust=sin(air)+.39*sin(air*2.2+INSTANCE_CUSTOM.b);
	vec3 wind=vec3(.22,-.05,.068)*height*height*gust*(.76+storm);
	VERTEX+=inverse(mat3(MODEL_MATRIX))*wind;
	VERTEX*=scale;
	vec3 dark=summer ? vec3(.046,.075,.022) : vec3(.072,.096,.024);
	vec3 tip=summer ? vec3(.21,.27,.075) : vec3(.34,.408,.099);
	flora=mix(dark,tip,smoothstep(.014,.54,height))*(.69+.57*INSTANCE_CUSTOM.g);
	flora*=vec3(.76+seed*.45,.97,1.);
	if (kind>.5) flora=seed<.22 ? vec3(.89,.58,.12) : vec3(.87,.84,.63);
	if (kind>1.5) flora=vec3(.55,.358,.115)*(.59+.61*seed);
}

void fragment(){
	ALBEDO=flora*(1.-.26*wet);
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	ROUGHNESS=.94-.23*wet;
}
