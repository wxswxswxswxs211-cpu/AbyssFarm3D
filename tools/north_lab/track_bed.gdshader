shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Shared by the whole line. The plate, sleeper and bed use actual local
// metres, so variation follows the direction of the track on bends.
uniform sampler2D chips : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibre : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D powder : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 weather;
uniform bool siding=false;
uniform bool platform=false;
varying vec3 place;
varying vec3 local;
varying float seed;
varying vec3 grain_dir;

float hash(vec2 p) {
	vec3 v=fract(p.xyx*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	vec3 p=VERTEX;
	float kind=UV2.x;
	seed=hash(MODEL_MATRIX[3].xz);
	float drift=seed-.5;
	if(kind>6.5){
		// Each chip moves as a rigid object, even where the grade changes.
		vec2 variation=vec2(hash(vec2(seed,UV2.y)*42.3),hash(vec2(UV2.y,seed)*31.7));
		p.x+=.089*(variation.x-.5);
		p.z+=.128*(variation.y-.5);
		p.y+=.009*(variation.x-.52);
	}
	if(kind<.5){
		vec2 axis=(MODEL_MATRIX*vec4(p.x,0.,0.,1.)).xz;
		float v=sin(dot(axis,vec2(1.3,.871)))+.59*sin(dot(axis,vec2(-1.67,2.03)));
		float edge=smoothstep(1.1,2.2,abs(p.z));
		p.z+=.16*edge*v;
		p.y+=.004*edge*v;
	} else if(kind<1.5){
		p.z+=drift*.108;
		p.x+=drift*(.012+p.z*.017);
	}
	// End tangents and crossfall are sampled on the same landscape as the
	// train wheels. A horizontal and a vertical correction meet at each end.
	float along=clamp(.5+p.x/.64,0.,1.);
	float skew=mix(INSTANCE_CUSTOM.x,INSTANCE_CUSTOM.y,along);
	float roll=mix(INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w,along);
	float dx=p.z*skew/max(.01,length(MODEL_MATRIX[0].xz));
	local=p;
	p.x+=dx;
	p.y+=p.z*roll-dx*MODEL_MATRIX[0].y;
	p.z*=sqrt(max(0.,1.-skew*skew));
	if(siding)p.y-=kind<.5?.005:.002;
	VERTEX=p;
	place=(MODEL_MATRIX*vec4(p,1.)).xyz;
	grain_dir=normalize(MODEL_MATRIX[0].xyz);
}

void fragment(){
	float kind=UV2.x;
	vec2 here=place.xz;
	float across=abs(local.z);
	float dst=length(VERTEX);
	float wet=clamp(weather.z*.94+weather.w*.17,0.,1.);
	float cloud=smoothstep(.002,.158,weather.y);
	float d=abs(across-.76);
	float lid=clamp((INV_VIEW_MATRIX*vec4(NORMAL,0.)).y,0.,1.);
	float sleeper=1.-smoothstep(.075,.246,abs(local.x));
	float strip=1.-smoothstep(.087,.214,d);
	float dirt=.51+.205*sin(dot(here,vec2(.27,-.43)))+.153*sin(dot(here,vec2(.087,.143)));
	vec3 col;
	float grain=.83;
	float conductor=0.;
	float cover=cloud;
	vec3 bump=vec3(0.);
	float crevice=1.;
	float fleck=.5;
	if(kind<.5 || kind>6.5){
		vec2 uv=here*.384;
		vec3 stone=texture(chips,uv).rgb;
		vec3 split=texture(relief,uv).rgb;
		vec3 fine=texture(chips,vec2(uv.y,-uv.x)*1.362).rgb;
		fleck=clamp(.36+1.32*(stone.g-fine.g),.08,.96);
		float ooze=(1.-smoothstep(.14,.61,across))*(.34+.32*dirt);
		float rust=1.-smoothstep(.061,.49,d);
		float grey=dot(mix(stone,fine,.17+.16*dirt),vec3(.37,.49,.14));
		col=vec3(.96,.953,.961)*grey*(1.07+.14*dirt);
		col=mix(col,stone,.23);
		col*=mix(vec3(1.),vec3(.44,.398,.344),ooze);
		col*=mix(vec3(1.),vec3(.837,.537,.352),rust*(.42+.48*dirt));
		col*=1.-.32*wet;
		grain=clamp(.59+split.b*.386-wet*.36,.22,.99);
		if(kind<.5){
			crevice=1.-.52*sleeper*(1.-smoothstep(1.26,1.54,across));
			crevice*=1.-.38*strip;
			crevice=mix(crevice,1.,smoothstep(30.,106.,dst)*.8);
			bump=vec3(split.x-.5,0.,.5-split.y)*1.92;
		}else{
			col*=.76+hash(vec2(seed*3.178,UV2.y))*.574;
		}
		cover=clamp(cover*1.37-.05+.38*(fleck-.52)-.342*strip,0.,1.)*smoothstep(.0,.049,weather.y);
	}else if(kind<1.5 || (kind>5.5 && kind<6.5)){
		bool deck=kind>5.5;
		vec2 uv=deck?vec2(local.x,local.z):vec2(local.z,local.x);
		float offset=deck?floor(abs(uv.y)*4.22)+.378:seed;
		vec2 address=uv*vec2(.472,1.541)+vec2(seed,offset);
		vec3 print_wood=texture(fibre,address).rgb;
		float board=clamp((print_wood.g-.53)*2.24+.79,.26,1.29);
		vec3 stain=texture(oxide,vec2(uv.x*.271,uv.y*3.8)+seed).rgb;
		fleck=stain.g;
		// Splits follow the long grain. Suppress subpixel contrast in the distance.
		float split=abs(fract(17.61*uv.y+seed+.193*stain.r+.062*sin(23.*uv.x+seed*6.28))-.5);
		float crack=(1.-smoothstep(.004,.066,split))*smoothstep(.428,.83,stain.r)*(1.-smoothstep(1.1,8.,dst));
		board*=1.-.681*crack;
		float tone=deck?.31*hash(vec2(offset,77.))+.63:.14+.71*seed;
		col=mix(vec3(.061,.044,.034),vec3(.165,.128,.095),tone);
		float worn=deck?smoothstep(.266,.296,abs(local.x)):smoothstep(.081,.109,abs(local.x));
		col*=board*(.643+.639*stain.g+.263*worn)*(1.-.38*wet);
		col*=1.-.208*(1.-smoothstep(.0,.66,across));
		crevice=deck?.95:1.-.44*strip;
		grain=clamp(.81-.347*wet+.082*seed,.29,.97);
		cover*=deck?.42:.86;
		cover*=.42+lid*.58;
		bump=grain_dir*(crack*.36+.28*(stain.r-.574));
	}else{
		vec2 uv=vec2(dot(here,vec2(.652,.368)),.711*place.y+dot(here,vec2(.186,-.573)));
		vec3 grain_tex=texture(oxide,uv).rgb;
		vec3 patina=texture(chips,uv*.65).rgb;
		fleck=grain_tex.g;
		float mottled=clamp(.76*grain_tex.r+1.42*patina.r-.26,.06,.93);
		bool crown=kind>2.5 && kind<3.5;
		if(crown){
			float wipe=(1.-smoothstep(.013,.036,d))*(.79+.21*lid);
			col=mix(vec3(.102,.069,.047)*(.79+.52*mottled),vec3(.336,.322,.302)*(.7+.32*grain_tex.g),wipe);
			grain=.523-.174*wipe+.088*grain_tex.g-.116*wet;
			conductor=.52+.274*wipe;
			cover*=.076*(1.-wipe);
		}else{
			float nut=kind>4.5?1.:0.;
			float orange=(kind<2.5?.92:.61)*mottled;
			col=mix(vec3(.071,.055,.048),vec3(.198,.077,.032),orange);
			col*=.47+.721*grain_tex.g+.27*nut+.136*lid;
			conductor=.328+.21*nut;
			crevice=.712+.241*lid;
			grain=.74-.224*wet-.228*nut;
			cover*=lid*.56;
		}
	}
	if(cover>.001){
		float speckle=texture(powder,here*.29).r;
		float cap=clamp(cover+.153*(fleck-.427)*cloud,0.,1.);
		if(kind>2.5 && kind<3.5)cap*=.024;
		col=mix(col,vec3(.805,.858,.917)*(.472+.416*speckle),cap);
		grain=mix(grain,.841,cap);
		conductor*=1.-cap;
		bump*=1.-.77*cap;
		crevice=mix(crevice,1.,cap*.8);
	}
	ALBEDO=col*crevice;
	ROUGHNESS=clamp(grain,.234,.995);
	METALLIC=conductor;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*bump);
	SPECULAR=.394;
}
