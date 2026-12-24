shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform sampler2D grain : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 bounds;
uniform float strength;
uniform float light_level;
varying vec2 world_xz;

void vertex(){
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

vec3 hash3(vec2 cell){
	vec3 a=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yxz+33.33);
	return fract((a.xxy+a.yzz)*a.zyx);
}

void fragment(){
	vec2 p=world_xz;
	float eye_distance=distance(p,CAMERA_POSITION_WORLD.xz);
	if(eye_distance>17. || texture(roofs,(p-bounds.xy)/bounds.zw).r>.5) discard;
	float soil=.65*texture(grain,p*.098).r+.35*texture(grain,p.yx*.45).r;
	float pool=smoothstep(.63,.97,soil);
	vec2 grid=p*1.69;
	vec2 tile=floor(grid);
	float cycle=TIME*1.46+hash3(tile).x;
	vec3 seed=hash3(tile+floor(cycle)*vec2(1.,7.));
	vec2 delta=fract(grid)-(.22+.56*seed.xy);
	float age=fract(cycle);
	float radius=length(delta);
	float edge=.008+max(.002,.48*fwidth(radius));
	float wave=radius-(.014+.193*age);
	float lip=1.-smoothstep(.0,edge,abs(wave));
	lip+=.28*(1.-smoothstep(.0,edge,abs(wave+.056)));
	lip*=.46+.54*abs(dot(normalize(delta+.00001),vec2(.61,.79)));
	float crown=(1.-smoothstep(.01,.042,radius))*(1.-smoothstep(.02,.18,age));
	float strike=(lip*(1.-age)+crown)*step(seed.z,.14+pool*.46);
	float fresnel=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
	float film=.056*pool*(.28+fresnel);
	float fade=1.-smoothstep(7.,17.,eye_distance);
	ALBEDO=mix(vec3(.035,.046,.078),vec3(.26,.31,.35),light_level);
	ALPHA=(film+.155*strike)*fade*strength;
}
