shader_type sky;
// @north_vault
uniform float shelter = 0.;
float cell(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.109,.103,.097));
	q+=dot(q,q.yzx+31.3);
	return fract((q.x+q.y)*q.z);
}
void sky() {
	vec3 view=EYEDIR;
	if (AT_CUBEMAP_PASS) {
		// A street facing down into rock and asphalt cannot mirror a
		// second bright horizon. The same probe darkens under cover.
		float y=max(0.,view.y);
		vec3 earth=vec3(.066,.058,.048)*(.17+.83*daylight);
		vec3 vault=clear_dome(y)*(.48+.33*smoothstep(.04,.64,y));
		vec3 outside=mix(earth,vault,smoothstep(-.18,.37,view.y));
		COLOR=mix(outside,vec3(.022,.022,.020),shelter*.904);
	} else {
		vec3 c=northern_air(view,false);
		if (daylight<.93 && cover<.82 && view.y>.0) {
			vec2 star=83.*view.xz/(.36+view.y);
			float roll=cell(floor(star));
			float point=smoothstep(.985,1.,roll)*(1.-smoothstep(.0,.167,length(fract(star)-.5)));
			float behind=textureLod(cloudbank,(view.xz/(.105+.113*cover+view.y)+bank_from/809.)*vec2(.117,.092)-vec2(21.,6.)*drift,0.).r;
			float clarity=1.-smoothstep(.69-.541*cover,.805-.488*cover,behind);
			c+=vec3(.477,.614,.746)*point*clarity*(1.-daylight)*(1.-mist)*smoothstep(.08,.38,view.y);
		}
		COLOR=c;
	}
}
