shader_type spatial;
#ifdef THIN_WALL
render_mode diffuse_burley, specular_schlick_ggx,depth_prepass_alpha;
#else
render_mode diffuse_burley, specular_schlick_ggx;
#endif
uniform float product=0.;
#ifdef THIN_WALL
instance uniform float water_fill=1.;
#endif
// Daylight rolls across pressed metal and moulded bottles. The paper
// has a broad, quiet reflection and a few worn fibres along its cut.
uniform sampler2D field : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dies : source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cavities : hint_default_white, filter_linear_mipmap,repeat_disable;
varying vec3 p;
varying vec3 dye;
varying flat float dye_id;
varying vec2 chart;
varying float island;
varying flat float source;

void vertex(){
	p=VERTEX*1000.;
	dye=pow(max(COLOR.rgb,vec3(.0003)),vec3(2.18));
	dye_id=floor(UV2.x);
	island=floor(CUSTOM0.y);
	source=island;
	chart=vec2(CUSTOM0.x,fract(CUSTOM0.y));
}

float line_at(float x,float at,float width){
	return 1.-smoothstep(width*.46,width,abs(x-at));
}
float attenuation(float x){return 1.-smoothstep(.6,2.86,fwidth(x));}

void fragment(){
	// The die can change at a reduced triangle boundary. Retain a
	// continuous ink band in model space, including the lowest tier.
	float die=dye_id;
	float transmittance=1.;
	if(product>=20.){
		bool tin=product<23.;
		bool soda=product==23.||product==24.;
		bool bottle=product==25.;
		vec2 rim=tin?vec2(7.42,78.31):soda?vec2(11.,111.):bottle?vec2(29.,119.):vec2(74.,143.);
		if(p.y>=rim.x && p.y<=rim.y){die=product;}
		else if(die>=20.){die=tin?1.:soda?.0:bottle?11.:12.;}
	}
	vec3 n=normalize(NORMAL);
	bool seam=abs(island-source)>.002 || fwidth(island)>.002;
	vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
	if(seam && dot(face,face)>1e-28){
		face=normalize(face);
		if(dot(face,VIEW)<.0){face=-face;}
		n=normalize(mix(face,n,smoothstep(.714,.96,dot(face,n))));
		NORMAL=n;
	}
	float ao=texture(cavities,chart).r;
	if(seam){ao=.94;}
	float facing=clamp(dot(VIEW,n),.0,1.);
	float fresnel=pow(1.-facing,3.36);
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
	vec3 sky=mix(vec3(.98,.85,.683),vec3(.676,.841,1.),smoothstep(-.54,.73,ray.y));
	float side=ray.y*.55+ray.x*.74-ray.z*.344;
	float flank=exp2(-abs(side+.642)*7.35);
	float narrow=exp2(-abs(side-.332)*30.);
	float crown=exp2(-abs(side-.523)*7.37);
	float specular=flank*.42+narrow*.81+crown*.35;
	float penumbra=.43+.49*smoothstep(-.32,.41,ray.y)+.29*flank;
	vec3 env=sky*(penumbra*.341+specular*.79);
	// The wrap runs from the glued seam at the back to the illustrated front.
	float angle=atan(p.x,p.z+.000016)*.159154943;
	vec2 surface=vec2(p.x+p.z*.74,p.y+p.z*.23);
	if(product==26.){angle=fract(angle+1.)-.5;}
	float seam_u=abs(angle);
	vec4 grain=texture(field,surface*.00631+vec2(.031,.642));
	vec4 brushed=texture(honing,surface*.02164+vec2(.316,.814));
	vec4 micro=texture(field,surface*.0477);
	float large=.56*(grain.r-.5)+.41*(grain.b-.5)+.36*(micro.g-.5);
	float scratch=clamp(.62*grain.a+.51*micro.a,.0,1.);
	vec3 col=dye;
	float rough=.463+.07*large;
	float depth=.12;
	float metal=.0;
	float spec=.4;
	vec2 offset=brushed.rg-.5;
	if(die>=20. && die<27.){
		bool can=die<23.;
		bool soda=die==23.||die==24.;
		vec2 origin=vec2(0.,(die-20.)*384.);
		vec2 size=vec2(2048.,384.);
		float v=(78.31-p.y)/70.89;
		float u=angle+.5;
		if(soda){
			v=(111.-p.y)/100.;
			u=fract(angle+.25);
			origin=vec2((die-23.)*1024.,1152.);
			size=vec2(1024.,512.);
		}
		if(die==25.){
			v=(119.-p.y)/90.;
			origin=vec2(0.,1664.);
			size=vec2(1536.,560.);
		}
		if(die==26.){
			v=(143.-p.y)/69.;
			origin=vec2(0.,2224.);
			size=vec2(1536.,384.);
		}
		float edge=abs(v-.5)*2.;
		float nick=smoothstep(.94,1.01,edge+.038*large+.034*scratch);
		v=clamp(v+sin(angle*51.+p.y*.251)*.00065,.0,1.);
		vec2 page=(origin+vec2(4.)+vec2(u,v)*(size-8.))/vec2(2048.,2608.);
		// Clamp the derivative across the cylindrical join, not across
		// the print. This preserves the type seen at a grazing angle.
		vec2 dx=dFdx(page);
		vec2 dy=dFdy(page);
		if(abs(dx.x)>.21){dx.x=.0;}
		if(abs(dy.x)>.21){dy.x=.0;}
		col=textureGrad(dies,page,dx,dy).rgb;
		float seam_shadow=smoothstep(.494,.499,seam_u);
		col*=clamp(.837+large*.735+micro.b*.207-.15*seam_shadow,.55,1.236);
		float fold=sin(angle*161.+.67*sin(p.y*.026)+large)*.5+.5;
		if(soda){
			col*=.69+.51*penumbra;
			col+=sky*(.092*specular+.043*fresnel);
			rough=.328+.165*large;
			metal=.23;
			depth=.071;
		}else{
			col*=.962+fold*.047;
			rough=.636+.263*large;
			metal=.017;
			col+=sky*(.017*specular+.006*fresnel);
			depth=.157;
		}
		col=mix(col,vec3(.69,.61,.42),clamp(nick*.67+scratch*.18,.0,.81));
	}else if(die==1.||die==15.||die==19.){
		// Grain of the lid is concentric around its moving hinge.
		vec2 r=p.xz-vec2(.0,die==19.?58.:.0);
		float line=length(r)*8.731;
		float swirl=sin(line)*attenuation(line);
		float bare=.5+.5*swirl;
		col=dye*(.437+.415*penumbra+.173*large);
		col+=env*(.326+.191*bare)+sky*scratch*.157;
		metal=.73;
		rough=.316+.207*large+.138*(1.-ao)-.044*bare;
		depth=.226;
		if(die==19.){
			vec2 mark=r/vec2(52.,26.)+.5;
			vec2 coords=(vec2(1556.,1694.)+clamp(mark,.0,1.)*vec2(471.,219.))/vec2(2048.,2608.);
			float ink=(1.-smoothstep(.068,.72,texture(dies,coords).r))*(1.-step(.5,max(abs(mark.x-.5),abs(mark.y-.5))));
			col=mix(col,vec3(.031,.029,.021),ink*(.986+.08*large));
			metal*=1.-ink*.8;
			rough+=ink*.25;
		}
	}else if(die==11. || die==12.){
		// The thicker heel and neck retain the bottle's colour.
		bool water=die==12.;
		float view=pow(facing,1.4);
		float glaze=.46+.26*ray.y+.33*flank;
		float fill=1.;
#ifdef THIN_WALL
		fill=water_fill;
#endif
		// Project the vessel onto world up. Turning it upside down
		// brings the liquid to the neck, leaving the air in the heel.
		vec3 gravity=normalize(vec3(.0,1.,.0)*mat3(MODEL_MATRIX));
		float tilt=length(gravity.xz);
		float along=dot(p,gravity);
		float standing=gravity.y>.0?(water?201.:157.):(water?18.:52.);
		float height=gravity.y*standing+(water?23.:17.)*tilt*tilt+.43*sin(13.*angle);
		float meniscus=line_at(along,height,1.32+.43*fwidth(along))*fill;
		float heel=1.-smoothstep(5.,23.,p.y);
		float trough=smoothstep(.11,.69,abs(ray.y+.14));
		vec3 inside=dye*mix(vec3(.33,.59,.5),vec3(.86,1.17,1.),view);
		col=inside*clamp((water?.97:.76)+.21*large+.19*glaze-.31*heel+.42*meniscus,.23,1.36);
		col+=sky*(.024+.08*meniscus+.085*trough)*view*(water?.63:.29);
		col+=env*((water?.125:.083)+.61*fresnel+.198*specular);
		float throat=smoothstep(174.,239.,p.y);
		float level=fill*(1.-smoothstep(height-.9,height+.9,along));
		float vessel=(water?.286:.551)+.25*level;
		col*=mix(vec3(1.08,1.06,.99),vec3(.50,.624,.741),level);
		col+=vec3(.009,.015,.023)*level;
		col*=water?vec3(.678,.697,.759):vec3(.496,.527,.39);
		col+=sky*(.16*specular+.083*fresnel+.006);
		// The near lip and the refracted far lip only separate at an
		// oblique view. Both disappear when the vessel is empty.
		vec3 eye=VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX);
		float back=height+clamp(65.*dot(normalize(eye),gravity),-15.,15.)*facing;
		float reflection=line_at(along,back,2.72+fwidth(along))*fill;
		col*=1.-.44*line_at(along,height-2.,2.)*fill;
		col+=sky*((.196+.094*flank)*meniscus+.051*reflection);
		vessel+=.17*meniscus;
		transmittance=clamp(vessel+.22*heel+.112*throat+.131*specular+.32*fresnel+.092*level,.26,.973);
		rough=(water?.237:.167)+.079*large+.085*scratch;
		spec=.62;
		depth=water?.098:.049;
		metal=.037;
	}else if(die==16.){
		vec2 s=p.xz;
		float scale=sin(s.y*5.63+1.64*cos(s.x*3.06));
		col*=.8+large*.67+.11*scale*attenuation(s.y*5.63);
		col+=env*(.16+.32*specular)+fresnel*vec3(.184,.234,.316);
		metal=.32;
		rough=.33+.16*large;
		depth=.18;
	}else if(die==13. || die==8. || die==14.){
		bool stewed=die==8.;
		vec2 local=p.xz;
		float vein=sin(local.y*.263+sin(local.x*.296)*1.146+16.36*grain.r);
		float spots=smoothstep(.36,.86,micro.g*.6+grain.b*.5+.16*vein);
		float oil=sin(local.x*.322+.41*local.y+vein+12.*micro.r)*.5+.5;
		float gleam=pow(oil,5.)*spots;
		float offcut=die==13.?.29:(stewed?.156:.091);
		col*=clamp(.932+1.38*large+.184*spots+offcut*vein,.455,1.3);
		col+=vec3(1.,.739,.421)*(.084*specular+.133*gleam+.047*fresnel);
		if(stewed)col+=vec3(.107,.061,.044)*smoothstep(.74,.99,abs(vein))*spots;
		rough=die==13.?.251:.445;
		rough+=large*.175-.143*oil;
		spec=.467;
		offset+=vec2(vein*.11,oil*.27);
		depth=die==13.?.226:.447;
	}else if(die==2.||die==3.||die==10.){
		vec2 weft=vec2(p.x*.786-p.y*.618,p.y*.786+p.x*.618)*6.17;
		float thread=sin(weft.x)*sin(weft.y)*attenuation(weft.x)*attenuation(weft.y);
		col*=clamp(.898+.841*large+thread*(die==3.?.378:.147),.47,1.42);
		if(die==2.){
			float stitch=line_at(abs(p.y-(p.y>100.?168.:51.)),6.93,.5);
			col=mix(col,vec3(.61,.445,.22),.87*stitch*smoothstep(-.5,.15,cos(angle*541.))*attenuation(angle*541.));
		}
		if(die==3.&&abs(p.x)<21.6&&p.z< -30.&&abs(p.y-107.)<18.5){
			vec2 qp=vec2(.5-p.x/43.2,.5-(p.y-107.)/37.);
			vec2 art=(vec2(1552.,2168.)+qp*vec2(480.,410.))/vec2(2048.,2608.);
			col=texture(dies,art).rgb*(.72+.2*thread+.487*large);
		}
		depth=.28;
		rough=die==2.?.548:.71;
		spec=.271;
	}else{
		col*=.85+.671*large;
		col+=sky*(.061*specular+.022*fresnel+.053*scratch);
		rough=.384+.085*large;
		metal=.068;
	}
	if((die==0.||die==10.)&&p.y>247.&&p.y<264.){
		float ribs=angle*351.858;
		float ridges=sin(ribs)*attenuation(ribs);
		col*=1.+.24*ridges;
		offset.x+=ridges*.281;depth=.52;
	}
#ifdef THIN_WALL
	ALPHA=transmittance;
#endif
	ALBEDO=clamp(col*clamp(.173+.89*pow(ao,1.18),.147,1.015),vec3(.0009),vec3(.946));
	ROUGHNESS=clamp(rough,.12,.927);
	METALLIC=metal;
	SPECULAR=spec;
	AO=clamp(.263+.81*ao,.19,1.);
	NORMAL_MAP=vec3(.5+offset*depth,1.);
	NORMAL_MAP_DEPTH=.94;
}
