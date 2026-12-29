shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D response : filter_linear_mipmap_anisotropic;
uniform int finish=0;
uniform bool worn=false;
instance uniform vec2 field_age=vec2(0.);
uniform bool under_cap=false;
varying vec3 local;
void vertex(){
	local=VERTEX;
	if(worn){
		float x=VERTEX.z;
		float t=1.-smoothstep(-.116,.059,x);
		float n=smoothstep(-.107,-.015,VERTEX.y);
		// Tuck the ear gusset beneath wool. The lower edge follows
		// the neck instead of flaring away from the collar.
		float crown=smoothstep(-.017,.073,VERTEX.y);
		float edge=1.-smoothstep(-.11,-.061,VERTEX.y);
		VERTEX.z-=t*(.004+.015*n-.035*edge);
		VERTEX.x*=1.-.183*edge*t;
		if(under_cap){
			VERTEX.z+=t*.019*crown;
			VERTEX.y-=.008*crown;
			VERTEX.x*=1.-.121*crown;
		}
		VERTEX.z+=.013*smoothstep(.006,.074,x);
		VERTEX.x*=1.+.077*t;
		VERTEX.y+=.004*n*t;
	}
}
void fragment(){
	vec3 dye=texture(colour,UV).rgb;
	vec3 arm=texture(response,UV).rgb;
	float value=dot(dye,vec3(.25,.639,.111));
	vec3 micro=texture(detail,UV).rgb;
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	float relief=smoothstep(.046,.337,length(micro.xy-.5));
	float opening=clamp(arm.r,.015,1.);
	if(finish==1){
		// Desaturate the workwear and dye the fabric and coated palm
		// separately. Original wear and the small sewn label survive.
		float cloth=smoothstep(.021,.083,dye.g-dye.r);
		vec3 shell=vec3(.214,.114,.058)*pow(max(.0001,value),.84);
		dye=mix(dye*vec3(.81,.69,.58),shell,cloth);
		float cuff=smoothstep(.021,.057,local.y);
		float nap=clamp(relief*.347+.721*grazing,.0,1.);
		dye=mix(dye,dye*vec3(1.38,1.26,1.19)+vec3(.038,.027,.017),nap);
		dye*=.83+.26*opening-.085*cuff;
		dye=mix(dye,dye*vec3(.71,.78,.82),.254*cloth);
		arm.g=mix(arm.g,.827,.423*cloth);
		arm.b=0.;
	}else if(finish==3){
		float oxide=smoothstep(.111,.38,value);
		float border=smoothstep(.067,.078,local.z);
		vec3 canvas=mix(vec3(.233,.19,.127),vec3(.69,.593,.422),smoothstep(.006,.116,value));
		dye=canvas*(.743+.247*opening+.04*oxide)*(.911+.49*relief+.063*grazing);
		float band=1.-smoothstep(.0017,.0029,abs(abs(local.z-.064)-.005));
		dye*=1.-.371*border-.358*band;
		arm.g=.872;
		arm.b=.0;
	}else if(finish==2){
		float filter_cap=1.-smoothstep(-.207,-.188,local.y);
		float coupling=smoothstep(-.207,-.187,local.y)*(1.-smoothstep(-.159,-.134,local.y));
		vec3 rubber=mix(dye,vec3(value),.57)*vec3(.479,.545,.497);
		vec3 enamel=mix(dye,vec3(value),.283)*vec3(.76,.83,.69)+.012*relief;
		dye=mix(rubber,enamel,filter_cap);
		dye+=vec3(.063,.067,.062)*grazing*opening;
		dye=mix(dye,vec3(.119,.103,.074)+dye*.81,coupling*.742);
		arm.g=clamp(arm.g*.88+.108-.245*coupling,.22,.927);
		arm.b=mix(arm.b*.42,.773,max(filter_cap*.62,coupling));
	}
	if(finish==2 && !FRONT_FACING){dye*=.094;arm.g=1.;arm.b=0.;}
	if(field_age.x>.001){
		float patch=smoothstep(.255,.887,micro.g*.42+arm.r*.281+opening*.33);
		float grain=sin(local.z*481.+3.*sin(local.y*152.+field_age.y*6.283))*.5+.5;
		float fade=1.-smoothstep(.0024,.01,length(fwidth(local)));
		float rub=field_age.x*patch*(.73+.27*fade*grain);
		dye=mix(dye,dye*1.241+vec3(.127,.087,.056),rub*.472);
		arm.g=mix(arm.g,.584,rub);
	}
	ALBEDO=dye*(.596+.404*opening);
	AO=arm.r;
	AO_LIGHT_AFFECT=.61;
	NORMAL_MAP=micro;
	NORMAL_MAP_DEPTH=.82;
	ROUGHNESS=clamp(arm.g,.21,.987);
	METALLIC=arm.b;
	SPECULAR=finish==2?.414:.286;
}
