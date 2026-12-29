shader_type spatial;
render_mode cull_disabled;
// UV2.x indexes the plant organ. UV2.y indexes the leaf within the plant.
// The stalk, cup and rim use the same bend at their common attach point.
uniform sampler2D print : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ribs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D flags : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sides : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 climate;
uniform float progress;
uniform float beat;
varying flat float sheet;
varying flat float part;
varying vec3 dye;
varying vec3 facing;
varying float shade;


vec3 petals(float id,float v) {
	if(id<.5) return mix(vec3(.573,.512,.392),vec3(.834,.823,.721),v);
	if(id<1.5) return mix(vec3(.353,.027,.014),vec3(.726,.089,.029),v);
	if(id<2.5) return mix(vec3(.541,.208,.018),vec3(.821,.541,.075),v);
	return mix(vec3(.207,.126,.279),vec3(.434,.315,.537),v);
}

void vertex() {
	vec3 at=MODEL_MATRIX[3].xyz;
	float d=distance(at,CAMERA_POSITION_WORLD);
	vec3 p=VERTEX;
	vec4 v=INSTANCE_CUSTOM;
	float k=round(UV2.x);
	float single=UV2.y;
	bool distant=k==5. || k==6.;
	bool panicle=k==1.;
	bool corolla=k==4.;
	bool rice=k<=1. || k==5. || k==7.;
	float fade=distant?smoothstep(29.+v.r*16.,47.+v.r*18.,d):1.-smoothstep(43.+v.r*17.,61.+v.r*17.,d);
	if(distant) fade*=1.-smoothstep(158.+v.g*23.,189.+v.g*29.,d);
	float age=climate.x+progress;
	float ripeness=smoothstep(1.403,2.384,age+v.r*.219);
	float stalk=smoothstep(.037,1.327,age+v.b*.136);
	float straw=smoothstep(1.74,2.679,age+v.r*.19);
	float frost=smoothstep(2.77,3.23,age);
	float rye=mix(.169,1.,stalk);
	float autumn=smoothstep(2.312,3.143,age);
	float length_m=rice?rye*(1.-.889*autumn):(.664+.397*smoothstep(.08,.806,age))*(1.-.853*autumn);
	float snow=smoothstep(.015,.194,climate.y);
	length_m*=fade*(1.-snow);
	float flow=smoothstep(.079,.649,age-.177*single)*(1.-smoothstep(1.676,2.239,age-.204*single));
	float flowers=smoothstep(.014,.213,flow-v.g*.801);
	float nectar=clamp(v.a+.131*(single-.46)+.069*(v.r-.431),.001,.999);
	float variety=nectar<.289?.0:(nectar<.652?1.:(nectar<.813?2.:3.));
	vec3 blossom=petals(variety,v.b);

	float window=smoothstep(.005,.11,length_m);
	if (panicle) {
		// The lower end stays in its sheath as the ear fills and bends.
		float emerge=smoothstep(1.147,1.838,age+.166*v.g-.185*v.r);
		p.xz+=vec2(.024,-.031)*ripeness*(.75-single)*(1.-UV.y);
		float down=(1.-UV.y)*(1.-UV.y);
		p.y-=.109*down*ripeness;
		p.x+=.103*down*ripeness;
		p=mix(CUSTOM0.xyz,p,emerge*(1.-autumn));
	}
	if (corolla) p=mix(CUSTOM0.xyz,p,flowers);
	float tip=clamp(p.y,.0,1.46);
	p.y*=length_m;
	p.xz*=.67+.33*fade;
	float phase=dot(at.xz,vec2(.31,.233))-beat*1.76;
	float air=(.495+climate.w*.974)*(sin(phase)+.34*sin(phase*1.857+v.r)+.183*cos(phase*4.7));
	vec2 wind=vec2(.079,.042)*air*tip*tip*length_m;
	p+=inverse(mat3(MODEL_MATRIX))*vec3(wind.x,.0,wind.y);
	VERTEX=p*window;
	shade=mix(.327,1.046,smoothstep(.018,.748,tip))*(.842+.19*v.g+.088*v.b+.046*sin(phase));
	vec3 leaf=mix(vec3(.058,.129,.026),vec3(.189,.281,.069),v.r);
	if(rice)leaf*=vec3(1.064,1.123,.926);
	vec3 dried=mix(vec3(.194,.117,.033),vec3(.435,.288,.091),v.b);
	vec3 green=mix(leaf,dried,rice?ripeness:straw);
	if (corolla)green=blossom;
	if (panicle)green=mix(vec3(.108,.192,.036),vec3(.442,.296,.081),ripeness)*(.91+.542*v.g);
	if (k==6.) green=mix(green,blossom,step(.842,1.-UV.y)*flowers*.741);
	if (k==5.)green=mix(green,dried,smoothstep(.14,1.,1.-UV.y)*stalk*.314);
	dye=mix(green,vec3(.221,.152,.072),frost)*(1.-climate.z*.232);
	part=k;
	float shape=floor(fract(v.g*8.361+single*.759)*2.);
	sheet=corolla?variety:(panicle?6.+round(single):4.+shape);
	if (k==2. || k==6.)sheet=shape<.5?(single<.53?1.:3.):10.;
	vec3 axis=normalize(mat3(MODEL_MATRIX)*NORMAL);
	facing=(corolla || k==8.)?axis:normalize(mix(axis,vec3(.0,1.,.0),.66));
}

void fragment() {
	bool corolla=part==4.;
	vec3 color=dye;
	vec2 relief=vec2(.0);
	vec3 axis=normalize(facing);
	if(part==8.) {
		// A continuous rib and arched secondary vein pairs follow the UV
		// even when the stalk nods. Mute them subpixel to prevent flicker.
		float across=abs(UV.x-.5)*2.;
		float visible=1.-smoothstep(.039,.21,fwidth(UV.y));
		float vein=1.-smoothstep(.028,.123,across);
		float limb=fract(9.*UV.y-1.6*across+.162*sin(UV.y*18.));
		float tooth=1.-smoothstep(.043,.195,abs(limb-.5));
		color*=.81+.12*UV.y-.139*across+.124*tooth*visible+.386*vein;
		color+=vec3(.029,.018,.006)*vein;
		relief=vec2(.23*visible*tooth,.11*vein);
	} else if (part!=3. && part!=7.) {
		bool herb=part==2. || part==6.;
		vec2 coord=UV;
		if (corolla && length(coord-.5)>.478) discard;
		vec2 grid=vec2(4.,herb?3.:2.);
		vec2 uv=(clamp(coord,vec2(.004),vec2(.996))+vec2(mod(sheet,4.),floor(sheet*.25)))/grid;
		vec4 ink=herb?texture(flags,uv):texture(print,uv);
		if (ink.a<(corolla?.364:.291)) discard;
		relief=(herb?texture(sides,uv).xy:texture(ribs,uv).xy)*2.-1.;
		if (corolla) {
			color*=.276+ink.r*.988;
			vec3 centre=(sheet==1.?vec3(.038,.017,.014):vec3(.868,.441,.061))*(.36+ink.r);
			color=mix(color,centre,smoothstep(.193,.743,ink.b));
		} else {
			float dry=clamp(ink.g*1.86-.133,.0,.922);
			if(part!=1.)color=mix(color,vec3(.291,.216,.088),dry*.68);
			if(part==1.)color*=.176+ink.r*1.225;
			else color*=.417+ink.r*.96;
		}
	} else {
		color*=.632+.481*UV.x;
	}
	axis=normalize(axis+vec3(relief.x,.0,relief.y)*(corolla?.391:.313));
	NORMAL=normalize(mat3(VIEW_MATRIX)*axis);
	ALBEDO=color*shade;
	ROUGHNESS=.933-climate.z*.277;
	SPECULAR=.187+climate.z*.142;
	BACKLIGHT=color*(corolla?.195:.158)*shade;
}
