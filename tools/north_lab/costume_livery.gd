extends RefCounted
# The abandoned bandstand has its own cloth, distinct from the military
# and the street market. Position is the unposed garment in metres.
const SURFACE="""
vec3 velvet(vec3 original,vec3 color,vec3 p,float d,inout float rough,inout float metal){
	float x=abs(p.x);
	float y=p.y;
	bool master=avenue==8;
	float face=smoothstep(-.081,.025,p.z)*(1.-smoothstep(.159,.217,x));
	float collar_rise=smoothstep(1.18,1.468,y);
	float flap=.009+collar_rise*(master?.107:.146);
	float sleeve=smoothstep(.211,.264,x);
	float badge=strip(x-.153,.039,d)*strip(y-1.388,.066,d);
	float satin=smoothstep(-.117,.016,p.z);
	float lapel=strip(x-flap,.032,d)*face*smoothstep(1.166,1.219,y);
	float rim=strip(x-flap-.029,.0028,d)*face*smoothstep(1.156,1.196,y);
	float seam=strip(x-flap+.027,.004,d)*face*collar_rise;
	float yoke=(1.-sleeve)*smoothstep(1.387,1.447,y);
	float lining=(1.-smoothstep(flap-.012,flap-.004,x))*face;
	float fleck=repeated_stitch(p.x+y*.79+p.z*.35,.041,.0013,d);
	float jacquard=max(fleck,repeated_stitch(p.x-y*.79+p.z*.35,.041,.0013,d));
	float wear=clamp(dot(original,vec3(.252,.621,.127))/max(.002,dot(color,vec3(.252,.621,.127))),.246,1.217);
	vec3 pearl=vec3(.678,.539,.366);
	vec3 braid=master?vec3(.524,.297,.077):vec3(.562,.444,.259);
	vec3 fabric=color*(.88+.18*jacquard+.08*satin);
	vec3 panel=master?vec3(.019,.013,.019):vec3(.142,.035,.058);
	float tab=strip(y-1.037,.032,d)*(1.-sleeve);
	float bands=max(strip(y-1.086,.012,d),strip(y-1.116,.004,d))*sleeve;
	float shoulder=strip(y-1.412+.32*(x-.197),.006,d)*sleeve;
	if(master){
		// A three-piece evening tailcoat. The bib tucks under the shawl
		// collar, with a black bow and a pair of brass button rows.
		float bib=face*strip(p.x,.144,d)*smoothstep(1.22,1.32,y);
		fabric=mix(fabric,pearl,bib*lining);
		fabric=mix(fabric,panel,lapel);
		float bow=strip(y-1.411,.011+x*.32,d)*strip(x,.055,d)*face;
		fabric=mix(fabric,panel*.76,bow);
		fabric*=1.-.31*strip(x-.013,.003,d)*bow;
		float silk=strip(y-1.244-.16*(x-.105),.026,d)*strip(x-.134,.038,d)*face;
		fabric=mix(fabric,pearl,silk*(1.-lapel)*.88);
	}else{
		// The second performer wears a diagonally fastened velvet bodice,
		// four falling cords and high turned-back cuffs.
		float slash=strip(p.x-(y-1.191)*.414,.037,d)*face;
		float cords=strip(y-1.30,.105,d)*strip(x,.134,d)*face*repeated_stitch(y-.039*cos(x*25.),.063,.0036,d);
		fabric=mix(fabric,panel,max(lapel,slash)*.956);
		fabric=mix(fabric,braid,cords*.97);
		fabric=mix(fabric,pearl*.83,sleeve*strip(y-1.058,.057,d));
		fabric=mix(fabric,pearl*.62,(1.-face)*yoke*strip(p.x,.135,d)*.57);
	}
	float fastener=face*strip(x-.066,.008,d)*repeated_stitch(y-.013,.083,.008,d)*strip(y-1.194,.164,d);
	float tabline=strip(abs(y-1.037)-.029,.003,d)*(1.-sleeve);
	float badge_rim=strip(y-1.367,.012,d)*badge*face;
	float hardware=max(fastener,badge_rim);
	float braid_mask=max(max(max(rim,seam),max(tabline,shoulder)),bands);
	fabric=mix(fabric,panel,tab*.9);
	fabric=mix(fabric,braid,braid_mask*.834);
	fabric=mix(fabric,braid*1.26,hardware);
	metal=.715*hardware+.217*braid_mask;
	rough=.782-.32*lapel-.354*hardware-.271*braid_mask;
	return fabric*wear;
}
vec3 recital(vec3 p,float d,float grain,bool panel,inout float rough){
	float h=p.y;
	float edge=abs(p.z+.071);
	float x=abs(p.x);
	rough=.746;
	if(avenue==8){
		float side=smoothstep(.144,.199,x)*(1.-smoothstep(.847,.991,h));
		float stripe=side*strip(edge,.014,d);
		vec3 wool=shell_dye*(.86+.164*repeated_stitch(x+.065*sin(h*3.),.018,.0017,d));
		float piping=strip(edge-.012,.0023,d)*side;
		return mix(wool,vec3(.343,.201,.067),.295*stripe+.602*piping)*grain;
	}
	if(panel){
		float a=atan(p.x*.722,p.z+.045)*3.8197;
		float b=h*12.47;
		float braid=strip(h-.721,.004,d)+strip(h-.704,.0026,d);
		float block=abs(fract(a+.5)-.5)+abs(fract(b+.5)-.5);
		float tile=(1.-smoothstep(.307,.397,block))*strip(h-.779,.084,d);
		float dotting=repeated_stitch(a,.5,.069,d*5.)*strip(h-.726,.009,d);
		vec3 velvet_edge=mix(shell_dye,vec3(.26,.122,.10),tile*.703);
		return mix(velvet_edge,vec3(.527,.389,.186),max(braid,dotting)*.974)*(.911+.201*cos(a*4.18879))*grain;
	}
	rough=.511;
	float welt=strip(h-.647,.013,d);
	float seam=strip(x-mix(.168,.12,smoothstep(.15,.697,h)),.0021,d)*(1.-smoothstep(-.13,-.067,p.z));
	return (hose_dye+vec3(.029,.015,.012))*(1.-.49*seam-.61*welt)*grain;
}
"""
