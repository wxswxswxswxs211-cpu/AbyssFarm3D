shader_type spatial;
render_mode cull_disabled;
// Painted sheet, worn planks and unpainted kerbs. Local tangent detail
// stays stationary when the district detaches and is built up again.
uniform sampler2D chips : repeat_enable, filter_linear_mipmap;
uniform vec2 crust;
varying vec3 p;
varying vec3 n;
varying float height;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	height=VERTEX.y;
}
void fragment(){
	vec2 q=abs(n.y)>.69?p.xz:vec2(p.x+p.z,p.y);
	vec3 broad=texture(chips,q*.142).rgb;
	vec3 pin=texture(chips,q*.914+vec2(.21,.156)).rgb;
	float coat=clamp(broad.r*.41+pin.g*.233+broad.b*.362,0.,1.);
	float grain=smoothstep(.399,.718,coat+.054*pin.b);
	float damp=(1.-smoothstep(.041,.56,height-.116*pin.b))*.237;
	float folded=step(.2,abs(n.y))*.177;
	vec3 pigment=pow(max(COLOR.rgb,vec3(.006)),vec3(2.13));
	vec3 metal=mix(pigment,vec3(.112,.073,.041),.119*grain);
	metal*=.814+.177*broad.g+.152*pin.b-damp-.195*crust.x;
	float snow=smoothstep(.011,.162,crust.y)*smoothstep(.347,.89,n.y)*(.687+.337*pin.b);
	ALBEDO=mix(metal,vec3(.659,.703,.731)*(.737+.31*broad.g),snow);
	METALLIC=.109*(1.-snow);
	ROUGHNESS=mix(.724-.173*grain-.231*crust.x-folded*.238,.939,snow);
	SPECULAR=.338;
}
