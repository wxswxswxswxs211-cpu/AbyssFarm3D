shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Smoked safety panes. Orient the reflections in the scene rather than
// using a fixed bright sticker. No screen copy or transparent sort.
void fragment(){
	vec2 pos=(UV-.5)*2.;
	float edge=smoothstep(.76,.99,length(pos));
	float facing=clamp(dot(VIEW,NORMAL),.0,1.);
	float rim=pow(1.-facing,3.);
	vec3 reflected=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),.0)).xyz;
	float bank=reflected.y+.073*reflected.z;
	float horizon=smoothstep(-.113,.27,bank);
	float sky=exp2(-6.23*abs(bank-.38));
	float strip=exp2(-24.*abs(bank-.361*reflected.x-.352));
	float narrow=exp2(-85.*abs(bank-.361*reflected.x-.401));
	float stain=smoothstep(.52,.94,edge)*.13;
	vec3 smoke=mix(vec3(.007,.014,.015),vec3(.036,.071,.088),horizon);
	smoke+=vec3(.097,.147,.169)*(.349*sky+.29*strip+.271*narrow+.71*rim);
	if(!FRONT_FACING){smoke*=.073;}
	ALBEDO=smoke*(1.-.69*edge);
	METALLIC=.258;
	SPECULAR=.764;
	ROUGHNESS=.171+stain;
}
