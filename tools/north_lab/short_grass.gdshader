shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Fully geometric understory, including the most distant LOD. Height and
// gusts operate on the vertical part only. Every root follows the slope.
uniform vec4 climate;
uniform float growth=.54;
varying vec3 ink;
varying vec3 sunward;
void vertex() {
	vec3 heel=MODEL_MATRIX[3].xyz;
	vec3 local=VERTEX-heel;
	vec3 up=MODEL_MATRIX[1].xyz;
	float rise=UV.x;
	float vitality=UV.y;
	float first=INSTANCE_CUSTOM.r;
	float kind=INSTANCE_CUSTOM.a;
	float height=dot(local,up)/max(.001,dot(up,up));
	float d=distance(heel,CAMERA_POSITION_WORLD);
	float snow=max(climate.y,.291*smoothstep(300.,411.,heel.y));
	float season=climate.x+growth;
	float live=smoothstep(.024,1.07,season)*(1.-smoothstep(2.034,2.98,season));
	float growth_m=(.662+.371*live)*(1.-smoothstep(.029,.197,snow));
	float range0=21.+9.*INSTANCE_CUSTOM.g;
	float range1=41.+5.*INSTANCE_CUSTOM.g;
	float size=growth_m*(1.-smoothstep(range0,range1,d));
	float span=.47+size*.57;
	vec3 plane=local-up*height;
	// Keep the individual feet in place while the stand recedes.
	float phase=dot(heel.xz,vec2(.523,.203))-TIME*1.64;
	float gust=(sin(phase)+.32*cos(phase*2.16+rise))*(.083+.098*climate.w);
	VERTEX=heel+plane*span+up*height*size;
	VERTEX.xz-=vec2(.373,.137)*gust*rise*rise*size;
	if(size<.018) VERTEX=heel;
	vec3 young=mix(vec3(.081,.134,.029),vec3(.183,.234,.069),first);
	vec3 straw=mix(vec3(.21,.156,.058),vec3(.312,.239,.102),first);
	float green=1.-smoothstep(1.44,3.,season);
	young*=mix(vec3(1.15,1.19,1.04),vec3(.924,1.,1.),smoothstep(.82,1.47,season));
	if (kind>.82) young=mix(young,straw,.416);
	else if (kind>.49) young*=vec3(.731,.896,.811);
	vec3 grass=mix(straw,young,green*.993);
	float fade=step(.958,vitality);
	grass=mix(grass,straw,fade*.695);
	float tip=smoothstep(-.176,.994,rise);
	float shade=(.493+.566*tip)*(.89+.13*INSTANCE_CUSTOM.g+.21*(vitality-.5));
	ink=grass*shade*(1.-.267*climate.z);
	ink=mix(ink,vec3(.554,.564,.556)*shade,smoothstep(.049,.249,snow)*rise*.51);
	sunward=mat3(VIEW_MATRIX)*normalize(mix(normalize(NORMAL),normalize(up),.633));
}
void fragment() {
	// Two-sided normal flipping gives upward tufts a black reverse.
	NORMAL=normalize(sunward);
	ALBEDO=ink;
	BACKLIGHT=ink*.185;
	ROUGHNESS=.931-.276*climate.z;
	SPECULAR=.164+.109*climate.z;
}
