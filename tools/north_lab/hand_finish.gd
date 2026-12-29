extends RefCounted
# Pattern coordinates come from the outstretched hand in millimetres.
# They travel with the skin. The glove is thickest over the metacarpals
# and thin at the inside of the gripping fingers and the shared cuff.
const SURFACE="""
float pad_bump(vec2 p){
	float m=length((p-vec2(30.,93.))*vec2(.086,.089));
	m=min(m,length((p-vec2(7.,94.))*vec2(.079,.076)));
	m=min(m,length((p-vec2(-13.,90.))*vec2(.093,.082)));
	m=min(m,length((p-vec2(-31.,82.))*vec2(.107,.091)));
	return m;
}
void vertex(){
	if(wrapped_palm && limb_kind>=3){
		float back=1.-smoothstep(.41,.52,COLOR.a);
		float roll=1.-smoothstep(3.,13.,abs(UV2.y-13.));
		float guard=back*(1.-smoothstep(.55,1.19,pad_bump(UV2)));
		float extra=.00054+.0014*back+.0036*roll+.0026*guard;
		VERTEX+=NORMAL*extra*smoothstep(.1,7.,UV2.y);
	}
}
float metacarpal(vec2 p,float root_y,float tip,float width){
	float lateral=mix(root_y,tip,smoothstep(0.,89.,p.y));
	return 1.-smoothstep(1.4,width,abs(p.x-lateral));
}
void dorsal_plane(vec3 mm,vec2 joint,float aa,inout vec3 c,inout float matte,inout float shine,inout float shade){
	float z=mm.z;
	float y=mm.y;
	float local=smoothstep(1.,28.,z);
	float inside=smoothstep(-6.,7.,mm.x);
	float d=pad_bump(mm.yz);
	float bridge=1.-smoothstep(.37,1.4,d);
	float tendons=metacarpal(mm.yz,10.,31.,5.)+.85*metacarpal(mm.yz,4.2,7.,5.5);
	tendons+=.76*metacarpal(mm.yz,-3.,-13.,5.6)+.55*metacarpal(mm.yz,-10.,-31.,4.8);
	float cold=y+6.8+z*.147+2.4*sin(.157*z)+1.2*sin(.31*z);
	float vein=trace_arm(cold,1.32,aa)+.88*trace_arm(y-.43*z+13.+1.51*sin(z*.26),1.5,aa)*smoothstep(22.,38.,z);
	float dorsum=(1.-inside)*(1.-smoothstep(62.,94.,z));
	float joint_fold=smoothstep(.095,.92,joint.y);
	float fine=trace_arm(z-84.6-.15*y,1.05,aa)+.66*trace_arm(z-80.1-.18*y,1.17,aa);
	float arch=trace_arm(z-66.2-.3*y+.008*y*y,1.32,aa)+trace_arm(y-23.+.009*(z-61.)*(z-61.),1.51,aa);
	float rim=trace_arm(z-54.+.22*y-.006*y*y,1.19,aa);
	float mottle=sin(y*.493-.32*z)*sin(.16*z+mm.x*.61);
	vec3 skin=c;
	skin*=1.+dorsum*(.157*tendons-.056)+.05*mottle+.115*bridge;
	skin*=mix(vec3(1.),vec3(.755,.943,.931),vein*dorsum*.83);
	skin*=mix(vec3(1.),vec3(1.055,.848,.801),bridge*.77+inside*.38);
	skin*=1.-(vec3(.076,.16,.14)*(arch+rim+fine)*inside+vec3(.164,.26,.233)*joint_fold);
	float nail=smoothstep(.32,.84,joint.x);
	float edge=smoothstep(1.13,1.86,joint.x);
	vec3 bed=mix(c*vec3(1.06,.89,.95),vec3(.605,.348,.30),.28);
	bed=mix(bed,vec3(.734,.596,.525),edge*.7);
	c=mix(c,mix(skin,bed,nail),local);
	matte=mix(matte,.374,nail);
	shine=mix(shine,.456,nail);
	shade*=1.-.133*joint_fold;
}
void riding_glove(vec3 mm,vec2 joint,float aa,inout vec3 c,inout float matte,inout float shade){
	float y=mm.y;
	float z=mm.z;
	float outer=1.-smoothstep(-7.,4.,mm.x);
	float d=pad_bump(mm.yz);
	float hem=abs(z-13.-.06*y);
	float trim=trace_arm(hem-9.25,1.42,aa);
	float belt=1.-smoothstep(8.4,10.4,hem);
	float knuckle=1.-smoothstep(.73,.994,d);
	float inset=trace_arm(d-1.,.073,aa*.078);
	float rib=fract((y+.31*z)*.22);
	float tack=trace_arm(rib-.5,.21,min(aa*.175,.43));
	float seam_y=abs(y-.042*z)-15.-.167*z;
	float seam=trace_arm(seam_y,1.46,aa)*(1.-smoothstep(56.,84.,z));
	float reinforce=metacarpal(mm.yz,-2.,7.,6.8)+metacarpal(mm.yz,7.4,29.,6.2)+metacarpal(mm.yz,-9.,-11.,6.6);
	float welt=trim+outer*(inset+.74*seam);
	float stitch=clamp(tack*welt,0.,1.);
	c*=1.-.25*belt-.31*joint.y-.42*welt+outer*(.157*reinforce*(1.-smoothstep(49.,83.,z))+.32*knuckle);
	c=mix(c,c*vec3(.44,.48,.52),smoothstep(1.3,2.4,10.*belt*outer*.31));
	c+=vec3(.157,.113,.074)*stitch*.43;
	shade*=1.-.175*joint.y-.24*welt;
	matte=clamp(matte+.085*joint.y-.16*knuckle*outer-.10*belt,.34,.955);
}
"""
