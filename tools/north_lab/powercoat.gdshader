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

void fragment(){
	float die = floor(enamel.x);
	float axis = fract(enamel.x)*4.;
	vec2 p = axis<.5?stock.yz:(axis<1.5?stock.xz:stock.yx);
	float rim = clamp(enamel.y,0.,1.);
	bool transfer = die==27.;
	bool sidewall = die==28.;
	bool tire = die==10. || sidewall;
	bool fins = die==11.;
	vec2 q=p*.0036+vec2(.15,.61);
	if(tire){q=p*.00217+vec2(.33,.21);}
	vec4 grain=texture(field,q);
	vec4 tool=texture(honing,q);
	vec4 fine=texture(field,vec2(p.x+.341*p.y,p.y-.443*p.x)*.0217);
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
	if(transfer){
		vec3 ink=pow(max(vec3(.003),texture(dies,UV).rgb),vec3(2.13));
		// Worn print stays inside the edges. No transparent overlays.
		float fade=smoothstep(.583,.94,scratch+ash*.179);
		base=mix(ink*.89,base,fade*.83+.037)*(.92+.46*drift+.104*reflection);
		rough=.47+.217*drift;
		metal=.103;
	}else if(tire){
		float lettering=.0;
		float relief=.0;
		if(sidewall){
			vec2 d=vec2(.00072,.0006);
			lettering=texture(dies,UV).r;
			relief=texture(dies,UV-d).r-texture(dies,UV+d).r;
			tooth+=relief*2.185;
		}
		base*=clamp(.84+.74*drift+.25*fine.g+.31*lettering+.716*relief,.324,2.51);
		base+=vec3(.073,.055,.038)*(.15*scratch+.11*grazing+.176*rim+.057*ash);
		rough=.727+.144*drift-.122*rim-.051*lettering;
		depth=.316;
		spec=.28;
	}else if(fins){
		// Louvres are cut into the extruded core; filter sub-pixel ribs.
		vec2 phase=stock.xy*vec2(.34,1.36);
		vec2 fade=1.-smoothstep(vec2(.5),vec2(4.25),fwidth(phase));
		float rail=pow(clamp(.5+.5*cos(phase.x),.0,1.),8.);
		float fin=cos(phase.y)*fade.y;
		float slat=(rail-.2)*fade.x;
		base*=clamp(.79+.23*fin+1.353*slat+.46*drift,.2,2.1);
		tooth+=sin(phase)*fade*.83;
		metal=.492;rough=.55;depth=.503;
	}else if(die==13.||die==14.){
		// Moulded plastic, either oil-dark or translucent biscuit.
		base*=clamp(.94+.153*up+.513*drift+.201*rim,.52,1.4);
		base+=sky*(.008*reflection+.009*grazing);
		if(die==14.){
			float line=1.-smoothstep(-30.7,-28.7,stock.y);
			base*=mix(vec3(.919,.975,.998),vec3(.532,.677,.644),.78*line);
			base+=vec3(.036,.033,.017)*grazing;
		}
		rough=.514+.13*drift-.059*rim;
		depth=.132;
	}else if(die==0.){
		// Enamel only chips near the rolled hems and pressed ribs.
		float loss=clamp(rim*(.173+max(.0,ash)*3.01+scratch*1.72)+scratch*.107,.0,.87);
		base*=clamp(.844+.087*bar+.713*drift,.37,1.296);
		base+=sky*(.016*reflection+.011*grazing);
		base=mix(base,sky*(.092+.179*wide),loss);
		metal=.118+.473*loss;
		rough=.39+.26*drift+.21*(tool.b-.5)+.154*soot;
		depth=.19;
	}else if(die==15.){
		base*=.97+.29*drift;
		rough=.22+.12*drift;
	}else{
		// Sand casting, machined faces and heat-dark exhaust branches.
		float polish=die==7.?.637:die==1.?.317:die==9.?.141:.064;
		float dirt=clamp(soot*.83+ash*.126,.0,.66);
		float bare=clamp(rim*.416+.318*scratch+polish,.0,.889);
		vec3 hot=vec3(.164,.069,.032);
		base*=clamp(.812+.23*wide+drift*.79+bare*.061,.23,1.471);
		if(die==9.){
			float heat=clamp(.32+.41*grain.b+.264*fine.b-.38*soot,.0,1.);
			float ox=clamp(.474+.331*drift+grain.a*.8+.25*(tool.b-.5),.0,.86);
			base=mix(base,hot*clamp(.837+drift*1.32,.377,1.15),heat*ox);
			base=mix(base,vec3(.062,.057,.052),.369*cast+.383*soot);
			base*=clamp(.74+drift*.91+scratch*.25,.511,1.176);
		}
		base+=sky*(.033+.13*reflection+.057*bar+.032*grazing)*bare;
		base=mix(base,vec3(.026,.022,.017),dirt*.72);
		metal=.376+.488*bare;
		rough=.693-.476*bare+.214*drift+.141*soot;
		depth=.388-.328*bare;
	}
	ALBEDO=clamp(base*clamp(.109+.924*pow(cast,1.19),.111,1.05),vec3(.00038),vec3(.971));
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.151,.948);
	SPECULAR=spec;
	AO=clamp(.221+.828*cast,.211,1.);
	NORMAL_MAP=vec3(.5+tooth*depth,1.);
	NORMAL_MAP_DEPTH=.917;
}
