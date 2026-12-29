shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D imprint:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D field:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D honing:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cavities:hint_default_white,filter_linear_mipmap,repeat_disable;
instance uniform float reading=0.;
instance uniform float container_kind=0.;
varying float emptied;
varying vec3 ink;
varying vec3 at;
varying flat float finish;
varying vec2 baked;
varying float chart;
varying flat float origin;

void vertex(){
	ink=pow(max(COLOR.rgb,vec3(.0001)),vec3(2.2));
	at=VERTEX*1000.;
	finish=floor(UV2.x);
	origin=floor(CUSTOM0.y);
	chart=origin;
	baked=vec2(CUSTOM0.x,fract(CUSTOM0.y));
	emptied=0.;
	if(container_kind==1.&&at.z>.42&&(finish==12.||finish==10.)){
		float pill=step(0.,at.x)+2.*step(23.6,at.y);
		emptied=step(reading,pill);
		VERTEX.z=mix(VERTEX.z,.00083+.000135*(at.z-.42),emptied);
	}
	// Pivot the two tips of the magnetic needle around their common pin.
	if(finish==11.){
		float a=reading;
		VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*VERTEX.xy;
		NORMAL.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*NORMAL.xy;
	}
}

float rect_sdf(vec2 p,vec2 s){
	vec2 d=abs(p)-s;
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}
float meter_digit(vec2 p,int digit){
	const int DIGITS[10]=int[10](63,6,91,79,102,109,125,7,127,111);
	int code=DIGITS[clamp(digit,0,9)];
	vec2 u=abs(p);
	float dist=1.;
	int side=(p.y<0.? (p.x<0.?32:2) : (p.x<0.?16:4));
	int rail=u.y<.215?64:(p.y<0.?1:8);
	if((code&side)!=0)dist=min(dist,rect_sdf(u-vec2(.19,.201),vec2(.027,.153)));
	if((code&rail)!=0)dist=min(dist,rect_sdf(vec2(p.x,u.y-(rail==64?0.:.404)),vec2(.147,.026)));
	return dist;
}
float screen(vec2 uv){
	vec2 p=uv*vec2(2.39,1.)-vec2(0.,.5);
	int n=int(round(clamp(reading,0.,99.9)*10.));
	float d=meter_digit(p-vec2(.35,0.),n/100);
	d=min(d,meter_digit(p-vec2(.937,0.),(n/10)%10));
	d=min(d,meter_digit(p-vec2(1.679,0.),n%10));
	d=min(d,length(p-vec2(1.31,.38))-.042);
	d=min(d,abs(length(p-vec2(2.09,-.312))-.081)-.018);
	float a=clamp(fwidth(p.y)*.5,.011,.088);
	return 1.-smoothstep(-a,a,d);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	bool broken=abs(chart-origin)>.01||fwidth(chart)>.04;
	vec3 flat_normal=cross(dFdx(VERTEX),dFdy(VERTEX));
	if(broken&&dot(flat_normal,flat_normal)>1e-22){
		flat_normal=normalize(flat_normal);
		if(dot(flat_normal,n)<0.)flat_normal=-flat_normal;
		n=normalize(mix(n,flat_normal,.62));
	}
	vec2 q=vec2(at.x+.31*at.z,at.y-.41*at.z);
	vec4 grain=texture(field,q*vec2(.0086,.0071));
	vec4 fine=texture(honing,q*.0251);
	float cavity=broken?.946:texture(cavities,baked).r;
	float offset=(grain.g-.5)*.6+(grain.b-.5)*.58+(fine.b-.5)*.246;
	float dye=.98+.117*offset;
	vec3 col=ink;
	float rough=.55;
	float metal=0.;
	float gloss=.398;
	float amplitude=.021;
	if(finish==1.||finish==8.||finish==11.||finish==15.){
		metal=finish==11.?.16:.827;
		rough=finish==8.?.206:.354;
		gloss=.542;
		amplitude=.019;
		dye+=.21*offset;
	}else if(finish==2.||finish==3.||finish==5.){
		dye+=offset*.314;
		amplitude=.096;
		rough=finish==2.?.571:.829;
	}else if(finish==9.||finish==10.){
		rough=.722;
		amplitude=.047;
	}else if(finish==12.){
		gloss=.651;
		rough=.194;
		amplitude=.004;
		float grazing=pow(1.-clamp(dot(VIEW,n),0.,1.),3.);
		col=mix(col,vec3(.356,.406,.423),grazing*.62);
	}else if(finish==13.){
		col=mix(vec3(.186,.112,.04),vec3(.72,.238,.045),clamp(reading,0.,1.));
		rough=.295;
	}else if(finish>=16.){
		int num=int(finish)-16;
		// Independent printed cells, with a gutter to protect narrow edges.
		vec2 page=(vec2(float(num%4),float(num/4))+.016+UV*.968)/vec2(4.,3.);
		col=texture(imprint,page).rgb*ink;
		if(num==0){rough=.337;gloss=.412;}
		else if(num==1){rough=.71;col*=mix(vec3(1.),vec3(1.13,.94,.774),clamp(reading,0.,1.));}
		else if(num==8||num==11){rough=.817;amplitude=.084;}
		else rough=.567;
		dye+=offset*.105;
	}else if(finish==14.){
		float figure=screen(UV);
		col=mix(vec3(.399,.463,.336),vec3(.008,.011,.009),figure);
		EMISSION=vec3(.069,.086,.049)*(1.-figure);
		rough=.277;
		amplitude=.006;
	}
	if(finish==24.||finish==27.){
		vec2 a=min(UV,vec2(1.)-UV);
		float dist=min(a.x,a.y);
		float cut=abs(fract((a.x<a.y?UV.y:UV.x)*23.)-.5);
		float hem=1.-smoothstep(.002,.013,abs(dist-.033));
		col*=.973+.12*offset-.294*hem+.377*hem*(1.-smoothstep(.19,.35,cut));
	}
	if(finish==2.||finish==3.||finish==24.||finish==27.){
		float grainline=sin((q.x+.13*q.y)*5.13)*sin(q.y*5.62);
		dye+=.119*grainline*(1.-smoothstep(.096,.633,length(fwidth(q))));
	}
	if(finish==3.){
		float yarn=.018*sin((q.x+q.y*.38)*11.)*(1.-smoothstep(.1,.4,length(fwidth(q))));
		dye+=yarn;
	}
	if(container_kind==2.&&finish==12.&&at.x>33.64){
		float window=smoothstep(84.,86.,at.y)*(1.-smoothstep(149.,151.,at.y));
		float charge=1.-smoothstep(-.55,.58,at.y-84.-67.*reading);
		col=mix(col,mix(vec3(.061,.055,.038),vec3(.175,.35,.407),charge),window);
	}
	if(emptied>.5){col=vec3(.28,.305,.292)*(.95+.36*offset);metal=.75;rough=.4;}
	AO=clamp(cavity,.11,1.);
	ALBEDO=col*clamp(dye,.62,1.27)*mix(.48,1.,cavity);
	SPECULAR=gloss;
	METALLIC=metal;
	ROUGHNESS=clamp(rough+offset*.168+.073*(1.-cavity),.17,.94);
	// Surface-gradient bump keeps long tubes smooth at the label seam.
	vec3 gx=dFdx(VERTEX),gy=dFdy(VERTEX);
	vec3 u=cross(gy,n),v=cross(n,gx);
	float area=dot(gx,u);
	vec2 grad=vec2(dFdx(offset),dFdy(offset));
	if(abs(area)>1e-13){
		vec3 bump=(u*grad.x+v*grad.y)*(.001*amplitude/area);
		n=normalize(n-bump/max(1.,length(bump)*3.));
	}
	NORMAL=n;
}
