shader_type spatial;
render_mode cull_disabled;
// RGBA carries leaf value, bare twigs, canopy and blossom value.
// Forest and orchard share the same spring/summer/autumn/winter clock.
uniform vec4 climate;
uniform float growth;
varying flat float bud;
uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lamina : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 shoot;
varying vec3 lateral;
varying float upturn;
varying vec2 stamp;
varying float d;
varying float warmth;
varying float light;
varying vec3 axis;

void vertex() {
	vec3 where=MODEL_MATRIX[3].xyz;
	d=distance(CAMERA_POSITION_WORLD,where);
	warmth=.5+.5*sin(dot(where.zx,vec2(.363,.619)));
	float h=clamp((VERTEX.y-1.1)*.37,.0,1.);
	float tone=UV2.x;
	bud=fract(dot(UV2,vec2(93.11,38.141))+.18*warmth);
	shoot=normalize(MODEL_NORMAL_MATRIX*TANGENT);
	lateral=normalize(MODEL_NORMAL_MATRIX*BINORMAL);
	upturn=clamp(dot(MODEL_NORMAL_MATRIX*NORMAL,vec3(.0,1.,.0))/max(.0001,length(MODEL_NORMAL_MATRIX*NORMAL)),-1.,1.);
	float variant=floor(fract(dot(UV2,vec2(16.37,7.87))+warmth*.531)*4.);
	stamp=(vec2(mod(variant,2.),floor(variant*.5))+mix(vec2(.003),vec2(.997),UV))*.5;
	light=(.283+.376*h+.228*tone+.156*UV.x);
	float q=dot(where.xz,vec2(.63,.21))+VERTEX.y*.91;
	float wind=sin(1.38*TIME-q)+.31*sin(3.19*TIME-2.3*q);
	float tip=UV.x*UV.x;
	float sway=wind*(.39+climate.w)*.034*tip;
	axis=normalize(MODEL_NORMAL_MATRIX*vec3(VERTEX.x*.363,.786+h*.51,VERTEX.z*.363));
	VERTEX.xz+=vec2(.749,.391)*sway;
	VERTEX.y-=.216*sway;
}

void fragment() {
	vec4 px=texture(sheet,stamp);
	float wet=climate.z;
	bool spring=climate.x<.5;
	float age=clamp(growth+.105*(warmth-.5),.0,1.);
	bool winter=climate.x>2.5 || (spring && bud>smoothstep(.0,.419,age)) || (climate.x==2. && bud<.991*smoothstep(.678,1.,age));
	float fade=smoothstep(23.,135.,d);
	float cut=mix(.448,.186,fade);
	float density=max(px.g,px.b);
	vec3 wood=vec3(.114,.073,.043)*(.41+light*.631);
	vec3 ink=wood;
	if(winter){
		float snow=smoothstep(.012,.18,climate.y);
		density=px.g;
		cut=mix(.185,.059,fade);
		ink=mix(wood,vec3(.427,.462,.491),snow*light*.686);
	}else{
		vec3 shade=vec3(.017,.033,.007);
		vec3 leaf=vec3(.149,.224,.054);
		if(spring){
			leaf=mix(vec3(.297,.376,.105),vec3(.46,.484,.149),warmth);
			shade=vec3(.048,.078,.021);
		}else if(climate.x>1.5){
			leaf=mix(leaf,mix(vec3(.621,.418,.099),vec3(.496,.162,.032),warmth),smoothstep(.057,.711,age));
			shade=vec3(.123,.055,.016);
		}
		float value=clamp((px.r-.061)*1.19,.013,.984);
		ink=mix(mix(shade,leaf,value)*light,wood,px.g*(1.-px.b*.814));
		if(spring){
			px.a*=smoothstep(.014,.33,age)*(1.-smoothstep(.723,.982,age));
			vec3 petal=mix(vec3(1.,.945,.763),vec3(.993,.661,.647),warmth);
			petal=mix(vec3(.589,.319,.136),petal,smoothstep(.38,.86,px.a));
			density=max(density,px.a*1.32);
			ink=mix(ink,petal*(.37+.784*light),smoothstep(.082,.45,px.a));
		}
	}
	vec3 n=axis;
	if(!winter && d<64.){
		vec2 ribs=texture(lamina,stamp).rg*2.-1.;
		n+=(shoot*ribs.x+lateral*ribs.y)*mix(.69,1.24,abs(upturn))*px.b*(1.-smoothstep(36.,64.,d));
	}
	BACKLIGHT=ink*.236*px.b*(winter?.0:1.);
	SPECULAR=.211+.109*wet;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,.0)).xyz);
	ROUGHNESS=.94-.247*wet;
	ALPHA=clamp(density,.0,1.);
	ALPHA_SCISSOR_THRESHOLD=cut;
	ALBEDO=ink*(1.-.26*wet);
}
