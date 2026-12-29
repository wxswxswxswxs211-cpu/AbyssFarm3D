shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 along;
void vertex(){
	p=VERTEX;
	along=normalize(NORMAL);
}
void fragment(){
	// The veins continue over every cross section, with localised warm iron
	// deposits. Smooth calcite catches narrow highlights on its wet side.
	vec3 w=pow(abs(along),vec3(3.));
	w/=max(.001,dot(w,vec3(1.)));
	vec3 a=texture(stone,p.xy*vec2(1.11,.36)).rgb*w.z+
		texture(stone,p.zy*vec2(.94,.36)).rgb*w.x+
		texture(stone,p.xz*.56).rgb*w.y;
	float r=texture(stone,p.xz*.36+p.y*vec2(.192,.13)).r;
	float iron=sin(p.y*4.5+sin(p.z*.87+p.x*1.37)*1.83+9.66*r+2.3*a.b);
	float strata=smoothstep(.64,.976,iron);
	float lime=smoothstep(.061,.23,a.g+r*.38);
	vec3 c=mix(vec3(.021,.027,.032),vec3(.137,.146,.14),lime);
	c*=vec3(.81,.866,.849)+COLOR.gbr*.42;
	c=mix(c,vec3(.113,.099,.074),strata*.57);
	ALBEDO=c;
	ROUGHNESS=.648-.18*strata;
	SPECULAR=.28;
}
