shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D fiber : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_gl : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int part=0;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 tile=UV*(part==0?2.25:part==1?3.4:part==2?4.1:2.3);
	vec3 warp=texture(fiber,tile).rgb;
	float coarse=texture(fiber,tile*.33+vec2(.27,.92)).r;
	float stain=clamp(1.+(coarse-.529)*2.38,.49,1.37);
	float value=max(.16,1.+(warp.r-.529)*2.29);
	float dry=texture(fiber,tile*.071).r;
	stain*=clamp(1.+(dry-.529)*2.,.69,1.29);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.4);
	vec3 fibre=COLOR.rgb*value*stain;
	float mark=texture(fiber,tile*.591+vec2(.9,.31)).b;
	if(part==0){
		// Bleached canvas gathers dust along the leather base.
		float low=1.-smoothstep(.027,.138,p.y+.019*stain);
		fibre*=vec3(.961,1.027,1.059)*clamp(.63+.41*warp.b,.53,1.);
		fibre=mix(fibre,vec3(.089,.072,.049),.27*low);
		fibre+=vec3(.028,.027,.022)*rim*mark;
	}else if(part==1){
		fibre=mix(fibre*vec3(.856,.763,.717),fibre*1.218,.321*rim);
		fibre+=vec3(.042,.031,.023)*pow(clamp(value-.39,.0,1.),2.)*rim;
	}else if(part==2){
		fibre*=.847;
		fibre+=vec3(.029,.026,.023)*rim*.67;
	}else{
		// Buckles pick up the same cool sky as the respirator lenses.
		vec3 dir=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),.0)).xyz;
		float sky=.097+.211*smoothstep(-.086,.74,dir.y);
		float line=exp2(-15.*abs(dir.x+.37*dir.y-.14));
		fibre+=vec3(.738,.781,.802)*(sky+.206*line+.096*rim)*mark;
	}
	ALBEDO=fibre*(.621+.379*warp.b);
	AO=warp.b;
	AO_LIGHT_AFFECT=.49;
	NORMAL_MAP=texture(normal_gl,tile).rgb;
	NORMAL_MAP_DEPTH=part==3?.32:part==1?.75:1.15;
	SPECULAR=part==3?.765:part==1?.474:.296;
	METALLIC=part==3?.79:0.;
	ROUGHNESS=clamp(warp.g*.74+(part==1?.135:part==3?-.081:.272),.27,.98);
}
