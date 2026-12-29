shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D fibre:filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic, repeat_enable;

void fragment(){
	float edge=abs(UV.x-.5);
	float along=.5-UV.y;
	float soft=min(.09,.51*fwidth(UV.x));
	vec2 scale=vec2(.242*UV.x,3.7*along);
	vec3 cotton=texture(fibre,scale).rgb;
	float thread=.5+.5*sin(along*1300.);
	float stitch=(1.-smoothstep(.007,.023+soft,abs(edge-.41)))*(.53+.47*thread);
	float ridge=1.-smoothstep(.022,.054+soft,abs(edge-.241));
	float middle=1.-smoothstep(.227,.246+soft,edge);
	float rolled=1.-smoothstep(.405,.55,edge);
	float grease=clamp((cotton.r-.529)*1.73+.94,.55,1.41);
	vec3 webbing=mix(vec3(.038,.044,.037),vec3(.083,.097,.065),rolled);
	webbing=mix(webbing,vec3(.045,.053,.036),middle);
	float strap=smoothstep(.059,.142,along);
	webbing=mix(webbing,vec3(.053,.047,.033),strap);
	webbing*=1.-.34*ridge+.105*sin(along*2270.)*(1.-smoothstep(.0004,.002,fwidth(along)));
	webbing=mix(webbing,vec3(.191,.166,.118),stitch);
	float clip=1.-smoothstep(.012,.032,abs(along));
	webbing*=1.-.54*clip;
	bool brass=UV.x>1.81;
	if(brass){
		float high=radians(UV.x*360.);
		webbing=mix(vec3(.097,.071,.039),vec3(.267,.201,.115),.5+.5*sin(high));
	}
	AO=cotton.b;
	ALBEDO=webbing*grease;
	NORMAL_MAP=texture(relief,scale).rgb;
	NORMAL_MAP_DEPTH=brass?.28:.839;
	ROUGHNESS=brass?.446:.69+cotton.g*.23;
	METALLIC=brass?.78:0.;
	SPECULAR=brass?.607:.32;
}