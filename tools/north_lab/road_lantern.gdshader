shader_type spatial;
render_mode cull_disabled;
uniform float output_level=0.;
instance uniform float operable=1.;
void fragment(){
	float a=COLOR.r;
	vec3 metal=mix(vec3(.098,.111,.11),vec3(.146,.133,.102),.5+.5*COLOR.g);
	metal=mix(metal,vec3(.259,.25,.208),smoothstep(.18,.32,a));
	metal=mix(metal,vec3(.022,.025,.024),smoothstep(.36,.48,a));
	vec2 p=COLOR.gb-.5;
	float lens=smoothstep(.833,.976,a);
	float ribs=abs(fract(p.x*21.)-.5);
	float resolved=1.-smoothstep(.011,.044,fwidth(p.x));
	float glass=mix(.74,.52+.48*smoothstep(.015,.32,ribs),resolved);
	float centre=1.-smoothstep(.16,.56,length(p));
	ALBEDO=mix(metal,vec3(.55,.55,.483)*glass,lens);
	METALLIC=.378*(1.-lens);
	ROUGHNESS=mix(.568,.215,lens);
	EMISSION=vec3(1.,.675,.298)*(2.24+1.8*centre)*glass*lens*output_level*operable;
}
