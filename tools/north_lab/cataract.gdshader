shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A thin water curtain curled over the threshold. Each sample reaches
// the plunge pool faster than the one before it. UVs follow flight time.
uniform sampler2D broken : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 light; // day, overcast, frost
uniform float seconds;
varying vec3 w;
void vertex(){
	float last=UV.y*UV.y;
	VERTEX.x+=last*(.62*sin(UV.x*2.65+seconds*2.87)+1.23*sin(UV.y*14.7+seconds*.7));
	VERTEX.z+=last*(1.32*sin(UV.y*11.-seconds*2.+UV.x*4.1)+.51*cos(UV.x*15.-seconds));
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float f=UV.y;
	float x=w.x+2900.;
	float drop=f*4.47-seconds;
	x+=f*(.84*sin(f*9.32+seconds*.63)+.39*sin(UV.x*.772+f*7.+seconds*.632));
	vec2 axes=vec2(x,drop);
	float tide=texture(broken,axes*vec2(.016,.052)).g;
	float strata=texture(broken,vec2(x*.041+f*.18,drop*.153)).b;
	float moving=texture(broken,vec2(x*.126-.083*tide,drop*.38)).g;
	float lace=texture(broken,vec2(x*.377+moving*.1,drop*.994)).r;
	float ragged=.41*strata+.36*moving+.23*lace;
	float edge=smoothstep(.158,.501,abs(UV2.x-.5));
	float windage=smoothstep(.38,.94,f)*smoothstep(8.,21.,abs(x));
	if(ragged<.085+UV2.y*(.191+.176*f)+edge*.221+.173*windage)discard;
	float depth=smoothstep(.186,.809,.61*strata+.57*tide+.1*moving-.107);
	float plume=smoothstep(.344,.786,.44*lace+.56*moving);
	float fade=1.-smoothstep(.08,.43,f);
	float throat=smoothstep(.49,.79,.61*tide+.427*strata);
	vec3 bed=mix(vec3(.020,.066,.070),vec3(.146,.254,.277),depth);
	vec3 bright=vec3(.56,.649,.674);
	float chalk=clamp(.09+plume*.51+throat*.44+.233*f+.122*UV2.y-fade*.256,.0,.99);
	vec3 water=mix(bed,bright,chalk)*(.563+.451*depth+.146*lace);
	water*=1.-.31*smoothstep(.48,.84,tide+.26*lace)*fade;
	float knots=smoothstep(.39,.78,moving*.72+.48*lace)*smoothstep(.16,.61,f+.16*depth);
	water=mix(water,bright,min(.71,knots*(.19+.46*UV2.y)+.163*f));
	water*=.93+.26*ragged-.22*edge*UV2.y;
	ALBEDO=water;
	EMISSION=water*(.026+.133*light.x)*(.9-.39*light.y);
	ROUGHNESS=.42;
	SPECULAR=.11;
}
