shader_type spatial;
render_mode cull_disabled;
uniform sampler2D chips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 climate;
varying vec3 location;
varying float depth;

void vertex(){
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	depth=length(CAMERA_POSITION_WORLD-location);
}

float ring(float d,float r,float w,float aa){
	return 1.-smoothstep(w-aa,w+aa,abs(d-r));
}

void fragment(){
	int part=int(UV2.x+.5);
	float pick=UV2.y;
	float wet=climate.x;
	float autumn=1.-step(.5,abs(climate.z-2.));
	bool small=part>=3 && part<=5;
	if(small && depth>46.)discard;
	if((part==6 || part==3 || part==4) && climate.y>.054)discard;
	if(part==5 && (pick>.19+.82*autumn || climate.y>.025))discard;
	vec2 u=UV*2.-1.;
	vec2 q=location.xz;
	vec3 grain=texture(chips,q*1.741).rgb;
	vec3 soils=texture(chips,q*.341+vec2(.67)).rgb;
	vec3 pin=texture(chips,q*4.873).rgb;
	float wear=grain.z*.36+pin.y*.38+soils.x*.26;
	float snow=smoothstep(.021,.184,climate.y+(.491-grain.r)*.039);
	float aa=clamp(length(fwidth(u))*.49,.001,.231);
	float fade=smoothstep(.016,.123,aa);
	vec3 col=vec3(.15);
	if((part==1 || part==2) && climate.y>.156)discard;
	if(part==0 && climate.y>.121)discard;
	float iron=0.;
	float gloss=0.;
	if(part==0){
		// Coarse pigment breaks away preferentially at the side of a stripe.
		float edge=max(abs(u.x),abs(u.y));
		float blemish=.277+(1.-pick)*.196+.14*smoothstep(.78,.996,edge);
		if(wear<blemish-.022 || edge>.981+.107*(grain.y-.5))discard;
		float chalk=smoothstep(blemish-.019,blemish+.189,wear);
		col=mix(vec3(.133,.136,.13),vec3(.563,.521,.423),chalk*(.48+.46*pick));
	}else if(part==1){
		float d=length(u);
		if(d>.979+.101*(grain.z-.5))discard;
		iron=1.-smoothstep(.874,.913,d);
		vec2 a=abs(u);
		float seam=ring(d,.794,.028,aa);
		float inner=ring(d,.643,.015,aa)+ring(d,.298,.018,aa);
		float lip=ring(d,.868,.017,aa)+ring(d,.746,.017,aa);
		float segments=abs(fract((atan(u.y,u.x)+3.141593)*1.909859)*2.-1.);
		float radial=(1.-smoothstep(.041,.041+aa,segments))*step(.306,d)*step(d,.638);
		vec2 teeth=abs(fract(vec2(u.x+u.y,u.x-u.y)*5.5)-.5);
		float grid=(1.-smoothstep(.049,.049+aa,min(teeth.x,teeth.y)))*step(.282,d)*step(d,.667);
		float key=1.-smoothstep(.044,.061+aa,length(a-vec2(.699,.045)));
		float stud=ring(d,.221,.013,aa);
		float joint=(.086*lip+.067*inner+.069*mix(radial,grid,step(.44,pick))+.11*stud)*(1.-fade);
		float worn=.061+.063*pick+.061*(pin.b-.52);
		float rust=smoothstep(.517,.691,wear+pick*.049);
		col=mix(vec3(.076,.069,.058),mix(vec3(worn,worn*.955,worn*.904),vec3(.108,.062,.032),.69*rust),iron);
		col=(col+vec3(joint))*(1.-.85*seam)*(1.-.91*key);
		gloss=.235*iron;
	}else if(part==2){
		vec2 a=abs(u);
		float edge=max(a.x,a.y);
		iron=step(edge,.932);
		float frame=ring(edge,.824,.036,aa);
		float split=step(a.x,.848)*step(a.y,.712)*step(.071,a.y);
		float gap=smoothstep(.097,.164+aa,abs(fract((u.x+.003)*5.5)-.5))*split;
		float bolt=1.-smoothstep(.046,.057+aa,length((a-vec2(.881,.843))*vec2(1.7,1.)));
		col=mix(vec3(.07,.064,.062),vec3(.125,.109,.091)+.17*frame+.051*bolt,iron);
		col*=1.-.939*gap*(1.-.54*fade);
		gloss=.19*iron;
	}else if(part==3){
		// Folded newsprint and torn receipts, with large shapes visible first.
		if(abs(u.y)>.934+.134*(pin.y-.46) || u.x>.93+.12*grain.r)discard;
		vec2 t=pick<.49?UV:UV.yx;
		float column=step(abs(t.y-.52),.411)*step(abs(fract(t.x*2.)-.5),.393);
		float lead=step(abs(t.y-.18),.071)*step(abs(t.x-.5),.426);
		float line=step(.55,fract(t.y*18.))*column;
		float photo=step(abs(t.x-.755),.16)*step(abs(t.y-.492),.186);
		float ink=lead*.584+photo*.422+line*.271;
		vec3 stock=mix(vec3(.349,.274,.166),vec3(.627,.617,.563),pick);
		col=stock*(1.-ink*(1.-fade*.73))*(1.-step(.5,UV.x)*.19);
		if(pick<.322)col=mix(col,vec3(.214,.07,.041),lead);
	}else if(part==4){
		if(abs(u.x)>.948+.071*grain.r || abs(u.y)>.967+.058*pin.y)discard;
		float seam=ring(u.x,.0,.154,aa);
		float fold=step(.924,abs(u.y));
		float tag=step(abs(u.x-.517),.17)*step(abs(u.y+.521),.142);
		col=mix(vec3(.309,.179,.089),vec3(.184,.111,.063),seam+.41*fold);
		col=mix(col,vec3(.469,.427,.345),tag)*(.69+.221*step(.0,u.x)+.269*grain.r);
	}else if(part==5){
		// Lobes and the midrib stay in leaf space as the windrow turns.
		float tip=sqrt(max(.0,1.-u.x*u.x));
		float margin=tip*(.71+.26*abs(sin((u.x+.16)*9.1)))*(.84-.231*u.x);
		if(abs(u.y)>.947*margin || u.x<-.953)discard;
		col=mix(vec3(.109,.056,.027),vec3(.393,.216,.058),pick);
		col=mix(col,vec3(.321,.085,.021),smoothstep(.57,.77,pick)*(1.-smoothstep(.76,.87,pick)));
		col*=.703+.239*step(.0,u.y)+.267*ring(u.y,.0,.032,aa);
	}else{
		float y=sin(u.x*5.384+6.*pick)*.273+.139*cos(u.x*11.513+pick);
		float edge=abs(u.y-y+.051*sin(u.x*44.73)+.056*(pin.r-.54));
		if(edge>.087*(1.-pow(abs(u.x),3.))+.03*(grain.z-.44))discard;
		col=mix(vec3(.042,.04,.036),vec3(.073,.069,.064),fade);
		gloss=.081;
	}
	vec3 n=cross(dFdx(VERTEX),dFdy(VERTEX));
	NORMAL=normalize(n*sign(dot(n,VIEW)));
	col*=.72+.28*grain.r+.273*pin.y;
	col*=1.-wet*(small?.47:.275);
	if(part==0 || part==6)col*=1.-.16*wet;
	METALLIC=iron*.438*(1.-snow);
	ROUGHNESS=mix(.824-gloss-.263*wet,.929,snow);
	ALBEDO=mix(col,vec3(.62,.68,.737)*(.729+.379*soils.z),snow);
	SPECULAR=.321;
}
