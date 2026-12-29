extends RefCounted
# Surface equations shared between skinned outfits and recovered clothes.
# Stockings have an opaque backing. Thread spacing goes soft when it drops
# below a pixel. This avoids unstable transparency order between the legs.
const SURFACE="""
uniform int avenue=-1;
uniform vec3 shell_dye:source_color;
uniform vec3 hose_dye:source_color;

float repeated_stitch(float d,float pitch,float width,float blur){
	float x=abs(fract(d/pitch+.5)-.5)*pitch;
	float yarn=1.-smoothstep(max(.0,width-blur),width+blur,x);
	return mix(yarn,clamp(width*2./pitch,.0,1.),smoothstep(pitch*.13,pitch*.46,blur));
}
float checks(vec2 cloth,float px){
	float a=repeated_stitch(cloth.x,.092,.016,px);
	float b=repeated_stitch(cloth.y,.092,.016,px);
	float line=max(repeated_stitch(cloth.x+.022,.092,.0017,px),repeated_stitch(cloth.y+.022,.092,.0017,px));
	return 1.-.36*a-.26*b+.42*line;
}
"""+preload("res://costume_livery.gd").SURFACE+"""
vec3 city_coat(vec3 original,vec3 color,vec3 p,float d,inout float rough,inout float metal){
	if(avenue<0)return original;
	if(avenue==8||avenue==9)return velvet(original,color,p,d,rough,metal);
	float x=abs(p.x);float h=p.y;
	float front=smoothstep(-.053,.041,p.z)*(1.-smoothstep(.126,.202,x));
	float sleeve=smoothstep(.221,.26,x);
	float cuff=sleeve*(1.-smoothstep(1.059,1.105,h));
	float inner=max(cuff,(1.-sleeve)*(1.-smoothstep(.996,1.04,h)));
	float y=h+.027*sin(p.x*14.+p.z*7.);
	float lit=clamp(dot(original,vec3(.29,.57,.14))/max(.016,dot(color,vec3(.29,.57,.14))),.14,1.31);
	float u=abs(p.x);
	vec3 col=color;
	vec3 trim=vec3(.52,.45,.336);
	float hardware=.0;
	if(avenue==0 || avenue==3){
		// Angled fastening, leather collar, two pocket zips and padded elbow.
		float open=smoothstep(1.22,1.493,h);
		float side=p.x-.087*open+.007;
		float tooth=strip(side,.0037,d)*front;
		float lapel=strip(side+.012,.012,d)*front;
		float dark=(1.-smoothstep(.008,.046,abs(p.x)+.065*(1.-open)))*front;
		float pocket=strip(h-1.133-(x-.086)*.33,.004,d)*strip(x-.125,.048,d)*front;
		float pin=brush(vec2(p.x-.078,h-1.392),vec2(.006,.007))*front;
		col=mix(col,vec3(.041,.026,.02),dark);
		col*=1.-lapel*.48-inner*.33;
		col*=1.-.266*sleeve*strip(h-1.223,.071,d)*repeated_stitch(h+p.z*.2,.019,.002,d);
		if(avenue==3){
			float bib=strip(y-1.34,.047,d);
			col=mix(col,trim,(bib*.78+strip(y-1.406,.005,d))*.92);
			col=mix(col,vec3(.027,.023,.026),strip(y-1.322,.009,d)+cuff);
		}
		hardware=max(pin,max(pocket,tooth*(.63+.37*repeated_stitch(h,.006,.0018,d))));
		rough=.476-.072*front+.18*cuff;
	}else if(avenue==1 || avenue==4 || avenue==7){
		// Fine rib knit, a Breton stripe and a plaited sweater.
		float rib=repeated_stitch(p.x+p.z*.64,.009,.0021,d);
		float edge=strip(h-1.00,.043,d);
		col*=mix(1.08,.817,rib)*(1.-.194*edge);
		if(avenue==4){
			float stripe=repeated_stitch(h-.13*x+.051*p.z,.073,.014,d);
			col=mix(col,vec3(.025,.031,.047),stripe);
		}
		if(avenue==7){
			float cable=repeated_stitch(p.x+.031*sin(62.*h),.099,.005,d);
			col*=1.+cable*.41;
		}
		rough=.846;
	}else if(avenue==6){
		// Muted denim and brass rivets.
		float joint=strip(x-.082,.003,d)+strip(h-1.316,.002,d);
		col*=.84+.48*joint;
		float pocket=strip(x-.102,.053,d)*strip(h-1.28,.038,d)*front;
		col*=1.-pocket*.31;
		hardware=strip(x-.007,.005,d)*front*repeated_stitch(y,.075,.0045,d);
		rough=.736;
	}else{
		float gloss=strip(h-1.30,.097,d)*sleeve;
		if(avenue==2)col=mix(col,trim*.56,smoothstep(.16,.24,x)*.804);
		else col*=1.-.23*max(repeated_stitch(h+p.x+.41*p.z,.085,.0027,d),repeated_stitch(h-p.x+.41*p.z,.085,.0027,d));
		col=mix(col,vec3(.029,.024,.031),inner*.88);
		col=mix(col,trim,strip(h-1.069,.005,d)*sleeve*.736);
		hardware=max(strip(p.x,.004,d)*front,strip(x-.113,.038,d)*strip(h-1.117+.87*(x-.107),.004,d)*front);
		rough=.587-.16*gloss+.19*inner;
	}
	// Welts and scuffed edging catch grazing light on the jacket band.
	if(avenue!=1 && avenue!=4 && avenue!=7){
		float waist=1.007+.008*sin(15.*p.x)+.012*p.z;
		float fold=strip(h-waist,.016,d)*(1.-sleeve);
		float edge=strip(h-waist-.019,.002,d)*(1.-sleeve);
		col*=1.-fold*.297+.17*edge-.186*strip(h-1.183,.025,d)*sleeve;
		if(avenue==0 || avenue==3){
			float fastening=strip(x-.085,.044,d)*front;
			hardware=max(hardware,fastening*strip(h-1.036,.009,d)*repeated_stitch(x,.05,.006,d));
		}
	}
	metal=max(metal,hardware*.65);
	return mix(col,trim*.81,hardware)*lit;
}
vec3 city_bottom(vec3 p,float d,float fibre,bool panel,inout float rough){
	float y=p.y;float x=abs(p.x);
	float u=x-mix(.172,.109,smoothstep(.141,.76,y));
	float z=p.z+mix(.082,.04,smoothstep(.175,.505,y));
	float front=smoothstep(-.001,.065,z);
	float leg_width=.058+.032*smoothstep(.527,.757,y);
	float knee=brush(vec2(u,y-.49),vec2(.058,.082))*front;
	float side=abs(u)/leg_width;
	float grain=clamp(.838+.323*fibre,.78,1.2);
	if(avenue==8||avenue==9)return recital(p,d,grain,panel,rough);
	bool shorts=avenue==2 || avenue==7;
	float hem=.689-.039*front+.014*abs(u)/.076+.004*sin(p.x*38.);
	if(panel||(shorts && y>hem)){
		float fold=.0;
		vec3 cloth=shell_dye;
		float edge=.0;
		if(shorts){
			edge=strip(y-hem,.019,d);
			float seam=strip(p.z+.044,.006,d)*smoothstep(.121,.172,x);
			float welt=strip(y-hem-.019,.0021,d);
			cloth*=1.-seam*.34+.43*edge+.23*welt;
			if(avenue==7)cloth*=.84+.31*repeated_stitch(x+.13*z,.009,.003,d);
			// Yoke at the back, oblique pockets in front. Broken stitch
			// spacing filters down to a continuous edge at street distance.
			float hip=strip(x-.135,.069,d);
			float line=y-.897+.49*(x-.103);
			float pocket=hip*strip(line,.004,d)*front;
			float back=strip(y-.817,.057,d)*strip(x-.096,.061,d)*(1.-front);
			float thread=max(hip*strip(line-.008,.0017,d)*front,strip(back-.38,.23,d));
			float fly=strip(x-.017,.0025,d)*strip(y-.884,.088,d)*front;
			cloth*=1.-.54*pocket+.29*thread-.12*back-.41*fly;
			cloth*=.886+.145*smoothstep(.742,.813,y)+.096*cos(125.*y+p.z*24.)*hip*.529;
			rough=.78;
		}else if(avenue==1 || avenue==5){
			float bias_pos=p.x+.6*p.z;
			float wave=p.y-.064*p.x;
			if(avenue==1)cloth*=checks(vec2(bias_pos,wave),d);
			else cloth*=.95+.083*repeated_stitch(bias_pos+wave,.018,.003,d);
			float overlap=strip(p.x+.118+(y-.8)*.244,.009,d)*front;
			float brass=strip(p.x+.103+(y-.8)*.244,.005,d)*front*repeated_stitch(y,.057,.005,d);
			cloth=mix(cloth*(1.-.31*overlap),vec3(.469,.344,.181),brass);
			rough=.82;
		}else if(avenue==3 || avenue==6){
			float zip=strip(p.x-.067,.0039,d)*front;
			float seam=strip(x-.149,.0022,d)*front;
			cloth=mix(cloth*(1.-.32*seam),vec3(.292,.253,.184),zip);
			rough=.434;
		}else{
			float phi=atan(p.x* .72,p.z+.042);
			fold=cos(16.*phi+.18)*.18;
			float line=strip(y-.71,.003,d)+strip(y-.724,.0017,d);
			cloth=mix(cloth,vec3(.249,.214,.192),line*.687);
			rough=.802;
		}
		float belt=strip(y-.967,.019,d);
		float keeper=strip(x-.127,.012,d)*strip(y-.967,.027,d);
		float pin=strip(p.x+.022,.032,d)*strip(y-.967,.015,d)*front;
		cloth=mix(cloth,vec3(.021,.014,.014),.78*belt*(1.-keeper));
		cloth=mix(cloth,vec3(.37,.29,.155),pin*.66);
		float creases=sin(48.*p.y+34.*p.z+18.*p.x)*.071+sin(105.*y-43.*p.x)*.031;
		cloth*=.91+.09*grain+creases*smoothstep(.712,.818,y);
		return cloth*grain*(.7+.3*smoothstep(.66,.89,y)+fold)*(.731+.269*(1.-smoothstep(.862,1.018,y)));
	}
	// Shading of the backing changes with the fibre density. No alpha blend.
	vec3 hose=hose_dye;
	float translucent=(avenue==0||avenue==3||avenue==6)?.246:avenue==5?.15:.046;
	vec3 layer=vec3(.255,.152,.123);
	vec3 nylon=mix(hose,layer,translucent*clamp(1.-.6*side+.23*knee,.02,1.));
	float line=.0;
	if(avenue==2){
		line=max(repeated_stitch(y*.73+u,.051,.0015,d),repeated_stitch(y*.73-u,.051,.0015,d));
	}else if(avenue==3){
		vec2 dots=vec2(u+y*.5,y)/vec2(.037,.026);
		float fade=1.-smoothstep(.003,.012,d);
		line=(1.-smoothstep(.079,.125,length(fract(dots)-.5)))*fade;
	}else if(avenue==4){
		line=repeated_stitch(u+p.z*.6,.014,.0031,d);
	}else if(avenue==7){
		line=repeated_stitch(u+.008*sin(y*73.),.026,.0033,d);
	}else if(avenue==6){
		line=strip(u+.004,.0023,d)*(1.-front);
	}
	float elastic=strip(y-.643,.016,d)*(shorts?.0:1.);
	rough=avenue==7?.85:.559+.055*line;
	float sheen=pow(clamp(1.-abs(u-.022)/leg_width,.0,1.),2.)*front;
	float shadow=smoothstep(.586,.733,y)*.242;
	return nylon*(1.-.68*line-.24*elastic+.28*knee+.237*sheen-shadow)*grain;
}
"""
