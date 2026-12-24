shader_type spatial;
render_mode cull_disabled;
// Packed snow and wind-scoured verges on the same surface as the summer soil.
uniform sampler2D grain : source_color, repeat_enable, filter_nearest_mipmap;
uniform float depth_m;
uniform float wetness;
uniform sampler2D sole_map : repeat_disable, filter_linear;
uniform vec3 sole_area;
uniform bool imprints = false;
uniform int season;
varying vec2 patch_uv;
varying float bank;
void vertex(){
	bank = UV2.x;
	VERTEX.y += bank * depth_m;
	patch_uv = VERTEX.xz;
}
void fragment(){
	vec2 p = patch_uv;
	float dirt = texture(grain, p * .325).r;
	float grit = texture(grain, p.yx * .76 + vec2(.12,.25)).r;
	float clump = texture(grain, p.yx * .045).r;
	float moss = texture(grain, p * .072 + .23).r;
	float patches = smoothstep(.38,.91,clump * .55 + moss * .32 + grit * .13);
	vec3 clay = vec3(.178,.121,.077);
	vec3 leaf = vec3(.141,.205,.084);
	if (season == 1) {
		clay = vec3(.154,.113,.061);
		leaf = vec3(.101,.163,.064);
	} else if (season == 2) {
		clay = vec3(.14,.072,.046);
		leaf = vec3(.234,.132,.053);
	} else if (season == 3) {
		clay = vec3(.097,.078,.061);
		leaf = vec3(.13,.116,.089);
	}
	vec3 soil = mix(clay,leaf,patches) * (.18+.54*dirt+.44*grit);
	// Break up the dark soil with tiny litter and dry blades.
	soil += vec3(.051,.033,.014) * smoothstep(.91,.98,grit);
	soil *= 1.0 - .44*wetness;
	float cover = smoothstep(.0,.086,depth_m* (1.0+.48*bank) - .079*(1.-clump) - .012*(1.-dirt));
	vec3 snow = vec3(.69,.74,.78) * (.086+.86*dirt+.101*grit) * (.74+.28*moss);
	snow *= 1.+bank*.22;
	if(imprints && cover>.01) {
		vec2 at=(p-sole_area.xy)*sole_area.z+.5;
		if (all(greaterThan(at,vec2(.0))) && all(lessThan(at,vec2(1.)))) {
			vec2 sole=texture(sole_map,at).rg;
			snow*=1.+.31*sole.g-vec3(.76,.685,.58)*sole.r;
		}
	}
	ALBEDO=mix(soil,snow,cover);
	ROUGHNESS=mix(.95-.27*wetness,.87,cover);
	vec3 face=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	NORMAL=face*sign(dot(face,NORMAL));
}
