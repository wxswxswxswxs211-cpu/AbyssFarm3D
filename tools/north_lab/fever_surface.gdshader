shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform int variant;
uniform int duty;
uniform int cuts;
uniform int level;
uniform bool female;
uniform float hue;
uniform float coverage=1.0;
uniform float offset=0.;
uniform vec3 coat:source_color;
uniform vec3 strand:source_color;
// DUTY_WEAVE

#ifdef FEVER_TUNIC
uniform sampler2D textile:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D textile_na:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D denim:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D denim_na:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D boots:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D boots_na:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D weave:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibre_na:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool long_coat;
uniform bool detached;
uniform bool anvil=false;
uniform int stripped=0;
// DUTY_PATCH
uniform bool laid_out=false;
uniform vec2 street_age=vec2(0.);
// STREET_SURFACE

// The hand uses wrist-space millimetres for tendons and staining.
// UV.x separates palm from digits and measures the back of the finger.
// UV.y is local length, independent of the number of rings at this LOD.
vec3 fingers(vec3 p,vec2 uv,vec3 skin,float stain,float grain,float aa,inout float rough){
	bool raised=anvil&&p.x>.0;
	vec3 v=vec3(abs(p.x),p.yz)-(female?vec3(.5414,1.0411,.0052):vec3(.581,1.0412,.0011));
	v*=1000./(raised?1.342:female?.907:1.);
	float u=dot(v,vec3(.179,-.111,-.977));
	float y=dot(v,vec3(.835,-.508,.211));
	bool finger=uv.x>.5;
	float top=smoothstep(.316,.79,finger?uv.x*2.-1.:uv.x*2.);
	float s=uv.y;
	float blur=max(.71,aa*744.);
	float fade=1.-smoothstep(1.3,6.6,blur);
	float ridges=cos((u+11.7-.049*(y-72.))*.295);
	float bone=brush(vec2(u*.46,y-72.),vec2(28.,13.));
	float fold=finger?strip(s-.266,.021,.014+blur*.008)+strip(s-.592,.018,.016+blur*.01):strip(y-55.+.18*u+.007*u*u+2.91*sin(.071*u),1.06,blur);
	float seam=strip(y-2.7-.11*u,1.47,blur);
	bool glove=(stripped&64)==0&&(duty==2||duty==3||duty==4||duty==8);
	if(glove){
		vec3 hide=duty==8?vec3(.056,.052,.033):duty==4?vec3(.064,.042,.026):vec3(.019,.021,.024);
		vec3 panel=duty==4?vec3(.102,.078,.052):hide*1.41;
		float plate=strip(y-62.,13.6,blur+1.5)*top;
		float web=finger?.39:1.-smoothstep(1.,14.,y);
		vec3 c=mix(hide,panel,max(plate,web));
		c*=.72+.41*grain+.12*stain;
		c*=1.+plate*ridges*.3-.29*seam-.236*fold*fade;
		c+=hide*seam*fade*.56*step(.0,sin(u*1.33));
		rough=.74-.26*plate-.094*top;
		return c;
	}
	vec3 c=skin*vec3(.836,.763,.717);
	float pulp=noise3(v*.029+vec3(4.26,3.85,.91)+hue*3.1);
	float dried=noise3(v*.132+vec3(5.44,1.28,8.71));
	c*=.476+.323*stain+.35*pulp+.156*grain+.17*dried;
	float line=strip(y-41.+.74*u+.014*u*u-4.*sin(u*.064),.99,blur+1.);
	c*=1.-line*.176*fade*(1.-top);
	c*=1.+top*bone*(.083+.235*ridges)-.13*fold*fade;
	c*=1.-.127*strip(y-3.8+.133*u+2.87*cos(.08*u),1.14,blur)*fade*(1.-top);
	float trace=strip(u+11.+.28*y+2.45*sin(.148*y),.74,blur+.74);
	c=mix(c,c*vec3(.57,.78,.937),.56*trace*top*fade);
	float wear=stain*.26+grain*.136+.187*pulp+.122*dried+.112*bone+.525*smoothstep(-36.,119.,y);
	float exposed=(avenue>=0?.63:.92)*clamp(.754+.41*fract(4.514*hue),.0,1.);
	c=mix(c,vec3(.149,.058,.047)*(.62+.749*grain),smoothstep(.433,.74,wear)*exposed);
	c=mix(c,vec3(.066,.018,.013)*(.51+.92*stain),smoothstep(.689,.928,wear)*exposed);
	float nail=finger?smoothstep(.73,.851,s)*(1.-smoothstep(.959,1.,s))*smoothstep(.72,.955,top):0.;
	vec3 bed=mix(vec3(.138,.102,.084),vec3(.251,.201,.164),smoothstep(.797,.948,s));
	c=mix(c,bed*(.668+.41*grain),nail*.858);
	rough=.724-.318*nail-.081*bone;
	return c;
}

void fragment(){
	vec3 p=vec3(UV2,COLOR.a-.5);
	if(coverage<1. && hash3(floor(p*77.))>coverage) discard;
	int section=int(floor(COLOR.r*63.+.5));
	if(section==13&&(stripped&32)!=0)discard;
	float x=abs(p.x);
	float h=p.y;
	bool arm=section==15 || section==16 || ((section==10||section==11)&&x>.194&&h>1.02);
	int region=int(floor(COLOR.b*16.+.5));
	if(!detached&&((cuts&region)!=0)!=(section==20))discard;
	float aa=clamp(length(fwidth(UV2))*.58,.0014,.027);
	vec3 v=p+vec3(4.5*hue,.17*float(variant),.11*float(duty));
	float mottling=haze(v*7.41);
	float speck=noise3(v*64.);
	vec2 repeat_uv=UV*vec2(8.41,7.9);
	vec3 fibre=texture(weave,repeat_uv).rgb;
	vec2 folds=texture(fibre_na,repeat_uv).rg-.5;
	vec3 c=vec3(.124);
	float rough=.82;
	float metal=0.;
	float ao=1.;
	float gloss=.225;
	vec3 normal_map=vec3(.5,.5,1.);
	if(section==20){
		float rim=smoothstep(.71,.915,COLOR.g+.128*(speck-.47));
		float exposed=1.-smoothstep(.12,.23,COLOR.g+.047*speck);
		c=mix(vec3(.061,.008,.007),vec3(.167,.027,.017),speck);
		c=mix(c,c*.34,rim);
		c=mix(c,vec3(.285,.202,.13),exposed*.86);
		rough=.532-.171*speck;
		gloss=.31;
	}else if(section==10 || section==11){
		vec3 swatch=texture(textile,UV).rgb;
		vec3 thread=texture(textile_na,UV).rgb;
		float l=dot(swatch,vec3(.293,.566,.141));
		float value=long_coat?clamp(.22+6.43*l,.17,1.21):clamp(.145+.822*l,.34,.86);
		ao=clamp(thread.b,.245,1.);
		normal_map=vec3(thread.rg,1.);
		c=coat*value*clamp(.971+(fibre.r-.46)*.96,.79,1.24);
		if(long_coat){
			float inset=smoothstep(.014,.068,swatch.r-swatch.g)*smoothstep(.058,.19,swatch.r);
			float inner=(1.-smoothstep(.02,.06,x))*(1.-smoothstep(.106,.165,1.48-h));
			inset=max(inset,inner);
			c=mix(c,vec3(.036,.032,.028)*(.76+1.18*l),inset);
		}
		if((stripped&8)==0){
			c=issued_colors(c,p,aa,rough,metal);
			if(avenue>=0)c=city_coat(c,coat,p,aa,rough,metal);
		}
		else c=vec3(.218,.206,.179)*value*(.59+fibre.r);
		float tear=avenue>=0?(fract(hue*18.3)-.5)*.176:0.;
		float throat=brush(p.xy-vec2(offset*.61+tear,1.422-abs(tear)),vec2(.134,.157));
		float drip=brush(p.xy-vec2(offset*.71+tear*.858,1.278-abs(tear)*.74),vec2(.044,.193));
		float bleed=mottling*.516+.17*speck+(.39*throat+.25*drip)*smoothstep(-.08,.045,p.z);
		float blood=smoothstep(.561,.749,bleed+.146*(noise3(v*157.)-.5));
		float grime=strip(mottling-.37,.043,.078);
		c*=.77+.42*mottling-.21*grime;
		if(duty>0)c=mix(c,vec3(dot(c,vec3(.324,.513,.163))),.236);
		if(arm)blood=max(blood,smoothstep(.52,.707,bleed+.2*(1.-smoothstep(1.02,1.19,h))));
		if(laid_out)blood=0.;
		else if(avenue>=0)blood*=.468+.48*fract(hue*7.56);
		c=mix(c,vec3(.066,.012,.007)*(.277+speck*.66),blood*.91);
		rough-=.192*blood;
	}else if(avenue>=0 && (stripped&16)==0 && (section==12||section==18)){
		c=city_bottom(p,aa,fibre.r,section==18,rough);
		gloss=section==12?.32:.258;
		normal_map=vec3(.5+folds*.537,1.);
	}else if(section==12){
		vec3 swatch=texture(denim,UV).rgb;
		vec3 thread=texture(denim_na,UV).rgb;
		float l=dot(swatch,vec3(.28,.57,.15));
		normal_map=vec3(thread.rg,1.);
		ao=clamp(thread.b,.24,1.);
		vec3 tint=duty==3?vec3(.087,.086,.059):duty==1||duty==7?coat*.93:mix(vec3(.071,.097,.112),vec3(.078,.076,.061),hue);
		c=mix(vec3(.012,.013,.016),tint,smoothstep(.013,.419,l));
		if(duty==8)c=forest_print(p,hue,float(level))*clamp(.24+2.7*l,.23,1.23);
		if(duty==2)c=mix(vec3(.012,.014,.023),vec3(.035,.046,.066),l);
		if(duty==10)c*=.47;
		c*=clamp(.97+(fibre.g-.43)*.88,.76,1.17);
		if(duty==3){
			float tape=strip(h-.268,.034,aa);
			c=mix(c,vec3(.48,.452,.328),tape);
			rough-=tape*.26;
		}
		if((stripped&16)!=0){
			c=vec3(.098,.087,.074)*(.31+.65*l+.39*fibre.r);
			c*=1.-.33*strip(h-.715,.017,aa);
			rough=.879;
		}
	}else if(section==13){
		vec3 last=texture(boots_na,UV).rgb;
		vec3 boot=texture(boots,UV).rgb;
		float grain=dot(boot,vec3(.27,.54,.19));
		c=boot*.835;
		if(duty==2||duty==8||duty==10){
			vec3 leather=duty==8?vec3(.403,.319,.217):duty==2?vec3(.137,.144,.154):vec3(.212,.191,.163);
			c=leather*grain*(.82+.37*mottling);
			c*=.44+.56*smoothstep(.019,.033,h);
		}
		rough=clamp(last.b,.46,.878);
		if(avenue>=0){
			vec3 leather=avenue==1||avenue==7?vec3(.322,.157,.089):vec3(.068,.061,.058);
			c=leather*(grain+.048);
			rough=clamp(rough*.78,.36,.761);
		}
		normal_map=vec3(last.rg,1.);
		gloss=.37;
	}else if(section==14){
		float rib=.56+.44*cos(atan(p.z+.028,abs(p.x)-.174)*34.);
		float panel=max(smoothstep(.054,.063,p.z+.011*mottling),1.-smoothstep(-.092,-.068,p.z));
		c=vec3(.099,.092,.081)*(.404+fibre.r)*(.49+.51*smoothstep(.008,.049,h));
		c*=1.-.29*panel-.21*strip(h-.132,.009,aa)-.16*rib*smoothstep(.071,.127,h);
		normal_map=vec3(folds*.64+.5,1.);
		gloss=.14; rough=.92;
	}else{
		vec3 skin=avenue>=0?vec3(.383,.249,.199):vec3(.218,.176,.151);
		float stain=1.-smoothstep(.99,1.18,h+mottling*.039);
		c=mix(skin,vec3(.126,.092,.068),mottling*(avenue>=0?.537:1.));
		c=mix(c,vec3(.107,.024,.018),smoothstep(.434,.86,stain*mottling*1.42));
		float elbow=brush(vec2(x,h)-vec2(.319,1.164),vec2(.096,.084));
		float abrasion=brush(vec2(x,h)-vec2(.354,1.086+offset),vec2(.085,.067));
		c*=.73+.31*mottling+.266*speck-.258*elbow;
		c=mix(c,vec3(.083,.029,.023),abrasion*smoothstep(.53,.693,speck*.319+mottling*.681));
		c=mix(c,vec3(.078,.021,.017),stain*smoothstep(.533,.699,mottling+.2*speck)*.85);
		rough=.697;
		if(section==16){
			vec3 palm=fingers(p,UV,skin,mottling,speck,aa,rough);
			bool glove=(stripped&64)==0&&(duty==2||duty==3||duty==4||duty==8);
			c=mix(c,palm,glove?1.:.704);
		}
	}
	// Left sleeve only. The green channel stores distance along the
	// shoulder/elbow/wrist curve before rigging. Preserve the wound mask.
	if(anvil && p.x>.136 && (section==10||section==11||section==15) && COLOR.g>.069){
		float t=COLOR.g*2.16;
		float seam=(section==11?.657:.394)+.08*(mottling-.5)+.05*(speck-.55)+.041*sin(p.y*94.);
		float f=t-seam;
		float edge=max(aa*2.8,.009);
		float open=section==15?1.:smoothstep(-edge,edge,f);
		float scar=strip(f+.064,.015,edge);
		float split=strip(f-.069,.035,edge);
		vec3 tissue=mix(vec3(.133,.083,.061),vec3(.303,.232,.189),mottling);
		float cord=strip(p.z+.072+.025*sin(5.47*t+2.31)+.017*(speck-.5),.004,aa);
		float bruise=brush(vec2(t-1.116,p.z+.083),vec2(.347,.132));
		vec3 flesh=mix(tissue,vec3(.079,.048,.054),bruise*.72+cord*.42);
		flesh*=.67+.49*speck+.23*noise3(v*87.);
		c=mix(c,flesh,open*.977);
		c=mix(c,vec3(.074,.019,.014),split*.84+scar*.57);
		c=mix(c,vec3(.353,.287,.208),strip(f+.017,.008,edge)*speck);
		float band=1.-smoothstep(.131,.14,abs(t-1.663+.029*sin(25.*p.z)));
		float overlap=fract(t*13.34+.248*sin(p.z*24.));
		vec3 wrap=mix(vec3(.069,.054,.044),vec3(.181,.15,.122),overlap)*(.58+.59*fibre.g);
		c=mix(c,wrap,band);
		rough=mix(rough,.569+.258*band,open);
		ao=mix(ao,.912,open);
		normal_map=mix(normal_map,vec3(.5+(.23+.35*band)*folds,1.),open);
	}
	float ground=(1.-smoothstep(.02,.439,h))*(.24+mottling*.58);
	if(section==13 && (duty==2||duty==8||duty==10))ground*=.358;
	if(avenue>=0)ground*=.42;
	vec3 dust=vec3(.087,.064,.041)*(.492+.679*speck);
	c=mix(c,dust,ground*.584);
	c*=clamp(1.+.34*(mottling-.47),.7,1.146);
	if(laid_out && street_age.x>.001){
		// Loose civilian garments are already individual materials.
		// Bind to rest-space sections to keep the nap on each fold.
		float nap=noise3(v*47.+street_age.y*4.);
		float worn_patch=smoothstep(.34,.691,.47*nap+.26*speck+.27*mottling)*street_age.x;
		c=mix(c,c*1.41+vec3(.071,.057,.047),worn_patch*.62);
		c=mix(c,dust,worn_patch*worn_patch*.42);
		rough=clamp(rough+.12*worn_patch,.218,.971);
	}
	ALBEDO=c*mix(.524,1.,ao);
	if(section==10||section==11||section==12)normal_map.xy+=folds*(level==0?.749:.413);
	NORMAL_MAP=normal_map;
	NORMAL_MAP_DEPTH=level==0?.761:.519;
	AO=ao;ROUGHNESS=clamp(rough,.31,.96);
	METALLIC=metal;SPECULAR=gloss;
}

#endif
#ifdef FEVER_FACE
uniform int avenue=-1;
uniform sampler2D ciliary:filter_linear_mipmap,repeat_disable;
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cutis:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cutis_finish:filter_linear_mipmap_anisotropic,repeat_enable;
float seam(vec2 v,vec2 a,vec2 b) {
	vec2 w=b-a;
	float t=clamp(dot(v-a,w)/max(.01,dot(w,w)),0.,1.);
	return length(v-a-t*w);
}
void fragment(){
	vec3 p=vec3(UV2,COLOR.a-.5);
	if(coverage<1.&&hash3(floor(p*77.))>coverage)discard;
	int part=int(floor(COLOR.r*63.+.5));
	float mirror=fract(hue*3.73)>.5?1.:-1.;
	vec2 v=vec2(1000.*p.x,1000.*p.y-1645.);
	vec2 s=vec2(v.x*mirror,v.y);
	vec2 trail=s+vec2((fract(7.41*hue)-.5)*28.,(hue-.5)*19.);
	float x=abs(v.x);
	float y=v.y;
	vec2 eye=vec2(x-(female?30.4:31.8),y);
	float aa=clamp(length(fwidth(v))*.454,.29,6.);
	float front=smoothstep(-.072,-.014,p.z);
	vec3 raw=texture(atlas,UV).rgb;
	float shine=.219;
	vec3 c=raw;
	float rough=.728;
	vec3 relief=vec3(.5,.5,1.);
	float depth=.0;
	if(part==1){
		vec2 tc=UV*vec2(1.88,2.813)+vec2(hue*.273,hue*.116);
		vec2 finish=texture(cutis_finish,tc).rg;
		relief=vec3(texture(cutis,tc).rg,1.);depth=.654;
		vec3 q=p+vec3(.24*hue,.15*float(variant),.56*hue);
		float noise=haze(q*32.);
		float grain=noise3(q*188.);
		float irregular=noise*.747+grain*.253;
		float flesh=dot(raw,vec3(.28,.597,.123));
		c=mix(raw,vec3(flesh),.57)*vec3(.564,.528,.432);
		c=mix(c,vec3(.158,.123,.09),1.-smoothstep(1.496,1.578,p.y));
		c*=mix(vec3(.873,.825,.809),vec3(1.072,1.061,1.083),irregular);
		if(avenue>=0){
			c=mix(c,raw*vec3(.77,.666,.61),.578);
			float high=brush(vec2(x-39.,y+23.),vec2(13.,14.))*front;
			c*=1.+.127*high;
		}
		float socket=brush(eye,vec2(20.3,14.7))*front;
		float bag=brush(eye-vec2(-.12,-8.),vec2(13.9,7.2))*front;
		float nostril=brush(vec2(x,y)-vec2(8.,-35.),vec2(5.,4.3))*front;
		float hollow=brush(vec2(x,y)-vec2(47.,-42.),vec2(17.,29.))*front;
		float temple=brush(vec2(x,y)-vec2(57.,18.),vec2(15.,27.))*front;
		c*=max(.17,1.-(avenue>=0?.583:.732)*socket-.296*bag-.54*nostril-.223*hollow-.172*temple);
		c=mix(c,vec3(.045,.026,.029),bag*.346+socket*.33);
		vec2 bruise=trail+vec2(37.,21.)+8.*(irregular-.5);
		float sick=brush(bruise,vec2(18.,26.))*front*(.41+.49*noise);
		c=mix(c,c*vec3(.526,.308,.341),sick);
		// The thinner skin below the orbit reads through the bruising.
		float pit=strip(length((eye-vec2(.7,-1.3))*vec2(.7,1.))-8.6,.89,aa);
		c*=1.-pit*front*bag*.36;
		float rim=strip(length(eye*vec2(.63,1.))-5.7,1.8,aa)*front;
		c=mix(c,c*vec3(.57,.31,.34),rim);
		float lid=brush(eye-vec2(.2,4.45),vec2(18.,3.))*front;
		c*=1.-.46*lid;
		vec2 run=s+vec2(1.74*grain+2.*noise,0.);
		float stain=seam(run,vec2(-31.,-4.),vec2(-35.-4.*hue,-21.-9.*hue));
		float weteye=front*strip(stain,1.46,aa)*(.44+.29*grain);
		c=mix(c,vec3(.061,.021,.017),weteye);
		float vein=abs(noise3(q*vec3(89.,47.,62.)+8.*grain*.06)-.46);
		c=mix(c,c*vec3(.51,.36,.54),(.08+.23*sick)*strip(vein,.021,.021)*front);
		c*=.843+grain*.261+.067*noise;
		float spots=1.-smoothstep(.09,.21,noise3(q*278.));
		c=mix(c,vec3(.055,.028,.022),(.07+.25*sick)*spots);
		// Discoloured lips and irregular dried streaks run from one corner.
		float lip=brush(vec2(x,y)-vec2(5.,-65.),vec2(19.,7.3))*front;
		float wet=brush(s-vec2(21.,-72.),vec2(13.,14.))*front;
		float chin=brush(trail-vec2(9.,-94.),vec2(32.,21.))*front;
		float neck=brush(trail-vec2(14.,-169.),vec2(38.,63.))*front;
		float drip=seam(s+vec2(5.*(irregular-.5),0.),vec2(16.,-65.),vec2(12.,-105.));
		float dried=smoothstep(.646,.84,.765*irregular+(.244+.22*fract(hue*5.))*wet+(.197+.34*fract(hue*3.2))*chin+.39*neck+.29*strip(drip,3.,aa)*front);
		c=mix(c,vec3(.053,.018,.018),lip*.85);
		if(avenue>=0){
			float pigment=brush(vec2(x,y+65.6),vec2(21.6,6.6))*front;
			float kohl=strip(y-3.96+.018*pow(abs(eye.x),2.)-eye.x*.133,1.055,aa)*strip(eye.x-1.,15.6,aa)*front;
			c=mix(c,avenue%3==0?vec3(.148,.019,.029):vec3(.148,.048,.045),pigment*.74);
			c*=1.-.59*kohl;
			rough-=.197*pigment;
		}
		float folds=strip(abs(y+66.+.01*x*x)-4.,1.,aa)*lip;
		c*=1.-.55*folds;
		c=mix(c,vec3(.034,.012,.01),strip(y+65.5+.005*x*x,1.5,aa)*front*(1.-smoothstep(16.,27.,x)));
		c=mix(c,vec3(.083,.014,.011)*(.19+.584*irregular),dried*.953);
		float speckle=strip(drip,5.+5.*hue,aa)*smoothstep(.61,.83,noise3(q*347.));
		c=mix(c,vec3(.054,.007,.004),.73*speckle*front);
		c*=mix(vec3(.876,.777,.712),vec3(1.01,.982,.926),fract(hue*9.));
		// Two thin breaks in the skin, with one raised edge and a darker core.
		vec2 scar=trail+vec2((grain-.5)*1.004,(noise-.5)*2.48);
		float a=seam(scar,vec2(-48.,11.),vec2(-39.,-24.));
		float b=seam(scar,vec2(-43.,-11.),vec2(-28.,-38.));
		float cut=min(a,b);
		float injury=front*strip(cut,.87,aa)*(.42+.52*grain);
		c+=vec3(.039,.022,.018)*front*strip(cut-1.37,.496,aa);
		c=mix(c,vec3(.075,.023,.017),injury);
		// A dark root layer under the independent comb cards avoids bald
		// gaps at oblique angles. Recede differently over each temple.
		float crown=1.677+.021*front+.008*noise-.023*smoothstep(.041,.072,abs(p.x))-.068*(1.-front);
		float hair=smoothstep(crown-.001,crown+.015,p.y);
		c=mix(c,strand*(.57+.26*grain),hair*.98);
		if(!female){
			float jaw=(1.-smoothstep(-57.,-19.,y))*(1.-lip)*front*smoothstep(1.536,1.561,p.y);
			c=mix(c,strand,jaw*(.17+.38*grain)*(.53+hue));
		}
		rough=clamp(.697-.138*wet-.141*dried-.184*lip+.19*(finish.r-.5),.39,.84);
		shine+=.05*wet+.08*lip;
		BACKLIGHT=c*vec3(.059,.027,.016);
	}else if(part==2){
		vec2 axis=eye+vec2((hue-.5)*2.,.43+float(variant%3)-1.);
		float r=length(axis);
		float cloud=(s.x>0.?.441:.045)*(.74+.37*hue);
		float rim=1.-smoothstep(5.36-aa,6.6+aa,r);
		float pupil=1.-smoothstep(2.17-aa,2.64+aa,r);
		vec3 pupil_base=vec3(.021,.019,.013);
		float fibre=.73+.27*cos(atan(axis.y,axis.x)*27.+r*.54);
		vec3 iris=mix(vec3(.119,.123,.096)*fibre,pupil_base,pupil);
		iris=mix(iris,vec3(.158,.183,.162),cloud);
		vec3 sclera=mix(vec3(.194,.167,.143),vec3(.103,.043,.033),smoothstep(7.,16.,x-22.));
		c=mix(sclera,iris,rim)*(.547+.453*brush(eye,vec2(14.,6.)));
		c+=vec3(.078,.075,.066)*brush(axis-vec2(-1.65,2.),vec2(.87,.87));
		rough=.352;shine=.358;
	}else if(part==3||part==4){
		bool lashes=part==4;
		vec2 channel=(UV*vec2(1024.,1536.)-vec2(804.,lashes?516.:260.))/216.;
		vec4 field=texture(ciliary,channel);
		vec2 hairs=female?field.ba:field.rg;
		float alpha=lashes?hairs.y:hairs.x;
		float fade=1.-smoothstep(.77,1.84,aa);
		float edge=smoothstep(11.,19.8,x);
		if(alpha*edge<mix(.37,.23,fade))discard;
		c=mix(strand*.98,vec3(.022,.014,.013),.66+(lashes?.19:0.));
		c+=vec3(.042,.023,.021)*(1.-alpha);
		rough=.864;shine=.13;
	}else if(part==6){
		c=vec3(.215,.174,.116)*(.31+.571*UV.y)*(.42+.58*sin(UV.x*3.14159));
		rough=.62;shine=.097;
	}else if(part==7){
		c=vec3(.087,.021,.018)*(.49+.51*UV.y);
		rough=.63;shine=.105;
	}else if(part==8){
		float furrow=abs(UV.x-.5);
		c=vec3(.126,.03,.023)*(.572+.419*smoothstep(.01,.058,furrow))*(1.-.77*UV.y);
		rough=.46;shine=.24;
	}else{
		shine=.012;c=vec3(.008,.0011,.0017)*(1.+2.74*pow(abs(UV.y-.5)*2.,4.));
		rough=.54;
	}
	ALBEDO=c;SPECULAR=shine;ROUGHNESS=rough;
	NORMAL_MAP=relief;NORMAL_MAP_DEPTH=depth;
}

#endif
#ifdef FEVER_THREAD
uniform sampler2D locks:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D combed:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D silk:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sheen:filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
	if(coverage<1.&&hash3(floor(vec3(UV*171.,COLOR.b*57.)))>coverage)discard;
	vec4 ca=texture(locks,UV);
	vec4 fibres=texture(combed,UV2);
	float side=abs(2.*COLOR.r-1.);
	float along=COLOR.g;
	float crown=1.-.37*smoothstep(.49,.99,along);
	float teeth=.032*sin(536.*UV.x+COLOR.a*2.61+along*2.93)+.021*sin(233.*UV.x+along*10.);
	float slope=1.-smoothstep(.33*crown,.916*crown,side+.28*teeth);
	float split=1.-smoothstep(.505,.87,along+.203*(fibres.b-.5)+1.23*teeth);
	float fill=max(slope*split*smoothstep(.001,.074,along),fibres.a*(.74-.19*along)*mix(.62,1.,slope));
	if(fill<.437-.071*float(level))discard;
	float gloss=texture(sheen,UV).r;
	float gleam=.423+.684*ca.g+.261*gloss;
	float strands=(.39+COLOR.b*.967)*(.84+.133*sin(COLOR.a*42.));
	float root=mix(.54,1.,smoothstep(.02,.324,along));
	ALBEDO=strand*root*strands*gleam*(1.-.264*side)*(.547+.918*fibres.r);
	ROUGHNESS=clamp(.757-.216*gloss+.117*(fibres.b-.5),.456,.82);SPECULAR=.151;
	NORMAL_MAP=texture(silk,UV).rgb+vec3(.194*(fibres.g-.5),.0,.0);
	NORMAL_MAP_DEPTH=.91;
}
#endif

#ifdef FEVER_ISSUE
uniform sampler2D weave:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fibre_na:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float weathering=.31;
uniform float integrity=1.;
uniform bool scavenged=false;
float transfer(vec2 uv){
	// Six embroidered letters in the cloth patch's own UV frame.
	vec2 s=uv*vec2(36.,9.)-vec2(.41,.99);
	int x=int(floor(s.x));int y=int(floor(s.y));
	if(x<0||x>=35||y<0||y>6||x%6>=5)return 0.;
	int w=x/6;
	int mask=0;
	if(w==0)mask=(y==0||y==3)?30:y>3?16:17;
	else if(w==1)mask=(y==0||y==6)?14:17;
	else if(w==2)mask=y==6?31:16;
	else if(w==3)mask=(y==0||y==6)?31:4;
	else if(w==4)mask=(y==0||y==6)?15:16;
	else mask=(y==0||y==6)?31:y==3?30:16;
	return float((mask>>(4-x%6))&1);
}
void fragment(){
	vec3 p=vec3(UV2,COLOR.a-.5);
	if(coverage<1. && hash3(floor(p*77.))>coverage)discard;
	int part=int(floor(COLOR.r*63.+.5));
	float aa=clamp(length(fwidth(UV2))*.66,.0007,.031);
	vec3 q=p+vec3(2.1*hue,.43*float(duty),.873);
	float dirt=haze(q*7.18);
	float fine=noise3(q*199.);
	float grain=noise3(q*69.);
	vec2 st=vec2(p.x+p.z*.32,p.y+p.z*.557)*13.8;
	vec3 thread=texture(weave,st).rgb;
	vec2 n=texture(fibre_na,st).rg-.5;
	float metal=0.;
	float gloss=.27;
	float rough=.816;
	vec3 c=vec3(.073,.077,.058);
	bool military=duty==8;
	bool sentry=duty==2;
	vec3 cordura=military?vec3(.113,.117,.068):sentry?vec3(.026,.034,.051):vec3(.068,.082,.085);
	vec3 web=military?vec3(.082,.087,.049):vec3(.014,.017,.023);
	vec3 canvas=mix(vec3(.158,.095,.052),vec3(.048,.096,.124),smoothstep(.18,.88,hue));
	float rib=strip(fract((p.y+.009)*23.)-.5,.316,aa*19.);
	float seam=strip(abs(fract(p.y*23.)-.5)-.238,.026,aa*6.);
	float line=strip(abs(fract(p.x*29.)-.5)-.489,.046,aa*5.);
	float stitch=(.71+.29*strip(fract(p.x*132.)-.5,.32,aa*33.))*(1.-smoothstep(.003,.016,aa));
	if(part==1||part==25){
		c=cordura*(.894+COLOR.g*.31);
		float fastener=strip(abs(p.z)-.173,.115,aa)*(1.-smoothstep(1.25,1.36,p.y));
		float slots=rib*(1.-line*.6)*fastener;
		c=mix(c,web*(.828+seam*stitch*.68+grain*.25),slots);
		c*=1.-.229*line*fastener;
		c*=.781+.332*smoothstep(-.008,.02,p.y-1.11);
	}else if(part==2||part==10||part==24){
		c=part==2?web:part==10?vec3(.132,.125,.066):vec3(.095,.096,.052);
		c*=.926+.087*strip(fract(abs(p.y+p.x*.37)*220.)-.5,.09,aa*36.);
		if(part==24)c*=.77+.28*smoothstep(.15,.217,p.z);
	}else if(part==3||part==14){
		c=vec3(.012,.013,.014);
		rough=part==3?.493:.832;
		gloss=part==3?.412:.21;
	}else if(part==4||part==6){
		c=part==6?vec3(.347,.243,.092):vec3(.166,.165,.147);
		metal=.692;rough=.415;gloss=.536;
	}else if(part==7){
		c=mix(vec3(.011,.013,.017),vec3(.719,.723,.612),transfer(UV));
		rough=.644;
	}else if(part==8||part==15){
		c=part==8?vec3(.051,.075,.134):vec3(.33,.167,.077);
		float peak=strip(abs(p.x)-(p.y-1.208)*.6,.004,aa);
		if(part==15)c=mix(c,vec3(.643,.593,.429),peak);
		else{metal=.47;rough=.4;}
	}else if(part==9){
		c=mix(forest_print(p,hue,float(level)),vec3(.103,.119,.064),.24);
		// Hem, crown darts, worn paint on the brow and rear of the shell.
		float dart=strip(abs(p.x)-.063,.0018,aa);
		c*=1.-.41*dart;
		c+=.025*strip(abs(p.x)-.066,.0012,aa)*stitch;
		c*=.75+.253*smoothstep(1.63,1.791,p.y);
		rough=.633;
	}else if(part==12){
		// Coast detachment. A lighthouse over two shallow chevrons.
		vec2 s=UV-vec2(.5);
		float edge=1.-step(.445,max(abs(s.x),abs(s.y)));
		float surf=strip(s.y-.202-.19*abs(s.x),.025,.014);
		float lamp=strip(s.x,.036,.01)*strip(s.y+.07,.19,.01);
		float beam=strip(s.y+.19+.37*abs(s.x),.027,.011);
		c=mix(vec3(.019,.024,.023),vec3(.049,.062,.045),edge);
		c=mix(c,vec3(.344,.309,.184),edge*max(lamp,max(surf,beam)));
	}else if(part==13){
		c=COLOR.g>.5?vec3(.051,.196,.124):vec3(.013,.014,.012);
		rough=.38;
	}else if(part==17){
		float fold=sin(atan(p.x,p.z+.057)*42.+sin(p.y*103.)*.22);
		c=vec3(.722,.681,.56)*(COLOR.g>.4?.93:(.947+.109*fold));
		c*=1.-.62*strip(p.y-1.698,.0034,aa)-.216*strip(p.y-1.708,.0018,aa);
	}else if(part==18){
		c=vec3(.088,.13,.117);
		float fold=sin(87.*p.x+sin(q.y*6.))*sin(q.x*16.);
		c*=.83+.152*fold+.381*COLOR.g;
		c*=.834+.285*smoothstep(.95,1.4,p.y);
		float pick=strip(fract(p.x*76.)-.5,.113,aa*51.);
		c=mix(c,vec3(.267,.271,.212),.48*pick);
	}else if(part==19){
		c=vec3(.386,.361,.293);
	}else if(part==20||part==23){
		c=part==20?canvas:mix(canvas*.38,vec3(.038,.04,.036),.63);
		if(p.y>1.6)c=mix(c,vec3(.199,.178,.116),.697);
		c*=.83+.476*COLOR.g;
		c*=1.-.15*strip(fract(p.x*87.)-.5,.183,aa*17.);
	}else if(part==21){
		c=mix(vec3(.044,.073,.074),vec3(.347,.303,.219),strip(fract((p.y+p.x)*160.)-.5,.23,aa*22.));
		rough=.46;metal=.388;
	}else if(part==22){
		c=vec3(.069,.119,.151);rough=.235;metal=.156;gloss=.49;
	}
	float grime=smoothstep(.464,.82,dirt+.185*grain);
	float tide=brush(p.xy-vec2(hue*.17-.085,1.355),vec2(.121,.153))*smoothstep(.0,.114,p.z);
	float damage=smoothstep(.58,.819,dirt+.228*(fine-.51)+.394*tide);
	c*=clamp(.737+.328*grain+.12*fine+.723*(thread.g-.416),.531,1.342);
	c*=1.-weathering*.32*grime;
	c=mix(c,vec3(.113,.093,.061),weathering*.44*grime);
	if(!scavenged&&part!=7&&part!=12)c=mix(c,vec3(.061,.013,.009)*(.527+.45*grain),damage*clamp(weathering*1.28,.0,.741));
	float scraped=smoothstep(.76,.913,grain*.67+.5*fine);
	c=mix(c,vec3(.139,.128,.1),scraped*weathering*.158);
	if(integrity<.999){
		float wear=1.-integrity;
		float peel=smoothstep(.87-.42*wear,.99-.37*wear,dirt+.149*grain+.164*fine);
		float nick=strip(fract((p.y+p.x*.26+p.z*.34)*58.+.54*dirt)-.5,.1,aa*4.);
		c=mix(c,vec3(.024,.018,.012),wear*peel*.83);
		c=mix(c,vec3(.269,.246,.183),wear*nick*peel*.77);
		rough+=.129*wear;
	}
	ALBEDO=c;
	METALLIC=metal;
	NORMAL_MAP=vec3(.5+n*.51,1.);
	NORMAL_MAP_DEPTH=level==0?.669:.327;
	ROUGHNESS=clamp(rough+.112*(fine-.53),.146,.974);
	SPECULAR=gloss;
}
#endif
