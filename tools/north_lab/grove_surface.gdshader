shader_type spatial;
render_mode cull_disabled;
// Pine, birch, exposed gneiss. Sample in metres to keep bark scale
// independent of the seed's trunk width and the authored rock size.
uniform int grain;
uniform int cavern = 0;
uniform vec4 climate;
uniform float air;
uniform sampler2D summer_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world_pos;
varying vec3 axis;
varying float salt;
varying float root;
varying float thin;
varying float frost;

// tree habit
void vertex() {
	vec3 origin=MODEL_MATRIX[3].xyz;
	if(grain!=2 && UV2.y>.99){
		float seed=sin(dot(origin.xz,vec2(.189,.753)));
		if(bud_radius>.0) {
			VERTEX=approach(VERTEX,CUSTOM0.xyz,distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,origin));
			if(UV2.x>.5 && UV2.x<1.5)VERTEX=fir_habit(VERTEX,origin,length(MODEL_MATRIX[1].xyz));
		}
		if(UV2.x>1.5)VERTEX=hazel_habit(VERTEX,origin,seed,climate.w,TIME);
		else VERTEX=tree_habit(VERTEX,origin,seed,grain==0);
	}
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	salt=sin(dot(origin.xz,vec2(.1346,.6683)));
	root=VERTEX.y;
	thin=1.-smoothstep(.031,.107,UV.x*length(MODEL_MATRIX[1].xyz));
	float line=365.+clamp(air,-15.,27.)*2.1;
	frost=max(smoothstep(.001,.123,climate.y),smoothstep(line-55.,line+32.,origin.y+salt*12.));
}

void fragment() {
	vec3 n=normalize(axis);
	float damp=climate.z*(1.-frost);
	vec3 weights=pow(abs(n),vec3(4.));
	weights/=max(.001,weights.x+weights.y+weights.z);
	vec3 p=world_pos;
	p+=vec3(.097,.351,.213)*salt;
	p*=grain==2 ? vec3(.617) : (grain==1 ? vec3(.921,.794,.921) : vec3(.704,.533,.704));
	vec3 c=texture(summer_tex,p.zy).rgb*weights.x + texture(summer_tex,p.xz).rgb*weights.y + texture(summer_tex,p.xy).rgb*weights.z;
	vec3 r=texture(relief,p.zy).rgb;
	vec3 slope=vec3(0.,r.g-.5,r.r-.5)*weights.x;
	float rough=r.b*weights.x;
	r=texture(relief,p.xz).rgb;
	slope+=vec3(r.r-.5,0.,r.g-.5)*weights.y;
	rough+=r.b*weights.y;
	r=texture(relief,p.xy).rgb;
	slope+=vec3(r.r-.5,r.g-.5,0.)*weights.z;
	rough+=r.b*weights.z;
	float moss=smoothstep(.35,.9,sin(.75*p.x+1.4*p.z)+sin(3.8*p.y+salt)*.16);
	float up=max(0.,n.y);
	if(grain==2) {
		// Fold broad bands of quartz through the overhangs. Make the
		// strike continuous across the faces of neighbouring stones.
		vec2 fault=vec2(p.x*.643-p.z*.782,p.y+.14*p.z+.212*p.x);
		vec3 fold=texture(summer_tex,fault*.027).rgb;
		float vein=texture(summer_tex,p.xz*.0741+p.y*vec2(.017,.09)+fold.rg*.67).r;
		float grit=smoothstep(.067,.213,vein);
		float rupture=sin(fault.x*.339+fold.r*18.35+vein*8.4);
		float ledge=sin(fault.y*1.61+rupture+fold.g*25.37+vein*11.62);
		float stripe=smoothstep(.74,.975,ledge)*smoothstep(.38,.93,rupture);
		c=mix(c,fold*vec3(.79,.91,1.03),.38);
		c=mix(c,c*vec3(1.21,1.16,1.072),stripe*.61);
		c*=.699+.275*grit+.047*ledge+.093*salt+.108*rupture;
		c*=mix(.537,1.,smoothstep(-.71,.04,n.y));
		c=mix(c,c*vec3(.71,.893,.51),moss*smoothstep(.01,.73,n.y));
	} else {
		float base=1.-smoothstep(.036,.164+.026*salt,root);
		float dip=grain==1?smoothstep(.295,.692,root):0.;
		float scales=grain==1 ? smoothstep(.146,.564,c.r)*base : .0;
		// Papery silver bark darkens on the upper limbs. Lichen
		// and damp fluting are strongest near the root collar.
		c*=1.-base*.37-dip*.58;
		c*=mix(.973,1.083,salt*.5+.5);
		c-=c*scales*vec3(.16,.132,.084);
		c=mix(c,c*vec3(.56,.81,.51),moss*base);
		if(grain==1){
			c=mix(c,vec3(.049,.037,.026),dip*.54);
			c=mix(c,vec3(.056,.044,.032)*(.42+c),thin*.813);
		}
		if(bud_radius>.0 && grain==0)c*=.784+.158*root;
	}
	float cap=frost*smoothstep(.2,.81,up+.071*salt+slope.y*.94);
	if(cavern>0){
		float shelter=clamp(COLOR.r,0.,1.);
		vec3 wash=texture(summer_tex,p.xz*.129+p.y*.061).rgb;
		float ore=sin(p.y*7.4+p.z*.43+wash.b*19.+c.b*21.+sin(p.x*.94)*.87);
		float vein=smoothstep(.75,.99,ore)*smoothstep(.087,.214,wash.r);
		vec3 mineral=cavern==1 ? vec3(.171,.077,.036) : vec3(.123,.197,.211);
		c=mix(c,mineral,vein*.62*shelter);
		c*=mix(vec3(1.),vec3(.39,.417,.436),shelter);
		rough=mix(rough,.532+.214*wash.r,shelter);
		SPECULAR=.5-.21*shelter;
		cap*=1.-smoothstep(.0,.42,shelter);
	}
	c=mix(c,vec3(.632,.665,.673)+c*.17,cap);
	NORMAL=normalize((VIEW_MATRIX*vec4(n+slope*(1.05-.74*cap),0.)).xyz);
	ALBEDO=c*(1.-.39*damp);
	ROUGHNESS=clamp(rough*(1.-.43*damp)+cap*.093,.37,.99);
}
