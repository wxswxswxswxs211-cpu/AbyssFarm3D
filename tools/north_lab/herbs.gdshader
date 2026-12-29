shader_type spatial;
render_mode cull_disabled;
// Pigment, dry fibre index, petal and coverage. Each cell spans 1024 texels.
uniform sampler2D sprigs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fibres : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 climate;
uniform float growth = .54;
uniform float air = 15.;
uniform bool summer = false;
uniform int site;
varying vec4 shoot;
varying vec3 tint;
varying vec2 stroke;
varying flat float plate_id;
varying flat vec2 clarity;

float fleck(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1181,.1547,.2471));
	q+=dot(q,q.yxz+33.33);
	return fract((q.x+q.y)*q.z);
}

void vertex() {
	vec3 root=MODEL_MATRIX[3].xyz;
	vec4 signal=INSTANCE_CUSTOM;
	bool thicket=site==1;
	bool orchard=site==2;
	bool ditch=site==3;
	if (thicket){
		signal.xyz=vec3(fleck(root.xz),fleck(root.zx+vec2(217.,34.)),fleck(root.xz+105.));
	}
	float view_m=distance(root,CAMERA_POSITION_WORLD);
	float part=round(UV2.x);
	bool awn=part>3.5;
	bool head=part<.5;
	float first=signal.r;
	float wave=signal.g;
	float trait=signal.b;
	float habitat=site==0?round(signal.a*3.):0.;
	bool bog=habitat==1. || habitat==3.;
	bool heath=habitat==2.;
	bool shore=habitat==3.;
	float snow=max(climate.y,.297*smoothstep(300.,459.,root.y));
	float green=1.-smoothstep(1.14,2.59,climate.x+(growth-.51)*.82);
	float month=climate.x+growth;
	float grow=mix(.62,.992,smoothstep(.037,.83,month))*(1.-.489*smoothstep(2.08,2.97,month));
	float bloom=smoothstep(.06,.73,month+.37*(wave-.5))*(1.-smoothstep(1.414,2.07,month+.41*(wave-.5)));
	float gold=ditch?(summer?1.:0.):smoothstep(.735,1.819,month);
	float id=floor(3.*fract(first*6.351+wave*3.15+part*.659));
	if (id==2.) id=3.;
	if (thicket) {
		id=(head && trait<.49 && green>.14) ? 7. : (trait>.67 ? 10. : 1.);
	} else if (bog) {
		id=part<1.5 ? (shore ? 8. : (trait>.22 ? 9. : 2.)) : 10.;
	} else if (head || (part==2. && trait>.951 && !orchard)) {
		if (trait>1.-(orchard?.071:.128)*bloom) {
			id=heath?6.:(first<.398?11.:(wave<.51?4.:5.));
		} else if (heath && trait<.344 && green>.19) id=7.;
		else if (wave<.34*gold || (heath && trait>.64)) id=2.;
	} else if (wave<.21*gold && part<1.5) id=2.;
	bool flowers=id==4. || id==5. || id==6. || id==11.;
	vec3 local=VERTEX;
	// The nearest ribbons recede into the crown. The stems keep the heel
	// buried during wind and snow. The front remains soft when walking.
	float range0=awn?8.:37.+8.*wave;
	float range1=awn?14.:61.+5.*wave;
	float visible=1.-smoothstep(range0,range1,view_m);
	float pressure=smoothstep(.004,.284,snow);
	float fade=visible*(1.-smoothstep(.019,.317,snow));
	float scale=thicket?1.15:(orchard?.844:(ditch?.94:1.));
	float tall=(id==9. || id==8.) ? 1.29 : (id==2.?1.19:(id==7.?1.15:1.));
	float reach=(grow*(1.-.5*pressure)+.115*float(bog)+.037)*tall*scale;
	local.y*=reach*(flowers && !head?.867:1.);
	local.xz*=thicket?1.31:(heath?1.04:(bog?.876:1.));
	if (thicket) local.y+=.007;
	local*=fade;
	vec3 w=mat3(MODEL_MATRIX)*local;
	float h=clamp(1.-UV.y,0.,1.);
	float wind=.62+climate.w*.74;
	float breeze=TIME*1.639-dot(root.xz,vec2(.523,.203));
	float phase=.69+.31*sin(TIME*.764+dot(root.xz,vec2(.127,-.239)));
	float drift=(sin(breeze)+.387*sin(breeze*2.16+part*.417+h*1.7))*wind*phase;
	w.xz+=vec2(.238,.076)*drift*max(0.,w.y)*h;
	w.y-=abs(drift)*.058*max(0.,w.y)*h;
	// Convert only the displacement. This pass also serves transformed
	// parent nodes in the orchard and in residential courts.
	VERTEX=inverse(mat3(MODEL_MATRIX))*w;
	vec3 leaf=mix(vec3(.092,.159,.035),vec3(.179,.249,.069),first);
	if (climate.x<.5) leaf*=vec3(.956,1.163,.98);
	if (heath || thicket) leaf*=vec3(.662,.837,.747);
	if (id==7.) leaf*=vec3(.863,1.1,.833);
	if (bog) leaf=mix(leaf,vec3(.259,.207,.069),shore?.465:.149);
	if (orchard) leaf*=vec3(.87,.973,1.);
	float g=green*(1.-gold*.059);
	vec3 cured=mix(vec3(.196,.127,.045),vec3(.342,.267,.12),first);
	leaf=mix(cured,leaf,g);
	float light=.812+.321*wave+.194*(UV2.y-.5);
	tint=leaf*light*(1.-.241*climate.z);
	plate_id=awn ? -1. : id;
	stroke=normalize((mat3(MODEL_MATRIX)*NORMAL).xz);
	clarity=vec2(smoothstep(8.,32.,view_m),float(flowers));
	shoot=vec4(h,pressure,first,fade);
	UV=(UV+vec2(mod(id,4.),floor(id*.25)))/vec2(4.,3.);
}

void fragment() {
	float height=shoot.x;
	vec3 fiber=vec3(.57,.063,.0);
	vec2 axis=vec2(.0);
	if (plate_id>=0.) {
		vec4 dye=texture(sprigs,UV,-.13);
		float edge=mix(.331,.253,clarity.x);
		if (dye.a<edge) discard;
		fiber=dye.rgb;
		axis=texture(fibres,UV,-.11).xy*2.-1.;
	}
	vec3 dry=mix(vec3(.261,.183,.069),vec3(.421,.358,.167),shoot.z);
	vec3 color=mix(tint,dry,clamp(fiber.g*1.873-.217,.0,.93));
	float value=.446+1.078*fiber.r;
	color*=value;
	if (clarity.y>.5) {
		vec3 ivory=vec3(.727,.693,.571);
		if (plate_id==6.) ivory=vec3(.384,.172,.251);
		if (plate_id==11. || fiber.g>.32) ivory=vec3(.779,.48,.065);
		color=mix(color,ivory*(.594+.401*fiber.r),smoothstep(.161,.72,fiber.b));
	}
	float cap=smoothstep(.12,.84,shoot.y)*smoothstep(.26,.89,height);
	color=mix(color,vec3(.611,.63,.609),cap*.834);
	// A raised normal keeps the blades in the same light as the terrain.
	// The lateral component follows each individual folded blade.
	vec2 n=stroke*(axis.x*.53)+vec2(-stroke.y,stroke.x)*(.18+axis.y*.23);
	vec3 normal=normalize(vec3(n.x,1.,n.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	ALBEDO=color*mix(.358,.978,smoothstep(.053,.818,height));
	ROUGHNESS=.925-.243*climate.z;
	SPECULAR=.167+.088*climate.z;
	BACKLIGHT=color*(.116+.286*height);
}
