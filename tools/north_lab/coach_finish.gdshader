shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The mesh carries a stable material key in vertex alpha and a per-part
// dye in RGB. Keep every opaque panel in one draw call.
uniform sampler2D surface_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D leather : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloth : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rubber : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 lacquer = vec4(.79,.77,.71,0.);
instance uniform vec4 signals = vec4(0.); // lights, brake, carbonised, plate
instance uniform vec3 model_offset = vec3(0.);
instance uniform float axle = 0.;
varying vec3 point;
varying flat int finish_id;

void vertex(){
	finish_id=int(floor(COLOR.a*255.+.5));
	point=VERTEX+model_offset;
	if(signals.z>.5){
		if(axle<.5){
			float fold=smoothstep(1.18,2.24,-point.z);
			float drop=smoothstep(.381,1.367,point.y);
			float pillar=sin(4.61*point.z+3.23*lacquer.w);
			VERTEX.z+=fold*(.151-.162*point.x+.041*sin(point.y*26.));
			VERTEX.y+=fold*(.081+.067*sin(point.x*14.+lacquer.w))-.062-drop*(.17+.083*pillar);
			VERTEX.x+=.068*fold*cos(point.y*18.)+.061*drop*pillar;
		}else{
			VERTEX.y*=.912;
		}
	}
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	int id=finish_id;
	vec3 albedo=COLOR.rgb;
	float rough=.591;
	float metal=.04;
	float glint=.0;
	vec3 glow=vec3(0.);
	vec3 tan_n=vec3(.5,.5,1.);
	float strength=0.;
	vec3 reflect_w=(INV_VIEW_MATRIX * vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float skyline=smoothstep(-.15,.315,reflect_w.y);
	// Stable UVs even while doors and both lids swing past the camera.
	vec2 tex=UV*vec2(.196,.38)+vec2(.5,.325)+lacquer.w*vec2(.219,.172);
	vec4 soil=textureGrad(surface_map,fract(tex)*vec2(1.,.499),dFdx(tex)*vec2(1.,.499),dFdy(tex)*vec2(1.,.499));
	if(id==1 || id==25){
		float low=1.-smoothstep(.138,.863,point.y);
		float wear=clamp(soil.b*.281+soil.a*.472,.0,1.);
		float dust=clamp(low*(.218+soil.r*.235)+soil.g*.103+soil.b*.118,0.,.566);
		albedo*=lacquer.rgb*(.918+soil.r*.122+soil.g*.046);
		albedo=mix(albedo,vec3(.47,.427,.354),dust*.67);
		albedo=mix(albedo,mix(vec3(.247,.206,.178),vec3(.675,.658,.58),soil.g),wear*.87);
		float break_line=1.-smoothstep(.0,.136,abs(reflect_w.y-.143));
		float reflection=.19+.67*skyline+.257*break_line;
		albedo+=vec3(.124,.138,.151)*reflection*(.378+rim)*(.9-wear*.54);
		albedo*=.89+.081*smoothstep(.15,.88,point.y)+.06*reflection;
		rough=.196+soil.r*.125+dust*.415+wear*.23;
		metal=.17+.095*skyline;
		glint=.435-wear*.315;
		tan_n=texture(steel,UV*.664).rgb;
		strength=.062+dust*.091;
	}else if(id==4 || id==5 || id==13 || id==29){
		tan_n=texture(steel,UV*1.29).rgb;
		rough=id==4?.42:.229;
		strength=id==29?.0:.159;
		metal=id==29?.22:.674;
		rough+=tan_n.z*.077;
		albedo*=.799+.216*skyline+.094*soil.g;
		if(id==29){
			rough=.089;
			albedo=mix(vec3(.17,.19,.194),vec3(.715,.802,.85),skyline);
		}
	}else if(id==6 || id==28 || id==7 || id==14){
		tan_n=(id==7 || id==14)?texture(cloth,UV*2.414).rgb:texture(leather,UV*1.71).rgb;
		strength=id==28?.081:.381;
		rough=id==6?.405:(id==28?.318:.724);
		rough+=tan_n.b*.179;
		albedo*=.843+tan_n.b*.215;
		if(id==7) albedo*=.926+.074*smoothstep(.2,.26,abs(fract(UV.y*83.)-.5));
		if(id==28)albedo*=.81+.227*soil.g;
	}else if(id==24){
		tan_n=texture(surface_map,vec2(.5,.5)+UV*vec2(.249,.499)).rgb;
		strength=.715;
		rough=.859;
		albedo*=.736+tan_n.b*.517;
	}else if(id==2 || id==26 || id==3 || id==22 || id==11){
		tan_n=texture(rubber,UV*1.718).rgb;
		strength=.291;
		rough=id==3?.471:.722;
		if(id==26){
			float band=length(point.yz);
			albedo*=.849+.225*smoothstep(.19,.29,band)+.115*cos(422.*band);
		}
		if(id==11){
			float slots=abs(sin(UV.y*312.)*cos(UV.x*317.));
			albedo*=.66+.525*slots;
		}
		albedo*=.875+.166*soil.r+.211*tan_n.b;
	}else if(id==8 || id==9 || id==10 || id==15 || id==27 || id==18){
		float flute=.84+.13*cos(point.x*369.)+.078*cos(point.y*207.);
		float line=pow(1.-clamp(abs(point.y*22.-floor(point.y*22.)-.5)*2.,0.,1.),3.);
		albedo*=flute*(.818+rim*.237+skyline*.186)+line*.122;
		if(id==15)albedo*=.781;
		if(id==18)albedo+=vec3(.23);
		rough=.135;
		metal=.325;
		glint=.743;
		if(id==8 || id==18)glow=vec3(1.,.804,.539)*signals.x*3.4;
		if(id==9 || id==27)glow=vec3(1.,.041,.016)*(.517*signals.x+1.483*signals.y);
	}else if(id>=31 && id<=34){
		vec2 sector=vec2(float((id-31)%2),float((id-31)/2));
		albedo=texture(surface_map,vec2(0.,.5)+.25*(sector+UV)).rgb;
		rough=.54;
		glow=pow(albedo,vec3(2.2))*vec3(.56,.436,.277)*(.344+signals.x);
	}else if(id==23){
		albedo=texture(surface_map,vec2(.75,.5)+vec2(.25*UV.x,(signals.w+UV.y)*.0625)).rgb;
		rough=.449;
	}else if(id==19)glow=albedo*vec3(.433,.29,.31)*(.46+signals.x);
	else if(id==16)glow=albedo*.118;
	if(signals.z>.5){
		albedo=mix(vec3(.065,.064,.061),vec3(.274,.239,.217),clamp(soil.g*.362+soil.b*.552+soil.r*.33,.0,1.));
		albedo+=vec3(.215,.113,.086)*smoothstep(.32,.931,soil.a+soil.b*.501);
		albedo*=.684+.437*smoothstep(.18,.91,point.y);
		glow=vec3(0.);
		rough=.915;
		metal=.165;
		glint=.0;
		strength=.581;
		tan_n=texture(steel,UV).rgb;
	}
	ALBEDO=pow(max(albedo,vec3(0.)),vec3(2.2));
	ROUGHNESS=rough;
	METALLIC=metal;
	CLEARCOAT=glint;
	CLEARCOAT_ROUGHNESS=.28;
	NORMAL_MAP=vec3(tan_n.rg,1.);
	NORMAL_MAP_DEPTH=strength;
	EMISSION=glow;
}
