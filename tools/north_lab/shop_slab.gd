extends RefCounted
# Both floors are cosmetic inserts over existing, continuous pavement.
# Coordinates below are local metres from the centre of each service bay.
const FINISH = """
shader_type spatial;
uniform bool west;
uniform sampler2D binder : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 floor_metres;
void vertex(){
	floor_metres = VERTEX.xz;
}
float edge(float d,float aa){return 1.0-smoothstep(-aa,aa,d);}
float frame(vec2 p,vec2 half_span){vec2 d=abs(p)-half_span;return max(d.x,d.y);}
float outline(vec2 p,vec2 half_span,float aa){return edge(abs(frame(p,half_span))-.044,aa);}
float wear(vec2 p,vec2 size,float noise){
	vec2 d=p/size;
	return 1.0-smoothstep(.24,.90,dot(d,d)+noise);
}
float ruts(float x,float y,float aa){
	float wheel=abs(abs(x)-.777);
	float ribs=edge(abs(fract(wheel*21.0)-.5)-.322,min(.49,aa*21.0));
	return edge(wheel-.113,aa+.028)*(.53+.28*ribs)*(.81+.19*cos(y*4.02));
}
void fragment(){
	vec2 p=floor_metres;
	vec2 uv=p/6.74;
	vec3 concrete=texture(binder,uv).rgb;
	vec3 grain=texture(relief,uv).rgb;
	float grit=texture(aggregate,mat2(vec2(.83,.56),vec2(-.56,.83))*p*.378).r;
	float bloom=texture(binder,p.yx*.064+vec2(.2,.37)).r;
	float noise=(grit-.68)*3.6+(concrete.r-.585)*2.4+(bloom-.58)*2.4;
	float aa=max(.0015,.58*max(fwidth(p.x),fwidth(p.y)));
	vec2 span=west?vec2(6.21,2.30):vec2(22.67,13.09);
	vec2 slab=abs(fract((p+vec2(.25,.52))/vec2(4.4,3.85))-.5)*vec2(4.4,3.85);
	float seam=edge(min(slab.x,slab.y)-.007,aa);
	float dark_edge=1.0-smoothstep(-1.08,.0,frame(p,span));
	float paint=0.;
	float oil=0.;
	float wheel=0.;
	float wash=0.;
	float bars=0.;
	float mat=0.;
	if(west){
		// Open shed: oil on the engine stand, safety margin at the electrical cabinet.
		vec2 engine=p+vec2(5.07,-.01);
		paint=outline(engine,vec2(1.03,.95),aa);
		paint=max(paint,outline(p-vec2(5.19,-.41),vec2(.83,1.25),aa));
		oil=wear(engine+vec2(.03,.32),vec2(.79,.52),noise);
		oil+=.64*wear(p-vec2(-.97,.74),vec2(.68,.325),noise);
		mat=max(edge(frame(p-vec2(.18,.872),vec2(1.68,.385)),aa),edge(frame(p-vec2(4.53,-.41),vec2(.326,.96)),aa));
		wheel=ruts(engine.x,engine.y,aa)*edge(engine.y-.18,aa+.18);
	}else{
		// Lift, travelling hoist and unobstructed through lane. Scuffs stay
		// on the slab when a vehicle leaves; no static vehicle shadow.
		vec2 lift=p-vec2(-4.,4.);
		vec2 jib=p-vec2(-8.49,-8.43);
		vec2 lane=p-vec2(16.5,.0);
		paint=max(outline(lift,vec2(2.54,3.63),aa),outline(jib,vec2(2.896,1.218),aa));
		paint=max(paint,outline(p-vec2(-15.,-3.6),vec2(2.78,3.57),aa));
		float edge_lane=abs(lane.x)-3.04;
		paint=max(paint,edge(abs(edge_lane)-.045,aa));
		bars=edge(abs(edge_lane-.32)-.195,aa)*edge(abs(fract((lane.y+abs(lane.x))*1.36)-.5)-.21,min(.49,aa*1.36));
		bars*=edge(10.33-abs(lane.y),aa);
		oil=wear(lift-vec2(.33,.28),vec2(1.2,1.82),noise);
		oil+=.84*wear(jib+vec2(1.53,-.62),vec2(.832,.455),noise);
		oil+=.53*wear(p-vec2(-15.,-3.6),vec2(1.23,1.18),noise);
		float curve=lift.x+.27*lift.y-.038*pow(max(.0,lift.y-3.),2.);
		wheel=ruts(curve,lift.y,aa)*smoothstep(-3.4,-1.7,lift.y);
		wheel+=ruts(lane.x+.22*sin(lane.y*.25),lane.y,aa);
		wheel+=.58*ruts(lane.x+.58+.051*lane.y,lane.y,aa);
		wash=edge(edge_lane,aa+.17)+.63*edge(frame(lift,vec2(2.56,3.61)),aa);
		mat=edge(frame(jib-vec2(1.26,1.772),vec2(1.25,.442)),aa);
	}
	float cut=smoothstep(-.46,-.06,noise);
	float faded=max(paint,bars)*(.25+.63*cut);
	float stain=clamp(oil*.71+wheel*.54*(1.0-noise),0.,.8);
	vec3 base=concrete*(west?vec3(.37,.34,.295):vec3(.345,.335,.30));
	base*=vec3(.96,.994,1.)*(1.0+.205*noise)*(.64+.36*dark_edge);
	base*=mix(vec3(1.),vec3(.56,.69,.67),wash);
	base=mix(base,vec3(.582,.375,.105),faded)*(1.0-stain)*(1.-.52*seam);
	float rib=edge(abs(fract((west&&p.x>3.?p.x:p.y)*42.)-.5)-.32,min(.5,aa*42.));
	ALBEDO=mix(base,vec3(.034,.039,.037)*(.68+.37*rib+.32*noise),mat);
	NORMAL_MAP=vec3(grain.rg,1.);
	NORMAL_MAP_DEPTH=.62;
	ROUGHNESS=mix(clamp(grain.b*.94-.41*stain,.24,.93),.87,mat);
}
"""

static func install(host,west:bool):
	var zone=host.zone
	var key=&"shed_pad" if west else &"port_pad"
	if not zone.has_meta(key):
		var paint=ShaderMaterial.new()
		if not zone.has_meta(&"repair_pad_shader"):
			var program=Shader.new()
			program.code=FINISH
			zone.set_meta(&"repair_pad_shader",program)
		paint.shader=zone.get_meta(&"repair_pad_shader")
		var slab=zone.surf("8e8778","concrete")
		paint.set_shader_parameter("west",west)
		paint.set_shader_parameter("binder",slab.albedo_texture)
		paint.set_shader_parameter("relief",slab.normal_texture)
		paint.set_shader_parameter("aggregate",zone.surf("c2b9ac","aggregate").albedo_texture)
		zone.set_meta(key,paint)
	var pad=MeshInstance3D.new()
	pad.name="ShopSlab"
	pad.mesh=PlaneMesh.new()
	pad.mesh.size=Vector2(12.81,5.32) if west else Vector2(45.43,26.43)
	pad.position=Vector3(-135.6,.017,-199.70) if west else Vector3(417.,.015,-45.)
	pad.material_override=zone.get_meta(key)
	pad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.layers|=preload("res://impacts.gd").SURFACE_LAYER
	host.add_child(pad)
