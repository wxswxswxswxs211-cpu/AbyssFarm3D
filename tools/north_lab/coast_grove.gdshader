shader_type spatial;
render_mode cull_disabled;

// Needle fans, birch sprays, alder and grass blades. R carries natural
// tonal variation, G is the woody skeleton and B the deciduous cover.
uniform int family;
uniform sampler2D mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 climate;
uniform float air;
uniform float growth;
varying flat float bud;

uniform sampler2D lamina : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 shoot;
varying vec3 lateral;
varying float upturn;
varying float seed;
varying float frost;
varying float far_m;
varying float reach;
varying float lift;
varying float blade;
varying float aspect;
varying vec2 card;
varying vec3 canopy;
// tree habit

void vertex() {
	vec3 pos=MODEL_MATRIX[3].xyz;
	seed=sin(dot(pos.xz,vec2(.189,.753)));
	float line=365.+clamp(air,-15.,27.)*2.1;
	frost=max(smoothstep(.001,.123,climate.y),smoothstep(line-55.,line+32.,pos.y+seed*12.));
	far_m=distance(CAMERA_POSITION_WORLD,pos);
	aspect=pos.y;
	reach=UV.x;
	lift=UV2.x;
	card=UV;
	bud=fract(dot(UV2,vec2(93.11,38.141))+.18*seed);
	canopy=vec3(.075,1.,.06);
	blade=clamp(VERTEX.y*1.8,0.,1.);
	float phase=dot(pos.xz,vec2(.63,.21))+VERTEX.y*3.7;
	float wind=sin(TIME*1.38-phase)+.31*sin(TIME*3.19-2.3*phase);
	float gust=wind*(.36+climate.w);
	if (family==3) {
		VERTEX.xz+=gust*VERTEX.y*VERTEX.y*vec2(.23,.064);
		VERTEX*=max(0.,1.-frost*.97)*(1.-smoothstep(34.,65.,far_m));
	} else {
		// Stable atlas choice per spray. Keep the first tip exactly on
		// the same trunk in winter, when any gap would be conspicuous.
		shoot=normalize(MODEL_NORMAL_MATRIX*TANGENT);
		lateral=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
		upturn=clamp(dot(MODEL_NORMAL_MATRIX*NORMAL,vec3(.0,1.,.0))/max(.0001,length(MODEL_NORMAL_MATRIX*NORMAL)),-1.,1.);
		float variant=floor(4.*fract(dot(UV2,vec2(17.91,6.53))+.376*seed));
		card=(vec2(mod(variant,2.),floor(variant*.5))+mix(vec2(.003,.001),vec2(.998),UV))*.5;
		if(bud_radius>.0)VERTEX=approach(VERTEX,CUSTOM0.xyz,distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,pos));
		if(family==0)VERTEX=fir_habit(VERTEX,pos,length(MODEL_MATRIX[1].xyz));
		vec3 local=vec3(VERTEX.x,.14+.119*lift+.14*(VERTEX.y-.47),VERTEX.z);
		canopy=normalize(MODEL_NORMAL_MATRIX*local);
		if(family<2)VERTEX=tree_habit(VERTEX,pos,seed,family==0);
		else VERTEX=hazel_habit(VERTEX,pos,seed,climate.w,TIME);
		float stiffness=family==0 ? .0029 : (family==1 ? .0049 : .006);
		float motion=stiffness*gust*reach*reach;
		VERTEX.xz+=motion*vec2(.714,.387);
		VERTEX.y-=motion*.43+frost*reach*(family==0?.011:.003);
	}
}

void fragment() {
	int season=int(climate.x);
	vec3 c;
	float damp=climate.z*(1.-frost);
	float cut=.427-.273*smoothstep(15.,129.,far_m);
	float density=1.;
	float transmission=.0;
	float sheen=.0;
	vec3 lighting_normal=canopy;
	if(family==3) {
		vec3 tip=season==0 ? vec3(.31,.36,.093) : vec3(.203,.25,.075);
		if(season>1)tip=vec3(.44,.253,.104);
		c=mix(vec3(.041,.053,.017),tip,blade);
	} else {
		vec3 field=texture(mask,card).rgb;
		float lum=clamp((field.r-.121)*1.37-.051*reach,.0,.96);
		float sun=.13+lift*.614+.328*reach;
		vec3 twig=vec3(.067,.045,.025)*(.59+sun*.83);
		bool pine=family==0;
		// The same tree keeps the same branch order across a save.
		// Upper shoots turn first, shaded branches keep green longer.
		float age=clamp(growth+.089*seed+(lift-.71)*.096,.0,1.);
		float colour=smoothstep(.074,.762,age+.105*bud);
		float leaf_out=season==0?smoothstep(.0,.558,age):1.;
		if(season==2)leaf_out=1.-smoothstep(.61,.994,age);
		bool bare=!pine && (season==3 || aspect>355. || bud>leaf_out);
		density=bare?field.g:max(field.g,field.b);
		float tip=smoothstep(.17,.97,reach);
		if (bare) {
			// Increase the apparent width of distant leafless twigs while
			// keeping clear holes between branches.
			cut=mix(.206,.053,smoothstep(9.,126.,far_m));
			c=twig*.649+vec3(.016,.019,.021)*frost;
		} else {
			vec3 lo=vec3(.012,.026,.006);
			vec3 hi=mix(vec3(.131,.205,.049),vec3(.233,.281,.084),.5+.5*seed);
			if(pine) {
				lo=vec3(.013,.026,.011);
				hi=mix(vec3(.148,.208,.077),vec3(.089,.162,.081),seed*.5+.5);
			} else if(season==0) {
				lo=vec3(.019,.041,.009);
				hi=vec3(.274,.367,.083);
			} else if(season==2) {
				vec3 green=hi;
				lo=mix(lo,vec3(.042,.021,.006),colour);
				float turn=smoothstep(-.94,.91,seed+(lift-.56)*.83);
				hi=mix(green,mix(vec3(.596,.357,.065),vec3(.476,.147,.028),turn),colour);
				lo=mix(lo,vec3(.033,.059,.013),max(.0,-.51-seed)*1.57);
			}
			vec3 leaf=mix(lo,hi,clamp((lum*1.23+.096*tip)*sun,.03,.98));
			c=mix(leaf,twig,field.g*(1.-.91*field.b));
			c*=.937+.114*lift;
			float powder=smoothstep(.207,.67,lum+.204*lift-.108*reach);
			c=mix(c,vec3(.603,.639,.669)*(.71+.28*lift),frost*powder);
		}
		// Normal plate tilts the light across individual folded leaves.
		// Return to the broad crown normal at the tree line.
		if (!bare && far_m<79.) {
			vec2 slopes=texture(lamina,card).rg*2.-1.;
			vec3 rib=shoot*slopes.x+lateral*slopes.y;
			float detail=(1.-smoothstep(41.,79.,far_m))*field.b;
			float angle=mix(.57,.97,abs(upturn));
			lighting_normal+=rib*(pine?.746:1.14)*angle*detail;
			c*=1.+detail*.285*slopes.y;
			c*=mix(vec3(1.),vec3(1.135,1.058,.944),field.r*field.r*detail);
			float dew=clamp(.54+.288*field.r,.0,1.);
			sheen=detail*(.156-.062*dew);
		}
		if(!bare)transmission=(pine?.124:.253)*field.b*(1.-frost*.69);
	}
	c*=(1.+.101*seed)*(1.-.26*damp);
	ALBEDO=c;
	// Keep the same illumination when seen from either side.
	NORMAL=normalize((VIEW_MATRIX*vec4(lighting_normal,0.)).xyz);
	ALPHA=density;
	ALPHA_SCISSOR_THRESHOLD=cut;
	BACKLIGHT=c*transmission;
	ROUGHNESS=.942-.257*damp-sheen;
	SPECULAR=.232+.178*damp;
}
