shader_type spatial;
render_mode cull_disabled;
// Retain graphics, fittings, windows and joinery in the supplied model's
// UV islands. Bind the actual grain to the board in metric object space.
uniform sampler2D layout_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D face_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color=vec3(1.);
uniform float span=3.;
uniform float depth=.21;
uniform float metalness=0.;
uniform int job=0;
varying vec3 scale_pos;
varying vec3 local_up;
varying float batch;
varying flat mat3 frame;
void vertex(){
	frame=mat3(MODELVIEW_MATRIX);
	scale_pos=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_up=NORMAL;
	// Small offsets between fixed buildings keep neighbouring bays distinct.
	batch=(job==0 || job==6) ? fract(dot(MODEL_MATRIX[3].xz,vec2(.17232,.0947))) : 0.;
}
void fragment(){
	vec3 axis=abs(local_up);
	bool top=axis.y>max(axis.x,axis.z);
	bool end=axis.x>axis.z;
	vec2 p=(top ? scale_pos.xz : (end ? scale_pos.zy : scale_pos.xy))/span;
	p+=vec2(.71,.38)*batch;
	vec3 grain=texture(face_map,p).rgb;
	vec3 nr=texture(relief_map,p).rgb;
	vec3 printed=texture(layout_map,UV).rgb*tint;
	float luma=dot(printed,vec3(.253,.65,.097));
	float r=nr.b;
	vec3 finish=printed;
	if(job==0 || job==6){
		// Warm lime wash over grey concrete, retaining brick and dark
		// window reveals. The shop's upper windows use separate geometry.
		float facade=smoothstep(.105,.39,luma);
		vec3 shift=mix(vec3(.927,.966,.981),vec3(1.,.933,.817),batch);
		vec3 mineral=printed*mix(vec3(1.),shift,facade);
		if(job==6){
			vec2 island=fract(UV);
			float wash=island.x<.598 && island.y>.326 ? 1. : 0.;
			mineral=mix(mineral,vec3(.562,.534,.456)*(.78+.5*luma),.55*wash);
		}
		finish=mineral*mix(vec3(1.),.55+grain*.71,.35+.59*facade);
		r=mix(.64,r,facade);
	}else if(job==1){
		// Dry timber: preserve the existing joints and gaps between boards.
		float edge=smoothstep(.022,.114,luma);
		finish=mix(printed,vec3(.298,.208,.142)*(.57+1.45*luma),edge*.39)*(.38+1.02*grain);
	}else if(job==2){
		// Cabinet maker's top and sides use distinct cuts. Leave drawer
		// handles and the dark joints intact on the lower atlas.
		float upper=step(fract(UV.y),.545);
		float pull=smoothstep(.22,.52,luma)*(1.-upper);
		float dark=smoothstep(.004,.063,luma);
		vec3 cut=mix(vec3(.21,.121,.079),vec3(.314,.192,.111),upper);
		finish=mix(printed,cut,.81*dark*(1.-pull))*(.28+1.115*grain);
		r=mix(r,.42,pull);
	}else if(job==3){
		// Stove enamel and paint on pressed sheet metal.
		finish=mix(printed,printed*.88+vec3(.024,.026,.021),smoothstep(.03,.28,luma))*(.43+.696*grain);
	}else if(job==4){
		// Upholstery fades across the cushions. Keep its original piping.
		finish=printed*(.38+.918*grain);
		r=max(.521,r);
	}else if(job==5){
		// Machinery, bins and yard fixtures: retained labels, rubbed paint.
		finish=printed*(.46+.865*grain)*vec3(1.013,1.,.97);
		r=mix(r,.844,smoothstep(.008,.59,luma)*.38);
	}else if(job==7){
		// Close boards: quieter oak veneer over the sawn base.
		finish=mix(printed,vec3(.28,.169,.094),.47*smoothstep(.009,.16,luma))*(.31+1.041*grain);
	}
	// Projection axes follow each object, including rotated furniture.
	vec3 u=normalize(frame[top || !end ? 0:2]);
	vec3 v=normalize(frame[top ? 2:1]);
	vec2 slope=(nr.xy-.5)*2.;
	vec3 bump=u*slope.x-v*slope.y;
	NORMAL=normalize(NORMAL+(bump-NORMAL*dot(NORMAL,bump))*depth);
	ROUGHNESS=clamp(r,.24,.98);
	METALLIC=metalness;
	ALBEDO=clamp(finish,vec3(.001),vec3(.976));
}
