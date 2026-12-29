shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D labels : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D field : filter_linear_mipmap,repeat_enable;
uniform sampler2D honing : filter_linear_mipmap,repeat_enable;
uniform sampler2D twill : filter_linear_mipmap,repeat_enable;
uniform sampler2D saddle : filter_linear_mipmap,repeat_enable;
uniform sampler2D cavities : hint_default_white,filter_linear_mipmap,repeat_disable;
instance uniform float scuff=0.;
instance uniform float damp=.0;
varying vec3 pigment;
varying vec2 baked;
varying float chart;
varying flat float anchor;
varying flat float kind;
varying float lane;
void vertex(){
	pigment=pow(max(COLOR.rgb,vec3(.0003)),vec3(2.2));
	kind=floor(UV2.x);
	baked=vec2(CUSTOM0.x,fract(CUSTOM0.y));
	chart=floor(CUSTOM0.y);
	anchor=chart;
	lane=COLOR.a;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	bool broken=abs(chart-anchor)>.01||fwidth(chart)>.05;
	vec3 geo=cross(dFdx(VERTEX),dFdy(VERTEX));
	if(broken&&dot(geo,geo)>1.e-15){
		geo=normalize(geo);
		n=normalize(n*.31+geo*.69*sign(dot(geo,n)));
	}
	float cavity=broken?.963:texture(cavities,baked).r;
	// Material coordinates belong to the bent garment. Do not use
	// world positions to generate moving grain on the plate carrier.
	vec2 p=kind>=16.?UV*73.:UV*1000.;
	vec3 tooth=texture(field,p*.00451).rgb;
	vec3 streak=texture(honing,vec2(p.x+.24*p.y,p.y)*.0093).rgb;
	vec3 yarn=texture(twill,p*.00387).rgb;
	vec3 leather=texture(saddle,p*.0044).rgb;
	float coarse=(tooth.g-.52)*.71+(tooth.b-.42)*.31;
	float fine=(streak.g-.5)*.68+(streak.b-.5)*.54;
	float layer=(yarn.r-.49);
	vec3 c=pigment;
	float r=.535;
	float a=.043;
	float spec=.395;
	float metal=0.;
	float edge=UV2.y;
	float h=coarse*.47+fine*.31;
	float rim=pow(1.-clamp(dot(VIEW,n),.0,1.),3.);
	float abrasion=smoothstep(.083,.274,abs(coarse+fine*.56))*(.16+scuff*.81);
	if(kind==0.){
		// Stoved enamel. Bonnet highlights break at the rolled rim.
		r=.429;
		a=.143;
		vec3 paint=texture(field,p.yx*.0224).rgb;
		float lifting=smoothstep(.13,.27,abs(fine+.46*coarse))*(.03+.53*edge+scuff);
		r+=.41*(paint.b-.42);
		h+=.322*(paint.g-.51);
		c*=clamp(.98+coarse*.933+fine*.53+.47*(paint.b-.42),.561,1.34);
		c=mix(c,vec3(.106,.095,.086),lifting);
		c=mix(c,vec3(.153,.145,.126),clamp((edge+.09)*abrasion,.0,.84));
	}else if(kind==1.||kind==8.||kind==10.||kind==15.){
		r=.299+fine*.3;
		spec=.565;
		metal=kind==10.?.715:.873;
		c*=1.+coarse*.35+fine*.28+edge*1.38;
		a=.038;
	}else if(kind==2.){
		r=.455;
		spec=.465;
		h=leather.r+coarse*.19;
		a=.132;
		c*=1.+coarse*.21+(leather.r-.53)*1.7+rim*.115;
		r+=.32*(leather.g-.53);
		c=mix(c,vec3(.16,.126,.091),.22*abrasion);
	}else if(kind==4.||kind==7.){
		r=kind==4.?.54:.737;
		c*=1.+coarse*.134+edge*.81;
		h=coarse+fine*.26;
		a=.031;
	}else if(kind==6.){
		r=.38;spec=.62;
		c*=1.13+.34*layer;
		EMISSION=c*.056;
	}else{
		r=kind==13.?.937:kind==9.?.854:.74;
		spec=.29;
		vec2 st=p*vec2(4.84,5.38);
		float clarity=1.-smoothstep(.22,.73,length(fwidth(p)));
		float ridges=sin(st.x+.43*st.y)*sin(st.y)*clarity;
		c*=mix(.89,1.,cavity);
		if(kind>=16.){
			int id=int(kind)-16;
			vec2 uv=(vec2(float(id%4),float(id/4))+.010+.98*UV)*.25;
			c=texture(labels,uv).rgb;
			c*=1.-.35*step(.48,fract(UV.y*57.))*(1.-smoothstep(.004,.012,length(fwidth(UV))));
			r=.784;
		}
		if(kind==14.){
			vec2 k=p*vec2(.262,.22);
			k.x+=step(.5,fract(k.y*.5))*.5;
			float vent=1.-smoothstep(.2,.3,length(fract(k)-.5));
			c*=1.-.814*vent*(1.-smoothstep(.22,.51,length(fwidth(k))));
		}
		float thread=kind==3.?sin(p.y*4.)*clarity:0.;
		float falloff=1.-smoothstep(.019,.132,fwidth(lane));
		float threadline=abs(abs(lane-.5)-.377);
		float peak=(1.-smoothstep(.011,.028+fwidth(lane),threadline))*falloff;
		float loop=1.-smoothstep(.39,.5,abs(fract(dot(p,vec2(.253,.377)))-.5));
		loop=mix(.52,loop,1.-smoothstep(.26,.69,length(fwidth(p))));
		c*=1.+peak*(.72*loop-.15)-.29*(1.-smoothstep(.023,.103,threadline))*falloff;
		c*=clamp(1.+coarse*.331+.39*layer,.71,1.266);
		c*=clamp(1.+1.4*layer+.205*coarse+.122*ridges+.166*thread+.73*edge,.56,1.45);
		h=layer+.099*ridges+.082*thread+.23*loop*peak;
		a=kind==13.?.255:.143;
		c+=rim*vec3(.016,.017,.019);
	}
	float worn=smoothstep(.078,.209,abs(coarse+.51*fine))*scuff;
	c=mix(c,c*.78+vec3(.052,.035,.019),worn);
	r=clamp(r+.18*fine+.12*coarse+.184*worn,.221,.979);
	ALBEDO=c*mix(.412,1.,cavity)*(1.-.31*damp);
	METALLIC=metal;
	ROUGHNESS=mix(r,max(.188,r*.58),damp);
	SPECULAR=spec;
	AO=clamp(cavity,.127,1.);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,n),v=cross(n,dx);
	float det=dot(u,dx);
	float du=dFdx(h),dv=dFdy(h);
	if(abs(det)>1.e-12){
		vec3 slope=(u*du+v*dv)*(.001*a/det);
		n=normalize(n-slope/max(1.,length(slope)*3.9));
	}
	NORMAL=n;
}
