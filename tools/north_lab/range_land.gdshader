shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D contour_grid : filter_nearest,repeat_disable;
uniform vec3 grid_base;
uniform vec3 light;
uniform vec3 skyline : source_color;
varying vec3 pos;

void vertex(){
	vec2 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	ivec2 cell=ivec2(round((world-grid_base.xy)/grid_base.z));
	vec4 datum=texelFetch(contour_grid,cell,0);
	float elevation=(256.*datum.r+datum.g)*5.1-96.;
	float distance_xz=distance(world,CAMERA_POSITION_WORLD.xz);
	// Remain tucked under the fine mesh at the active-cell boundary.
	float recess=1.-smoothstep(712.,1200.,distance_xz);
	VERTEX.y=max(elevation,-18.)-recess*(3.3+14.*length(datum.ba-.502));
	pos=vec3(world.x,VERTEX.y,world.y);
}
void fragment(){
	float gap=distance(pos.xz,CAMERA_POSITION_WORLD.xz);
	if(gap<647.) discard;
	// Also give the unfiltered camera a readable outline at long range.
	float level=mix(.363,1.246,light.x);
	float visibility=(1.-light.z)*(1.-.612*light.y)*light.x;
	float wall=smoothstep(752.,1390.,gap)*(1.-smoothstep(1840.,7400.,gap));
	vec3 tint=mix(vec3(.511,.609,.685),vec3(.73,.794,.842),smoothstep(260.,740.,pos.y));
	ALBEDO=skyline*level*mix(vec3(1.),tint,visibility*wall);
}
