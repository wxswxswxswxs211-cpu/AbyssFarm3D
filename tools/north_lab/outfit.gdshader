shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Stamped enamel, uncoated paper and patrol textiles in the same daylight.
uniform int catalogue=0;
uniform int wet_stage=0;
instance uniform vec2 field_age=vec2(0.);
uniform sampler2D dies : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D field : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cavities : hint_default_white,filter_linear_mipmap,repeat_disable;
varying vec3 position_mm;
varying vec3 pigment;
varying flat float finish_id;
varying vec2 uv_ao;
varying float mesh_chart;
varying flat float first_chart;

void vertex(){
	position_mm=VERTEX*1000.;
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

vec3 ink(vec2 uv,vec2 origin,vec2 size){
	vec2 page=(origin+vec2(4.)+clamp(uv,.0,1.)*(size-8.))/2048.;
	vec2 dx=dFdx(page);vec2 dy=dFdy(page);
	if(abs(dx.x)>.24)dx.x=.0;
	if(abs(dy.x)>.24)dy.x=.0;
	return textureGrad(dies,page,dx,dy).rgb;
}
// STARTER_PATTERN
#ifdef FOLDED
uniform vec3 stock_colour:source_color;
#endif
void fragment(){
	float f=finish_id;
	bool seam=abs(mesh_chart-first_chart)>.002||fwidth(mesh_chart)>.002;
	float occ=seam?.939:texture(cavities,uv_ao).r;
	if(seam){
		vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
		if(dot(face,face)>1.e-28){
			face=normalize(face);
			if(dot(face,VIEW)<.0){face=-face;}
			NORMAL=normalize(mix(face,NORMAL,smoothstep(.61,.941,dot(face,NORMAL))));
		}
	}
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.43);
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float stripe=ray.y*.432+ray.x*.757-ray.z*.467;
	float glint=.73*exp2(-abs(stripe-.642)*26.)+.41*exp2(-abs(stripe+.483)*5.9);
	vec3 sky=mix(vec3(.957,.797,.579),vec3(.716,.857,1.),smoothstep(-.51,.74,ray.y));
	float light=.41+.543*smoothstep(-.327,.447,ray.y)+glint;
	vec2 pos=vec2(position_mm.x+.632*position_mm.z,position_mm.y-.476*position_mm.z);
	vec4 grain=texture(field,pos*.00321+vec2(.351,.64));
	vec4 cloth=texture(honing,pos*.0284+vec2(.147,.061));
	vec4 chips=texture(field,pos*.01347);
	float stain=(grain.r-.5)*.56+(grain.g-.5)*.372+(chips.b-.5)*.27;
	float scratch=smoothstep(.191,.76,grain.a+.56*chips.a);
	float angle=atan(-position_mm.x,-position_mm.z+.0001)*.159154943;
	float metal=.0;
	float rough=.486;
	float sheen=.356;
	vec2 bump=(cloth.rg-.5)*.22;
	vec3 col=pigment;
	float corner=clamp(1.-occ,.0,1.);
	float abrasion=clamp(scratch*.76+abs(stain)*.141,.0,.72);
	if(catalogue==1){
		f=position_mm.y>11.47&&position_mm.y<73.47?26.:(position_mm.y<95.?11.:10.);
	}
	if(catalogue==0&&position_mm.y>142.97&&abs(position_mm.x)<96.&&abs(position_mm.z)<72.)f=26.;
	if(catalogue==2&&position_mm.y>40.92&&abs(position_mm.z)<21.72)f=9.;
	if(catalogue==3&&f==25.){
		vec2 uv=.5-position_mm.xz/vec2(359.,250.);
		col=texture(atlas,uv).rgb;
		vec2 fold=abs(fract(uv*vec2(4.,2.)+.5)-.5);
		float t=1.-smoothstep(.0,.017,min(fold.x,fold.y));
		float cut=1.-smoothstep(.0,.031,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
		col*=clamp(.895+.669*stain-.11*cut,.55,1.13);
		col=mix(col,vec3(.891,.757,.516),.43*t+.109*scratch);
		rough=.736;
		bump*=.529;
	}else if(f==27.||f==28.){
		vec2 size=vec2(512.,f==27.?352.:368.);
		vec3 yard=ink(UV,vec2(512.*float(catalogue-4),f==27.?1328.:1680.),size);
		vec2 texel=abs(UV-.5);
		float end=smoothstep(.449,.48,max(texel.x,texel.y));
		float thread=sin(pos.y*5.)*clarity(pos.y*5.);
		col=yard*clamp(.919+stain*.728+.11*thread-.36*end,.53,1.21);
		rough=.821;
		sheen=.263;
		bump*=.76;
	}else if(catalogue>=10 && catalogue<=17 && f!=1.){
		// Millimetre space shared by both display windows and inventory.
		int cut=catalogue-9;
		float fibre=position_mm.x*3.24+position_mm.z*1.452;
		float cord=position_mm.x*1.574-position_mm.z*.037;
		float ret=sin(fibre)*clarity(fibre)*.098;
		float edge=length(cloth.rg-.5);
		bool leather=f==33.||((cut==1||cut==6||cut==8)&&f!=32.&&f!=14.);
		float dark=1.-float(wet_stage)*.109;
		if(f==31.){
			float tooth=(position_mm.z-position_mm.x*(cut==1?.61:.0))*2.01;
			float chain=sin(tooth)*clarity(tooth);
			col*=.71+chain*.29;
			col+=sky*(.041+.174*glint);
			metal=.687;
			rough=.372;
			sheen=.518;
			bump+=vec2(.03,.18*chain);
		}else if(leather){
			float worn=clamp(.21+stain*.76+edge*.644,.0,1.);
			col*=dark*(.88+.405*stain+edge*.16);
			col+=sky*(.003+.021*rim+.015*glint)*(.45+worn);
			rough=.342+.186*worn-.034*float(wet_stage);
			sheen=.382;
			bump=(cloth.gr-.5)*.226+(chips.rg-.5)*.117;
		}else{
			float row=sin(cord)*clarity(cord);
			if(f==32.||f==14.)ret=row*.24;
			col*=dark*max(.56,.957+.411*stain+ret+.084*(chips.r-.5));
			if(cut==7)col+=vec3(.047,.071,.088)*max(.0,.17+stain);
			rough=(cut==4?.556:.757)+stain*.113-float(wet_stage)*.056;
			bump+=vec2(ret*.29,ret*.114);
			sheen=cut==4?.339:.248;
		}
		// Friction shines at turns, with quieter, softer cloth across
		// the middle. The wider creases follow the shoulder return.
		float s=position_mm.x;
		float t=position_mm.z;
		float side=smoothstep(41.,141.,abs(s));
		float wrinkle=t*.114+abs(s)*.095+float(cut)+.87*sin(.042*s+.023*t);
		float inside=sin(wrinkle)*side;
		float pressure=sin(wrinkle*.51+.27*sin(t*.086))*.49+inside*.54;
		float hem=.5+.5*sin(.176*t+.053*s);
		float binding=1.-smoothstep(6.,18.,abs(abs(s)+abs(t)*.23-149.));
		float wearing=clamp(.19*hem+.22*pressure+edge,.0,1.);
		if(f!=31.){
			col*=1.+.142*pressure-.288*binding;
			col+=sky*(.0051+.007*wearing+.009*rim);
			rough+=.042*pressure-.077*binding;
			bump+=vec2(.043*pressure,.096*inside);
		}
		col*=.689+.311*smoothstep(4.,54.,position_mm.y);
	}else if(catalogue>=4 && catalogue<=8 && f!=1. && f!=7.){
		// Low-frequency diagonal compression and angled nap sit beneath the
		// weave. Filter individual ribs when the yarn becomes sub-pixel.
		#ifdef FOLDED
		vec3 pattern_point=vec3(position_mm.x*.00117,(garment==1?1.245:.767)-position_mm.z*.00129,.11+position_mm.y*.0004);
		float depth=clamp(dot(pigment,vec3(.261,.626,.113))*(garment==1?7.93:10.9),.419,1.24);
		col=starter(stock_colour,pattern_point)*depth;
		#endif
		float damp=float(wet_stage)*.33333;
		vec2 surface=vec2(position_mm.x+.33*position_mm.y,position_mm.z+.78*position_mm.y);
		float band=mottling(surface*.017+7.);
		float pull=position_mm.x+.57*position_mm.z+15.2*band;
		float line=sin(pull*.103+sin(position_mm.z*.078)+.9*stain);
		float fold=pow(max(.0,line),5.)*band;
		float u=surface.x*1.69+surface.y*1.31+.13*grain.b;
		float v=-surface.x*1.17+surface.y*2.42+.38*u;
		if(f==14.){
			u=(catalogue==8?position_mm.x*.71+position_mm.z*.3:position_mm.x)*2.38+stain*.82;
			v=.624*position_mm.y+1.17*position_mm.z;
		}
		float knit=sin(u)*clarity(u);
		float rib=sin(v)*clarity(v);
		float hair=knit*.061+rib*.049+.523*(cloth.g-.5);
		float wick=pow(max(.0,1.-occ),.64);
		float edge=f==16.?.046:.0;
		float fading=clamp(.369*stain+.078*band+.027*rim+.137*scratch+.217*fold,.0,.45);
		col*=clamp(.93+stain*.74+hair+edge-.13*fold-.31*wick,.36,1.34);
		col=mix(col,col*vec3(1.136,1.08,1.03)+vec3(.037,.033,.025),fading);
		col+=vec3(.97,.92,.861)*(.021*rim+.031*edge+.0041*glint);
		if(catalogue<8){
			bool slacks=catalogue==7;
			bool crew=catalogue==4;
			vec2 a=position_mm.xz;
			float cuff=1.-smoothstep(73.,77.,position_mm.y);
			float crest=length((a-vec2(1.,-66.))/vec2(55.,37.));
			float piping=1.-smoothstep(.019,.064,abs(crest-1.023));
			float along=abs(a.x);
			float hem=abs(abs(a.y-.83+sin(a.x*.027)*2.)-99.7);
			float lineW=1.-smoothstep(.39,1.22,min(hem,abs(hem-3.2)));
			float dash=.45+.55*smoothstep(-.54,.02,sin(a.x*2.414));
			float strands=a.y>0.&&position_mm.y<88.?lineW*dash:.0;
			if(!crew){
				vec2 pocket=slacks?abs(a-vec2(53.,26.)):abs(vec2(along,a.y)-vec2(77.,49.));
				vec2 reach=slacks?vec2(56.,48.):vec2(36.7,36.45);
				float flange=max(pocket.x-reach.x,pocket.y-reach.y);
				float thread=narrow(abs(flange+1.)-1.43,.81);
				float lightHem=(.47+.53*smoothstep(-.123,.238,sin((a.y+a.x)*1.68)))*clarity((a.y+a.x)*1.68);
				if(catalogue!=6||a.x>.0)strands+=lightHem*thread;
				if(along<12.&&!slacks&&a.y>.0)strands+=narrow(along-7.1,.95)*lightHem;
				if(slacks)strands+=narrow(a.y+65.,1.01)*lightHem;
			}
			if(catalogue==6){
				vec2 stripe=abs(fract((surface+15.)/32.)-.5);
				float linen=narrow(min(stripe.x,stripe.y)-.17,.058);
				col=mix(col,col*vec3(.886,.912,.933),linen);
			}
			if(crew && f==14. && position_mm.y>79.){
				float ribs=atan(a.y+66.,a.x-1.+.001)*116.;
				col*=1.+.17*sin(ribs)*clarity(ribs);
			}
			if(!slacks && position_mm.y>78. && position_mm.y<91.)strands+=piping*max(.0,sin((a.y+a.x)*1.186))*.46;
			strands*=smoothstep(78.,85.,position_mm.y);
			col+=vec3(.096,.086,.062)*strands;
			bump+=vec2(.026,-.038)*strands;
			if(cuff>.3&&f==14.)col*=1.+.076*sin(a.y*2.4)*clarity(a.y*2.4);
		}
		if(catalogue==8){
			float dust=1.-smoothstep(12.,56.,position_mm.y+13.*stain);
			col=mix(col,vec3(.089,.062,.031),clamp(dust*(.377+.46*stain+.381*grain.a),.0,.731));
		}
		col*=1.-damp*.471;
		sheen=.192+damp*.253;
		rough=clamp(.822-.368*damp-.113*rim+.084*stain,.42,.95);
		bump+=vec2(.036*knit+.033*line,.027*rib-.019*fold);
	}else if(catalogue==9&&f==16.){
		float rib=sin(3.71*position_mm.x)*clarity(3.71*position_mm.x);
		col*=.904+.179*rib+.693*stain;
		rough=.841;
		sheen=.213;
	}else if(f==7.){
		float tooth=smoothstep(.06,.35,sin(position_mm.z*2.417))*clarity(position_mm.z*2.417);
		col*=.276+.192*light+.561*tooth;
		rough=.337;
		metal=.71;
		bump.x+=.161*tooth;
	}else if(f==26. || f==9. || f==12.){
		vec2 uv=.5-position_mm.xz/vec2(192.,144.);
		vec2 start_index=vec2(.0,560.);
		vec2 size=vec2(1024.,768.);
		if(catalogue==1){
			start_index=vec2(.0);
			uv=vec2(angle+.5,(73.47-position_mm.y)/62.);
			size=vec2(2048.,560.);
		}else if(f==12.){
			start_index=vec2(1024.,944.);
			uv=vec2(.5)-vec2(position_mm.x,position_mm.y-118.)/vec2(93.,34.);
			size=vec2(1024.,384.);
		}else if(f==9.){
			start_index=vec2(1024.,560.);
			uv=.5-position_mm.xz/vec2(115.12,43.44);
			size=vec2(1024.,384.);
		}
		if(catalogue==9){
			uv=f==12.?vec2(.5)+vec2(position_mm.x,216.-position_mm.y)/vec2(93.,34.):
				vec2(.5)+vec2(position_mm.x*sign(position_mm.z),103.-position_mm.y)/vec2(148.,111.);
		}
		col=ink(uv,start_index,size);
		vec2 d=abs(uv-.5);
		float cut=smoothstep(.478,.512,max(d.x,d.y)+stain*.02);
		col*=clamp(.926+stain*.837+chips.b*.061-.14*cut,.62,1.12);
		col=mix(col,vec3(.679,.522,.289),clamp(.28*cut+.285*abrasion,.0,.54));
		metal=catalogue==0?.098:.0;
		rough=(catalogue==0?.493:.708)+stain*.213;
		sheen=.231;
		bump*=.51;
	}else if(f==11.){
		float attenuation=.19*smoothstep(80.,92.,position_mm.y)+.29*smoothstep(.8,7.,position_mm.y);
		col=(position_mm.y<9.?vec3(.198,.047,.012):mix(pigment,vec3(.171,.043,.011),.46))*clamp(.286+.379*light+.236*stain+attenuation,.26,.897);
		col+=sky*(.236*glint+.063*rim);
		col+=vec3(.189,.074,.013)*rim;
		rough=.225+.099*stain+.138*scratch;
		bump*=.171;
		sheen=.581;
	}else if(f==1.||f==15.){
		col*=.485+.371*light+.24*stain;
		col+=sky*(.161*light+.195*glint+.073*rim);
		rough=.291+.219*corner+.11*stain;
		metal=.736;
		bump*=.752;
	}else if(f==0.){
		// Satin painted steel. Most abrasion lives around the clasp,
		// shoulder and folded hem. Broad panels remain quiet.
		float stress=smoothstep(198.,228.,abs(position_mm.x))+smoothstep(146.,187.,abs(position_mm.z));
		stress+=smoothstep(87.,89.,position_mm.y)*(1.-smoothstep(93.,101.,position_mm.y));
		col*=.876+.519*stain+.121*light;
		float scar=clamp(2.1*scratch*stress-.34,.0,.71);
		col=mix(col,vec3(.272,.239,.167),scar);
		col+=sky*(.018*glint+.021*rim);
		rough=.487-.09*scar+.067*corner;
		metal=.221+.37*scar;
	}else if(f==8. || f==16. || f==5.){
		float u=position_mm.x-42.7*round(position_mm.x/42.7);
		float r=length(vec2(u,position_mm.y-23.15));
		float weft=atan(position_mm.y-23.15,u+.0003)*81.;
		float warp=position_mm.z*5.45;
		if(abs(position_mm.z)>=40.){warp=6.67*r;weft=sin(weft)*.223;}
		if(f!=8.){weft=pos.x*3.46;warp=pos.y*2.67;}
		float stitch=sin(warp)*clarity(warp)*.104+sin(weft)*clarity(weft)*.091;
		col*=.914+.732*stain+.431*(cloth.g-.5)+stitch;
		bump+=vec2(stitch*.286,.28*stitch);
		rough=.756;
		sheen=.216;
	}else{
		col*=.88+.381*stain;
		rough=.481+.149*corner;
		col+=sky*(.031*glint+.018*rim);
		bump*=.64;
	}
	if(field_age.x>.001){
		vec4 fray=texture(field,pos*.00934+field_age.yy);
		float abrasion_map=smoothstep(.342,.628,.48*fray.b+.28*chips.g+.24*grain.b);
		float wear=field_age.x*abrasion_map;
		float polished=smoothstep(.28,.87,occ)*(.33+.367*rim+.229*scratch);
		col=mix(col,col*1.325+vec3(.089,.061,.043),wear*polished);
		col=mix(col,vec3(.053,.032,.019),wear*wear*(.52-.344*polished));
		rough=clamp(rough+.139*wear-.12*wear*polished,.29,.98);
	}
	ALBEDO=clamp(col*clamp(.143+.924*pow(occ,1.16),.117,1.),vec3(.001),vec3(.942));
	SPECULAR=sheen;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.138,.934);
	AO=clamp(.27+.831*occ,.211,1.);
	NORMAL_MAP=vec3(.5+bump,1.);
}
