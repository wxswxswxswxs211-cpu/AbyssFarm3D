shader_type spatial;
render_mode world_vertex_coords;
// A spring paddy is a shallow film, reflecting the sky over last year's
// furrows. In summer the canopy reaches across the rows. Snow buries stubble.
uniform vec4 climate;
uniform float beat;
// @field_blend
uniform float warmth=0.;
uniform vec3 zenith;
uniform vec3 horizon;
varying vec3 land;
void vertex(){
	land=VERTEX;
}
void fragment(){
	vec2 r=land.xz;
	vec2 q=vec2(r.x+.08*sin(r.y*.285),r.y+.05*cos(r.x*.179));
	float d=distance(CAMERA_POSITION_WORLD.xz,r);
	vec3 mass=land_map(r*.0691);
	vec3 earth_n;
	vec3 base=sample_bed(loam_map,loam_nr,r,loam_metres,mass.y,earth_n);
	float lumps=mass.x*.47;
	float grooves=land_map(q*vec2(.455,.139)).r*.438;
	float noise=clamp(((lumps-.21)*.63+(grooves-.241)*.481+base.r*.55),-.26,.39);
	float row=.5+.5*sin(q.x*9.06);
	float bank=1.-smoothstep(.0,.059,min(min(UV.x,UV.y),min(1.-UV.y,1.-UV.x)));
	float winter=climate.x>2.5?1.:.0;
	float ice=smoothstep(.011,.123,climate.y);
	float moisture=climate.z;
	float wave=sin(q.x*.184+q.y*.231)+.62*cos(q.y*.423+q.x*.216)+.432*sin(q.y*.256-q.x*.379);
	float wide=clamp(.526+.19*wave+.37*noise,.0,1.);
	float reflectivity=.07;
	float far=smoothstep(28.,95.,d);
	float grain=clamp(.782+.545*noise+.129*row*(1.-far),.45,1.25);
	vec3 color=mix(vec3(.092,.064,.031),vec3(.162,.113,.058),wide);
	if(warmth<.5 || warmth>3.5){
		if(climate.x<.5 || warmth>3.5) {
			float ripple=.027*sin(beat*1.84+q.y*23.+sin(q.x*1.36+beat*.863))+.051*cos(q.x*3.49+q.y*8.13+beat*1.57);
			float angle=clamp(1.-abs(dot(NORMAL,VIEW))+.59*ripple,.0,1.);
			vec3 skyColor=mix(zenith,horizon,angle*angle);
			float water=(1.-.792*bank)*(.453+.463*angle);
			if(warmth>3.5)skyColor=mix(skyColor,vec3(.039,.137,.131),.761);
			color=mix(color*.783,skyColor*.802,water);
			reflectivity=mix(.182,.801,water);
			NORMAL=normalize(NORMAL+vec3(ripple,sin(q.y*3.+beat*.482)*.05,.0));
		} else if(climate.x<1.5) {
			color=mix(vec3(.021,.047,.009),vec3(.126,.195,.027),wide*.69+far*.28);
		} else {
			color=mix(vec3(.172,.107,.025),vec3(.427,.251,.043),wide*.632+far*.35);
		}
	} else if(warmth<1.5){
		color=mix(vec3(.032,.059,.014),vec3(.135,.173,.041),wide);
		if(climate.x>1.5)color=mix(vec3(.071,.051,.016),vec3(.239,.17,.041),wide);
	} else if(warmth<2.5){
		color=mix(vec3(.051,.065,.024),vec3(.142,.152,.059),wide);
		if(climate.x>1.5)color=mix(vec3(.116,.073,.021),vec3(.233,.159,.037),wide);
		grain=1.;
	} else {
		float rut=cos(UV.x*11.21-5.605+sin(r.y*.514)*.143)*.5+.5;
		grain=.926+.738*noise-.271*pow(1.-rut,3.);
		color=mix(vec3(.182,.142,.098),vec3(.288,.232,.161),wide);
	}
	vec3 relief=earth_n;
	vec3 dust=clamp(base*4.291,.255,1.55);
	color*=grain*(1.-.31*moisture);
	if(winter>.5)color=mix(color,vec3(.168,.145,.093)*grain,.74);
	if(warmth>1.5 && warmth<2.5) {
		// The wheel ruts run in pairs between the orchard rows. At the
		// gate one pair curves over to the main path beyond the field.
		float dx=(UV.x-.5)*107.;
		float lane=.5*9.3-abs(mod(UV.y*88.-6.48+sin(dx*.156)*.193+9.3,9.3)-4.65);
		float rut=1.-smoothstep(.084,.34,abs(lane-3.949)+.17*(mass.x-.5));
		float dry=smoothstep(.32,.812,mass.b)*.29;
		float soil=clamp(.081+.796*rut+dry+.103*bank,0.,1.);
		color=pasture(r,mass,climate.x,soil,moisture,relief);
		color*=mix(vec3(.893,1.026,.949),vec3(.773,.812,.762),rut);
		relief.xy*=.79;
	} else if(warmth<.5) {
		vec3 earth=mix(base*vec3(.74,.862,.783),vec3(.039,.028,.018),wide*.41);
		float last=dust.x*.45+.12*noise;
		if(climate.x<.5) {
			float film=.19+.723*reflectivity;
			color=mix(earth,color,clamp(film+.258*far,.0,1.));
			relief.xy*=.874-film;
		} else {
			float edge=clamp(.427*bank+last*.46+.747*(1.-far),.06,.949);
			color=mix(color*grain,earth,edge);
			relief.xy*=.737;
		}
	} else if(warmth>.5 && warmth<1.5) {
		vec3 turf=pasture(r,mass,climate.x,.332,moisture,relief);
		color=mix(turf,color,.213);
	} else if(warmth>2.5 && warmth<3.5) {
		color=mix(base*vec3(1.018,1.083,1.11),color*dust,.261);
		color*=(1.-.321*moisture);
	} else if(reflectivity<.15) {
		color=mix(color*(.54+.71*dust),base,.23);
		relief.xy*=.67;
	} else {
		color*=mix(.86+.294*dust,vec3(1.),reflectivity);
		relief.xy*=.156;
	}
	vec3 snow_relief;
	vec3 powder=snow_bed(r,mass,snow_relief);
	color=mix(color,powder,ice);
	relief=mix(relief,snow_relief,ice);
	NORMAL=bed_normal(NORMAL,relief.xy*.691,mat3(VIEW_MATRIX));
	ALBEDO=color;
	ROUGHNESS=mix(clamp(relief.b+.01,.421,.979),.164,clamp((reflectivity+moisture*.125)*(1.-ice),.0,1.));
	SPECULAR=clamp(reflectivity*(1.-ice)+moisture*.121,.171,.86);
}
