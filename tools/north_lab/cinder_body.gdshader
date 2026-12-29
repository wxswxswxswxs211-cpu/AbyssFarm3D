shader_type spatial;
render_mode cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float seed;
uniform mat4 to_car;
uniform bool rubber;
uniform float roof;
uniform float impact;
uniform float live;
varying vec3 local;
void vertex(){
	vec3 p=(to_car*vec4(VERTEX,1.0)).xyz;
	if(!rubber){
		float front=smoothstep(1.28,2.22,-p.z)*impact;
		p.z+=front*(.17+.126*p.x);
		p.y+=front*(.088+.098*sin(9.*p.x+seed))-.1*smoothstep(.63,1.39,p.y);
		p.x+=front*.065*cos(18.*p.y+seed);
	}
	p.y=max(.013,p.y*.946-.086);
	VERTEX=(inverse(to_car)*vec4(p,1.)).xyz;
	local=p;
}
float grit(vec3 p) {
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	vec4 paint=texture(atlas,UV);
	if(paint.a<.41)discard;
	vec3 p=local;
	float fine=grit(floor(p*34.));
	float rough=grit(floor(p*8.9));
	float value=dot(paint.rgb,vec3(.27,.63,.10));
	float ash=clamp(fine*.39+rough*.61,0.,1.);
	float factor=.006+.009*ash+min(.042,value*.126);
	if(rubber)factor*=.63;
	vec3 tint=mix(vec3(.79,.85,.93),vec3(1.18,.997,.89),smoothstep(.43,.9,ash));
	bool glass=p.y>roof*.629 && p.y<roof*.886 && abs(p.z)<1.42 && !rubber;
	if(glass)factor*=.35;
	float edge=smoothstep(1.09,2.0,-p.z);
	float burn=smoothstep(.70,.93,ash)*edge*live;
	ALBEDO=factor*tint;
	ROUGHNESS=.918;
	METALLIC=.17;
	EMISSION=vec3(.643,.055,.006)*burn*(.78+.22*sin(8.6*TIME+19.*p.x));
}
