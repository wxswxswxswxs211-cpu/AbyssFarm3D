shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Unit Three. Each point is a lobe in the expanding cloud, a skirt along
// the concrete apron, a streak of incandescent dust, or the pale core.
// The clock comes from the saved world event, not real time.
uniform float seconds = 0.;
uniform float wet = 0.;
uniform float sun = 1.;
varying vec4 packet;
varying vec3 layer;

float scatter(vec2 p) {
	vec3 z=fract(p.xyx*vec3(.1031,.11369,.13787));
	z+=dot(z,z.yzx+19.19);
	return fract((z.x+z.y)*z.z);
}
float field(vec2 p) {
	vec2 q=fract(p);
	q=q*q*(3.-2.*q);
	vec2 f=floor(p);
	return mix(mix(scatter(f),scatter(f+vec2(1.,0.)),q.x),
		mix(scatter(f+vec2(0.,1.)),scatter(f+1.),q.x),q.y);
}
void vertex() {
	float t=floor(seconds*30.)/30.;
	float id=UV2.y;
	float ring=UV2.x;
	vec3 seed=COLOR.rgb;
	float start=seed.x*.18;
	if(id>.5 && id<1.5)start=.18+seed.x*1.38;
	if(id>1.5 && id<2.5)start=.31+seed.x*.41;
	if(id>2.5 && id<3.5)start=.07+seed.x*.529;
	if(id>3.5)start=.0;
	float s=max(0.,t-start);
	vec3 point=vec3(0.);
	vec3 heading=normalize(vec3(VERTEX.x,0.,VERTEX.z));
	float scale=1.;
	float brightness=0.;
	float density=0.;
	float shade=seed.y;
	float twist=seed.x*6.28+s*(seed.z-.53);
	vec2 face=UV*2.-1.;
	if (id<.5) {
		// Rapid pressure front, turning dark before the upper smoke rolls.
		float r=1.-exp(-4.28*s);
		point=heading*r*(6.+29.*sqrt(ring));
		point.y+=r*(5.+24.*seed.y)+s*(7.6+4.*seed.z);
		scale=(1.8+(12.+13.*seed.z)*r)*(1.+.047*s);
		brightness=(1.-smoothstep(.37,.89+.97*seed.z,s))*(1.-.4*ring);
		density=(1.-smoothstep(1.41,4.87+seed.y*1.76,s))*.965;
	} else if (id<1.5) {
		float r=1.-exp(-1.649*s);
		point=heading*(3.+r*(3.+38.*ring)+s*1.66);
		point.y=4.+r*(3.+seed.y*39.)+s*(4.+9.06*seed.z);
		scale=4.+r*(8.+14.*seed.z)+s*1.45;
		density=smoothstep(0.,.44,s)*(1.-smoothstep(2.49,7.57+seed.z*5.,s))*.924;
		brightness=(1.-smoothstep(.2,.98,s+start*.54))*.48;
	} else if (id<2.5) {
		float r=1.-exp(-1.43*s);
		point=heading*(11.+r*(61.+37.*seed.z)+4.73*s);
		point.y=-26.83+seed.y*6.2+s*.755;
		scale=2.73+r*(9.3+8.7*seed.z)+s*.86;
		density=smoothstep(.0,.29,s)*(1.-smoothstep(.96,4.3+2.7*seed.y,s))*(.67-.37*wet);
	} else if(id<3.5) {
		float h=19.+26.*seed.y;
		vec3 speed=heading*(8.+seed.z*32.)+vec3(0.,h-15.*s,0.);
		point=heading*(6.+s*(8.+seed.z*32.));
		point.y=3.+s*(h-7.5*s);
		scale=.25+seed.z*.511;
		density=(1.-smoothstep(.24,1.23+1.51*seed.z,s))*.986;
		brightness=.96;
		vec2 direction=normalize((mat3(MODELVIEW_MATRIX)*speed).xy+vec2(.0001));
		face=mat2(vec2(direction.y,-direction.x),direction)*vec2(face.x,face.y*(5.8-1.31*min(s,3.)));
	} else {
		point=heading*6.6;
		point.y=8.+seed.z*12.;
		scale=7.+26.*(1.-exp(-12.*s));
		brightness=1.04;
		density=(1.-smoothstep(.071,.37,s))*.881;
	}
	if (id<2.5)point.xz+=vec2(2.46,-.98)*s*min(1.+s*.14,1.63);
	if(id<2.5 || id>3.5)face=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*face;
	if(id>1.5 && id<2.5)face.y*=.688;
	if(start>t)density=0.;
	VERTEX=point+transpose(mat3(MODELVIEW_MATRIX))*vec3(face*scale*step(.004,density),0.);
	packet=vec4(id,density,brightness,shade);
	layer=vec3(seed.x*34.,s,point.y*.01);
}
void fragment() {
	vec2 v=UV*2.-1.;
	float r=dot(v,v);
	if(r>=1. || packet.y<.003)discard;
	float id=packet.x;
	float alpha=packet.y;
	vec3 ink;
	if(id>2.5 && id<3.5){
		alpha*=1.-r;
		ink=mix(vec3(2.36,.439,.044),vec3(5.,2.13,.53),1.-r);
	} else {
		vec2 cell=floor((v+vec2(layer.x,layer.y*.22))*32.)*.03125;
		float fold=.62*field(cell*2.57)+.27*field(cell*5.67)+.11*field(cell*13.);
		float edge=r+(fold-.5)*.978;
		alpha*=1.-smoothstep(.36,1.,edge);
		float lower=clamp((.24-layer.z)*.44,.0,.37);
		float shade=clamp(.114+fold*.61+packet.w*.22+v.y*.137-lower,0.,1.);
		vec3 soot=mix(vec3(.013,.014,.016),vec3(.212,.198,.181),shade*shade);
		if (id>1.5)soot=mix(vec3(.064,.054,.049),vec3(.333,.293,.232),shade);
		ink=soot*(.26+.74*sun);
		float heat=packet.z*(.767+fold*.733-r*.25);
		vec3 flame=mix(vec3(.588,.052,.012),vec3(3.47,.711,.036),smoothstep(.223,.766,heat));
		flame=mix(flame,vec3(4.31,2.07,.746),smoothstep(.803,1.479,heat));
		ink=mix(ink,flame,smoothstep(.149,.652,heat));
	}
	vec2 grid=floor(FRAGCOORD.xy)+floor(vec2(31.,15.)*packet.w);
	vec2 low=mod(grid,2.);
	vec2 high=mod(floor(grid*.5),2.);
	float value=4.*(2.*abs(low.x-low.y)+low.y)+2.*abs(high.x-high.y)+high.y;
	if(alpha<(value+.5)*.0625)discard;
	ALBEDO=ink;
}
