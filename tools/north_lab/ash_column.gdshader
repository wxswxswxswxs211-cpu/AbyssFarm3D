shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Each seed emits a soft cinder cloud, a short tongue of flame, or a
// tiny travelling ember. The entire stream is one shared mesh.
uniform sampler2D depth_plate : hint_depth_texture, filter_nearest, repeat_disable;
uniform float plume_height = 21.0;
uniform float span = 1.0;
uniform float seed = 0.0;
uniform float exposure = 1.0;
uniform float wet = 0.0;
uniform vec2 breeze = vec2(0.28, -0.091);
uniform float clock_rate = 1.0;
varying vec4 phase;
float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	p3 += dot(p3, p3.yzx + 19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p){
	vec2 id = floor(p);
	vec2 q = fract(p);
	q = q*q*(3.0-2.0*q);
	return mix(mix(hash(id),hash(id+vec2(1,0)),q.x),
		mix(hash(id+vec2(0,1)),hash(id+vec2(1,1)),q.x),q.y);
}
void vertex(){
	float t=TIME*clock_rate+seed;
	float flag=UV2.y;
	float k=UV2.x;
	float rnd=COLOR.r;
	float rise=fract(k+t*(flag<0.5?0.089+0.017*rnd:(flag<1.5?0.97+0.42*rnd:0.42+0.27*rnd)));
	vec3 pos=VERTEX*span;
	float scale=span;
	vec2 face=UV*2.0-1.0;
	float size=0.0;
	float intensity=0.0;
	float twist=t*0.48+rnd*28.0;
	if(flag<0.5){
		float y=rise*plume_height;
		pos.y+=y+span*0.66;
		pos.xz+=breeze*y*(0.42+rise)+vec2(sin(y*0.51-t),cos(y*0.32-t*0.72))*rise*span;
		pos.xz+=(COLOR.gb-vec2(0.5))*y*0.231;
		size=(0.61+0.56*rnd)*scale+y*(0.102+0.119*rnd);
		intensity=(0.51+0.34*rnd)*(1.0-smoothstep(0.41,1.0,rise));
		face=mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*face;
	} else if(flag<1.5){
		pos.y+=(-.022+rise*(.91+1.56*rnd))*span*exposure*(1.0-wet*.22);
		pos.xz*=1.0-rise*0.5;
		pos.xz+=(breeze*rise+vec2(cos(t*3.1+17.0*rnd),sin(5.1*t+twist))*0.18)*span*rise;
		size=scale*(.207+.336*rnd)*(1.0-.67*rise);
		face.x+=(1.0+face.y)*rise*(.21*sin(t*6.7+rnd*20.)+.14);
		face.y*=1.53+rise*1.65;
		intensity=(1.0-smoothstep(0.32,1.0,rise))*.93;
	} else {
		pos.y+=rise*(2.36+2.69*rnd)*scale;
		pos.xz+=(breeze*2.74+vec2(cos(t*4.0+twist),sin(t*2.0+twist))*.56)*rise*scale;
		size=.019*min(scale,1.91);
		face.y*=2.25;
		intensity=1.0-rise;
	}
	VERTEX=pos+transpose(mat3(MODELVIEW_MATRIX))*vec3(face*size,0.0);
	phase=vec4(flag,rise,intensity,rnd);
}
void fragment(){
	vec2 q=UV*2.0-1.0;
	float kind=phase.x;
	float life=phase.y;
	float a=phase.z;
	if(kind>.5 && kind<1.5)q.x*=1.21+.49*q.y;
	float r=dot(q,q);
	if(r>1.0 || a<0.006)discard;
	vec3 pigment;
	if(kind<1.5){
		vec2 cell=UV+vec2(phase.w*4.0,life*.95);
		vec2 eddy=vec2(noise(cell*2.9),noise(cell*3.7+.47))-.5;
		vec2 fold=cell+.183*eddy;
		float billow=.534*noise(fold*4.2)+.301*noise(fold*9.4)+.165*noise(fold*24.7);
		float opacity=1.0-smoothstep(.13,1.,r+(billow-.5)*.86);
		if(kind<.5){
			float density=max(0.0,opacity*(.56+billow*.74));
			a*=density;
			pigment=mix(vec3(.017,.014,.014),vec3(.145,.15,.161),clamp(life*.46+wet*.26+billow*.34,0.,1.));
			pigment+=vec3(.337,.079,.015)*pow(1.0-life,17.0)*opacity;
		} else {
			float heat=clamp(.991-r*.744-life*.92-.13*q.y+(billow-.52)*.897,0.,1.);
			pigment=mix(vec3(.65,.023,.002),vec3(2.38,.287,.011),smoothstep(.0,.59,heat));
			pigment=mix(pigment,vec3(3.42,1.57,.331),smoothstep(.5,.98,heat));
			a*=opacity;
			pigment*=1.7;
		}
	} else {
		pigment=vec3(3.42,.81,.09);
		a*=1.0-r;
	}
	ALBEDO=pigment;
	// Alpha compositing comes after the opaque colour transform. Fade
	// at a wall or a car roof to avoid a straight cut across a puff.
	float raw=textureLod(depth_plate,SCREEN_UV,.0).r;
	vec4 surface=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float gap=VERTEX.z-surface.z/max(surface.w,.000001);
	float fade=smoothstep(.0,kind<.5?.34:.059,gap);
	ALPHA=clamp(a*fade,.0,.997);
}
