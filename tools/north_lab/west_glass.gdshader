shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloudbank : repeat_enable, filter_linear_mipmap;
uniform vec3 skyline : source_color;
uniform vec4 cycle;
varying vec3 where;
varying vec4 room;

void vertex(){
	where=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	room=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 p=vec2(where.x+where.z,where.y);
	vec3 raw=texture(cloudbank,p*vec2(.17,.114)).rgb;
	vec3 look=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float outside=clamp(.62+look.y*.88,0.,1.);
	float high=texture(cloudbank,look.xz*.36+vec2(.004*TIME,.0)).r;
	float reflectance=.12+.29*outside+.34*pow(1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.),2.);
	float pane=room.r;
	float frost=cycle.z*(1.-smoothstep(.009,.099,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y))+.06*(raw.b-.6)));
	float light=room.b;
	float curtain=step(pane,.411)*smoothstep(.193,.352,abs(UV.x-.5)+(raw.b-.49)*.2);
	vec3 paper=mix(vec3(.202,.187,.161),vec3(.357,.31,.21),raw.g);
	vec3 under=mix(vec3(.017,.021,.024),vec3(.041,.047,.047),room.g);
	under=mix(under,paper,curtain);
	vec3 sky=mix(vec3(.46,.651,.844),vec3(.921,.924,.881),high)*skyline;
	vec3 view=mix(under,sky,reflectance);
	ALBEDO=mix(view*.628,vec3(.617,.662,.658),.44*frost);
	EMISSION=sky*reflectance*(.188+.302*cycle.x)+vec3(.745,.477,.238)*light*(.107+1.05*cycle.w);
	ROUGHNESS=.248+.254*raw.r-.106*cycle.y;
	SPECULAR=.267;
}
