shader_type spatial;
render_mode cull_disabled;
// Packed snow and wind-scoured verges on the same surface as the summer soil.
// @field_blend
uniform float depth_m;
uniform float wetness;
uniform sampler2D sole_map : repeat_disable, filter_linear;
uniform vec3 sole_area;
uniform bool imprints = false;
uniform int season;
uniform vec4 connectors[8];
uniform int connector_count;
varying vec2 patch_uv;
varying float bank;
void vertex(){
	bank = UV2.x;
	VERTEX.y += bank * depth_m;
	patch_uv = VERTEX.xz;
}
void fragment(){
	vec2 p = patch_uv;
	// Give the joins to the coastal road surface, even in deep snow.
	for(int i=0;i<connector_count;i++){
		vec2 d=connectors[i].zw-connectors[i].xy;
		vec2 a=p-connectors[i].xy;
		if(length(a-d*clamp(dot(a,d)/dot(d,d),0.,1.))<5.55) discard;
	}
	vec3 mass=land_map(p*.0691);
	vec3 dirt_n,frost_n;
	float verge=max(1.-smoothstep(3.47,5.61,abs(p.x-6.5)),1.-smoothstep(3.47,5.19,abs(p.y-12.15)));
	vec3 soil=pasture(p,mass,float(season),verge,wetness,dirt_n);
	float runoff=.47*mass.z+.33*land_map(p.yx*.201).r+.2*land_map(p*.714).g;
	float cover=smoothstep(.006,.073,depth_m*(1.+.48*bank)-.098*(1.-runoff));
	vec3 snow=snow_bed(p,mass,frost_n)*(1.+bank*.113);
	if(imprints && cover>.01) {
		vec2 at=(p-sole_area.xy)*sole_area.z+.5;
		if (all(greaterThan(at,vec2(.0))) && all(lessThan(at,vec2(1.)))) {
			vec2 sole=texture(sole_map,at).rg;
			snow*=1.+.31*sole.g-vec3(.76,.685,.58)*sole.r;
		}
	}
	ALBEDO=mix(soil,snow,cover);
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	vec3 relief=mix(dirt_n,frost_n,cover);
	NORMAL=bed_normal(face*sign(dot(face,NORMAL)),relief.xy,mat3(VIEW_MATRIX));
	ROUGHNESS=relief.b;
}
