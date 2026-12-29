extends RefCounted

# Coordinates taken from the garment in bind pose, before skinning.
# Markings stay attached to the fabric when the survivor crouches or aims.
const PATTERN="""
uniform int garment=0;
uniform int outfit=0;

// A face-sized patch of nested cloth prints in garment coordinates.
// Continuous outlines replace the old 17 mm grid on the woodland dye.
vec3 woodland_dye(vec3 cloth,vec3 v,vec3 ink_dye){
	vec2 q=vec2(v.x+v.z*.73,v.y-v.z*.38)*vec2(15.,17.);
	q+=.81*sin(q.yx*1.175+vec2(.63,-1.16))+.34*cos(q.xy*2.34+q.yx*.571);
	q+=.077*sin(q.yx*6.21)+.039*sin(q.yx*12.13-q.xy*5.112);
	float print_field=sin(q.x+.732*q.y)+.715*cos(q.y*1.43-q.x*.46)+.41*sin(q.y*.885+q.x*2.193);
	float waves=cos(q.y*1.19+.5*q.x)*sin(q.x*2.25-1.53*q.y)+.426*sin(q.x+1.45*q.y);
	float aa=clamp(fwidth(print_field)*.68,.015,.73);
	float edge=clamp(fwidth(waves)*.68,.015,.6);
	vec3 c=mix(vec3(.105,.116,.071),vec3(.038,.055,.038),smoothstep(.26-aa,.26+aa,print_field));
	c=mix(c,vec3(.096,.066,.046),smoothstep(.38-edge,.38+edge,waves+.121*print_field));
	c=mix(c,ink_dye*.86,smoothstep(1.1-aa,1.1+aa,print_field+.56*waves));
	c=mix(c,vec3(.247,.212,.145),1.-smoothstep(-1.46-aa,-1.46+aa,print_field));
	return mix(c,cloth,.092);
}
float road_tape(vec3 v){
	float x=abs(v.x);
	float h=v.y;
	float aa=clamp(fwidth(v.y),.00035,.018);
	float crease=.0016*sin(x*46.+v.z*21.)+.002*abs(v.z);
	float arm=smoothstep(.187,.23,x);
	float shoulder=abs(h-1.395-crease+arm*.034);
	float waist=abs(h-1.187-crease);
	return max(1.-smoothstep(.023-aa,.023+aa,waist),1.-smoothstep(.012-aa,.012+aa,shoulder));
}

// The folded pickup, the leg panels and the card use the same pattern,
// expressed in bind metres. First keep the denim relief, then vary the dye.
vec3 summer_lower(vec3 v){
	float x=abs(v.x);
	float h=v.y;
	float aa=clamp(length(fwidth(v)),.0006,.009);
	float outer=smoothstep(.109,.163,x);
	float seam=abs(v.z+.052+.013*sin(8.6*h)+.02*(x-.146));
	float line=seam-.027;
	float front=smoothstep(-.015,.018,v.z);
	float middle=abs(h-.632-.067*max(.0,v.z));
	vec3 dye=vec3(.089,.135,.183);
	if(outfit==1)dye=vec3(.041,.044,.05);
	if(outfit==2)dye=vec3(.244,.144,.074);
	if(outfit==3)dye=vec3(.035,.053,.070);
	if(outfit==4)dye=vec3(.101,.116,.085);
	if(outfit==5)dye=woodland_dye(vec3(.136,.154,.093),v,vec3(.027,.04,.032));
	if(outfit==3){
		float piping=outer*(1.-smoothstep(.014-aa,.014+aa,seam));
		dye=mix(dye,vec3(.56,.534,.45),piping);
		dye+=outer*vec3(.155,.12,.08)*(1.-smoothstep(.001,.002+aa,abs(line+.006)));
	}
	if(outfit==4){
		float tape=1.-smoothstep(.012-aa,.012+aa,middle);
		dye=mix(dye,vec3(.408,.401,.329),tape);
		dye*=1.-.32*(1.-smoothstep(.001,.002+aa,abs(middle-.015)));
	}
	if(outfit==2 || outfit==5){
		// A patch pocket, box pleat and a turned flap at the outside thigh.
		vec2 q=vec2(mix(x-.15,v.z+.035,outer),h-.748);
		q.x+=.084*q.y;
		float side=smoothstep(.112,.147,x)*smoothstep(-.166,-.146,v.z);
		float box=max(abs(q.x)-.066,max(q.y-.057,-q.y-.074+.22*max(.0,abs(q.x)-.023)));
		float flap=abs(q.y-.026-.108*abs(q.x));
		float body=side*(1.-smoothstep(-aa,aa,box));
		float crease=(1.-smoothstep(.002,.004+aa,abs(abs(q.x)-.015)));
		float stitch=1.-smoothstep(.0004,.0011+aa,min(abs(box+.004),abs(q.y-.031-.108*abs(q.x))));
		dye*=1.+body*(.085-.36*(1.-smoothstep(.002,.005+aa,flap))-.152*crease+.213*stitch);
		dye*=1.-side*.317*(1.-smoothstep(.001,.003+aa,abs(box)));
	}
	float turn=abs(h-.599-.041*v.z+.008*x);
	float edge=1.-smoothstep(.001,.002+aa,abs(turn-.008));
	float coin=abs(length(vec2(x-.125,h-.882))-.004);
	dye*=1.-.144*(1.-smoothstep(.001,.006+aa,turn))+.311*edge;
	dye*=1.+.112*front*(1.-smoothstep(.0006,.0014+aa,coin));
	return dye*(1.-.34*smoothstep(.885,.914,h));
}

vec3 starter(vec3 cloth,vec3 v){
	float x=abs(v.x);
	float h=v.y;
	vec3 pale=vec3(.68,.625,.49);
	vec3 dark=vec3(.026,.038,.043);
	vec3 red=vec3(.34,.072,.036);
	vec3 col=cloth;
	if(garment==2)return summer_lower(v);
	float millimetre=clamp(length(fwidth(v)),.00038,.011);
	if(outfit==1){
		float t=abs(fract(h*22.)-.5);
		float width=clamp(fwidth(h)*13.,.002,.254);
		float stripe=smoothstep(.245-width,.245+width,t);
		col=mix(dark*.79+cloth*.22,pale*.62+cloth*.25,stripe);
	}
	if(outfit==2){
		// Two-tone raglan. Signed pattern coordinates keep the stitched
		// mountain patch on the left breast in every pose.
		vec3 brick=vec3(.23,.054,.033)+cloth*.27;
		vec3 yoke=vec3(.027,.032,.037)+cloth*.098;
		float cutline=x-.188+(h-1.32)*.547;
		float dx=clamp(fwidth(cutline),.001,.007);
		col=mix(brick,yoke,smoothstep(-dx,dx,cutline));
		col*=1.-.286*(1.-smoothstep(.001,.003+dx,abs(cutline+.0036)));
		float stripe=abs(h-1.337+.65*(x-.259));
		col=mix(col,pale*.43,step(.233,x)*(1.-smoothstep(.003,.006+dx,stripe)));
		if(v.z>.012){
			vec2 p=vec2(v.x-.086,h-1.32);
			float r=length(p);
			col=mix(col,dark,1.-smoothstep(.024,.026+dx,r));
			float a=1.-smoothstep(.0005,.002+dx,abs(r-.021));
			float b=abs(p.y-max(.011-1.45*abs(p.x+.004),.004-1.09*abs(p.x-.008)));
			float ridge=(1.-smoothstep(.001,.002+dx,b))*(1.-smoothstep(.013,.015,r));
			col=mix(col,pale*.74,max(a*.63,ridge));
		}
	}
	if(outfit==3){
		float line=x-.136+(h-1.43)*.655;
		col=mix(cloth*.57+pale*.404,dark+cloth*.19,smoothstep(-millimetre,millimetre,line));
		col*=1.-.28*(1.-smoothstep(.00082,.0016+millimetre,abs(line+.0026)));
	}
	if(outfit==4){
		col=mix(vec3(.406,.142,.036)+cloth*.256,dark+cloth*.35,1.-smoothstep(1.134,1.138,h));
		col=mix(col,vec3(.56,.528,.439),road_tape(v));
		float zip=(1.-smoothstep(.007,.009+millimetre,x))*smoothstep(-.044,-.021,v.z);
		col=mix(col,dark,zip);
		col+=zip*vec3(.093,.087,.061)*(1.-smoothstep(.0008,.002+millimetre,x));
	}
	if(outfit==5)col=woodland_dye(cloth,v,dark);
	return col;
}
"""

# Signed pattern coordinates are in metres on the rest mesh. The chest
# tab, collar and cuffs keep their scale as the character turns.
const FINISH="""
uniform sampler2D atelier:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform int cut=0;
uniform bool packed_back=false;

float sewn(float d,float w,float aa){
	return 1.-smoothstep(max(0.,w-aa*.52),w+aa*.69,abs(d));
}
float panel_sdf(vec2 p,vec2 size){
	vec2 d=abs(p)-size;
	return length(max(vec2(0.),d))+min(max(d.x,d.y),0.);
}
vec3 swatch(int piece,vec2 uv){
	vec2 xy=vec2(float(piece%4),float(piece/4));
	return texture(atelier,(xy+.052+.896*clamp(uv,0.,1.))*.25).rgb;
}
vec3 tailor_cloth(vec3 c,vec3 v){
	float h=v.y;
	float x=abs(v.x);
	float z=v.z;
	vec3 wear=c;
	// Broad folds cross the waist. No array of grain dots or world-space
	// projections, even when the left and right sleeves are spread apart.
	bool jacket=cut==4;
	bool legs=cut==6 || cut==7;
	bool sleeve=cut==8;
	vec2 q=vec2(.5+v.x*1.08,(1.581-h)*1.43);
	int cell=jacket?0:8;
	if(legs){
		q=vec2(.5+v.x*1.83,.986-h*.97);
		cell=5;
	}else if(sleeve){
		q=vec2((x-.215)*2.61,.48+(z+.058)*2.83);
		cell=0;
	}
	q.x+=.101*z+.013*sin(26.*h+v.x*12.);
	q.y+=.114*z+.017*sin(19.*x+7.*h);
	if(z<-.118)q.x=1.-q.x;
	vec3 weave=swatch(cell,q);
	// A shadow and a narrow light-facing edge, resolved together on the
	// most distant mip. One sewn line should not alias into bright rows.
	float aa=clamp(length(fwidth(v)),.0009,.022);
	float fold=0.;
	if(legs){
		fold=abs(h-.448-.51*x-.067*z);
		wear*=1.-.144*sewn(fold,.019,aa)+.112*sewn(fold-.023,.009,aa);
		float line=abs(z+.056)+.023*sin(h*5.6);
		wear*=1.-.35*sewn(line-.013,.004,aa)+.216*sewn(line-.02,.002,aa);
		if(cut==6){
			float hem=h-.584-.062*z;
			wear*=1.-.26*sewn(hem,.014,aa)+.29*sewn(hem-.016,.002,aa);
			if(z>.0){
				float opening=h-.903+.26*(x-.07);
				wear*=1.-.48*sewn(opening,.005,aa)*smoothstep(.088,.129,x);
			}
		}
	}else if(!sleeve){
		float tuck=1.06+.025*sin(v.x*9.+.56)+v.x*.065;
		fold=abs(h-tuck);
		wear*=1.-.172*sewn(fold,.018,aa)+.126*sewn(fold-.02,.011,aa);
		float arm=x-.182-.14*(1.407-h);
		wear*=1.-.38*sewn(arm,.004,aa)*smoothstep(1.248,1.399,h);
		wear*=1.-.31*sewn(h-.959-.016*sin(19.*v.x),.012,aa);
		if(z<-.12)wear*=1.-.359*sewn(h-1.362-.24*x,.004,aa);
		if(z>-.042 && x<.183){
			float band=sewn(v.x,.011,aa);
			if(jacket){
				wear*=1.-.54*band;
				wear=mix(wear,vec3(.284,.23,.123),sewn(v.x,.0024,aa)*.87);
				wear=mix(wear,vec3(.47,.348,.172),sewn(v.x-.006,.006,aa)*sewn(h-1.421,.014,aa));
			}else if(cut<5 && outfit==0){
				float closure=smoothstep(1.315,1.339,h);
				wear*=1.-.38*band*closure;
				float studs=length(vec2(v.x,min(abs(h-1.362),abs(h-1.423))));
				wear=mix(wear,vec3(.61,.45,.238),sewn(studs,.005,aa));
			}
			if(jacket || (v.x>0. && cut!=5 && outfit==0)){
				vec2 dp=vec2(x-.086,h-1.319+.038*x);
				float pocket=panel_sdf(dp,vec2(.046,.054));
				float flap=panel_sdf(dp-vec2(0.,.046),vec2(.048,.015));
				wear*=1.-.48*sewn(pocket,.003,aa)+.21*sewn(pocket+.007,.002,aa);
				if(jacket){
					wear*=1.-.36*(1.-smoothstep(-aa,aa,flap));
					wear*=1.+.29*sewn(flap,.002,aa);
				}
				if(v.x>0.){
					vec2 uv=.5+vec2(dp.x,-dp.y-.004)/vec2(.05,.037);
					float edge=max(abs(uv.x-.5),abs(uv.y-.5));
					float patch=1.-smoothstep(.465,.532,edge);
					wear=mix(wear,swatch(cut==3?15:12,uv)*.83,patch);
				}
			}
		}
		// Transfer webbing to the shirt itself across variable chest and
		// shoulder profiles. The unfastened loops stay with the pickup.
		if(packed_back){
			float line=.107+.063*(1.-smoothstep(1.18,1.474,h));
			line+=.045*(1.-smoothstep(1.03,1.25,h));
			float d=x-line;
			float yoke=smoothstep(1.046,1.166,h)*smoothstep(-.128,-.062,z);
			float buckle=panel_sdf(vec2(d,h-1.247),vec2(.026,.018));
			vec3 web=vec3(.047,.056,.038)*(.9+.27*sewn(abs(d)-.017,.002,aa));
			web=mix(web,vec3(.157,.073,.036),1.-smoothstep(1.206,1.241,h));
			float shoulder=sewn(d,.023,aa);
			wear=mix(wear*(1.-.21*yoke*sewn(d,.029,aa)),web,shoulder*yoke);
			wear=mix(wear,vec3(.334,.24,.129),sewn(buckle,.003,aa)*yoke);
		}
	}
	return wear*mix(vec3(1.),weave,legs?.74:.81)*1.124;
}
"""
