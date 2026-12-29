shader_type spatial;
render_mode cull_disabled;
// Camera sees a shallow stone basin. Local coordinates mean the wave
// centre never wanders when the mountain leaves the active terrain ring.
uniform float elapsed=5.;
varying vec2 local;
varying float reach;
void vertex(){
	local=VERTEX.xz;
	reach=UV.x;
}
void fragment(){
	float t=min(elapsed,4.);
	float d=length(local);
	float ripple=sin((d-t*1.17)*41.)*exp(-abs(d-t*.97+.144)*6.)*(1.-smoothstep(.33,2.1,t));
	float glimmer=.63*sin(local.y*7.41+local.x*5.8+TIME*.94)+.27*cos(local.x*24.8+TIME*.41-local.y*8.17);
	float edge=smoothstep(.57,1.,reach);
	vec3 colour=mix(vec3(.009,.032,.036),vec3(.072,.107,.091),edge);
	vec3 n=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(.034*glimmer+.203*ripple*local.x,.0,.147*ripple*local.y));
	float rim=pow(1.-clamp(dot(VIEW,n),0.,1.),3.);
	ALBEDO=colour*(1.+.17*glimmer);
	EMISSION=vec3(.019,.033,.037)*(.41+2.6*rim+.13*glimmer)+vec3(.045,.077,.09)*max(.0,ripple);
	NORMAL=n;
	ROUGHNESS=.27;
	SPECULAR=.18;
}
