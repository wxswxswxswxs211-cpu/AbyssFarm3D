shader_type spatial;
render_mode blend_mix,cull_disabled,unshaded,depth_draw_never;
instance uniform vec4 flow=vec4(0.);
uniform sampler2D scenery : hint_depth_texture,filter_nearest,repeat_disable;

float sample_point(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float field(vec2 p){
	vec2 at=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(sample_point(at),sample_point(at+vec2(1.,0.)),t.x),
		mix(sample_point(at+vec2(0.,1.)),sample_point(at+vec2(1.,1.)),t.x),t.y);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float age=flow.x;
	vec2 drift=vec2(flow.y*91.+.36*age,-.92*age);
	vec2 uv=p*vec2(1.52,1.36)+drift;
	vec2 curl=vec2(field(uv),field(uv.yx+2.2))-.5;
	p+=curl*(.28+.47*age);
	uv+=curl*.68;
	float eddy=field(uv*2.37-drift.yx*1.54);
	float veil=field(uv*4.84+flow.y*8.-age);
	float opacity=1.-smoothstep(.048,.843,dot(p,p));
	opacity*=smoothstep(.143,.748,.24+curl.x*.47+eddy*.44+veil*.23);
	// A wall just beyond the mouth fades the wisp instead of slicing it.
	float z=textureLod(scenery,SCREEN_UV,0.).r;
	vec4 ground=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float gap=VERTEX.z-ground.z/max(.00001,ground.w);
	opacity*=smoothstep(.0,.058,gap);
	ALBEDO=vec3(.667,.754,.819)*flow.w;
	ALPHA=opacity*flow.z;
}
