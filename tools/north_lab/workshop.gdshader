shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All coordinates are local millimetres. Folded paint, end grain and
// drilled panels have separate responses but share one draw surface.
uniform sampler2D field : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D honing : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dies : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cavities : hint_default_white, filter_linear_mipmap, repeat_disable;
instance uniform float batch_colour = 0.;
varying vec3 pos;
varying vec3 tint;
varying flat vec2 coat;
varying vec2 lightmap;
varying flat float anchor;
varying float chart;

void vertex(){
	pos=VERTEX*1000.;
	tint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.18));
	coat=UV2;
	chart=floor(CUSTOM0.y);
	anchor=floor(CUSTOM0.y);
	lightmap=vec2(CUSTOM0.x,fract(CUSTOM0.y));
}

void fragment(){
	float layer=floor(coat.x);
	float axis=4.*fract(coat.x);
	vec2 p=axis<.5?pos.yz:(axis<1.5?pos.xz:pos.xy);
	float edge=clamp(coat.y*2.9,.0,1.);
	bool stretched=abs(chart-anchor)>.0001 || fwidth(chart)>.0001;
	float shade=texture(cavities,lightmap).r;
	if(stretched){shade=.93;}
	vec3 n=normalize(NORMAL);
	vec3 tri=cross(dFdx(VERTEX),dFdy(VERTEX));
	if(stretched && dot(tri,tri)>1.e-24){
		tri=normalize(tri);
		if(dot(tri,VIEW)<.0){tri=-tri;}
		n=normalize(mix(tri,n,smoothstep(.64,.931,dot(n,tri))));
		NORMAL=n;
	}
	vec2 seed=p*mat2(vec2(.792,-.611),vec2(.611,.792));
	vec4 patina=texture(field,p*.000759+vec2(.812,.266));
	vec4 chips=texture(field,seed*.00374+vec2(.204,.639));
	vec4 lap=texture(honing,p*.0023+vec2(.396,.783));
	float wear=.60*(patina.g-.5)+.82*(patina.b-.5)+.51*(chips.b-.5)+.29*(chips.g-.5);
	float scratch=clamp(.58*patina.a+.97*chips.a,.0,1.);
	float light=pow(1.-max(.0,dot(n,VIEW)),3.);
	vec3 ref=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.)).xyz;
	float v=ref.y+.36*ref.x-.141*ref.z+wear*.072;
	vec3 sky=mix(vec3(1.,.82,.647),vec3(.731,.831,1.),smoothstep(-.6,.3,v));
	float horizon=exp2(-abs(v-.239)*12.)+.5*exp2(-abs(v+.477)*8.);
	float dirt=clamp((1.-shade)*.761+wear*.13,.0,.79);
	float foot=1.-smoothstep(-48.,147.,pos.y+wear*69.);
	float rough=.58;
	float met=.03;
	float sp=.392;
	vec2 tooth=(lap.rg-.5)*.271;
	vec3 c=tint;
	if(layer==27.){
		vec2 ink_uv=UV;
		if(UV.x<.25 && UV.y<.1135){ink_uv.x+=batch_colour*.25;}
		vec3 ink=pow(max(texture(dies,ink_uv).rgb,vec3(.005)),vec3(2.13));
		c=mix(ink,c,.034+.47*smoothstep(.63,1.,scratch+.25*wear))*(.90+.36*wear+.09*horizon);
		rough=.51+.24*wear;
		tooth*=.62;
	}else if(layer==5. || layer==6.){
		// Each plank has a loose grain, with pale cut fibres on the edge.
		vec2 w=axis<.5?p.yx:p;
		float shift=sin(w.x*.0096+.2*patina.g);
		float ring=w.y+patina.b*28.+3.72*shift+chips.r*2.;
		vec4 fibre=texture(field,vec2(w.x*.000764,ring*.0116));
		vec4 cut=texture(honing,vec2(w.x*.000664,ring*.052));
		float band=.54*(fibre.g-.5)+.86*(fibre.b-.5)+.53*(cut.b-.5);
		if(layer==6.){band=.233*(chips.g-.5)+.396*(patina.b-.5);}
		c*=clamp(.86+.573*wear+band+.104*scratch+.132*edge,.28,1.72);
		c+=vec3(.043,.031,.016)*scratch;
		rough=.589+.215*wear+.08*band;
		tooth+=(cut.rg-.5)*.291;
	}else if(layer==10. || layer==12.){
		c*=clamp(.88+.644*wear+.19*edge,.33,1.47);
		c+=vec3(.012,.011,.008)*(scratch+.46*light);
		rough=.762+.15*wear;
		sp=.26;
		if(layer==12.){
			float w=1.-smoothstep(.137,.32,fwidth(pos.x*.134));
			float ridge=sin(pos.x*.847);
			c*=1.+ridge*.129*w;
			tooth.x+=.053*ridge*w;
		}
	}else if(layer==0. || layer==3. || layer==4. || layer==11. || layer==13.){
		if(layer==13.){
			c=mix(c,vec3(.302,.064,.032),clamp(1.-abs(batch_colour-1.),.0,1.));
		}
		if(layer==4.){
			float stripe=(p.x-.79*p.y)/181.;
			float aa=min(.23,.014+fwidth(stripe));
			c=mix(c,vec3(.018,.021,.019),smoothstep(.244-aa,.244+aa,abs(fract(stripe)-.5)));
		}
		float chip=clamp((.51*scratch+.42*chips.r+.37*patina.b)*smoothstep(.311,.728,scratch+wear+.91*edge+.214*foot),.0,.87);
		vec3 iron=mix(vec3(.239,.203,.166),vec3(.093,.057,.036),.371+.45*chips.b);
		c*=clamp(.86+.596*wear+.095*horizon+.144*edge,.384,1.387);
		c=mix(c,iron+sky*(.126*horizon+.042*light),chip);
		c+=sky*(.008+.012*light+.013*horizon);
		met=.107+.45*chip;
		rough=.433+.276*wear+.088*scratch+.105*chip;
		if(layer==3. || layer==11.){
			// Drilled backing and slotted ventilation. Close up the holes
			// at distance to prevent the grid turning into moving noise.
			vec2 t=p/(layer==3.?vec2(35.):vec2(98.,19.));
			float fade=1.-smoothstep(.169,.509,max(fwidth(t.x),fwidth(t.y)));
			vec2 cell=fract(t+.5)-.5;
			if(layer==11.){cell.x=max(.0,abs(cell.x)-.339)*4.;}
			float d=length(cell);
			float hole=1.-smoothstep(.097,.164,d);
			c*=1.+fade*(.51*max(.0,-cell.y)*(1.-smoothstep(.15,.27,d))-.91*hole);
			tooth+=cell*.141*fade*(1.-smoothstep(.15,.24,d));
		}
	}else if(layer==14.){
		c*=.91+.46*wear;
		rough=.72+.184*wear;
		sp=.21;
	}else if(layer==15.){
		EMISSION=tint*1.71;
		rough=.271;
	}else{
		float shine=layer==7.?.767:layer==1.?.396:.12;
		float sheen=clamp(shine+.21*edge+.25*scratch,.0,1.);
		c*=clamp(.84+.48*wear+.086*v+.169*edge,.321,1.42);
		c+=sky*(.048+.223*horizon+.048*light)*sheen;
		c=mix(c,vec3(.183,.103,.052),.329*smoothstep(.55,.97,patina.b+scratch*.52)*(1.-shine));
		rough=.702-.468*sheen+.214*wear;
		met=.399+.472*sheen;
		tooth*=1.11-.85*sheen;
	}
	c=mix(c,c*vec3(.522,.467,.412)+vec3(.0095,.0075,.005),clamp(dirt*.692+foot*(.276+.373*patina.r),.0,.83));
	ALBEDO=clamp(c*(.143+.896*shade),vec3(.0008),vec3(.979));
	ROUGHNESS=clamp(rough+.085*dirt+.081*foot,.179,.96);
	METALLIC=met;
	SPECULAR=sp;
	AO=clamp(.182+.861*shade,.17,1.);
	NORMAL_MAP=vec3(.5+tooth,1.);
	NORMAL_MAP_DEPTH=.91;
}
