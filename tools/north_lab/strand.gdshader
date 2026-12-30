shader_type spatial;
#ifdef EDGE_FIBRES
render_mode cull_disabled,depth_draw_never;
#else
render_mode cull_disabled;
#endif
// Opaque volume receives and casts the main shadow. Thin edge hairs share
// the exact same bind transform, with their own continuously varying alpha.
uniform sampler2D comb_plate : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheen : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 fibre : source_color = vec3(.081,.036,.024);
uniform bool inside=false;
uniform bool covered=false;
uniform vec3 rain_coat=vec3(0.);
uniform float maturity=0.;
uniform float comb_detail=1.;
uniform float head_fit=0.;
varying float height_at_bind;
varying vec3 bind_pos;
varying float body_lod;
// Exact angular frame used in pipeline/groom.py. Only the low layer
// and the first part of a lock track the cranium. We leave the length,
// free curl, braid and shoulder tips alone.
uniform sampler2D root_field : filter_linear, repeat_enable;
uniform bool second_face=false;
uniform float seat_strength=1.;
vec3 seated(vec3 p,float along){
	vec3 centre=vec3(0.,1.669,mix(-.072,-.064,head_fit));
	vec3 radius=vec3(mix(.08,.075,head_fit),.100,mix(.107,.101,head_fit));
	vec3 d=normalize((p-centre)/radius);
	float yaw=atan(d.x,d.z)/6.28318530718;
	float phi=min(acos(clamp(d.y,-1.,1.)),2.76);
	vec2 q=vec2(yaw+.5/104.,(.5+phi*(52./2.76))/53.);
	float amount=second_face?textureLod(root_field,q,0.).r:0.;
	float stay=inside?1.:1.-smoothstep(.074,.644,along);
	// The underlayer used to float above the temples. Narrow only
	// the contact line, retaining its existing crown volume.
	float side=smoothstep(.31,.82,abs(d.x));
	float temple=smoothstep(1.578,1.659,p.y)*(1.-smoothstep(1.658,1.728,p.y));
	float rim=inside?smoothstep(.642,.951,along):0.;
	float pull=temple*side*rim*.00163;
	return p+(d*radius*amount*stay-normalize(d/radius)*pull)*seat_strength;
}
void vertex(){
	VERTEX=seated(VERTEX,COLOR.g);
	height_at_bind=VERTEX.y;
	bind_pos=VERTEX;
	// Only the distant opaque index stream addresses this UV interval.
	body_lod=step(1.,UV.y);
	UV.y-=body_lod;
	if(covered){
		vec2 centre=vec2(0.,mix(-.070,-.0625,head_fit));
		vec2 radial=VERTEX.xz-centre;
		vec2 ease=mix(vec2(.084,.112),vec2(.082,.106),head_fit);
		vec2 unit=radial/ease;
		float a=atan(unit.x,unit.y+.00001);
		float brim=1.659+.0015*head_fit+.0181*cos(a)-.00235*sin(a)+.00125*cos(3.*a-.72)+.0013*sin(2.*a)+.0017*sin(3.*a);
		height_at_bind=VERTEX.y-brim;
		float tuck=smoothstep(-.072,-.004,height_at_bind);
		VERTEX.xz=centre+radial*mix(1.,1./max(1.,length(unit)),tuck);
		if(!inside){
			float ears=smoothstep(-.095,-.028,height_at_bind)*(1.-smoothstep(-.028,.0,height_at_bind));
			float temples=smoothstep(.63,.95,abs(sin(a)));
			VERTEX.x+=sign(radial.x)*ears*temples*.007;
		}
	}
	// Hair grows from the root. Keep the hairline and socket stationary.
	if(!inside)VERTEX.y-=.010*maturity*COLOR.g*COLOR.g;
}
// Irregular snow pockets in the unmoving coordinates of the crown.
// Use neighbouring lock positions so patches continue over card seams.
float flurry(vec2 p){
	vec3 z=fract(p.xyx*vec3(.3972,.1813,.2797));
	z+=dot(z,z.zyx+17.835);
	return fract((z.x+z.y)*z.z);
}
float settled(vec2 p){
	vec2 lo=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.-2.*u);
	float a=mix(flurry(lo),flurry(lo+vec2(1.,0.)),u.x);
	float b=mix(flurry(lo+vec2(0.,1.)),flurry(lo+vec2(1.)),u.x);
	return mix(a,b,u.y);
}
// Optical detail is reconstructed in each lock's unwrapped coordinates.
// Band-limit the harmonics before they reach a one-pixel footprint.
vec2 floss(vec2 strand,float seed,float along,float width){
	float bend=seed*72.043+along*4.36;
	float course=strand.x*(7.093+seed*4.531)+.103*sin(bend)+.075*sin(strand.x*9.7+along*6.6);
	float ripple=course*2.318+.063*sin(2.89*bend+strand.x*5.4);
	float resolvable=1.-smoothstep(.144,.474,width);
	float fine=1.-smoothstep(.057,.19,width);
	float bias=sin(course*6.2832)*resolvable;
	float strandlet=sin(ripple*6.2832)*fine;
	return vec2(.127*bias+.103*strandlet,.87*resolvable*cos(course*6.2832)+.74*fine*cos(ripple*6.2832));
}
void fragment(){
	if(covered && height_at_bind>.0115)discard;
	vec4 ca=texture(strands,UV);
	vec3 tilt=texture(grain,UV).rgb;
	float spec=texture(sheen,UV).r;
	vec4 detail=texture(comb_plate,UV2);
	float across=abs(COLOR.r*2.-1.);
	float along=clamp(COLOR.g,0.,1.);
	float clump=COLOR.b;
	float seed=COLOR.a;
	float crown=smoothstep(1.683,1.771,bind_pos.y);
	float tip=smoothstep(.51,.974,along);
	float value;
	float taper=1.-.394*tip;
	float radial=length(vec2(bind_pos.x,bind_pos.z+.066));
	float limit=clamp((radial-.065)*28.,0.,1.);
	float down=smoothstep(1.58,1.71,bind_pos.y);
	float rim=mix(.869,.999,limit);
	float lit=.923+.077*sin(seed*47.2);
	float outside=smoothstep(.04,.337,along);
	float crooked=.033*sin(UV.x*538.+seed*2.67+along*2.94)+.027*sin(UV.x*229.+along*11.);
	float stretch=detail.r-.52;
	float width=fwidth(COLOR.r)*(7.093+seed*4.531);
	vec2 combed=vec2(.0);
	if(!inside && width<.474){
		combed=floss(COLOR.rg,seed,along,width)*comb_detail;
	}
	float shift=detail.b-.52;
	#ifdef EDGE_FIBRES
		float alpha=detail.a*(.848+.145*outside);
		if(inside)alpha*=.73+.261*outside;
		if(covered)alpha*=1.-smoothstep(-.013,.011,height_at_bind);
		if(alpha<.0045)discard;
		ALPHA=alpha;
		value=(.524+1.08*clump)*lit*mix(.649,1.072,smoothstep(.0,.294,along));
		value*=mix(1.,1.08,tip);
	#else
		if(inside){
			float at_front=smoothstep(-.046,.016,bind_pos.z);
			float grain_tip=.903+.043*ca.a+.246*crooked+.026*at_front;
			// Reduce the hard rim at both temples. A soft undercut on
			// the head itself bridges the exposed roots up to the cards.
			float side=smoothstep(.039,.078,abs(bind_pos.x))*(1.-smoothstep(.014,.044,bind_pos.z));
			float flow=UV.x*1450.+.47*sin(17.*along+UV.x*98.)+along*6.;
			float tufts=.46*sin(flow)+.35*sin(flow*2.7+.54)+.19*sin(flow*4.61);
			float distant=smoothstep(.99,3.67,fwidth(flow));
			grain_tip+=side*(-.042+.053*tufts*(1.-distant));
			if(along>grain_tip)discard;
			value=(.528+.205*spec)*(1.-.27*smoothstep(.84,1.,along));
			stretch=0.;
			shift=0.;
		}else{
			// Solid through the interior of a lock. The comb introduces
			// depth breaks only as the roots, tips and sides get thinner.
			float fan=(1.-smoothstep(.43*taper,.951*taper,across+.247*crooked));
			float split=1.-smoothstep(.508,.89,along+.173*shift+.83*crooked);
			float ramp=smoothstep(.004,.102,along);
			float mass=max(fan*split*ramp,detail.a*(.772-.183*tip)*mix(.67,1.,fan));
			if(mass<.457-.124*body_lod)discard;
			value=(.366+clump*1.018)*lit*(.856+.144*seed)*mix(.59,1.,outside);
		}
	#endif
	float root=mix(.789,1.,smoothstep(.015,.27,along));
	float comb=texture(sheen,vec2(UV.x,.365+.183*UV.y)).r;
	float broadband=clamp(.579+ca.g*.67+spec*.239,.55,1.128);
	float shoulder=1.-.142*smoothstep(.57,.982,across);
	float shine=.886+.113*crown+.112*limit-.118*down;
	float response=broadband*root*shoulder*(.799+.494*comb);
	response*=1.+.91*stretch+.217*shift;
	// Warm fibre interiors, cool cross-sections at the cut ends.
	float layer=mix(.83,1.08,smoothstep(.035,.634,along));
	float tip_wash=.085*tip*(1.-.51*seed);
	float nap=inside?0.:comb_detail*(.11*shift+.66*stretch+layer-.989+tip_wash);
	response*=clamp(1.+nap+combed.x,.47,1.57);
	ALBEDO=fibre*(value*response*mix(.77,1.,rim));
	ALBEDO*=mix(vec3(.919,.954,1.),vec3(1.061,1.032,.991),clump);
	// Highlight along the actual card tangent, including the scalp layer.
	float normal_offset=detail.g-.5;
	#ifndef EDGE_FIBRES
		if(inside)normal_offset=0.;
	#endif
	tilt.x+=.187*normal_offset+.033*combed.y;
	tilt.y+=.021*combed.x;
	NORMAL_MAP=tilt;
	NORMAL_MAP_DEPTH=inside?.585:.866;
	ROUGHNESS=clamp(.692-.193*spec-.028*crown+.087*shift,.432,.789);
	SPECULAR=shine*(inside?.084:.113+.124*spec);
	if(!inside){
		float glaze=clamp(.446*spec+.27*crown+.26*clump+combed.x,.0,1.);
		SPECULAR*=1.+comb_detail*(.144*glaze+.058*outside);
		ROUGHNESS=clamp(ROUGHNESS-.041*glaze*comb_detail,.426,.818);
	}
	ANISOTROPY=.608;
	ANISOTROPY_FLOW=normalize(vec2(.056*shift,1.));
	// Retain coverage and tangents for both card passes. The ends outside
	// a cap can soak through even though the roots remain sheltered.
	float water=mix(rain_coat.x,rain_coat.y,smoothstep(.27,.85,along));
	if(water>.002){
		float group=clamp(.64*clump+.36*comb,.0,1.);
		ALBEDO*=1.-water*(.384-.157*group);
		ROUGHNESS=mix(ROUGHNESS,max(.374,ROUGHNESS-.094-.028*group),water);
		SPECULAR*=1.+(.137+.151*group)*water;
		ANISOTROPY+=water*.094;
	}
	if(rain_coat.z>.002 && !covered){
		float high=smoothstep(1.688,1.769,bind_pos.y);
		vec2 rest=vec2(bind_pos.x+.14*bind_pos.z,bind_pos.z-.66*(bind_pos.y-1.695))*1000.;
		float mm=length(fwidth(rest));
		float fade=1.-smoothstep(.79,4.,mm);
		float turn=settled(rest*.091+vec2(.11,14.63));
		float ice=settled(mat2(vec2(.21,-.17),vec2(.17,.21))*rest+3.05);
		float crumb=settled(rest*.784);
		float fleck=.54*turn+.324*ice+.136*crumb;
		float hold=rain_coat.z*high*(inside?.37:1.)*smoothstep(.02,.19,along);
		float bite=.797-.162*hold+.115*(.55-clump)-.051*stretch;
		float fuzz=.039+.052*clamp(mm,.0,1.);
		float patch=smoothstep(bite-fuzz,bite+fuzz,fleck);
		float floor_tint=.022+.032*turn;
		float dust=hold*mix(floor_tint,.128*patch+.017*ice,fade);
		ALBEDO=mix(ALBEDO,vec3(.534,.589,.66)*(.869+.20*crumb),dust);
		ROUGHNESS=mix(ROUGHNESS,.824,dust);
		SPECULAR*=1.-.38*dust;
	}
}
