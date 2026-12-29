shader_type sky;
// The sky and the sea use the same view direction, season, solar arc and
// three layers of vapour. This library is composed into both passes.
uniform sampler2D cloudbank : repeat_enable, filter_linear_mipmap;
uniform vec3 horizon : source_color;
uniform vec3 ceiling : source_color;
uniform vec3 solar;
uniform float daylight;
uniform float twilight;
uniform float cover;
uniform float drift;
uniform float mist;
uniform vec2 bank_from=vec2(0.);

vec3 clear_dome(float y) {
	float zenith=smoothstep(.004,.68,y);
	// A bright low horizon, deeper zenith and cooler open shadow.
	float noon=daylight*(1.-twilight);
	vec3 dome=mix(horizon,ceiling,pow(zenith,.37));
	return dome*mix(.369,1.32,daylight)*mix(vec3(1.),vec3(.89,1.045,1.235),zenith*noon*(1.-cover));
}

vec3 northern_air(vec3 sight, bool sea_view) {
	float y=max(sight.y,0.);
	float facing=clamp(dot(sight,solar),-1.,1.);
	float to_sun=max(0.,facing);
	float glow=pow(to_sun,5.);
	float bronze=twilight*(.163+.837*glow);
	float pale=smoothstep(.01,.38,y);
	float swell=.105+.113*cover;
	vec2 at=sight.xz/(swell+y);
	// The annual wrap is an integral number of turns on every sheet.
	vec2 wind=vec2(38.,10.)*drift;
	// The array of cloud shapes advances in whole turns per calendar year.
	// The snaking shore, the sea reflection and the ground reference it in metres.
	vec2 low=vec2(.176,.147)*(at+bank_from/541.)-wind;
	vec2 middle=(at+bank_from/809.)*vec2(.117,.092)-vec2(21.,6.)*drift;
	vec2 upper=mat2(vec2(.785,.619),vec2(-.619,.785))*sight.xz*vec2(.207,.286)/(.392+y)-vec2(9.,3.)*drift+bank_from/15830.;
	// Limit the level of detail near the horizon so distant tufts cannot
	// turn into a line of moving sparkle between sky and terrain.
	float lod=.41+2.77*(1.-smoothstep(.015,.291,y))+(sea_view?1.47:0.);
	vec2 tear=textureLod(cloudbank,upper*2.0,lod*.78).rg;
	vec3 veil=textureLod(cloudbank,upper+(tear-.5)*.021,lod*.62).rgb;
	vec3 core=textureLod(cloudbank,middle,lod).rgb;
	vec3 ridge=textureLod(cloudbank,low,lod).rgb;
	vec2 towards=solar.xz*.021;
	vec3 lit=textureLod(cloudbank,middle+towards,lod+.42).rgb;
	// A second height field breaks the flat lower edge. Look toward
	// the sun along two paths to separate small curls from deep cloud.
	vec2 flow=(tear-.5)*.009;
	vec3 peak=textureLod(cloudbank,low*1.79+flow,lod+.47).rgb;
	vec3 bank=textureLod(cloudbank,middle+towards*2.71+flow,lod+.81).rgb;
	float grain=.708*core.r+.226*ridge.g+.066*core.g+.060*(peak.g-.5);
	float threshold=mix(.711,.215,cover);
	float cloud=smoothstep(threshold-.032,threshold+.086,grain);
	float above=smoothstep(.51,.755,veil.b)*smoothstep(.299,.664,veil.g)*(.119+.84*tear.g);
	float rain=smoothstep(.651,.99,cover);
	float shade_at=.611*lit.r+.113*lit.g+.276*bank.r;
	float shadow=.14+.86*smoothstep(threshold-.083,threshold+.226,shade_at);
	float silver=clamp(.49+(lit.r-core.r)*2.35+.38*(peak.g-.5),.0,1.);
	float thickness=smoothstep(threshold-.049,threshold+.359,grain);
	float rim=(1.-thickness)*(.239+.761*silver);
	// Low marine cloud and high filaments scatter different amounts of
	// warm light. The side opposite sunset holds the cool indigo.
	vec3 tint=mix(vec3(.963,.811,.586),vec3(1.,.295,.084),twilight);
	vec3 air_colour=clear_dome(y);
	float radial=1.-to_sun;
	float direct=.294*glow+1.79*exp2(-113.*radial)+5.84*exp2(-1543.*radial);
	float glare=(.159+.841*daylight)*(1.-.839*cover)*smoothstep(-.163,.019,solar.y);
	air_colour+=tint*direct*glare;
	air_colour+=vec3(.469,.642,.951)*(.073*pow(max(.0,-facing),59.))*(1.-daylight);
	air_colour+=vec3(1.,.267,.079)*bronze*(.48-.419*pale);
	vec3 strand=mix(vec3(.018,.029,.049),vec3(.89,1.01,1.197),daylight);
	strand=mix(strand,vec3(.52,.179,.135)+vec3(.736,.391,.192)*glow,twilight);
	air_colour=mix(air_colour,strand,above*(.062+.136*daylight));
	// Keep a narrow light source behind thin cloud. Avoid painting a second
	// specular disc on the sea, which already catches the directional light.
	if(!sea_view) {
		air_colour+=tint*28.*smoothstep(.999915,.999954,facing)*smoothstep(-.036,.018,solar.y);
		air_colour+=vec3(.476,.64,.863)*1.58*smoothstep(.999905,.999942,-facing)*(1.-daylight);
	}
	vec3 tops=vec3(1.52,1.581,1.616)*(.779+.287*ridge.g+.132*peak.r);
	vec3 hollows=vec3(.144,.202,.278)+vec3(.171,.225,.283)*(1.-rain);
	vec3 layer=mix(tops,hollows,clamp(.457*thickness+.398*shadow+.352*grain-.292*silver+.091*peak.b,.0,1.));
	layer+=vec3(.92,.841,.672)*(.221+1.63*glow)*rim;
	layer*=1.-.673*rain;
	vec3 night=mix(vec3(.007,.013,.024),vec3(.032,.044,.063),1.-thickness*.61-shadow*.33);
	layer=mix(night,layer,daylight);
	vec3 amber=mix(vec3(.067,.047,.088),vec3(.996,.228,.065),(.215+.77*glow)*(1.-.59*shadow));
	amber+=vec3(1.76,.883,.313)*rim*(.19+.81*glow);
	layer=mix(layer,amber,twilight);
	float heavy=smoothstep(.611,.913,cover);
	vec3 scud=mix(vec3(.011,.02,.034),vec3(.118,.156,.18),daylight)*(.611+.589*ridge.g);
	layer=mix(layer,scud,heavy*(.11+.595*smoothstep(.273,.766,ridge.r+.19*ridge.g)));
	float accent=smoothstep(.96,.9999,facing)*(1.-heavy);
	float opacity=cloud*mix(.86+.14*heavy,.581,accent);
	vec3 field=mix(air_colour,layer,opacity);
	// Haze is the same colour as the distance fog on geometry.
	float haze=1.-smoothstep(.002,.118,y);
	haze*=1.-smoothstep(.99883,.9999,facing)*(1.-cover);
	field=mix(field,horizon*mix(.39,1.368,daylight),haze);
	return mix(field,horizon*mix(.344,1.24,daylight),mist*.774);
}
