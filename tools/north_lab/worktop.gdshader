shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Fit the finish to the part, in mm. Nothing is projected from world or
// screen coordinates. UV2 carries the die, the milling axis and edge wear.
uniform sampler2D field : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dies : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cavities : hint_default_white, filter_linear_mipmap,repeat_disable;
varying vec3 stock;
varying vec3 dye;
varying flat vec2 enamel;
varying vec2 horizon;
varying float island;
varying flat float source;

void vertex(){
	stock = VERTEX * 1000.;
	dye = pow(max(COLOR.rgb,vec3(.0002)),vec3(2.18));
	enamel = UV2;
	island = floor(CUSTOM0.y);
	source = floor(CUSTOM0.y);
	horizon = vec2(CUSTOM0.x,fract(CUSTOM0.y));
}

float distance_fade(vec2 pitch){
	return 1.-smoothstep(1.13,4.9,length(fwidth(pitch)));
}

void fragment(){
	float die = floor(enamel.x);
	float axis = fract(enamel.x)*4.;
	vec2 p = axis<.5?stock.yz:(axis<1.5?stock.xz:stock.yx);
	float rim = clamp(enamel.y,0.,1.);
	bool wood = die==5.||die==6.;
	bool lathe = die==1.||die==7.||die==8.||die==9.||die==12.||die==15.;
	bool brand = die>=16.;
	vec2 q = p*vec2(.00486,.00642)+vec2(.126,.517);
	if(wood){
		q=p*vec2(.00182,.00361)+vec2(.217,.748);
		if(die==6.){q=p*.0091;}
	}
	vec4 grain = texture(field,q);
	vec4 tool = texture(honing,q);
	vec4 fine = texture(field,vec2(p.x+.16*p.y,p.y-.06*p.x)*.0241);
	float cast = texture(cavities,horizon).r;
	bool remapped = abs(island-source)>.001 || fwidth(island)>.001;
	if(remapped){cast=.953;}
	float soot = (1.-cast)*(1.-cast);
	float ash = grain.b-.5;
	float scratch = clamp(grain.a*.82+fine.a*.31,0.,.85);
	float drift = .73*ash+.53*(grain.g-.5)+.44*(fine.b-.5)+.23*(fine.g-.5);
	// Very coarse triangles can span two unrelated islands. Also
	// reject normals copied from a bevel on a mostly flat polygon.
	vec3 normal = normalize(NORMAL);
	vec3 face = cross(dFdx(VERTEX),dFdy(VERTEX));
	if(remapped && dot(face,face)>1e-28){
		face = normalize(face);
		if(dot(face,VIEW)<.0){face=-face;}
		float smooth_edge=smoothstep(.72,.956,dot(face,normal));
		normal=normalize(mix(face,normal,smooth_edge));
		NORMAL=normal;
	}
	float facing = max(.0,dot(normal,VIEW));
	float grazing = pow(1.-facing,3.3);
	vec3 ray = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,normal),0.)).xyz;
	float reach = ray.y+.443*ray.x-.226*ray.z+.045*(tool.w-.5)+ash*.044;
	vec3 sky = mix(vec3(.93,.82,.68),vec3(.69,.834,.987),smoothstep(-.49,.61,reach));
	float up=smoothstep(-.23,.107,reach);
	float reflection=exp2(-abs(reach-.241)*12.23);
	float bar=exp2(-abs(reach+.542)*6.47);
	float wide=.25+.49*up+.22*ray.z+.27*bar;
	vec3 base=dye;
	float metal=.0;
	float spec=.346;
	float rough=.54;
	float depth=.118;
	vec2 tooth=tool.rg-.5;
	if(brand){
		vec2 d=vec2(.00068,.00034);
		float shape=texture(dies,UV).r;
		float slope=texture(dies,UV-d).r-texture(dies,UV+d).r;
		if(shape<.205 && slope<.232){discard;}
		// Low-contrast raised enamel and electro-etched punches.
		base=base*(.52+.36*shape+.41*drift)+vec3(.036)*slope;
		metal=die==16.?.43:.037;
		tooth.y+=slope;
		depth=.126;
		rough=.53+.11*drift;
	}else if(lathe){
		float gloss=die==8.?.86:die==7.?.72:die==12.?.67:die==9.?.13:die==15.?.49:.34;
		float ink=max(dye.r,max(dye.g,dye.b));
		float bare=clamp(rim+scratch*.426+.21*grazing*rim,0.,1.);
		drift*=die==7.||die==8.||die==12.?.166:.561;
		float light=(.19+.82*wide+.47*reflection);
		vec3 env=sky;
		if(die==15.){env=mix(sky,vec3(1.,.672,.328),.61);}
		if(die==12.){
			// Long draw polish on the blank, transverse grinding on the edge.
			vec4 long_cut=texture(field,vec2(.0038*p.x+.00019*p.y,.073*p.y));
			drift+=(long_cut.g-.5)*.42+.144*(long_cut.b-.5);
			light*=.877+.143*sin(p.y*.033+p.x*.012+ray.y*2.7)+.24*reflection;
			vec3 wash=mix(vec3(.83,.92,1.06),vec3(1.,.914,.78),.5+.5*sin(p.y*.031+ray.z*4.));
			base*=wash;
			tooth.y+=(long_cut.g-.5)*.44;
		}
		if(die==7.||die==8.){
			// Satin stone marks across the bevel. Fade shorter scratches
			// before they can become a shimmer in third person.
			vec2 hatch=vec2(.271*p.y+p.x*38.17,.102*p.y+p.x*19.4);
			float grit=texture(field,p*vec2(.0681,.0022)).g-.5;
			float bands=(sin(hatch.x)+.5*sin(hatch.y))*distance_fade(hatch);
			drift+=.43*grit+.036*bands;
			light=light*1.097+.087;
			tooth.x+=.48*grit+bands*.081;
		}
		base*=clamp(.888+drift*(1.-.23*gloss)+.13*bar,.49,1.39);
		base*=mix(.69+.43*wide,.095+1.155*light,gloss);
		base+=env*(.074*bare+.033*reflection+.021*grazing+.01*up)*smoothstep(.001,.06,ink);
		base+=env*(.024+.284*bare)*bare*max(.12,wide)*(.29+.71*cast);
		base=mix(base,base*vec3(.673,.459,.286),soot*.56);
		if(die==8.){base=base*1.38+.196*sky;}
		metal=clamp(.535+.291*gloss-.17*soot,.12,.86);
		rough=.506-.228*gloss+.155*soot+.168*(tool.b-.5)+.091*drift-.091*bare;
		depth=.115-.066*gloss;
		spec=.385;
	}else if(wood){
		float veins=grain.r-.5+.253*(fine.r-.5)+.12*drift;
		float dark=1.-smoothstep(-.361,-.13,veins);
		base*=clamp(.814+.987*veins+.456*drift,.19,1.52)*vec3(1.,.93,.867);
		base=mix(base,base*vec3(.57,.47,.364),dark*.64);
		base+=vec3(.077,.052,.029)*(.74*scratch+.5*rim+.15*grazing);
		rough=.477+.173*veins+.139*drift-.165*rim;
		tooth.y+=.47*veins;
		depth=.197;
	}else if(die==11.){
		// Front-silvered reflector, lamp and curved glass.
		base=mix(dye*(.45+.31*wide),sky*.29,.069+.23*grazing);
		base+=vec3(.26,.416,.54)*reflection*(.478+grazing);
		base+=vec3(.111,.129,.156)*bar+vec3(.02,.054,.068)*up;
		metal=.472;rough=.135;depth=.013;
	}else if(die==0.||die==13.){
		float loss=clamp(rim*(.175+max(.0,ash)*2.71+scratch*2.14)+scratch*.326,0.,.714);
		base*=clamp(.822+.072*bar+.666*drift,.37,1.29);
		base+=sky*(.011*reflection+.006*grazing);
		base=mix(base,sky*(.073+.153*wide),loss);
		metal=.093+.58*loss;
		rough=.398+.273*drift+.24*(tool.b-.5)+.15*soot;
		depth=.167;
		if(die==13.){rough+=.145;depth=.308;}
	}else{
		// Rubber, fibre scales, woven cord and pressed leather.
		float ridges=.0;
		if(die==3.||die==4.||die==14.){
			vec2 pitch=vec2(p.x*.771+p.y*.622,p.x*.771-p.y*.622)*(die==3.?4.392:die==4.?2.644:6.431);
			float fade=distance_fade(pitch);
			ridges=cos(pitch.x)*cos(pitch.y)*fade;
			tooth+=sin(pitch.yx)*.451*fade;
		}
		base*=.82+.96*drift+.413*ridges;
		base+=vec3(.062,.051,.043)*(.31*scratch+.15*grazing+.49*rim);
		rough=.648+.16*drift-.164*rim-.117*ridges;
		depth=.322;
		spec=.276;
	}
	ALBEDO=clamp(base*clamp(.133+.91*pow(cast,1.18),.135,1.028),vec3(.00055),vec3(.955));
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.122,.911);
	SPECULAR=spec;
	AO=clamp(.211+.833*cast,.2,1.);
	NORMAL_MAP=vec3(.5+tooth*depth,1.);
	NORMAL_MAP_DEPTH=.937;
}
