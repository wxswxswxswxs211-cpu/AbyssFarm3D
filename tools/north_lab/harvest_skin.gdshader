shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// The orchard, split logs and caught game all use the same daylight
// and mm-scale relief. Keep age on the item, including left-hand copies.
instance uniform float ripeness=0.;
uniform sampler2D field : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cavities : hint_default_white,filter_linear_mipmap,repeat_disable;
varying vec3 p;
varying vec3 pigment;
varying flat float finish_id;
varying vec2 uv_ao;
varying float mesh_chart;
varying flat float first_chart;

void vertex(){
	p=VERTEX*1000.;
	pigment=pow(max(COLOR.rgb,vec3(.0003)),vec3(2.18));
	finish_id=floor(UV2.x);
	mesh_chart=floor(CUSTOM0.y);
	first_chart=mesh_chart;
	uv_ao=vec2(CUSTOM0.x,fract(CUSTOM0.y));
}

float seed_at(vec2 q){
	vec3 v=fract(q.xyx*vec3(.11417,.83239,.1796));
	v+=dot(v,v.zyx+31.159);
	return fract((v.x+v.z)*v.y);
}
float mottling(vec2 p0){
	vec2 q=floor(p0);
	vec2 u=fract(p0);
	u=u*u*(3.-2.*u);
	return mix(mix(seed_at(q),seed_at(q+vec2(1.,.0)),u.x),
		mix(seed_at(q+vec2(.0,1.)),seed_at(q+1.),u.x),u.y);
}
float clarity(float a){return 1.-smoothstep(.51,2.87,fwidth(a));}
float narrow(float d,float width){return 1.-smoothstep(.0,width,abs(d));}

void fragment(){
	float f=finish_id;
	bool seam=abs(mesh_chart-first_chart)>.002||fwidth(mesh_chart)>.002;
	float occ=seam?.949:texture(cavities,uv_ao).r;
	if(seam){
		vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
		if(dot(face,face)>1.e-28){
			face=normalize(face);
			if(dot(face,VIEW)<.0){face=-face;}
			NORMAL=normalize(mix(face,NORMAL,smoothstep(.61,.94,dot(face,NORMAL))));
		}
	}
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.09);
	// Three oblique coordinates keep the texture attached when an
	// irregular surface turns away from a planar projection.
	vec2 pos=vec2(p.x-.561*p.z,p.y+.31*p.z);
	vec2 cut=p.xz+vec2(.28,.45)*p.y;
	vec4 clouds=texture(field,pos*.0053);
	vec4 touch=texture(honing,cut*.0398);
	float grain=mottling(cut*.107);
	float cloud=mottling(pos*.0326+2.*(clouds.r-.5));
	float hair=texture(field,pos*.0274).b-.5;
	vec3 col=pigment;
	vec2 bump=(touch.rg-.5)*.128;
	float sheen=.262;
	float rough=.653;
	float theta=atan(p.x+.00001,p.z+.00001);
	if(f>=20.){
		// Bloom, russet and a shaded pole. The tint varies around each
		// individual fruit, clear of the serrated leaf and stalk.
		bool pome=f<=21.;
		bool apple=f==20.;
		float wide=pome?42.:29.;
		float r=length(p.xz);
		float profile=clamp(p.y/(apple?81.:pome?95.:f==22.?60.4:54.),.0,1.);
		float pole=1.-smoothstep(.0,.51,r/wide);
		float heat=cloud*.64+.36*mottling(pos*.083+p.z*.012);
		float speck_xy=mottling(p.xy*.744+p.z*.072);
		float speck_yz=mottling(p.yz*.856+p.x*.129);
		float speck_xz=mottling(p.xz*.61-p.y*.148);
		float dust=(speck_xy+speck_yz+speck_xz)/3.;
		float fibre=theta*51.+p.y*.073+cloud*2.97+grain*.631;
		float stria=sin(fibre)*clarity(fibre);
		float freckles=smoothstep(.697,.873,dust+.048*hair)*(1.-smoothstep(1.15,3.82,fwidth(pos.y)+fwidth(cut.y)));
		if(apple){
			float sun=smoothstep(.11,.88,.516+.316*sin(theta-.59)+.511*(heat-.43)+.021*stria+.29*profile);
			col=mix(vec3(.576,.276,.042),vec3(.433,.033,.021),sun);
			col=mix(col,vec3(.242,.006,.021),smoothstep(.53,.97,sun)*(.81-.489*heat));
			col=mix(col,vec3(.46,.32,.092),smoothstep(.58,1.,pole)*.63);
			col*=.912+.021*stria+.053*sin(11.*theta+profile+2.*heat);
			rough=.356+.173*heat;
			sheen=.398;
		}else if(pome){
			float blush=smoothstep(.483,.982,.28+.42*cos(theta-1.24)+.47*(heat-.45)+.18*(1.-profile));
			col=mix(vec3(.233,.281,.036),vec3(.64,.45,.097),clamp(.75+heat*.67-.64*profile,.0,1.));
			col=mix(col,vec3(.497,.112,.014),blush*.94);
			float russet=smoothstep(.64,.882,.26*grain+.42*dust+.51*pole+.18*cloud);
			col=mix(col,vec3(.175,.074,.019),russet*.83);
			rough=.532+.167*heat;
		}else{
			float seam_d=1.-cos(theta-3.51+.27*profile);
			float crease=exp2(-seam_d*288.);
			float side=smoothstep(.17,.97,.37+.34*cos(theta+.51)+heat*.24);
			col*=.41+.85*side+.32*heat;
			col+=vec3(.068,.032,.057)*side;
			vec3 bloom=f==22.?vec3(.425,.202,.196):vec3(.128,.137,.226);
			float wax=smoothstep(.193,.938,heat+.31*grain+.063*dust);
			col=mix(col,bloom,wax*(f==22.?.36:.726));
			col*=1.-crease*.48;
			rough=.32+.26*wax;
			sheen=.448-.086*wax;
			bump.x+=.11*crease;
		}
		col*=.773+.343*heat+.087*hair+.18*(dust-.5);
		if(f==21.)col=mix(col,vec3(.106,.052,.006),freckles*.779);
		else col=mix(col,vec3(.64,.492,.274),freckles*(apple?.64:pome?.39:.136));
		col*=1.-.47*pole;
		col+=grazing*(pome?vec3(.079,.049,.024):vec3(.058,.051,.079));
		bump=vec2(.031*(speck_xy-.5)+.036*hair,.008*stria+.117*(dust-.5))*(pome?1.:.51);
		if(ripeness>.5){
			float w=theta*28.+3.46*grain+6.142*heat+p.y*.104;
			float shrivel=sin(w)*clarity(w);
			float wrinkle=smoothstep(.12,.91,shrivel*.47+.49);
			bump+=vec2(.17*shrivel,grain*.14-.079);
			if(ripeness<1.5){
				vec3 amber=mix(vec3(.087,.022,.006),vec3(.492,.169,.027),heat);
				col=mix(col*(pome?.67:.39),amber,pome?.71:.301);
				col*=.386+.41*wrinkle+.29*grain+.147*profile;
				rough=.61;
			}else{
				float soft=smoothstep(.29,.73,heat+.19*grain+.074*shrivel);
				col=mix(col*.51,vec3(.059,.034,.011)*(.39+.84*grain),soft);
				float mould=smoothstep(.839,1.13,.531*dust+.27*grain+.154*(hair+.5)+.67*heat);
				col=mix(col,vec3(.321,.279,.188),mould*.87);
				col*=.74+.32*wrinkle;
				rough=.75-.21*soft+.27*mould;
			}
		}
	}else if(f==19.){
		float ribs=p.z*3.57-abs(p.x-.21*p.z)*.87+cloud;
		col*=.683+.624*cloud+.14*sin(ribs)*clarity(ribs);
		col+=vec3(.071,.073,.017)*grazing;
		if(ripeness>.5)col*=vec3(.763,.46,.35);
		rough=.522;
	}else if(f==8.||f==9.){
		bool grilled=f==9.;
		vec2 q=cut*.061;
		float pattern=mottling(q*.958+grain*.496);
		float undulation=mottling(vec2(p.x*.024+p.y*.051,p.z*.081)+.57*pattern);
		float fibre=1.428*p.x+.47*p.z+.811*p.y+undulation*24.+6.66*grain;
		float shred=sin(fibre)*clarity(fibre);
		float knot=abs(pattern+.314*(grain-.5)-.504);
		float white=(1.-smoothstep(.0,.066,knot))*.34*smoothstep(.24,.82,grain);
		float rim=1.-smoothstep(-.692,-.546,cos(theta)+.29*undulation+.209*grain+.012*shred);
		float feather=mottling(vec2(q.x*.71,q.y*2.41)+.79*pattern);
		float fleck=clamp(rim+white*white+.32*smoothstep(.64,.91,feather),.0,1.);
		if(grilled){
			float sear=p.x*.224+p.y*.172+1.46*pattern+.89*grain;
			float charred=smoothstep(.37,.84,undulation*.61+.391*grain+.226*sin(sear));
			col*=.596+1.23*pattern+.163*shred;
			col=mix(col,vec3(.598,.239,.071),fleck*.82);
			col=mix(col,vec3(.026,.011,.004),charred*.933);
			rough=.322+.392*charred;
		}else{
			col*=.573+.551*undulation+.31*grain+.046*shred;
			col=mix(col,vec3(.811,.452,.296),fleck*.816);
			col+=white*vec3(.31,.155,.119);
			rough=.253+.27*grain+.079*fleck;
		}
		col*=.962+hair*.281+.14*(feather-.5);
		bump+=vec2(.018*shred,.105*(grain-.5));
		sheen=.423;
	}else if(f==6.){
		vec2 c=p.xz-vec2(6.47,-9.86);
		float phase=length(c)*1.874+.391*grain+1.76*sin(theta*2.)+1.54*cloud;
		float years=sin(phase)*clarity(phase);
		col*=.744+.183*cloud+.162*hair-.173*years;
		float split=narrow(p.x-1.48*p.z+grain+2.*cloud,1.17)*smoothstep(28.,66.,p.z);
		col*=1.-.86*split;
		rough=.79;
		bump+=vec2(years*.059,.266*hair);
	}else if(f==18.){
		float twist=p.y*2.697+theta*27.;
		col*=.814+.32*cloud+.196*sin(twist)*clarity(twist);
		bump+=vec2(.07*cos(twist),.097*sin(twist))*clarity(twist);
	}else{
		vec2 qr=vec2(p.x+.379*p.z,p.y-.054*p.x);
		float shift=1.47*cloud+sin(.033*p.y+.37*theta)*.72;
		float fibre=mottling(vec2(qr.x*.813+shift,qr.y*.037));
		float stripe=mottling(vec2(qr.x*.132+cloud,qr.y*.016));
		float groove=smoothstep(.52,.83,stripe*.47+fibre*.54+.08*grain);
		if(f==4.){
			float s=mottling(vec2(qr.x*.056,p.y*.252+1.32*stripe+.29*fibre));
			float streak=smoothstep(.664,.89,s+.109*grain)*smoothstep(.153,.673,stripe);
			col*=.493+.714*cloud+.272*stripe+.321*hair;
			col=mix(col,vec3(.152,.111,.077),groove*.6);
			col*=1.-.693*streak;
			bump+=vec2(fibre-.5,s-.54)*.33;
		}else if(f==5.){
			col*=.586+.247*stripe+.331*fibre+.433*grain;
			bump+=vec2(fibre-.5,hair)*.15;
		}else{
			float fleck=smoothstep(.76,.99,.51*grain+.44*fibre+.29*cloud);
			col*=.531+.42*stripe+.54*fibre+.352*hair;
			col=mix(col,vec3(.357,.202,.076),fleck*.63);
			col*=1.-.621*groove;
			bump+=vec2(fibre-.5,stripe-.5)*.261;
		}
		rough=.768+.096*stripe;
	}
	ALBEDO=clamp(col*clamp(.136+.914*pow(occ,1.13),.119,1.),vec3(.001),vec3(.94));
	SPECULAR=sheen;
	ROUGHNESS=clamp(rough,.119,.944);
	AO=clamp(.27+.81*occ,.2,1.);
	NORMAL_MAP=vec3(.5+bump,1.);
}
