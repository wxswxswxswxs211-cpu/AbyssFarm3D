shader_type spatial;
render_mode world_vertex_coords, cull_disabled;
// UV.x is part type. UV.y runs from base to tip. Each tuft carries four
// unrelated seeds, not random noise over the screen.
uniform vec4 climate; // season, snow, rain, cloud
uniform float beat=0.0;
varying vec3 tint;
varying float gloss;
varying float translucent;
void vertex() {
	vec3 at=MODEL_MATRIX[3].xyz;
	vec3 local=VERTEX-at;
	float seed=INSTANCE_CUSTOM.r;
	float h=INSTANCE_CUSTOM.g;
	float v=INSTANCE_CUSTOM.b;
	float style=INSTANCE_CUSTOM.a;
	float kind=round(UV.x);
	float k=UV.y;
	float rain=climate.z;
	float season=climate.x;
	bool bud=season<0.5;
	bool fall=season>1.5;
	bool frost=season>2.5;
	float snow=smoothstep(.01,.21,climate.y);
	vec3 c=vec3(.0);
	float spec=.14;
	translucent=.0;
	if (kind<11.5) {
		if (!fall || snow>.61)VERTEX=at;
		c=mix(vec3(.219,.059,.014),vec3(.449,.244,.052),k*.57+seed*.391);
		c*=.715+.39*k+.093*v;
		translucent=.37;
	} else {
		// Blossom and leaf fall, anchored to real tree crowns.
		float t=fract(beat*(.081+.034*seed)+h);
		float angle=t*10.+v*6.283;
		float sway=(.18+.64*t)*(.46+climate.w*.91);
		float dist=length(CAMERA_POSITION_WORLD.xz-at.xz);
		if((!bud&&!fall)||frost||dist>67.)VERTEX=at;
		else{
			vec3 turn=vec3(local.x*cos(angle)-local.z*sin(angle),local.y+local.z*cos(angle*3.84),local.x*sin(angle)+local.z*cos(angle));
			VERTEX=at+turn*smoothstep(.0,.07,t)*(1.-smoothstep(.91,1.,t))*(bud?.575:1.);
			VERTEX+=vec3((.67*t+sin(angle)*.651)*sway,-t*(2.83+style),cos(angle*.91)*.422);
		}
		c=bud?vec3(.766,.604,.517):mix(vec3(.281,.079,.011),vec3(.588,.27,.053),v);
	}
	tint=c*mix(1.,.724,rain);
	gloss=spec+.31*rain;
}
void fragment(){
	ALBEDO=tint;
	ROUGHNESS=1.-gloss*.81;
	SPECULAR=gloss;
	BACKLIGHT=tint*translucent;
}
