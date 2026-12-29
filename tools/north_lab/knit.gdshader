shader_type spatial;
// Photographed jersey knit. Cuff ribs follow the direction of the actual
// stitches. Keep the AO inside the return and fade fine ridges with distance.
uniform sampler2D yarn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_gl : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nap : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dye : source_color = vec3(.076,.105,.149);

instance uniform vec2 field_age=vec2(0.);
void fragment(){
	float x=(UV.x-.002)/.996;
	float cuff=COLOR.g;
	float dart=COLOR.b;
	float occlusion=COLOR.r;
	float phase=x*80.+.036*sin(UV.y*93.+18.8496*x);
	float rib=6.283185*phase;
	float visibility=1.-smoothstep(.22,.86,fwidth(phase));
	float fold=cos(rib)*visibility;
	float crevice=pow(.5+.5*fold,2.);
	float hemline=min(abs(UV.y-.834),abs(UV.y-.903));
	float binding=(1.-smoothstep(.00085,.0026+fwidth(UV.y),hemline))*cuff*visibility;
	float facing=smoothstep(.07,.95,occlusion);
	float pull=mix(.34,.855,cuff)*facing*(1.-dart);
	vec2 fabric=vec2(x-.00094*pull*sin(rib),UV.y-.01*cuff);
	vec3 cloth=texture(yarn,fabric).rgb;
	vec3 tangent_map=texture(normal_gl,fabric).xyz;
	float shade=texture(depth,fabric).r;
	float down=texture(nap,fabric).r;
	float light=dot(cloth,vec3(.272,.62,.108));
	float mix_value=clamp(light*9.86,.15,2.05);
	float patina=mix(.19,1.,occlusion*occlusion);
	float dip=1.-.37*crevice*pull-.14*binding;
	float tension=pow(.5+.5*cos(37.6991*x+.58),16.)*dart;
	float course=6.283185*x;
	float welt=pow(.5+.5*cos(6.*(course-.418)),42.)*smoothstep(.16,.89,dart);
	float fuzz=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	vec3 tint=dye*mix(1.03,.86,cuff)*(1.-.27*welt);
	ALBEDO=tint*(.09+.99*mix_value)*dip*patina*(1.-.16*tension);
	ALBEDO+=tint*fuzz*.18*occlusion;
	NORMAL_MAP=vec3(clamp(tangent_map.r-.19*sin(rib)*visibility*pull,.045,.95),tangent_map.g,tangent_map.b);
	NORMAL_MAP_DEPTH=.87;
	if(field_age.x>.001){
		// Worn fold and flattened pile at the lower edge of the turn-up.
		float local_x=fract(x+field_age.y)-.5;
		float stress=1.-smoothstep(.012,.133,abs(local_x));
		float fibres=.52*down+.23*mix_value+.25*(.5+.5*fold);
		float pilled=smoothstep(.43,.79,fibres)*field_age.x;
		float rim_fuzz=1.-smoothstep(.0,.045,hemline);
		float rubbed=pilled*(.41*rim_fuzz+.53*stress+.07)*cuff;
		ALBEDO=mix(ALBEDO,ALBEDO*1.48+vec3(.105,.093,.079),rubbed*.79);
		down=mix(down,.21,rubbed*.88);
	}
	AO=clamp(shade*(occlusion+.09),.15,1.);
	ROUGHNESS=.75+.23*down;
	SPECULAR=.16;
	// A woven label on the turned-up band. Keep its edge antialiased
	// as the stitched rows disappear, without a separate alpha pass.
	vec2 mm=vec2((x-.408)*584.,(UV.y-.866)*602.);
	float aa=clamp(length(fwidth(mm))*.4,.25,4.);
	vec2 side=abs(mm)-vec2(16.,10.6);
	float d=min(max(side.x,side.y),0.)+length(max(side,vec2(0.)))-.8;
	float patch=(1.-smoothstep(-aa,aa,d))*cuff;
	float piping=1.-smoothstep(.2,.5+aa,abs(d+1.65));
	float thread=smoothstep(.18,.62,sin((side.x>side.y?mm.y:mm.x)*3.4));
	vec2 peak=mm+vec2(1.,2.1);
	float line=min(abs(peak.y-(abs(peak.x)*.92-3.3)),abs(peak.y-(abs(peak.x-6.)*.8-.1)));
	float pennant=(1.-smoothstep(.64,.97+aa,line))*(1.-smoothstep(3.35,3.72+aa,peak.y));
	float water=1.-smoothstep(.35,.58+aa,abs(mm.y-4.1));
	float mark=clamp(pennant+water,0.,1.)*(1.-smoothstep(9.4,10.7,abs(mm.x)));
	vec3 label=mix(vec3(.349,.30,.217),vec3(.028,.032,.037),mark);
	label*=.95-.31*piping+.44*thread*piping-.37*smoothstep(-1.,.14,d);
	ALBEDO*=1.-.37*cuff*(1.-smoothstep(0.,2.1+aa,d));
	ALBEDO=mix(ALBEDO,label*(.73+.24*mix_value),patch);
	NORMAL_MAP_DEPTH=mix(NORMAL_MAP_DEPTH,.27,patch);
}
