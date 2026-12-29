shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never,shadows_disabled;
uniform sampler2D broken : filter_linear_mipmap, repeat_enable;
uniform vec3 light;
uniform float seconds;
varying float scatter;
void vertex(){
	float age=fract(UV2.x+seconds*COLOR.a*.27);
	float mist=step(1.,UV2.x);
	vec3 across=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	float diameter=UV2.y*(.42+age*.98)*(1.+.37*mist);
	VERTEX+=across*diameter*(UV.x-.5)+up*diameter*(UV.y-.5);
	VERTEX.y+=mix(sin(age*2.56)*COLOR.y*7.61,-age*(12.5+6.42*COLOR.y),mist);
	VERTEX.z+=age*COLOR.z*17.;
	VERTEX.x+=age*(COLOR.x*2.-1.)*mix(15.,5.4,mist);
	scatter=sin(3.14159*age)*mix(.94,.216,mist);
}
void fragment(){
	vec2 p=UV+vec2(UV2.x*.58,UV2.x*3.5);
	float n=texture(broken,p*.23-vec2(.01,.043)*seconds).b;
	float r=length(UV-.5)+.27*(n-.46);
	float density=(1.-smoothstep(.02,.512,r))*scatter;
	ALBEDO=mix(vec3(.043,.061,.081),vec3(.665,.782,.797),light.x)*(.803-.32*light.y);
	ALPHA=clamp(.179*density,.0,.33);
}
