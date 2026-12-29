shader_type spatial;

uniform sampler2D passage_map : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 passage_rect=vec4(0.);
float passage(vec2 p, float hard, float asphalt, float damp, float quarter, inout vec3 base, inout vec3 bed){
	if(passage_rect.z<1.)return 0.;
	vec2 uv=(p-passage_rect.xy)/passage_rect.zw;
	if(any(lessThan(uv,vec2(.0))) || any(greaterThan(uv,vec2(1.))))return 0.;
	vec4 local=texture(passage_map,uv);
	if(dot(local,vec4(1.))<.018)return .0;
	vec3 fleck=land_map(p.yx*.979+vec2(.622,.163));
	vec3 mix_in=land_map(p*.158);
	float wash=(fleck.z-.51)*.28+(mix_in.r-.5)*.19;
	float bay=smoothstep(.26,.74,local.g+wash);
	float metal=max(max(hard,asphalt),bay);
	float hollow=smoothstep(.065,.73,local.b+wash*.432)*.84;
	float clay=smoothstep(.077,.74,local.r+wash*.692)*(1.-metal);
	float stain=smoothstep(.049,.784,local.a+wash*.56)*max(asphalt,bay);
	if(clay>.005){
		vec3 earth;
		vec3 fill=sample_bed(loam_map,loam_nr,p*.932,loam_metres,mix_in.x,earth);
		fill=mix(fill*vec3(1.12,1.026,.903),vec3(.251,.193,.126),.26);
		fill*=.814+.31*fleck.r-.373*damp;
		base=mix(base,fill,clay*.896);
		bed=mix(bed,earth,clay);
		bed.z-=clay*damp*.232;
	}
	if(bay>.001){
		vec3 aggregate=vec3(.105,.107,.102)*(.61+.39*mix_in.z+.482*fleck.g-.29*damp);
		base=mix(base,aggregate,bay);
		bed=mix(bed,vec3((fleck.xy-.5)*.143,.746-.31*damp),bay);
	}
	float autumn=1.-smoothstep(.14,.76,abs(quarter-2.));
	float under=hollow*(1.-.53*metal);
	vec3 leaf=mix(vec3(.118,.091,.046),vec3(.255,.117,.033),autumn)*(.63+.51*fleck.r);
	base=mix(base,leaf,under*(.56+.174*autumn));
	base*=1.-.298*stain-.15*hollow-.21*under;
	bed.z=clamp(bed.z-stain*(.091+.164*damp),.096,.956);
	return max(clay*.47,max(stain*.498,bay*.286));
}
