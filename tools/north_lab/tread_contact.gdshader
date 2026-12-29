shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Local metres. The dark pools at the tread are independent of the sky
// shadow so the car is grounded in overcast weather as well.
instance uniform vec2 chassis;
instance uniform vec3 rails;
varying float fade;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
	fade=1.-smoothstep(47.,78.,length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz));
}
void fragment(){
	vec2 at=abs(p);
	vec2 edge=at-chassis.xy;
	float skirt=length(max(edge+vec2(.26,.38),vec2(.0)));
	float shade=1.-smoothstep(.112,.701,skirt);
	float middle=1.-smoothstep(.56,1.,max(at.x/chassis.x,at.y/chassis.y));
	vec2 track=vec2(abs(at.x-rails.x),min(abs(p.y-rails.y),abs(p.y-rails.z)));
	float sole=length(track*vec2(1.,.84));
	float wheel=1.-smoothstep(.044,.32,sole);
	float tyre=1.-smoothstep(.0,.105,sole);
	float occlusion=clamp(.412*shade+.317*middle+.369*wheel+.211*tyre,0.,.947);
	ALBEDO=vec3(.004,.005,.005);
	ALPHA=occlusion*fade;
}
