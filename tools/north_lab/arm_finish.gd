extends RefCounted
# Body rigs supply their fitted wrist in the rest frame. The imported
# camera rigs already store wrist-relative radial and axial measurements for
# the tattoos. Shade both from those measurements, independent of view and UV.
const SURFACE="""

// Bind coordinates for the player skeleton, the service rifle and both
// hand meshes share the same scale. Build a screen-space tangent pair
// because some of these surfaces have no tangent attribute on their skin.
uniform sampler2D cutis : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cutis_finish : filter_linear_mipmap_anisotropic,repeat_enable;
void skin_detail(vec3 limb,vec3 point,float exposed,inout vec3 ink,inout vec3 n,inout float matte,inout float spec) {
	vec2 loc=vec2(limb.y+.381*limb.x,limb.z-limb.x*.144)*3.327;
	vec2 profile=texture(cutis_finish,loc).xy;
	vec2 slope=(texture(cutis,loc).xy-.497)*2.;
	vec3 a=cross(dFdy(point),n);
	vec3 b=cross(n,dFdx(point));
	vec2 x=dFdx(loc);
	vec2 y=dFdy(loc);
	vec3 u=a*x.x+b*y.x;
	vec3 v=a*x.y+b*y.y;
	float strength=inversesqrt(max(1.e-23,max(dot(u,u),dot(v,v))));
	n=normalize(n+.307*exposed*strength*(u*slope.x-v*slope.y));
	float finish=profile.x-.50;
	float relief=profile.y-.056;
	ink*=1.+exposed*(.057*finish-.187*relief);
	matte=mix(matte,.688+.095*finish+.138*relief,exposed);
	spec=mix(spec,.233,exposed);
}
uniform vec3 wrist_socket=vec3(.539898,1.118635,-.040203);
vec3 hand_plane(vec3 rest){
	vec3 d=rest-wrist_socket;
	return vec3(dot(d,vec3(.649,.761,0.)),dot(d,vec3(-.284,.243,.927)),dot(d,vec3(-.683,.583,-.374)));
}

float trace_arm(float x,float radius,float aa){
	return 1.-smoothstep(max(0.,radius-aa),radius+aa,abs(x));
}

"""+preload("res://riding_fabric.gd").ARM+"""
vec3 dermis(vec3 c,vec3 limb,float aa){
	vec3 mm=limb*1000.;
	float span=mm.z;
	float w=mm.y-.18*span;
	float tip=1.-smoothstep(-100.,-40.,span);
	float underside=1.-smoothstep(-17.,9.,mm.x);
	float wrist=1.-smoothstep(12.,57.,abs(span));
	float elbow=1.-smoothstep(12.,78.,abs(span-234.));
	float heel=trace_arm(w+3.,30.,aa)*wrist*.6;
	// Warm the pads, inner arm and elbow, keep a cool, broad tendon plane
	// on the outside. No screen-space grain or tiled high-frequency detail.
	c*=mix(vec3(.904,.886,.866),vec3(1.066,1.047,1.041),smoothstep(-41.,38.,mm.x));
	c*=mix(vec3(1.),vec3(1.081,.903,.839),min(1.,.85*tip+.78*elbow+heel+.16*underside));
	float fold=span+mm.y*.167+.002*mm.y*mm.y;
	float skin_lines=trace_arm(fold-7.,1.36,aa)+trace_arm(fold+2.4,1.04,aa)*.68;
	float knuckle=trace_arm(span+97.+.13*mm.y,6.7,aa);
	float sinew=trace_arm(w+4.,2.7,aa)+.65*trace_arm(w-14.,3.9,aa);
	float back=(1.-underside)*(1.-smoothstep(47.,115.,abs(span)));
	c*=1.+.088*sinew*back-.112*knuckle-.13*underside*skin_lines;
	float outer=smoothstep(-21.,29.,mm.x);
	float shade=outer*smoothstep(-3.,43.,span)*(1.-smoothstep(174.,209.,span));
	float radial=mm.y+1.65*sin(span*.073);
	float cord=trace_arm(radial-.09*span,5.7,aa)+.72*trace_arm(radial+.16*span+17.,4.2,aa);
	float vein=trace_arm(radial+8.-.155*span-4.*sin(span*.041),1.7,aa)*shade;
	float colour=.5+.5*sin(14.*limb.z+mm.y*.059)*cos(.51+mm.x*.114);
	c*=1.+.118*cord*shade-.056*shade+.089*(colour-.5);
	c*=mix(vec3(1.),vec3(.884,.958,.948),vein);
	c*=mix(vec3(.81,.746,.69),vec3(1.035,1.02,1.),smoothstep(-44.,39.,mm.y));
	return c;
}

vec3 close_hand(vec3 c, vec2 band, int kind){
	// The horizontal coordinate follows the continuous pad back around
	// the grip and has a second island for the thumb. No finger geometry.
	float s=band.x;
	float y=band.y;
	float a=clamp(fwidth(s),.034,.44);
	float soft=clamp(fwidth(y),.024,.28);
	float thumb=step(19.,s);
	float tip=thumb*smoothstep(24.6,26.1,s);
	float crease=trace_arm(s-24.63-.21*y,.067,a)*thumb;
	float contact=(1.-thumb)*smoothstep(6.,9.,s);
	float line=trace_arm(s-4.83-.11*y,.061,a)+trace_arm(s-7.114-.1*y,.078,a);
	float edge=(1.-smoothstep(.12,.82,abs(y)))*smoothstep(2.6,4.5,s);
	float pad=trace_arm(y-.379+.082*cos(1.7*s),.068,soft)
	          +.72*trace_arm(y+.434-.044*sin(1.85*s),.072,soft);
	float flank=smoothstep(1.82,4.53,s)*(1.-thumb);
	float wrist=trace_arm(s-.915+.31*y,.081,a)+.63*trace_arm(s-.68+.135*y,.045,a);
	float shadow=1.-.163*contact-.133*thumb*(1.-smoothstep(21.,24.,s))-.08*abs(y);
	if(kind==1) {
		vec3 warm=mix(vec3(1.),vec3(1.038,.879,.822),.49*flank+.63*tip);
		float nail=max(abs(s-26.13)-.61,abs(y-.12)-.552);
		float bright=1.-smoothstep(-.1,.17+a,nail);
		float shade=shadow+.113*edge-.208*line-.248*crease-.19*pad*flank-.122*wrist;
		c*=warm*shade;
		c=mix(c,c*vec3(1.08,1.12,1.133)+vec3(.035,.02,.02),bright*tip);
	} else if(kind==3) {
		float shield=max(abs(y)-.612,abs(s-3.98)*.56-1.);
		float pipe=trace_arm(shield,.054,soft);
		float seam=trace_arm(abs(y)-.55,.036,soft);
		float seam_tip=trace_arm(s-25.29+.14*y,.068,a);
		float sewn=step(.5,fract(s*4.56))*(1.-smoothstep(.09,.19,a));
		c*=shadow*(1.+.237*edge-.32*pad*flank-.26*line-.37*crease);
		c*=1.-.28*(1.-smoothstep(-.1,.11,shield))-.33*seam_tip+.59*pipe+.38*seam*sewn;
	} else {c*=shadow*(1.-.14*trace_arm(s-22.64-.8*y,.073,a));}
	return c;
}

vec3 handwear(vec3 c,vec3 limb,float aa,bool wrapped){
	vec3 mm=limb*1000.;
	float t=mm.z;
	float side=mm.y;
	float pad=(1.-smoothstep(-49.,-37.,t))*smoothstep(-104.,-92.,t);
	float edge=t+10.+side*.12;
	float hem=trace_arm(edge,11.,aa);
	float binding=trace_arm(abs(edge)-10.,2.2,aa);
	float strap=trace_arm(side-.12*t+5.,2.,aa)*pad;
	float knuckles=trace_arm(t+97.+.22*side,7.,aa);
	float top=smoothstep(-5.,24.,mm.x);
	if(wrapped){
		float fold=abs(fract((t+.44*side)/25.+.5)-.5)*25.;
		return c*vec3(.92,.93,.94)*(1.-.19*trace_arm(fold,2.7,aa)+.11*trace_arm(fold-3.7,1.9,aa)-.08*hem);
	}
	float seam=trace_arm(abs(side+.08*t)-26.,1.55,aa)*pad;
	float facing=1.+top*.21-pad*(.19-.36*top)-.27*strap+.21*knuckles;
	return c*(facing-.32*hem+.47*binding+.39*seam);
}

vec3 work_cuff(vec3 c,vec3 limb,float aa){
	float t=limb.z*1000.;
	float roll=trace_arm(t-32.,13.,aa);
	float twill=trace_arm(t-46.,2.7,aa)+.9*trace_arm(t-17.,2.1,aa);
	float crease=trace_arm(t+limb.y*364.-89.,8.,aa);
	return c*(1.-.28*roll+.31*twill-.11*crease);
}
"""
