shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Field studies, baked in a small offscreen viewport. All integer
// lattices wrap, including the neighbours used for stalks and stones.
uniform int finish;
uniform int pass_id;
uniform float size_px;
uniform sampler2D elevation : repeat_enable, filter_nearest;
const float T=6.283185307;
vec3 ink(vec2 xy, vec2 n) {
	vec2 v=mod(xy,n)+vec2(5.39,3.71)*float(1+finish);
	vec3 a=fract(v.xyx*vec3(.1431,.1713,.1961)+vec3(.451,.764,.321));
	a+=dot(a,a.yzx+33.33);
	return fract((a.xxy+a.yzz)*a.zyx);
}
vec3 comb(vec2 uv,vec2 n) {
	vec2 t=uv*n;
	vec2 i=floor(t);
	vec2 a=fract(t);
	a=a*a*(3.-2.*a);
	return 2.*mix(
		mix(ink(i,n),ink(i+vec2(1.,0.),n),a.x),
		mix(ink(i+vec2(0.,1.),n),ink(i+vec2(1.),n),a.x),a.y)-1.;
}
float field(vec2 uv,float n) {return comb(uv,vec2(n)).r;}
float inkline(float dist,float w,float aa) {return 1.-smoothstep(w,w+aa,abs(dist));}
// The packed fields are occupancy, lip/highlight, hue and shadow.
// A small number of hand-shaped blades cover each patch. Local curvature
// follows the wind. A mix of growth directions avoids diagonal hatching.
vec4 litter(vec2 uv,float count,float wind,bool broad) {
	vec2 n=vec2(count);
	vec2 anchors=floor(uv*n);
	vec4 v=vec4(0.);
	for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
		vec2 addr=anchors+vec2(float(i),float(j));
		vec3 a=ink(addr,n);
		vec3 b=ink(addr+vec2(.66,.41),n);
		vec2 delta=(uv*n-addr-.13-a.xy*.74);
		float angle=mix((b.x-.5)*2.14+wind,b.x*T,.63);
		vec2 arm=vec2(cos(angle),sin(angle));
		float u=dot(delta,arm);
		float y=dot(delta,vec2(-arm.y,arm.x));
		float t=u/(.29+b.y*.51);
		y-=(a.z-.5)*.53*t*(1.-t);
		float hit=1.-smoothstep(.0,.088,abs(t-.5)-.415);
		float widening=broad? (.105+b.z*.103)*pow(max(1.-abs(t*2.-1.),0.),.62) : (.027+b.z*.025)*(.86-.62*t);
		float aa=count/size_px*.72;
		float cover=hit*inkline(y,max(.0,widening-aa*.48),aa);
		float v0=inkline(y+.02,.0,aa);
		float shadow=hit*inkline(y+.057,widening,aa*2.);
		if(cover>v.x){
			v.xyz=vec3(cover,broad? v0+.24*step(.0,y) : t,a.z);
		}
		v.w=max(v.w,shadow);
	}
	return v;
}
// A distance to a cell edge would produce uniformly sized dots. Keep
// the ridges, individual facets and joints of the larger stones instead.
vec4 splinters(vec2 uv,vec2 n,float sharp) {
	vec2 f=uv*n;
	vec2 center=floor(f);
	float best=4.;
	float second=4.;
	vec2 closest=vec2(0.);
	float colour=0.;
	for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
		vec2 pos=center+vec2(float(i),float(j));
		vec3 a=ink(pos,n);
		vec2 offset=pos+.1+.8*a.xy-f;
		vec2 r=abs(offset);
		float d=mix(length(offset),max(r.x*.91,r.y)+min(r.x,r.y)*.238,sharp);
		if(d<best){
			second=best;best=d;closest=offset;colour=a.z;
		}else{second=min(second,d);}
	}
	return vec4(second-best,colour,dot(closest,vec2(.57,.76)),best);
}
void make_surface(vec2 v,out vec3 pigment,out float h,out float roughness) {
	vec3 patch=comb(v,vec2(4.,5.));
	vec3 wash=comb(v+.28,vec2(11.,14.));
	vec3 scum=comb(v,vec2(32.,37.));
	vec3 fibre=comb(v+.34,vec2(94.,89.));
	vec3 micro=comb(v,vec2(205.,190.));
	vec2 edge=v+scum.rg*.0018+wash.rg*.005+patch.gb*.019;
	float warm=.49*patch.g+.31*wash.r+.20*scum.b;
	float wide=.41*patch.r+.37*wash.b+.22*scum.g;
	float small=.46*fibre.b+.33*scum.r+.21*micro.r;
	float mid=wide*.48+.52*small;
	vec3 c=vec3(.5);
	h=.5;roughness=.81;
	if(finish==0) {
		// Bent grasses. Mass the tufts before adding pale and shaded blades.
		vec3 shade=vec3(.206,.267,.152);
		vec3 yellow=vec3(.482,.495,.276);
		vec3 moss=mix(shade,yellow,.43+warm*.29+wide*.27+small*.108);
		float wind=patch.b*1.9+wash.g*.83;
		vec4 f=litter(v,36.,wind,false);
		vec4 g=litter(v.yx,64.,1.57-wind,false);
		float bed=comb(edge,vec2(102.,30.)).g;
		float line=field(edge,62.)*.027;
		c=moss+.027*bed+line+.041*small;
		c-=.043*f.w+.025*g.w;
		vec3 dry=vec3(.145,.099,.021)*smoothstep(.61,.92,f.z+warm*.51);
		c+=f.x*(.007+.083*f.y+.116*(f.z-.5)+dry);
		c+=g.x*(.039+.07*g.y+.07*(g.z-.49));
		h=.47+wide*.15+bed*.045+small*.087+.082*f.x+.045*g.x;
		roughness=.89-.15*f.x+.065*mid;
	}else if(finish==1){
		// Soft leaf mould, broken needles, curls of fallen leaf and a spine.
		vec4 litterbed=litter(v,31.,wash.g*2.,false);
		vec4 leaf=litter(v+.7,18.,patch.b*2.,true);
		vec4 chips=splinters(edge,vec2(49.,63.),.45);
		float clod=smoothstep(.0,.19,chips.x)*(.28+chips.y*.72);
		float leaves=leaf.x*smoothstep(.02,.82,.44+.46*wash.b+.27*patch.g);
		vec3 loam=vec3(.31,.254,.181)+vec3(.061,.043,.031)*warm;
		c=loam+.079*mid+.029*small+.039*clod-.039*litterbed.w-.034*leaf.w;
		c+=vec3(.122,.093,.067)*litterbed.x*(.17+.85*litterbed.z);
		c=mix(c,vec3(.438,.307,.156)+vec3(.16,.11,.065)*(leaf.z-.28)+.066*leaf.y+.043*small,leaves);
		h=.43+.17*mid+.101*clod+.086*leaves+.056*litterbed.x+.044*small;
		roughness=.935-.092*leaves+.061*small;
	}else if(finish==2){
		// Scree: mix slate splinters, ochre grit and the occasional pale chip.
		vec4 a=splinters(edge,vec2(17.,25.),.71);
		vec4 b=splinters(edge.yx+.002*fibre.gb,vec2(49.,76.),.64);
		float facet=smoothstep(.01,.17,a.x)*(1.-smoothstep(.23,.57,a.w+.085*scum.r));
		float bed=smoothstep(-.29,.35,patch.g*.33+wash.b*.67+a.y-.5);
		float chip=smoothstep(.012,.24,b.x)*(1.-smoothstep(.26,.71,b.w));
		vec3 dust=vec3(.461,.407,.333)+.052*wide+.044*small;
		vec3 grit=vec3(.37,.35,.306)+.216*(b.y-.47)+.044*b.z;
		float sand=smoothstep(-.27,.51,warm+.34*scum.b+.18*a.y);
		c=mix(mix(dust,grit,.57)+chip*.073-.034*(1.-chip),dust+.038*small,.74*sand);
		c=mix(c,vec3(.371,.352,.32)+.164*a.y+.102*a.z+.048*scum.b+.031*warm,facet*bed);
		c-=.05*bed*(1.-facet);
		h=.368+.074*small+.114*chip*(1.-.74*sand)+.21*bed*facet+.064*mid;
		roughness=.91-.153*facet+.033*warm;
	}else if(finish==3){
		// Exposed stratified rock and pale mineral lips on the joints.
		vec2 strata=vec2(edge.x,edge.y-edge.x);
		vec4 rock=splinters(strata,vec2(5.,11.),.88);
		float vein=comb(strata,vec2(6.,52.)).b;
		float quartz=inkline(vein+.155*small-.2,.013,.165)*smoothstep(.14,.58,wide+.29);
		float gap=1.-smoothstep(.0,.055,rock.x);
		float ledge=inkline(rock.x-.055,.0,.068)*max(.0,rock.z+.37);
		float patina=smoothstep(.28,.72,warm+.34*scum.b);
		c=vec3(.401,.396,.374)+.147*(rock.y-.5)+.074*rock.z+.085*mid+.033*vein+.021*fibre.b;
		c+=vec3(.073,.036,-.04)*patina;
		c+=.083*quartz-.112*gap+.124*ledge;
		h=.524+.166*rock.z+.146*(rock.y-.5)+.114*mid+.052*vein-.187*gap+.074*ledge;
		roughness=.835+.082*warm+.09*gap-.11*quartz;
	}else if(finish==4){
		// Dark and light ribbons left behind by water receding over sand.
		float bands=comb(edge,vec2(31.,4.)).b;
		float ripple=sin((edge.x*16.+v.y*2.)*T+.84*bands+warm);
		float crest=smoothstep(.37,1.2,ripple)*(.27+.47*patch.g+.2*wash.r);
		vec4 chips=splinters(edge,vec2(24.,47.),.27);
		float shell=inkline(chips.w-.116,.0,.123)*smoothstep(.77,.941,chips.y-.31*warm)*smoothstep(-.04,.046,chips.z);
		c=vec3(.591,.526,.417)+.042*wide+.033*small+.027*bands+.096*crest+.085*shell;
		c+=vec3(.03,.017,-.017)*warm;
		h=.46+.065*small+.13*crest+.079*ripple+.135*shell+.035*wide;
		roughness=.937+.037*mid-.11*shell;
	}else if(finish==5){
		// Wind-packed snow. Slipping folds and little sastrugi rather
		// than black and white grit. Most of the contrast is in normals.
		vec2 w=edge+patch.gr*.025;
		float slip=comb(w,vec2(31.,7.)).b;
		float flow=comb(w+.22,vec2(67.,13.)).g;
		float lip=smoothstep(.15,.79,slip+.28*flow)*(.32+.54*patch.g+.18*wash.b);
		float brush=comb(edge,vec2(117.,38.)).r;
		float fold=.49*wide+.13*flow+.12*slip+.21*small;
		c=vec3(.836,.861,.883)+.078*fold+.082*lip+.011*brush;
		c+=vec3(.029,.015,.002)*warm;
		h=.472+.246*fold+.274*lip+.087*brush+.086*small;
		roughness=.855+.057*small-.071*flow-.075*lip;
	}else if(finish==6){
		// Rolled asphalt, binder, worn patch edges and bitumen-sealed seams.
		vec2 warp=v+.013*patch.rg+.009*wash.gb+.007*scum.rb+.003*fibre.rg;
		vec4 chunks=splinters(warp,vec2(5.,3.),.65);
		vec4 stone=splinters(v,vec2(138.,135.),.33);
		float chip=smoothstep(.019,.196,stone.x)*(.51+.49*stone.y);
		float join=(1.-smoothstep(.006,.046,chunks.x))*smoothstep(.31,.62,.495+.32*patch.g+.24*wash.g);
		float seal=inkline(chunks.x-.065,.008,.046)*smoothstep(.28,.8,.39+warm);
		float tide=smoothstep(.27,.53,warm+.17*scum.r);
		c=vec3(.285,.279,.268)+.021*wide+.021*small+.042*chip+.024*(stone.y-.5)+.021*(chunks.y-.5);
		c+=vec3(.041,.026,.011)*tide-.08*join-.028*seal;
		h=.473+.055*mid+.089*chip-.126*join+.052*seal;
		roughness=.841+.064*mid+.056*chip-.185*seal-.09*join;
	}else if(finish==7){
		// Independent masks. Do not derive coverage or weather thresholds
		// from the pigment of a building material.
		c=vec3(.5)+.215*patch+.142*wash+.119*scum+.058*fibre+.019*micro;
	}else{
		// Short wavelets and white caps, carried by two moving phases.
		float longwave=comb(edge,vec2(8.,4.)).g;
		float shortwave=comb(edge+patch.rg*.017,vec2(24.,9.)).g;
		float swell=comb(v+patch.gb*.034,vec2(7.,3.)).r;
		float ridge=.43*longwave+.26*shortwave+.26*swell+.19*wide;
		float crest=smoothstep(.19,.61,ridge+.26*small);
		c=vec3(.5+.57*ridge,.5+.76*small,crest);
		h=.5+.49*ridge+.18*small+.114*crest;
		roughness=.214+.076*mid+.156*crest;
	}
	pigment=clamp(c,vec3(.005),vec3(.995));
}

void print_base(vec2 point_uv, out vec4 coat){
	if(pass_id==2){
		vec2 dx=vec2(1./size_px,0.);
		float nx=texture(elevation,point_uv-dx).r-texture(elevation,point_uv+dx).r;
		float ny=texture(elevation,point_uv-dx.yx).r-texture(elevation,point_uv+dx.yx).r;
		vec3 n=normalize(vec3(nx,ny,.529));
		coat=vec4(.5+.5*n.xy,texture(elevation,point_uv).g,1.);
	}else{
		vec3 pigment;
		float h,r;
		make_surface(point_uv,pigment,h,r);
		coat=pass_id==0 ? vec4(pigment,1.) : vec4(h,r,.0,1.);
	}
}

void fragment(){
	vec4 coat;
	print_base(UV,coat);
	COLOR=coat;
}
