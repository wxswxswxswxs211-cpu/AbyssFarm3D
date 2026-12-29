shader_type spatial;
render_mode cull_disabled;
// One float per survey vertex, including the edge shared with the next tile.
// The shore, wakes and fish are shaded on one depth-writing surface.
uniform sampler2D bed_levels : repeat_disable, filter_nearest;
uniform vec3 grid; // spacing, samples per side, resident tile ring

float sounding(vec2 p) {
	vec2 ij=p/grid.x;
	float stride=grid.y-1.;
	vec2 tile=floor(ij/stride);
	vec2 local=clamp(ij-tile*stride,vec2(0.),vec2(stride-.0001));
	ivec2 addr=ivec2(mod(tile,vec2(grid.z))*grid.y+floor(local));
	float nw=texelFetch(bed_levels,addr,0).r;
	float ne=texelFetch(bed_levels,addr+ivec2(1,0),0).r;
	float sw=texelFetch(bed_levels,addr+ivec2(0,1),0).r;
	float se=texelFetch(bed_levels,addr+ivec2(1,1),0).r;
	vec2 q=fract(local);
	// Same NW-SE diagonal as coast_region's indexed triangles.
	return nw+(se-nw)*min(q.x,q.y)+(ne-nw)*max(q.x-q.y,0.)+(sw-nw)*max(q.y-q.x,0.)-.016;
}
// @field_blend
// @north_vault
uniform vec3 sky; // wind, daylight, ice
// Localised ripples, independent of the 100 m ocean mesh recenter.
uniform vec4 vehicle;
uniform vec2 wash;
uniform vec4 bather;
uniform vec4 school;
uniform vec4 subsurface[9];
uniform vec4 tails[9];
uniform vec4 dimple;
varying vec3 w;
float foam(float dist,float effort,float rough){
	float fringe=dist+(rough-.5)*.255;
	float lift=1.-smoothstep(.015,.156+.18*effort,abs(fringe));
	float pulse=.5+.5*cos(16.*fringe-TIME*4.1+1.6*rough);
	float crest=pow(pulse,5.)*(1.-smoothstep(.05,.74+effort,fringe))*smoothstep(.075,.34,fringe);
	return (lift*.73+crest*.68)*(.22+.77*effort)*smoothstep(.27,.77,rough);
}
void vertex(){
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.038*sin(at.x*.063+TIME*1.14)+.028*sin(at.z*.077+at.x*.041+TIME*.853);
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=w.xz;
	float wind=.63+.61*sky.x;
	float clock=TIME*wind*(1.-.53*sky.z);
	bool river=UV2.x>0.0;
	float flow=river ? UV2.y : 0.;
	vec2 passing=p;
	if(river)passing.y-=clock*.954;
	vec2 q=passing*vec2(.683,.24)/wavelet_metres+clock*vec2(.037,.009);
	vec2 v=passing.yx*vec2(.335,.691)/wavelet_metres+clock*vec2(.015,-.053);
	vec3 primary=texture(wavelet_map,q).rgb;
	vec3 ripple=texture(wavelet_map,v).rgb;
	vec3 shape=texture(wavelet_nr,q).rgb;
	vec3 secondary=texture(wavelet_nr,v).rgb;
	float a=primary.r;
	float b=ripple.g;
	float c=land_map(p*.59+vec2(-clock*.104,clock*.021)).b;
	vec3 eddy=land_map(p*.017+vec2(.003*clock,.0));
	float swell=sin(1.32*p.x+.34*p.y+clock*1.74+a*1.91+eddy.g*9.7+primary.g*2.3);
	swell=swell*.49+sin(.38*p.x-.21*p.y+clock*1.191+eddy.b*7.45)*.267;
	vec2 rise=((shape.xy*2.-1.)*vec2(.84,.468)+(secondary.yx*2.-1.)*vec2(.59,.33)
			+vec2(.11,.046)*swell)*wind;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(rise.x,0.,rise.y));
	float rim=pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),3.);
	float floor_y=river ? w.y+4.-UV2.x : sounding(p);
	float gap=max(.0,w.y-floor_y);
	float near_end=1.-smoothstep(21.,77.,distance(CAMERA_POSITION_WORLD,w));
	float shallows=1.-smoothstep(.0,3.8,gap+.24*(a-.24));
	vec3 water=mix(vec3(.016,.051,.063),vec3(.049,.119,.118),.55*a+.45*b);
	water=mix(water,vec3(.088,.178,.153)*(.717+.488*b),shallows*.81);
	water=mix(water,vec3(.096,.15,.169),rim*.44);
	float cap=smoothstep(.51,.882,.65*primary.b+.35*ripple.b);
	float break_at=gap+.17*(a-.51)+.083*(c-.5)-.08*swell-.075*(eddy.r-.5);
	break_at+=.048*cos(clock*1.35+eddy.b*7.);
	float lip=1.-smoothstep(.0,.138,break_at);
	float crest=(1.-smoothstep(.0,.063,abs(break_at-.231)))*smoothstep(.312,.808,b);
	float frosted=clamp(lip*(.13+.52*primary.g+.171*c)+crest*.38+cap*(.121+.42*sky.x),.0,.89);
	frosted*=.64+.36*near_end;
	if(river){
		float frozen=sky.z*(1.-smoothstep(.1,1.,flow))*(1.-smoothstep(.06,1.24,gap));
		float rapids=smoothstep(.371,.86,.53*primary.b+.31*eddy.b+.24*c+.16*swell);
		water=mix(water,vec3(.031,.101,.098)*(.73+.083*eddy.r+.44*b),.41);
		water=mix(water,vec3(.14,.251,.232)*(.56+.32*c+.24*eddy.g),.38*shallows);
		frosted=clamp(frosted+.67*frozen+flow*rapids*.76,.0,1.);
		float fan=length((p-vec2(-2900.,-3935.))*vec2(.74,1.29));
		float rings=.5+.5*sin(fan*1.46-clock*5.08+eddy.b*9.7+a*4.);
		float boil=1.-smoothstep(7.,33.,fan+4.*eddy.b+1.9*b);
		frosted=max(frosted,boil*(.486+.192*rings+.25*rapids));
	}
	ALBEDO=mix(water,vec3(.491,.604,.573),frosted);
	float froth=0.;
	float glint_coverage=0.;
	if(wash.x>0. && distance(p,vehicle.xy)<5.){
		vec2 v=p-vehicle.xy;
		vec2 heading=vehicle.zw;
		vec2 q=abs(vec2(dot(v,vec2(-heading.y,heading.x)),dot(v,heading)))-vec2(.649,wash.x-.19);
		float nearHull=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.224;
		froth=foam(nearHull,wash.y,.54*c+.29*b+.17*a);
	}
	if(bather.z>0. && distance(p,bather.xy)<2.3){
		vec2 contact=(p-bather.xy)*vec2(1.028,.915);
		float stroke=sin(dot(contact,vec2(3.29,-.745))+TIME*3.1);
		froth=max(froth,foam(length(contact)-bather.z+.081*stroke,bather.w,.38*a+.62*c)*(.54+stroke*.25));
	}
	vec3 silt=vec3(.159,.139,.093)*(.74+.53*c);
	ALBEDO=mix(ALBEDO,silt,(1.-smoothstep(.0,.729,gap))*.52*(1.-max(frosted,froth)));
	ROUGHNESS=.163+.139*b+.33*max(froth,frosted);
	SPECULAR=.512;
	if(!river && gap<.34){
		vec4 skim=wash_band(p,floor_y+18.,TIME);
		ALBEDO=mix(ALBEDO,skim.rgb,skim.a);
		ROUGHNESS=mix(ROUGHNESS,.441,skim.a);
		NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*vec3(.0,1.,.0),skim.a));
		SPECULAR=mix(SPECULAR,.242,skim.a);
	}
	// A surface projection avoids full-screen refraction and works through
	// the same opaque colour pass. Position and fork phase come from the
	// actual wet mesh. A tiny ripple displacement breaks the hard edge.
	vec2 pix=vec2(length(dFdx(p)),length(dFdy(p)));
	float blur=min(.081,max(.004,.41*(pix.x+pix.y)));
	if(school.z>.0 && school.w>.0 && gap>.04 && distance(p,school.xy)<13.){
		float over=.0;
		float flash=.0;
		for(int i=0;i<9;i++){
			if(float(i)>=school.z)break;
			vec4 swimmer=subsurface[i];
			vec2 near_fish=p-swimmer.xy;
			if(dot(near_fish,near_fish)>.29)continue;
			vec2 f=swimmer.zw;
			vec4 tail=tails[i];
			float depth=tail.y;
			near_fish+=clamp(depth,0.,.6)*(.41*rise+.037*vec2(c-.47,b-.5));
			float along=.5-dot(near_fish,f)/tail.x;
			float across=dot(near_fish,vec2(-f.y,f.x));
			across+=tail.x*(.115*tail.z*smoothstep(.51,1.,along));
			float u=clamp(along,.0,1.);
			float width=sqrt(max(.0,1.-pow(abs((u-.392)*1.784),2.)))*.107;
			width*=smoothstep(.0,.111,u)*(1.-smoothstep(.53,.96,u));
			width+=.033*smoothstep(.69,.817,u)+.058*smoothstep(.881,.973,u);
			width+=.057*(1.-smoothstep(.0,.087,abs(u-.357)));
			float dist=max(abs(across)-width*tail.x,tail.x*max(-along,along-1.));
			float edge=1.-smoothstep(-blur,blur,dist);
			float deep=smoothstep(-.26,.03,depth)*(1.-smoothstep(.12,.86,depth));
			float under=edge*deep;
			over=max(over,under);
			flash=max(flash,under*smoothstep(.684,.96,tail.w)*smoothstep(.14,.32,along)
					*(1.-smoothstep(.391,.631,along))*smoothstep(-.007,.034,across));
		}
		float visible=school.w*(1.-.71*frosted)*(1.-.44*rim);
		glint_coverage=over*visible*.61;
		ALBEDO=mix(ALBEDO,vec3(.018,.042,.041),.94*over*visible);
		ALBEDO+=vec3(.21,.24,.23)*flash*visible;
		SPECULAR*=1.-over*.54*visible;
	}
	if(dimple.w>.0 && distance(p,dimple.xy)<1.7){
		float t=dimple.z;
		vec2 delta=(p-dimple.xy)*vec2(.91,1.);
		float r=length(delta)+.071*(b-.47)+.026*(a-.5);
		float lip=r-(.06+.86*t);
		float ridges=exp(-33.*abs(lip))+.43*exp(-40.*abs(lip+.139+.066*c));
		float burst=exp(-5.4*r-3.6*t)*1.81;
		float specks=.5+.5*sin(48.*delta.y+22.*c)*cos(51.*delta.x-21.*a);
		float mask=smoothstep(.174,.759,.36*a+.44*b+.43*specks);
		froth=max(froth,min(.83,(burst*mask+ridges*mask*.43)*(1.-smoothstep(.137,1.24,t))));
		NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(delta.x,.93,delta.y)),
				clamp(ridges,0.,1.)*.72*(1.-smoothstep(.28,1.49,t))));
		SPECULAR+=.11*ridges;
	}
	ALBEDO=mix(ALBEDO,vec3(.61,.72,.69),froth);
	// Reflect the painted sky on moving facets. The froth, foam and thin
	// wet strip at the sand suppress that component of the reflection.
	vec3 sight=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	sight.y=max(.0,sight.y);
	vec3 light=northern_air(normalize(sight),true);
	float clear=(1.-max(froth,frosted))*smoothstep(.033,.418,gap);
	// Do not add the environment probe a second time on top of this
	// directional reflection. The sun glint still uses the light BRDF.
	RADIANCE=vec4(vec3(.006,.018,.026),1.);
	EMISSION=light*(.027+.231*rim)*clear*(1.-glint_coverage);
}
