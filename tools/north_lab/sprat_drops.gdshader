shader_type spatial;
render_mode cull_disabled;
uniform float tick = 0.;
uniform float size = 1.;
varying float shine;
void vertex(){
	// Each lozenge keeps all six vertices on a single parabolic arc.
	float t=max(.0,tick-.043*UV2.y);
	vec2 h=UV;
	float rise=2.91*UV2.x;
	vec2 drift=h*(.34+1.49*UV2.y);
	float m=1.-smoothstep(.23,.61,t);
	VERTEX*=m*(.54+UV2.y*1.24);
	VERTEX.y*=.8+abs(rise-9.81*t);
	VERTEX+=vec3(h.x*.054+drift.x*t,t*rise-4.905*t*t,(h.y*.054+drift.y*t)*.73+.41*t);
	VERTEX*=size;
	shine=.566+.34*UV2.x;
}
void fragment(){
	ALBEDO=vec3(.60,.79,.83)*shine;
	SPECULAR=.93;
	ROUGHNESS=.14;
}
