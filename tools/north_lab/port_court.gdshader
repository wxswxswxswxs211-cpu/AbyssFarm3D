shader_type spatial;
render_mode cull_disabled;
// @field_blend
uniform sampler2D plan : repeat_disable, filter_nearest;
uniform sampler2D slab : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 weather;
uniform int season;
uniform vec2 back_streets=vec2(-73.,73.);
varying vec2 metre;
varying float street_z;

void vertex(){
	street_z=VERTEX.z;
	metre=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

float seam(vec2 p,float width) {
	vec2 edge=abs(fract(p+.5)-.5);
	vec2 aa=max(fwidth(p),vec2(.0001));
	vec2 line=(1.-smoothstep(vec2(.0),vec2(width)+.56*aa,edge))*min(vec2(1.),vec2(width*2.)/aa);
	return max(line.x,line.y);
}

void fragment(){
	// Masks hold two samples per metre. A verge takes its colour from the
	// neighbouring half-metres without softening the edge of the paving.
	vec2 p=metre;
	float kind=texture(plan,UV).r;
	vec2 texel=1./vec2(textureSize(plan,0));
	float near_x=texture(plan,UV+vec2(texel.x,0.)).r+texture(plan,UV-vec2(texel.x,0.)).r;
	float near_y=texture(plan,UV+vec2(0.,texel.y)).r+texture(plan,UV-vec2(0.,texel.y)).r;
	float lip=clamp((near_x+near_y)*.98,0.,1.);
	float seam_d=min(abs(fract(p.x*2.)-.5),abs(fract(p.y*2.)-.5));
	float grit=land_map(p*.638).b;
	vec3 mass=land_map(p*.0691);
	vec3 lawn_n,stone_n,snow_n;
	vec3 lawn=pasture(p,mass,float(season),lip*(.44+.19*grit),weather.x,lawn_n);
	vec3 rocks=sample_bed(slab,slab_nr,p,6.74,mass.r,stone_n);
	vec2 spaced=p/(kind>.88?vec2(1.,1.25):vec2(1.5,1.5));
	float joint=seam(spaced,.013);
	float shift=sin(dot(floor(spaced),vec2(3.19,.725)))*.052;
	float damp=weather.x*(.86+.27*mass.x);
	vec3 curb=vec3(.213,.209,.187)*(.346+.93*rocks+.121*mass.z+shift-.392*joint);
	float soil=1.-smoothstep(.38,.64,mass.r*.65+grit*.35);
	curb*=1.-.115*soil-.083*joint*soil;
	lawn*=1.-.119*lip*(1.-seam_d);
	vec3 lane=vec3(.14,.128,.115)*(.725+.487*rocks);
	float rut=1.-smoothstep(.071,.391,abs(min(abs(street_z-back_streets.x),abs(street_z-back_streets.y))-.89+.16*(mass.x-.5)));
	vec3 path=kind>.65?curb:lane*(1.-.225*rut);
	stone_n.b=clamp(stone_n.b-.204*damp+.076*joint,.378,.97);
	vec3 base=kind>.35?path*(1.-.271*damp):lawn;
	vec3 relief=kind>.35?stone_n:lawn_n;
	float tread=passage(p,step(.35,kind),step(.35,kind)*(1.-step(.65,kind)),weather.x,float(season),base,relief);
	vec3 snow=snow_bed(p,mass,snow_n);
	// Same snow onset as the level survey immediately outside each lot.
	float snow_depth=clamp(weather.y*6.,0.,1.);
	float cover=snow_depth>.0?smoothstep(.029,.68,snow_depth+.275*(mass.r-.63)+.118*(grit-.5)):0.;
	// Footpaths show the darker, trodden snow. Wheels mark the service lane.
	cover*=1.-tread;
	cover*=kind>.65?.673-.124*joint:kind>.35?.845-.425*rut:1.;
	relief=mix(relief,snow_n,cover);
	ALBEDO=mix(base,snow,cover);
	ROUGHNESS=relief.b;
	NORMAL=bed_normal(NORMAL,relief.xy,mat3(VIEW_MATRIX));
}
