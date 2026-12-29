shader_type spatial;
// Inserted by field_surfaces.gd for games without an editor import cache.
// The surface coordinates are metres in the player's world, never chunk UV.
uniform sampler2D catchment_map : repeat_enable, filter_linear_mipmap_anisotropic;
vec3 land_map(vec2 v) {
	return texture(catchment_map,v).rgb;
}
float floods(vec2 at) {
	vec3 slope=land_map(at*.0673);
	vec3 drain=land_map(at.yx*.209+vec2(.11,.061));
	return .55*slope.r+.32*drain.g+.13*land_map(at*.688).b;
}
// Use the same run-up and suspended sand on the sea and beach sides.
// Both receive the actual bank height, including the mesh depth bias.
vec4 wash_band(vec2 pos,float level_m,float seconds) {
	vec3 channel=land_map(pos*.025);
	vec3 wet=land_map(pos*.211);
	vec3 rim=land_map(pos*.638);
	float tide=sin(seconds*.847+channel.r*6.31);
	float h=level_m-.072-.089*tide+.19*(wet.b-.5)+.089*(rim.b-.5);
	float retreat=1.-smoothstep(-.031,.087,h);
	float foam=1.-smoothstep(.0,.067,abs(h));
	foam*=smoothstep(.171,.868,.67*wet.g+.17*channel.g+.33*(rim.g-.32));
	float edge=1.-smoothstep(.079,.231,abs(level_m));
	vec3 silt=vec3(.122,.131,.106)*(.77+.32*wet.b+.15*rim.g);
	vec3 film=mix(silt,vec3(.447,.513,.499),foam*.819);
	return vec4(film,max(.932*edge,max(foam*.69,retreat*.54*step(.0,level_m))));
}
#ifdef FIELD_STONE
// Change both the coverage and the direction of the sheets across
// the hillside. The second projection has its own physical length.
// Normal.xy belongs to the same rotated surface as the pigment.
vec3 sample_bed(sampler2D ink, sampler2D bumps, vec2 pos, float size_m, float fill, out vec3 relief) {
	vec2 p=pos/size_m;
	mat2 turn=mat2(vec2(.61,-.7924),vec2(.7924,.61));
	vec2 q=(turn*p)*.732+vec2(.153,.74);
	float b=smoothstep(.34,.642,fill);
	vec3 lo=texture(bumps,p).rgb;
	vec3 hi=texture(bumps,q).rgb;
	relief=mix(vec3(lo.xy*2.-1.,lo.b),vec3(transpose(turn)*(hi.xy*2.-1.),hi.b),b);
	return mix(texture(ink,p).rgb,texture(ink,q).rgb,b);
}
vec3 bed_normal(vec3 face,vec2 lift,mat3 view) {
	return normalize(face+view*vec3(lift.x,0.,lift.y));
}
vec3 snow_bed(vec2 p,vec3 mass,out vec3 relief) {
	vec3 snow=sample_bed(powder_map,powder_nr,p,powder_metres,mass.x,relief);
	float billow=.53*mass.x+.27*mass.z+.2*land_map(p.yx*.127).x;
	snow*=mix(vec3(.782,.842,.917),vec3(1.102,1.078,1.03),billow);
	relief.xy*=.61;
	return snow;
}
#endif
#ifdef FIELD_SOIL
vec3 pasture(vec2 pos,vec3 mass,float season_id,float worn,float water,out vec3 rise) {
	vec3 clay_n,leaf_n;
	vec3 clay=sample_bed(loam_map,loam_nr,pos,loam_metres,mass.y,clay_n);
	vec3 grass=sample_bed(sod_map,sod_nr,pos,sod_metres,mass.z,leaf_n);
	vec3 patch=land_map(pos*.219);
	vec3 broad=land_map(pos.yx*.0126);
	float seed=.39*mass.x+.32*broad.y+.19*patch.b+.10*land_map(pos*.62).r;
	float live=1.-smoothstep(1.38,2.68,season_id);
	float clumps=smoothstep(.238,.571,seed+.074*live-.316*worn);
	vec3 green=season_id<.5 ? vec3(1.21,1.23,1.08) : season_id<1.5 ? vec3(.93,1.03,.95)
		   : season_id<2.5 ? vec3(1.58,.856,.735) : vec3(1.13,.817,.784);
	vec3 hay=vec3(1.64,1.13,.716);
	grass*=mix(green,hay,smoothstep(.41,.74,broad.x*.6+.4*mass.g)*(.69+.23*(1.-live)));
	clay*=mix(vec3(1.07,1.,1.),vec3(1.351,1.17,.91),mass.z);
	rise=mix(clay_n,leaf_n,clumps);
	rise.xy*=.77;
	rise.b-=.21*water*(1.-.68*clumps);
	vec3 dirt=mix(clay,grass,clumps);
	dirt*=.767+.246*broad.z+.225*mass.y+.117*(patch.g-.5);
	return dirt*(1.-water*(.36-.12*clumps));
}
#endif
#ifdef FIELD_TAR
vec3 paved(vec2 p,vec3 mass,float tire,float damp,float icy,float low_angle,out vec3 rise,out float pool) {
	vec3 rock=sample_bed(pitch_map,pitch_nr,p,pitch_metres,mass.b,rise);
	// Alternate scarred and less worn batches of rolled asphalt.
	float resurfaced=smoothstep(.337,.651,.52*mass.r+.48*land_map(p.yx*.039).b);
	rock=mix(rock,vec3(.065,.064,.061)*(.94+.12*mass.z),.635*resurfaced);
	rise.xy*=1.-.41*resurfaced;
	float basin=floods(p);
	float spots=smoothstep(.477,.571,basin+.17*damp+.03*tire-.092);
	float puddles=smoothstep(.23,.864,damp)*spots;
	float glaze=icy*smoothstep(.206,.618,basin+.06*(1.-tire));
	pool=max(puddles,glaze);
	rock*=(.948+.184*mass.x-.182*tire)*(1.-.244*damp-.217*puddles);
	float rim=1.-smoothstep(.0,.029,abs(basin-.524));
	vec3 frost=vec3(.079,.106,.128)*(.725+.365*mass.x+.306*rim);
	rock=mix(rock,rock*.61+frost,glaze);
	// Sky glints favour the low angle. Do not turn a wet road into a
	// uniformly shiny black floor. Dry aggregates stay diffuse.
	rock+=vec3(.09,.131,.178)*(low_angle*pool*.97+glaze*.04*rim);
	rise.b=mix(rise.b-damp*.189,.119+.058*mass.g,pool*.94);
	rise.xy*=.57*(1.-.942*pool);
	return rock;
}
#endif
