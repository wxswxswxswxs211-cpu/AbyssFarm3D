shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert, specular_disabled;
uniform float seconds=0.0;
varying vec4 press;
varying vec3 road;
void vertex() {
	press=INSTANCE_CUSTOM;
	road=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float grain(vec2 v) {
	vec3 q=fract(v.xyx*vec3(.1383,.1433,.1337));
	q+=dot(q,q.yxz+31.95);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	// Custom channels carry creation time, pressure and surface type.
	bool ice=press.b>1.5 && press.b<2.5;
	bool grit=press.b>2.5;
	bool wet=press.b>.5 && press.b<1.5;
	float age=max(seconds-press.r,0.);
	float life=ice?42.:(wet?13.:(grit?24.:52.));
	float fade=1.-smoothstep(life*.65,life,age);
	float x=abs(UV.x-.5);
	float speck=grain(floor(road.xz*37.));
	float rough=grain(floor(road.xz*13.));
	float edge=1.-smoothstep(.35+.062*rough,.49,x);
	float rib=1.-smoothstep(.015,.044,min(abs(x-.145),abs(x-.307)));
	float track=(1.-.48*rib)*(.66+.22*speck+.12*rough);
	if(ice){
		ALBEDO=mix(vec3(.079,.099,.119),vec3(.49,.548,.56),smoothstep(.327,.452,x));
		track*=.86;
	}else if(grit){
		ALBEDO=vec3(.082,.054,.033);
		track*=smoothstep(.02,.32,speck);
	}else{
		ALBEDO=wet?vec3(.014,.018,.025):vec3(.009,.009,.01);
	}
	ROUGHNESS=wet?.44:.91;
	// The camera resolves the opaque pass. Use stable road-space wear
	// instead of blending into a later pass hidden by the view filter.
	float coverage=edge*track*press.g*fade;
	if(coverage<.098+.35*grain(floor(road.xz*54.)))discard;
	vec3 clear=ice?vec3(.24,.285,.31):(grit?vec3(.134,.108,.072):vec3(.063,.064,.063));
	ALBEDO=mix(clear,ALBEDO,clamp(coverage*1.28,.04,.91));
}
