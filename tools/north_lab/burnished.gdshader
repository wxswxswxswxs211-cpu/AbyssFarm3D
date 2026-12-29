shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Per-piece light field in CUSTOM0. UV follows the longitudinal cut.
// All data sheets are linear. The dye comes from the sculpted corners.
uniform sampler2D cavities : hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D field : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D insignia : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cartons : source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D stamps : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float polish : hint_range(0.0,1.0) = 0.0;
varying vec3 local;
varying vec3 dye;
varying vec3 cut;
varying vec2 mask;
varying vec2 hollow;
void vertex(){
	local = VERTEX * 1000.;
	cut = NORMAL;
	dye = pow(max(COLOR.rgb,vec3(.001)),vec3(2.16));
	mask = UV2;
	hollow = CUSTOM0.xy;
}
void fragment(){
	vec2 uv = UV * 1000.;
	float cell=floor(mask.x+.5);
	float edge=clamp(mask.y,0.,1.);
	bool embossed=cell==16.||cell==17.;
	if(embossed){cell=1.;uv=local.yz;}
	bool is_wood=cell==5.||cell==6.||cell==14.;
	bool blacksmith=cell==1.||cell==7.||cell==8.||cell==9.||cell==13.;
	float concavity=texture(cavities,hollow).r;
	float surface=smoothstep(.0,.84,concavity);
	float bright=max(max(dye.x,dye.y),dye.z);
	vec2 step_uv=uv*.00426+vec2(.641,.238);
	if(is_wood){
		// Grain runs with the stock. Offset separate cuts and vary the
		// exposure like hand-oiled end grain instead of tiled dark spots.
		float piece=step(375.,local.y);
		step_uv=uv*vec2(.00174,.00312)+mix(vec2(.172,.594),vec2(-.475,.283),piece);
	}
	vec4 stain=texture(field,step_uv);
	vec4 micro=texture(honing,step_uv);
	vec4 line=texture(field,vec2(uv.x-.135*uv.y,uv.y+.274*uv.x)*.01471);
	vec3 normal=normalize(NORMAL);
	float angle=clamp(dot(normal,VIEW),.0,1.);
	float grazing=pow(1.-angle,3.);
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,normal),0.)).xyz;
	vec3 tint=mix(vec3(1.02,.89,.78),vec3(.71,.86,.99),smoothstep(-.21,.86,ray.y));
	float dirt=stain.b-.5;
	float fine=line.g-.5;
	float trace=stain.g-.5;
	float scars=max(stain.a,line.a*.47);
	float rough=micro.z;
	vec2 bump=micro.rg-.5;
	vec3 albedo=dye;
	float steel=0.;
	float spec=.38;
	float depth=.066;
	if(cell==18.){
		vec3 toner=texture(cartons,UV).rgb;
		// Independent fibre and print loss, fixed to the physical carton.
		float dust=texture(honing,local.yx*.076+local.zz*.062).r-.5;
		float fleck=texture(field,vec2(local.y,local.x+local.z)*.0311).a;
		albedo=mix(toner,vec3(.47,.389,.268),.063+fleck*.37);
		albedo*=.916+.23*dust+.29*trace+.26*dirt;
		rough=.713+trace*.137+fine*.061;
		bump.x+=dust*.31;
		depth=.263;
		spec=.21;
	} else if(blacksmith){
		float rich=polish*smoothstep(.046,.242,bright);
		float silver=max(rich,smoothstep(.156,.549,bright));
		float gold=rich*smoothstep(.064,.27,dye.r-dye.b);
		float recess=1.-smoothstep(.004,.025,bright);
		float grime=(1.-concavity)*(1.-concavity);
		float contact=clamp(.18+mask.y*2.2+grazing*.22,0.,1.);
		float worn=clamp(scars*.79+.91*edge+smoothstep(.121,.362,dirt+fine*.3)*contact*.19,0.,1.);
		float oil=(.19*trace+.57*dirt+.37*fine+(line.b-.5)*.28);
		float ripple=(micro.w-.5)*.069+dirt*.038;
		float sky=ray.y+.172*ray.z+ray.x*.46+ripple;
		float strip=exp(-abs(sky-.21)*7.9);
		float zone=smoothstep(-.073,.043,sky+.36)-smoothstep(.088,.245,sky+.33);
		float upper=smoothstep(-.177,.06,sky-.14);
		float light=.22+.226*upper+.351*strip+.081*zone+.34*(.5+.5*ray.z);
		vec3 bounce=mix(tint,vec3(1.,.738,.391),gold);
		float clean=clamp(1.-recess-grime*.41,0.,1.);
		albedo*=clamp(.954+oil*mix(1.17,.655,silver)+.064*line.b,.512,1.393);
		albedo*=mix(.62+light*.65,.159+light*1.238,silver);
		albedo+=bounce*(.012*strip+.007*zone+.008*upper+.006*light)*clean;
		albedo+=bounce*(.002+.53*edge+.54*scars)*(.085+.46*light)*clean*(.31+.67*surface);
		albedo=mix(albedo,albedo*vec3(.79,.58,.455),grime*.42);
		rough=clamp(mix(.49,.436,silver)+.37*(rough-.54)-.071*edge+.131*grime+trace*.11+.061*fine,.215,.746);
		steel=clamp(mix(.55,.666,silver)-.441*recess+.086*contact,.044,.886);
		spec=.33;
		depth=mix(.097,.053,silver);
		if(cell==7.||cell==9.||cell==13.){
			rough+=.118;
			steel*=.84;
			if(cell!=7.)albedo*=.62;
		}
		if(embossed){
			float groove;
			float bevel;
			vec2 d=vec2(.00046,.00082);
			if(mask.x>16.5){
				groove=texture(insignia,UV).r;
				bevel=texture(insignia,UV-d*.5).r-texture(insignia,UV+d*.5).r;
			}else{
				groove=texture(stamps,UV).r;
				bevel=texture(stamps,UV-d).r-texture(stamps,UV+d).r;
			}
			if(groove<.037 && bevel<.105){discard;}
			// Interrupted shallow roll marks. Retain the receiver colour.
			vec3 stamp=bright>.15?albedo*.196:mix(albedo,vec3(.315,.307,.278),.634);
			albedo=mix(albedo,stamp,groove*.87)+vec3(.084)*bevel;
			rough+=.097*groove;
			bump+=vec2(bevel*.14,bevel*.51);
			steel*=1.-groove*.18;
		}
	} else if(is_wood){
		// Long pores, a darker core in the tight rings and lifted end grain.
		float growth=stain.r-.5;
		float grain=growth+.306*(line.r-.5)+.082*fine;
		float cavity=1.-smoothstep(-.381,-.15,grain);
		float stripe=smoothstep(.11,.36,grain);
		albedo*=vec3(1.01,.941,.893)*clamp(.829+grain*1.153+.41*dirt,.198,1.45);
		albedo+=vec3(.041,.024,.013)*(stripe*.45+scars*.91+grazing*.22+.71*edge);
		albedo=mix(albedo,albedo*vec3(.65,.57,.47),cavity*.79);
		bump.y+=growth*.49;
		bump.x+=fine*.11;
		depth=.151;
		rough=.472+.193*growth+.053*trace+.142*scars-.037*stripe;
		spec=.32;
	} else if(cell==11.){
		albedo=mix(dye*.26,tint*.42,.13+.63*grazing)*vec3(.47,.774,.906);
		albedo=mix(albedo,albedo.bgr*.65,.12+.07*sin(angle*11.));
		float film=.5+.5*sin(24.*angle+1.12+grazing*1.29);
		albedo+=vec3(.022,.015,.027)*film+vec3(.006,.031,.026)*(1.-film);
		float sky=smoothstep(.186,.41,ray.y);
		albedo+=sky*vec3(.021,.051,.064);
		albedo+=vec3(.088,.112,.114)*(1.-smoothstep(.04,.51,abs(ray.y-.307)*3.31));
		rough=.121;
		depth=.012;
		steel=.536;
	} else {
		albedo*=.855+.38*dirt+.176*trace+.44*fine;
		albedo+=tint*(.007*grazing+.014*edge+.021*scars);
		rough=.676+.155*(rough-.5)-.151*dirt+.173*fine;
		depth=.26;
		spec=.291;
	}
	if(cell==3.||cell==4.||cell==14.){
		vec2 lines=vec2(uv.x*.798+uv.y*.658,uv.x*.798-uv.y*.658)*(cell==3.?3.19:cell==4.?1.87:2.71);
		vec2 aa=fwidth(lines);
		float fade=1.-smoothstep(1.46,3.85,max(aa.x,aa.y));
		float ridges=cos(lines.x)*cos(lines.y);
		albedo*=.885+.37*ridges*fade;
		bump+=sin(lines.yx)*.44*fade;
		rough-=ridges*fade*.135;
		depth=.237;
	}
	// Retain a very small diffuse floor in closed recesses.
	float shadow=clamp(.166+.92*pow(concavity,1.16),.164,1.035);
	ALBEDO=clamp(albedo*shadow,vec3(.00063),vec3(.96));
	ROUGHNESS=clamp(rough,.142,.94);
	METALLIC=steel;
	SPECULAR=spec;
	AO=clamp(.231+.831*concavity,.205,1.);
	NORMAL_MAP=vec3(.5+bump*depth,1.);
	NORMAL_MAP_DEPTH=.921;
}
