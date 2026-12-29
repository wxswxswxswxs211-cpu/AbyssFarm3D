shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Offline pigment and relief study. Never attached to a runtime object.
// Wrap the integer lattice, including the derivatives at the repeat edge.
uniform int finish;
uniform float size_px;
uniform int pass_id;
uniform sampler2D elevation : repeat_enable, filter_nearest;
const float T=6.283185307;
float cell(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float around(vec2 p,vec2 rings){
	return cell(mod(p,rings)+vec2(17.23*float(finish)+12.31,4.74));
}
float wash(vec2 p,vec2 rings){
	vec2 x=p*rings;
	vec2 f=fract(x);
	f=f*f*(3.-2.*f);
	vec2 a=floor(x);
	float a0=around(a,rings);
	float a1=around(a+vec2(1.,0.),rings);
	float b0=around(a+vec2(0.,1.),rings);
	float b1=around(a+vec2(1.),rings);
	return mix(mix(a0,a1,f.x),mix(b0,b1,f.x),f.y)*2.-1.;
}
float stain(vec2 p,float n){
	return wash(p,vec2(n));
}
float mark(float x,float aa){
	return 1.-smoothstep(0.,aa,abs(x));
}
float rim(float x,float width,float aa){
	return 1.-smoothstep(width,width+aa,abs(x));
}
float along(vec2 p){
	return wash(p,vec2(4.,112.))*.61+wash(p,vec2(9.,43.))*.39;
}
float line_age(vec2 p){
	float turn=wash(p,vec2(3.,6.))*.006;
	return wash(p+vec2(turn,0.),vec2(57.,4.));
}
void make_surface(vec2 uv,out vec3 pigment,out float h,out float gloss){
	// No shared dirt layer. These slow fields describe shades in the mix,
	// direction of brush travel or long changes in the drying of a surface.
	vec2 v=uv;
	float warm=stain(v+.17,4.);
	float area=.65*wash(v,vec2(5.,3.))+.35*stain(v+.31,9.);
	vec2 bend=vec2(area,warm)*.017;
	vec2 q=v+bend;
	float body=.53*stain(q,13.)+.31*stain(q,29.)+.16*stain(q,61.);
	float small=stain(q,93.)*.7+stain(v,174.)*.3;
	float l=.86;
	vec3 dye=vec3(0.);
	h=.5;
	gloss=.9;
	if(finish==0 || finish==8){
		// Dry limewash vs. warm, trowelled plaster with broken overlapping
		// blades. The edge sits in the relief much more than in the colour.
		float comb=wash(q+vec2(0.,.035*area),vec2(12.,39.));
		float stroke=wash(v+vec2(.07*body,.042*area),vec2(8.,15.));
		float lip=mark(stroke-.2,.13)*smoothstep(.03,.44,comb);
		float cloud=area*.38+body*.34+comb*.28;
		float tint=finish==0?.078:.1;
		l=(finish==0?.893:.842)+tint*cloud+stroke*.019+small*.014+lip*.021;
		dye=vec3(.022,.007,-.021)*warm;
		h=.48+.083*body+.029*small+.086*comb+.142*lip;
		gloss=.912+.038*stroke+.023*body;
	}else if(finish==1 || finish==2 || finish==12 || finish==18){
		// Rolled paint, fired enamel, brushed work steel and hot zinc.
		float brush=along(v+vec2(0.,.002*area));
		float scuff=mark(wash(v+vec2(0.,v.x),vec2(12.,62.)),.13)*smoothstep(.22,.67,body);
		float run=line_age(q);
		if(finish==1){
			l=.871+.051*area+.026*run+.029*body+.012*small;
			dye=vec3(.016,-.006,-.025)*area;
			h=.5+.09*run+.024*body+.052*small;
			gloss=.661+.075*area+.047*run;
		}else if(finish==2){
			float pool=wash(v,vec2(5.,13.))*.5+.5*body;
			l=.912+.027*pool+.019*area+.013*brush-.026*scuff;
			h=.492+.047*pool+.014*small-.055*scuff;
			gloss=.427+.066*pool+.045*area+.062*scuff;
		}else if(finish==12){
			float oxide=smoothstep(.39,.77,.67*area+.2*run+.29*body);
			l=.834+.045*area+.044*body+.036*brush+.047*scuff-.09*oxide;
			dye=mix(vec3(-.019,-.002,.013)*warm,vec3(.047,-.028,-.073),oxide);
			h=.51+.064*brush-.074*scuff+.037*area+.021*small;
			gloss=.545+.072*body+.034*brush+.129*oxide;
		}else{
			float frost=wash(q,vec2(22.,18.));
			float spangle=floor((frost*.52+body*.29+area*.19)*7.)/7.;
			l=.854+.088*spangle+.021*warm+.022*brush;
			dye=vec3(-.021,-.009,.014)*frost;
			h=.51+.082*spangle+.026*brush;
			gloss=.399+.134*spangle+.047*brush;
		}
	}else if(finish==3 || finish==4 || finish==10 || finish==16){
		// Sheets, acoustic panels, domestic glazed squares or a bigger
		// slip-resistant quarry tile. Each course has aligned narrow joints.
		vec2 n=finish==3?vec2(7.):(finish==4?vec2(8.):(finish==10?vec2(14.):vec2(10.)));
		vec2 px=(v+vec2(.145,.069))*n;
		vec2 id=floor(px);
		vec2 f=fract(px);
		vec2 b=min(f,1.-f)*min(size_px,818.)/n;
		float nearest=min(b.x,b.y);
		float tile=around(id,n)*2.-1.;
		float tone=around(id+vec2(17.,29.),n)*2.-1.;
		float pock=clamp(1.-smoothstep(.8,3.9,nearest+.11*small),.0,1.);
		float grout=1.-smoothstep(.06,finish==3?1.03:1.45,nearest);
		float edge=mark(nearest-1.6,1.1);
		if(finish==3){
			float swirl=wash(v+vec2(warm*.071,body*.026),vec2(17.,53.));
			l=.879+.022*area+.018*tile+.026*swirl+.017*small-.087*grout;
			h=.52+.019*swirl+.013*small-.162*grout;
			gloss=.613+.043*tile+.056*swirl+.122*grout;
		}else if(finish==4){
			// Striated wood-wool slab. No rows of punched black holes.
			float strand=wash(v+vec2(warm*.024,0.),vec2(54.,136.));
			l=.908+.033*tile+.02*body+.021*strand-.143*grout;
			h=.523-.263*grout+.054*strand+.018*small;
			gloss=.93+.035*strand;
		}else{
			bool fired=finish==10;
			float wobble=(f.x-.5)*tone+(f.y-.5)*tile;
			float scale=fired?.31:.42;
			l=(fired?.856:.813)+scale*(.094*tile+.082*body+.051*area+.048*small)+.022*edge;
			l=mix(l,(fired?.71:.644)+.026*small,grout);
			dye=(1.-grout)*tone*vec3(.019,.003,-.027);
			h=.56-.298*pock-.065*grout+.083*wobble+.032*area+small*(fired?.014:.058);
			gloss=(fired?.404:.759)+.076*tile+.061*area+.037*body+(fired?.342:.117)*grout;
		}
	}else if(finish==5 || finish==14 || finish==23){
		// Honed precast, structural concrete and a large-scale neutral
		// field for terrain mixing. Broad pale veins, no black pits.
		float swirl=wash(q+vec2(.016*body,.03*area),vec2(9.,12.));
		float vein=mark(swirl+.17*warm,.138)*smoothstep(-.39,.35,area);
		float stria=wash(v+vec2(0.,area*.018),vec2(4.,27.));
		if(finish==23){
			pigment=vec3(.684+.218*area+.143*body+.059*small,.64+.21*warm+.142*stria,.661+.23*body+.141*small);
			h=.45+.11*body+.076*small;
			gloss=.89+.073*area;
			return;
		}
		float cast=finish==14?1.:0.;
		float run=line_age(v);
		l=mix(.853,.799,cast)+.057*area+.045*body+.023*small+.021*stria+cast*.029*run+.022*vein;
		dye=vec3(.021,.004,-.024)*warm;
		h=.521+.085*body+.065*small+.036*stria+.052*vein+.05*run;
		gloss=.816+.064*cast+.048*body+.033*small;
	}else if(finish==6 || finish==9 || finish==20){
		// Long rings are bent around knots, laid up as sheets for veneer,
		// and cut into weatherboards only on sawn timber.
		float boards=finish==9?18.:(finish==20?10.:4.);
		float row=floor((v.y+.014)*boards);
		float across=fract((v.y+.014)*boards);
		float shade=around(vec2(row,2.),vec2(boards,5.));
		float shift=around(vec2(row,4.),vec2(boards,7.));
		vec2 wood=vec2(fract(v.x+shift),v.y);
		vec2 eye=vec2(wood.x-.51,across-.49);
		float knot=exp(-dot(eye*vec2(24.,2.86),eye*vec2(24.,2.86)))*smoothstep(.51,.85,shade);
		float curl=wash(wood,vec2(3.,13.));
		wood.y+=.004*area+.0035*curl+.019*knot*(across-.47)+.002*body;
		float rings=.66*wash(wood,vec2(7.,151.))+.34*wash(wood,vec2(4.,63.));
		float late=pow(.5+.5*cos(T*(wood.y*72.+.138*rings+.235*curl)),4.);
		float narrow=wash(wood,vec2(13.,273.));
		float wide=wash(wood,vec2(3.,29.));
		float border=min(across,1.-across)*min(size_px,730.)/boards;
		float seam=finish==9?1.-smoothstep(.0,1.41,border):0.;
		float lift=finish==9?mark(border-1.53,1.14):0.;
		float strip=shade-.5;
		l=(finish==9?.795:(finish==20?.879:.854))+.089*strip+.029*area+.065*rings+.038*wide+.027*narrow-.041*late-.107*knot-.196*seam+.038*lift;
		dye=vec3(.019,.004,-.018)*(.57*wide+1.39*strip);
		h=.556+.058*rings+.046*narrow-.053*late-.324*seam+.016*lift-.031*knot;
		gloss=(finish==9?.765:(finish==20?.638:.517))+.046*wide+.061*rings+.072*seam;
	}else if(finish==7 || finish==13){
		// Warp and weft are offset on opposing diagonals. Most of the
		// thread reads through relief, not high-contrast dyed pixels.
		float twill=finish==7?1.:0.;
		float threads=finish==7?94.:74.;
		float a=sin(T*(v.x*threads+.19*body));
		float b=sin(T*(v.y*threads+.17*area));
		float c=sin(T*((v.x-v.y)*29.+.27*body+.1*area));
		float weave=a*.43+b*.42+c*.15;
		float warp=wash(q,vec2(48.,5.));
		float fold=wash(q,vec2(7.,2.));
		l=.842+.039*twill+.036*warp+.048*fold+.037*body+.022*small+.032*weave;
		h=.5+.154*weave+.044*warp+.027*small;
		gloss=.914+.052*warp+.03*weave;
		dye=vec3(.021,.007,-.015)*area;
	}else if(finish==11){
		// Running bond. 260 mm module by 82 mm course, metric even
		// where the player can compare it to a window.
		vec2 n=vec2(12.,38.);
		vec2 p=v*n+.147;
		p.x+=.5*mod(floor(p.y),2.);
		float fired=around(floor(p),n)*2.-1.;
		float clay=around(floor(p)+vec2(2.,7.),n)*2.-1.;
		vec2 dist=min(fract(p),1.-fract(p))*min(size_px,818.)/n;
		float border=min(dist.x,dist.y)+.37*small+.24*body;
		float joint=1.-smoothstep(.29,1.41,border);
		float bevel=1.-smoothstep(.67,2.61,border);
		float clay_face=.799+.076*fired+.052*area+.047*body+.044*small;
		l=mix(clay_face,.653+.035*body,joint);
		dye=mix(clay*vec3(.028,.004,-.031),vec3(-.024,.057,.091),joint);
		h=.61-.312*bevel-.08*joint+.061*small+.045*body+.041*fired;
		gloss=.864+.053*fired+.063*joint+.033*body;
	}else if(finish==15){
		float drift=wash(q+vec2(0.,v.x),vec2(3.,19.));
		float ridge=smoothstep(.01,.23,drift+.2*body);
		l=.919+.046*area+.032*drift-.025*ridge+.022*small;
		dye=vec3(-.019,-.006,.017)*(.51+area);
		h=.5+.166*area+.127*drift+.052*small-.043*ridge;
		gloss=.772+.068*area+.042*small;
	}else if(finish==17 || finish==19 || finish==22){
		if(finish==17){
			// Broken creases in worn but cared-for leather.
			float crease=mark(stain(q+.011*body,13.)+.23*small,.19);
			float polish=smoothstep(.12,.66,area);
			l=.836+.073*area+.055*body+.034*small-.058*crease;
			dye=vec3(.031,.007,-.017)*warm;
			h=.536+.055*small+.061*body-.127*crease;
			gloss=.683-.206*polish+.077*body;
		}else if(finish==19){
			l=.776+.032*area+.027*body+.018*small;
			h=.495+.029*small+.026*body;
			gloss=.779+.054*area+.046*body;
		}else{
			l=.919+.028*area+.028*along(q)+.019*body;
			h=.513+.07*along(v)+.026*body;
			gloss=.898+.054*small;
			dye=vec3(.025,.007,-.029)*warm;
		}
	}else if(finish==21){
		float across=fract(v.x*9.+.3);
		float border=min(across,1.-across)*min(size_px,635.)/9.;
		float up=1.-smoothstep(.63,2.31,border);
		float groove=mark(border-3.01,1.74);
		float run=line_age(q);
		float strip=around(vec2(floor(v.x*9.+.3),2.),vec2(9.,7.))-.5;
		l=.828+.079*strip+.033*area+.044*run+.032*body+.086*up-.064*groove;
		dye=vec3(.031,.006,-.025)*body;
		h=.378+.453*up-.056*groove+.026*body+.031*run;
		gloss=.633+.101*run+.054*body;
	}else if(finish==24){
		// Cleaved pale stone with a few thrust seams and veins of calcite.
		vec2 slices=vec2(v.x,v.y-v.x+.027*area+.024*warm);
		float sediment=.61*wash(slices,vec2(4.,33.))+.39*wash(slices,vec2(13.,74.));
		float belt=wash(slices,vec2(2.,8.))+.126*body+.074*sediment;
		float silk=rim(belt+.24,.004,.062)*smoothstep(-.32,.47,warm);
		float fault=mark(belt-.49,.043)*smoothstep(.18,.68,area);
		float pock=smoothstep(.46,.93,body*.83-small*.41);
		l=.843+.105*sediment+.097*area+.068*body+.031*small+.126*silk-.113*fault-.112*pock;
		dye=vec3(.038,.012,-.029)*belt+vec3(.032,.008,-.016)*silk;
		h=.516+.103*body+.064*sediment-.129*fault+.016*silk+.054*small-.112*pock;
		gloss=.778+.073*area-.16*silk+.053*body;
	}else if(finish==25){
		// Split flagstones staggered in courses with a little sand and
		// a broad dark stain. Chipped mortar is lower than the slab.
		vec2 rings=vec2(6.,9.);
		vec2 laid=v+vec2(small,stain(q+.62,62.))*.0016;
		vec2 cut=laid*rings;
		cut.x+=.23*mod(floor(cut.y),3.);
		vec2 px=min(fract(cut),1.-fract(cut))*size_px/rings;
		float seam=min(px.x,px.y);
		float sand=1.-smoothstep(.33,1.88,seam);
		float block=around(floor(cut),rings)-.5;
		float edge=mark(seam-2.24,1.81);
		float tint=wash(q,vec2(11.,6.));
		float low=smoothstep(.22,.71,area-.36*body);
		l=.761+.142*block+.088*tint+.066*body+.039*small-.053*low-.218*sand+.067*edge;
		dye=vec3(.039,.013,-.023)*(block+warm*.44)+vec3(.031,.008,-.029)*sand;
		h=.579-.393*sand-.072*edge+.058*small+.061*tint+.112*block;
		gloss=.841+.057*body+.046*small-.154*low+.081*sand;
	}else if(finish==26){
		// Earth packed by tyres. Thin moss, dried clay and a trace of straw.
		float broken=stain(q+.14,38.);
		float under=area*.84+.51*body+.193*broken;
		float moss=smoothstep(.064,.73,under);
		float fleck=wash(q+vec2(.513,-.28),vec2(63.,127.));
		float straw=mark(fleck-.28,.19)*smoothstep(.31,.628,body);
		float mud=stain(v+bend*.12,146.);
		l=.766+.116*area+.089*broken+.098*body-.118*moss+.048*mud+.142*straw;
		dye=vec3(.082,.009,-.071)*(1.-moss)+vec3(-.072,.041,-.129)*moss;
		h=.503+.07*broken+.067*mud+.064*body+.093*straw+.046*small;
		gloss=.859+.087*body+.105*moss+.046*mud;
	}
	pigment=clamp(vec3(l)+dye,vec3(.24),vec3(.993));
}
void print_base(vec2 point_uv, out vec4 coat){
	if(pass_id==2){
		vec2 dx=vec2(1./size_px,0.);
		float nx=texture(elevation,point_uv-dx).r-texture(elevation,point_uv+dx).r;
		float ny=texture(elevation,point_uv+dx.yx).r-texture(elevation,point_uv-dx.yx).r;
		vec3 n=normalize(vec3(nx,ny,.711));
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
