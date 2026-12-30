shader_type spatial;
#ifdef FILAMENT
render_mode cull_disabled,depth_draw_never;
uniform sampler2D ciliary : filter_linear_mipmap_anisotropic,repeat_disable;
#else
render_mode cull_disabled;
uniform sampler2D atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cutis : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cutis_finish : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sunmarks : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float freckle_gain=1.;
uniform float whiskers=0.;
uniform vec3 iris_tone : source_color=vec3(0.);
uniform sampler2D groom_map:filter_linear_mipmap_anisotropic,repeat_disable;
uniform float hair_shadow=0.;
uniform sampler2D forelock : filter_linear_mipmap,repeat_disable;
uniform float grow_out=0.;
uniform bool visor=false;
uniform float shade_detail=1.;
uniform sampler2D hair_line : filter_linear,repeat_enable;
uniform vec3 sideburn : source_color=vec3(.214,.135,.076);
#endif
uniform float fever=0.;
uniform float strain=0.;
uniform float perspiration=0.;
uniform float rainfall=0.;
uniform bool mira;
uniform bool east=false;
uniform bool under_hood=false;
uniform float opening=0.;
uniform vec3 complexion : source_color=vec3(1.);
uniform bool breathe=true;
uniform float close_lids=0.;
// Conjugate offset in mm, pupil radius and sky exposure. Negative exposure
// delegates timing to the fitting-room portrait, independent of game time.
uniform vec4 optics=vec4(0.,0.,2.421,-1.);
uniform vec2 eyelife=vec2(0.);
varying float lid;
varying flat vec2 look;

float shut(float t){
	return smoothstep(.0,.076,t)*(1.-smoothstep(.098,.228,t));
}
void vertex(){
	float t=mod(TIME+(mira?1.5:0.),11.86);
	float blink=max(shut(t),max(shut(t-4.46),max(shut(t-4.805),shut(t-8.364))));
	if(optics.w>=.0)blink=eyelife.x;
	lid=max(close_lids,breathe?blink:0.);
	// In bind space, keep the upper lip and bridge stationary while
	// the jaw and lower lip flex down together during a cough.
	float jaw=(1.-smoothstep(1.568,1.583,UV2.y))*smoothstep(1.506,1.538,UV2.y);
	jaw*=1.-smoothstep(.024,.063,abs(UV2.x));
	VERTEX.y-=.0043*jaw*strain;
	VERTEX.z-=.0017*jaw*strain;
	// Short conjugate fixations. Keep the same focus on both eyes.
	float a=smoothstep(1.01,1.157,t)-smoothstep(2.329,2.468,t);
	float b=smoothstep(4.528,4.674,t)-smoothstep(6.84,6.95,t);
	float c=smoothstep(8.429,8.61,t)-smoothstep(9.521,9.628,t);
	look=breathe?(vec2(.743,-.321)*a+vec2(-.93,-.146)*b+vec2(.236,.504)*c):vec2(.0);
	if(breathe && optics.w>=.0)look=optics.xy;
	// Morph offsets are measured on the actual eyelids and lashes.
	vec2 travel=COLOR.rg*vec2(.025,.01)-vec2(.02,.005);
	if(length(travel)>.00017){
		VERTEX.yz+=travel*lid*(1.+opening*.068);
		VERTEX.z+=.006*lid*(1.-lid)*smoothstep(.001,.01,-travel.x);
	}
}
#ifdef FILAMENT
// Draw brows and lids as real hair coverage over lit skin and cornea.
// Their alpha comes from four unassociated coverage bands, never pigment.
void fragment(){
	if(under_hood && UV2.y>1.582)discard;
	float x=abs(UV2.x)*1000.;
	float y=UV2.y*1000.-1645.;
	bool lashes=COLOR.b>.3125;
	vec2 channels=(UV*vec2(1024.,1536.)-vec2(804.,lashes?516.:260.))/216.;
	vec4 density=texture(ciliary,channels);
	vec2 pair=mira?density.ba:density.rg;
	float mask=lashes?pair.y:pair.x;
	float pixel=length(fwidth(UV2))*1000.;
	float far=smoothstep(.21,1.26,pixel);
	float lower=1.-smoothstep(-.4,.54,y);
	float outer=smoothstep(10.,18.2,x);
	vec3 shade=mira?(east?vec3(.029,.016,.012):vec3(.051,.023,.016)):vec3(.026,.013,.009);
	float opacity;
	if(lashes){
		float strength=mix(mira?.98:.93,mira?.862:.64,lower);
		shade=mix(vec3(.018,.01,.008),vec3(.053,.024,.014),lower);
		float fine=mask*(.95+.05*mask);
		opacity=mix(fine,min(1.,mask*1.21),far)*strength;
	}else{
		float seed=(mira?15.73:13.44)+.12*y;
		float taper=smoothstep(seed-1.42,seed+5.43,x);
		float detail=sin(17.23*UV2.x*1000.+y*4.1)*.059*(1.-far);
		shade*=1.+.155*taper+detail;
		opacity=pow(mask,east?.728:.847)*(.941+.059*mask)*mix(.146,1.,taper);
	}
	if(mask<.003)discard;
	ALPHA=opacity*outer;
	ALBEDO=shade*mix(vec3(1.),complexion,.246);
	ROUGHNESS=.778;
	SPECULAR=.14;
}
#else
float brush(vec2 p,vec2 width){
	vec2 d=p/width;
	return exp(-dot(d,d));
}
vec3 skin_colour(vec3 base,vec2 at,float front,float neck){
	vec2 orbit=at-vec2(mira?30.4:31.8,.15);
	float bridge=brush(at-vec2(0.,-18.),vec2(5.6,22.));
	float nose=brush(at-vec2(6.,-36.),vec2(12.,11.));
	float socket=brush(orbit-vec2(1.,2.),vec2(23.4,12.5));
	float below=brush(orbit+vec2(-4.,9.),vec2(14.,5.4));
	float side=brush(orbit-vec2(15.,0.),vec2(9.,7.5));
	float rouge=brush(at-vec2(42.,-22.),vec2(22.,13.));
	float cheek=brush(at-vec2(44.,-13.),vec2(14.,7.));
	float hollow=brush(at-vec2(56.,-48.),vec2(14.,25.));
	float chin=brush(at-vec2(0.,-90.),vec2(16.,8.));
	float trans=brush(at-vec2(9.,-54.),vec2(11.,6.));
	float mouth=brush(at-vec2(.0,-65.),vec2(23.,9.));
	float lip=mouth*smoothstep(.08,.28,base.r-base.g);
	lip=clamp(lip*1.78,0.,1.);
	vec3 skin=base*(mira?(east?vec3(.667,.56,.536):vec3(.740,.65,.619)):vec3(.677,.593,.551));
	vec3 blush=vec3(1.037,.739,.715);
	skin*=mix(vec3(1.),blush,front*(rouge*(mira?.72:.455)+.26*nose));
	skin*=1.+front*(.063*below+.064*bridge+.081*cheek-.202*hollow+.058*chin-.052*trans);
	skin*=mix(vec3(1.),vec3(.748,.617,.568),front*(socket+.44*side));
	skin*=mix(vec3(1.),mira?vec3(.942,.619,.657):vec3(.971,.811,.819),lip*front);
	float petal=brush(at-vec2(4.,-69.),vec2(12.,2.7))*front;
	skin*=1.+petal*(mira?.19:.074);
	// Root shade, lip corners and soft creases on either side of the nose.
	float rim=brush(at-vec2(11.,-38.),vec2(4.8,3.4));
	float tear=brush(at-vec2(17.,-1.5),vec2(3.8,2.7));
	float temple=smoothstep(52.,73.,at.x)*(1.-smoothstep(28.,65.,abs(at.y)));
	// Broad contact from the roots in bind coordinates. Use the actual
	// fringe length, with the temporal region falling lower on each side.
	float recess=6.3*smoothstep(1.,29.,at.x)-27.*smoothstep(34.,71.,at.x);
	float overhang=visor?0.:hair_shadow;
	float edge=smoothstep(42.+recess-overhang*15.,70.+recess-overhang*5.,at.y);
	skin*=1.-.16*smoothstep(39.,68.,at.y)-.167*temple-.2*(rim+tear)*front;
	// Retain the broad ambient falloff. Calculate the closer penumbra
	// separately on the actual skull, not on a symmetric face mask.
	skin*=1.-(.152+.207*overhang)*edge*front*mix(1.,.29,shade_detail);
	skin*=mix(vec3(1.),vec3(.878,.637,.664),front*(rouge*.201+mouth*(mira?.45:.15)+.25*below));
	skin=mix(skin,vec3(.509,.25,.156),neck*.93);
	return skin;
}

vec3 gaze(float x,float y,float side,vec3 base,vec3 axis,vec3 ray){
	// Dimensions in millimetres, independent of the atlas resolution.
	float cx=east?(mira?30.66:32.17):(mira?31.08:32.23);
	vec2 p=vec2(x-cx,y-(mira?.019:.044))-vec2(look.x*side,look.y);
	float rad=length(p);
	float aa=clamp(fwidth(rad),.089,1.5);
	float iris=1.-smoothstep(5.84-aa*.61,6.12+aa*.61,rad);
	float aperture=clamp(optics.z,1.4,3.5);
	float pupil=1.-smoothstep(aperture-.139-aa*.435,aperture+.139+aa*.435,rad);
	// Compress only the annulus. Hold the limbus fixed on the globe.
	float band=2.421+(rad-aperture)*3.55/(5.971-aperture);
	float limbus=smoothstep(4.8-aa*.35,5.943+aa*.23,rad);
	float shade=1.-.76*smoothstep(-1.72,3.89,y+.0124*p.x*p.x);
	float angle=atan(p.y,p.x+.001);
	angle+=.017*sin(5.*angle+rad*2.28)+.011*sin(13.*angle+cos(rad*1.26));
	float middle=1.-smoothstep(.028,.479,abs(band-3.754-.264*sin(angle*19.)));
	float fibres=sin(angle*57.+.76*rad+1.9*side)*.109+cos(angle*94.-1.24*rad+sin(angle*31.))*.134;
	fibres*=1.-smoothstep(.108,.367,aa);
	fibres+=.068*sin(angle*21.+.763*rad)+.081*sin(angle*11.+rad*.641);
	vec3 body=east?(mira?vec3(.082,.037,.018):vec3(.065,.043,.024)):(mira?vec3(.053,.093,.073):vec3(.048,.079,.094));
	if(iris_tone.r>.0005)body=iris_tone;
	vec3 colour=body*(.658+.392*smoothstep(-.47,5.,-p.y)+fibres);
	colour=mix(colour,body*vec3(1.17,.95,.84)+vec3(.018,.006,.003),.69*(1.-smoothstep(2.63,4.243+.261*sin(angle*17.),band)));
	colour*=1.-.772*limbus-.17*middle;
	colour+=vec3(.014,.006,.002)*middle;
	colour=mix(colour,vec3(.003,.0027,.004),pupil);
	// Limbal falloff, canthus and tear film stay with the globe when the
	// pupil moves. Do not bake an overhead light into the white of the eye.
	vec2 socket=vec2(x-cx,y);
	float inner=smoothstep(6.19,11.97,-socket.x);
	float corner=smoothstep(4.73,13.76,abs(socket.x));
	vec3 sclera=mix(vec3(.235,.203,.185),base*.236,.094);
	sclera*=mix(vec3(1.),vec3(.798,.623,.589),corner);
	vec2 s=socket*vec2(1.,1.11);
	float crease_line=s.y+.73+.114*s.x+.143*sin(s.x*1.901+side);
	float branch=s.y+.278-.21*s.x+.116*sin(s.x*2.67+2.*side);
	float near=1.-smoothstep(.071,.273,aa);
	float vein=exp(-pow(abs(crease_line)*9.271,2.))+.691*exp(-pow(abs(branch)*12.19,2.));
	sclera*=1.-vec3(.132,.388,.382)*near*vein*corner;
	float moisture=brush(vec2(s.x+10.65,s.y+.4),vec2(1.64,.68));
	float tear=smoothstep(7.89,13.32,-s.x+smoothstep(.86,2.,s.y)*.47);
	sclera=mix(sclera,vec3(.189,.067,.051),tear*.98);
	sclera*=1.-.164*inner;
	vec3 eye=mix(sclera,colour,iris)*shade;
	eye+=vec3(.038,.024,.026)*moisture;
	eye+=vec3(.073,.052,.047)*brush(vec2(s.x+10.94,s.y+.46),vec2(.484,.198+aa*.365));
	// Blend the moving surface with an analytic corneal cap. Skin
	// coordinates are in millimetres, the iris moves with the head.
	vec2 eye_xy=vec2(p.x*side,p.y);
	vec2 travel=axis.xy-eye_xy*.075-vec2(.108*side,-.162);
	vec3 cap=normalize(vec3(eye_xy+travel*5.621,sqrt(max(7.,144.-rad*rad))));
	vec3 reflected=reflect(-ray,cap);
	float cloud=smoothstep(.035,.45,reflected.y);
	vec2 focus=reflected.xy-vec2(-.318,.232);
	float width=.033+aa*.064;
	float light=length(focus*vec2(.964,.778));
	float pane=(1.-smoothstep(max(.0,.044-width),.089+width,light));
	float pin=brush(reflected.xy-vec2(-.157,.257),vec2(.029+.02*aa));
	float mirror=brush(focus,vec2(.198,.134))*.075;
	float glint=(pane*.697+pin*.381+mirror)*smoothstep(.021,.524,reflected.z);
	// Wet lower rim and a soft shadow from the upper lid.
	float bottom=-4.51+.016*min(socket.x*socket.x,117.);
	float wet=brush(vec2(socket.x-3.2,socket.y-bottom-.291),vec2(7.94,.173+aa*.235));
	eye*=1.-.267*smoothstep(1.2,4.8,p.y+.0122*p.x*p.x);
	eye*=1.-.291*smoothstep(2.8,6.34,-p.y-.011*p.x*p.x);
	float reflectance=optics.w<.0?1.:.39+.65*sqrt(max(optics.w,.0));
	return eye+vec3(.84,.923,1.)*(1.-lid)*(.014*cloud+glint+.037*wet)*reflectance;
}
void fragment(){
	if(under_hood && UV2.y>1.582)discard;
	float part=floor(COLOR.b*8.+.5);
	vec4 tex=texture(atlas,UV);
	float x=abs(UV2.x)*1000.;
	float y=UV2.y*1000.-1645.;
	vec3 albedo=tex.rgb;
	BACKLIGHT=vec3(0.);
	float rough=.684;
	float shine=.21;
	if(part<.5){
		float neck=1.-smoothstep(1.475,1.531,UV2.y);
		float depth=COLOR.a*.27-.179;
		float front=(1.-smoothstep(59.,77.,x))*smoothstep(-.076,-.011,depth);
		albedo=skin_colour(albedo,vec2(x,y),front,neck);
		// Relative bind coordinates follow the rig and face morphs. Build a
		// broad oil mask separately from the fine, filtered optical relief.
		vec2 point=vec2(x,y);
		vec2 eye=point-vec2(mira?30.4:31.8,.18);
		float lid_margin=brush(eye,vec2(16.4,6.7))*front;
		float brows=brush(eye-vec2(1.,13.),vec2(22.,5.6))*front;
		float lip_mask=brush(point-vec2(4.,-65.3),vec2(17.6,7.4))*front;
		float lip=clamp(lip_mask*1.6*smoothstep(.073,.265,tex.r-tex.g),.0,1.);
		float nose=brush(point-vec2(1.,-25.),vec2(12.6,22.7));
		float forehead=brush(point-vec2(9.,32.),vec2(38.,19.));
		float gland=clamp((nose+.63*forehead+.45*brush(point-vec2(4.,-86.),vec2(17.,8.)))*front,.0,1.);
		float cheek=brush(point-vec2(39.,-22.),vec2(24.,13.7))*front;
		vec2 grain_uv=(UV*vec2(1.88,2.813)+vec2(east?.347:.0,mira?.158:.0));
		// The neck island of the colour atlas is only 216 pixels wide.
		// Use a cylindrical coordinate measured on the bind pose instead.
		vec2 neck_uv=vec2(atan(UV2.x,depth+.079)*.31831,UV2.y*4.21);
		float collar=1.-smoothstep(1.511,1.554,UV2.y);
		vec2 finish=texture(cutis_finish,grain_uv).rg;
		finish=mix(finish,texture(cutis_finish,neck_uv).rg,collar);
		float pit=clamp((finish.y-.056)*4.7,-.187,.92);
		float patch=(finish.x-.5);
		float macro=(texture(cutis_finish,grain_uv*.181+vec2(.434,.298)).r-.5);
		vec2 slope=(texture(cutis,grain_uv).rg-.497)*2.;
		slope=mix(slope,(texture(cutis,neck_uv).gr-.497)*vec2(-1.86,-1.86),collar);
		float tendon=brush(vec2(x-29.-(y+163.)*.314,y+176.),vec2(8.7,57.));
		float tendon_side=brush(vec2(x-18.-(y+163.)*.318,y+176.),vec2(9.1,57.));
		float front_neck=smoothstep(-.069,-.019,depth);
		float spine=brush(vec2(x-3.5,y+164.),vec2(7.,44.));
		float trapezius=brush(vec2(x-16.,y+168.),vec2(8.,38.));
		albedo*=1.+collar*mix(.053*trapezius-.076*spine,.067*tendon-.051*tendon_side,front_neck);
		float pixels=length(fwidth(vec2(UV2.x,UV2.y))*1000.);
		float gentle=1.-smoothstep(.27,1.25,pixels);
		float profile=clamp(.859+.295*gland+.142*cheek-.439*lid_margin-.51*lip-.171*neck,.08,1.35);
		float upper=1.-smoothstep(-2.,2.,eye.y);
		float crease=eye.y+7.97-.00657*eye.x*eye.x;
		float crease_width=1.03+min(1.84,.52*pixels);
		float trough=brush(vec2(eye.x-.89,crease),vec2(11.8,crease_width))*gentle*front*upper;
		vec2 axis=vec2(UV2.x*1000.,y);
		float striae=sin(axis.x*4.21+.227*axis.y+1.76*patch+1.27*sin(.36*axis.x)+3.77*macro);
		striae*=.566+.427*sin(.681*axis.x+.087*axis.y);
		float sheen=lip*gentle;
		slope*=(mira?.307:.421)*profile*(.632+.372*gentle);
		slope.y+=striae*sheen*.027;
		slope.x+=trough*clamp(crease,-1.,1.)*.092;
		if(length(TANGENT)>.4 && length(BINORMAL)>.4) {
			NORMAL=normalize(NORMAL+TANGENT*slope.x+BINORMAL*slope.y);
		}
		albedo*=1.-.084*pit*profile-.049*trough+.058*patch+.018*sheen*striae;
		albedo*=vec3(1.)+vec3(.016,-.102,-.109)*macro*(cheek+.432);
		rough=clamp(.646+.116*patch+.043*pit+.037*neck-.124*gland-.131*lip-.068*lid_margin+.056*brows,.349,.76);
		shine=.247+.041*gland+.044*lip+.019*lid_margin-.038*neck;
		float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		float ear=smoothstep(65.,76.,x)*(1.-smoothstep(18.,49.,abs(y+6.)));
		BACKLIGHT=albedo*vec3(.19,.083,.069)*(.062+ear+.34*edge*edge)*complexion;
		if(!mira){
			// Cylindrical registration around the cheeks keeps the roots
			// attached when turning the head or moving the jaw.
			float azimuth=atan(UV2.x,depth+.068);
			vec2 field=texture(groom_map,vec2(.5+.34*azimuth,(1640.-UV2.y*1000.)/135.)).rg;
			float fleck=patch*4.+2.*macro;
			float jaw=smoothstep(-124.,-101.,y+.34*min(.0,depth*1000.-10.));
			float rim=-70.+34.*smoothstep(25.,67.,x)+15.*(1.-smoothstep(-.047,-.016,depth))+fleck;
			float cheek=smoothstep(12.,28.,x+fleck*.34)*(1.-smoothstep(rim-14.,rim+6.,y));
			float chin=(1.-smoothstep(-88.,-75.,y))*(1.-smoothstep(12.,37.,x));
			float bed=max(cheek,chin)*smoothstep(.79,1.22,length(vec2(x/23.,(y+67.)/13.)))*jaw*smoothstep(-.06,-.016,depth);
			float line_at=y+.008*x*x;
			float upper_lip=smoothstep(-65.,-60.5,line_at)*(1.-smoothstep(-55.,-50.,line_at));
			float mustache=upper_lip*(.51+.49*smoothstep(.0,4.,x))*(1.-smoothstep(16.,26.,x))*smoothstep(.017,.035,depth);
			float outside=1.-smoothstep(63.,76.,x);
			float side_root=smoothstep(46.,59.,x)*(1.-smoothstep(64.,74.,x))*(1.-smoothstep(-.034,-.005,depth))*smoothstep(-.059,-.041,depth);
			side_root*=1.-smoothstep(-29.,-8.,y+fleck);
			float roots=max(max(bed,mustache),side_root)*outside*(1.-lip)*(1.-neck);
			float comb=smoothstep(.33,.96,whiskers);
			float shadow=clamp((.076+.357*whiskers+.25*comb)+(.52*field.r+.91*field.g*comb)*whiskers-.075*patch+mustache*comb*.213,.0,1.);
			vec3 bristle=mix(vec3(.014,.0075,.0065),sideburn,.48);
			albedo=mix(albedo,bristle*(.9+.24*field.g),roots*shadow);
			rough+=roots*whiskers*.141;
			shine*=1.-roots*whiskers*.26;
		}
		// Pigment uses signed, unmorphed facial landmarks. The left and
		// right cheek have different constellations. With mipmapping a
		// mark fades into the local complexion at viewing distance.
		vec2 plate=vec2(east?1.:0.,mira?1.:0.);
		vec2 xy=vec2((axis.x+80.)/160.,(63.-axis.y)/120.);
		vec2 foot=fwidth(xy);
		float inside_plate=(1.-smoothstep(.428,.484,max(abs(xy.x-.5),abs(xy.y-.5))));
		float mark=texture(sunmarks,(plate+clamp(xy,.023,.977))*.5).r;
		mark*=front*inside_plate*(1.-lid_margin)*(1.-lip)*freckle_gain;
		mark*=1.-smoothstep(.016,.049,max(foot.x,foot.y));
		albedo*=mix(vec3(1.),vec3(.538,.373,.294),min(1.,mark));
		rough+=.031*mark;
		// The same angular guide that built the inner groom is sampled
		// on the skin. A short nap emerges beneath the card tips rather
		// than ending in an opaque, scalloped edge over a bare temple.
		vec3 front_axis=vec3(UV2,depth)-vec3(0.,1.669,mira?-.064:-.072);
		vec3 skull=front_axis/(mira?vec3(.075,.1,.101):vec3(.08,.1,.107));
		skull=normalize(skull);
		float azimuth=atan(skull.x,skull.z+.00001);
		float contour=textureLod(hair_line,vec2(.5+azimuth/6.2831853,.5),0.).r;
		float distance_in=contour-acos(clamp(skull.y,-1.,1.));
		float angle=abs(azimuth);
		// Skin and hair share a single angular rest frame per model.
		float phi=acos(clamp(skull.y,-1.,1.));
		vec2 polar=vec2(.5+azimuth/4.16,(phi-.468)/1.70);
		vec2 field=texture(forelock,polar).rg;
		float close_mask=mix(field.r,field.g,grow_out);
		close_mask*=smoothstep(.343,.512,phi)*(1.-smoothstep(1.929,2.161,phi));
		close_mask*=1.-smoothstep(1.75,2.057,angle);
		close_mask*=smoothstep(-13.,23.,y+.58*max(x-36.,0.));
		close_mask*=1.-.94*lid_margin;
		float hat_band=smoothstep(7.,35.,y+.21*x)*front;
		float cast=(visor?.238*hat_band:.273*close_mask)*shade_detail;
		albedo*=1.-cast*vec3(1.,.947,.878);
		shine*=1.-cast*.79;
		float temples=smoothstep(.57,.96,angle)*(1.-smoothstep(1.72,2.18,angle));
		// Do not colour the helix of the ear as if it were the scalp.
		float ears=smoothstep(1.22,1.47,angle)*(1.-smoothstep(1.67,1.91,angle));
		ears*=smoothstep(.957,1.033,abs(front_axis.x)/(mira?.075:.080))*(1.-smoothstep(8.,36.,y));
		float hair_length=distance_in+.0054*sin(azimuth*47.)+.0067*sin(azimuth*77.+1.32);
		float nap=smoothstep(-.047,.22,hair_length)*(.863+.078*temples);
		nap*=1.-ears;
		float grain=clamp(.713+2.1*pit+.91*patch-.084*striae,.38,1.08);
		albedo=mix(albedo,sideburn*(.703+.22*grain),min(nap*grain,.963));
		rough=mix(rough,.729,nap);
		if(perspiration>.001 || fever>.001){
			float temple=brush(point-vec2(54.,4.),vec2(14.,32.));
			float coat=clamp(.916*forehead+.739*temple+.37*cheek+.726*nose,.0,1.);
			coat*=perspiration*front*(1.-lid_margin)*(1.-lip);
			// Sparse beads, glued to signed skin coordinates. The broader
			// oil lobe survives subpixel filtering in the third person.
			vec2 cell=axis*vec2(.185,.16)+vec2(.812,.383);
			vec2 base=floor(cell);
			vec3 rand=fract(vec3(base.xyx)*vec3(.103,.221,.347));
			rand+=dot(rand,rand.yxz+31.32);
			rand=fract((rand.zyx+rand.yxx)*rand.xzy);
			vec2 drop=(fract(cell)-.17-rand.xy*.66)*vec2(1.,.857);
			float diameter=.067+.092*rand.z;
			float bead=(1.-smoothstep(.0,diameter,length(drop)))*smoothstep(.36,.92,rand.z)*gentle*coat;
			if(length(TANGENT)>.4 && length(BINORMAL)>.4){
				NORMAL=normalize(NORMAL+bead*5.4*(drop.x*TANGENT+drop.y*BINORMAL));
			}
			albedo*=1.-.108*coat-.195*bead;
			albedo*=vec3(1.077,.839,.817)*fever*cheek+vec3(1.-fever*cheek);
			rough=clamp(rough-.258*coat-.514*bead,.157,.819);
			shine+=.196*coat+.25*bead;
		}
		if(eyelife.y>.0){
			// Local winter tint, keeping the neck, hair, freckles and
			// eyelid shading intact when the face is already flushed.
			float tip=brush(point-vec2(4.,-37.),vec2(12.,10.))*front;
			float wind=eyelife.y*(1.-.64*fever);
			float malar=clamp(cheek*.82+tip+.263*nose*front,.0,1.);
			albedo*=mix(vec3(1.),vec3(1.135,.799,.836),wind*malar);
			albedo*=mix(vec3(1.),vec3(.912,.983,1.178),wind*lip);
			rough=min(.901,rough+.043*wind*malar);
		}
		if(rainfall>.002){
			// Beads gather along a few paths off the temples and nose.
			// Signed bind coordinates keep them attached during head turns.
			float windward=clamp(.24+.72*front+.20*ears,0.,1.);
			float barrier=clamp(.91*lid_margin+.64*lip+.75*nap+.38*neck,.0,.98);
			float coat=rainfall*windward*(1.-barrier);
			float slope=.11*sin(.059*y+axis.x*.18)-.24*smoothstep(7.,25.,x)*sign(axis.x);
			float lane=axis.x+1.49*sin(.042*y+.151*axis.x)+slope*y*.27;
			float track=.0;
			float lens=.0;
			if(gentle>.001){
				vec2 tile=vec2(lane*.105,(y-2.*sin(lane*.214))*.047)+vec2(.027,.332);
				vec2 id=floor(tile);
				vec3 hash=fract(vec3(id.yxy)*vec3(.163,.131,.271));
				hash+=dot(hash,hash.zyx+24.791);
				hash=fract((hash.xyz+hash.yxz)*hash.yzx);
				vec2 d=(fract(tile)-(.2+.6*hash.xy))*vec2(9.52,21.277);
				float r=.441+.884*hash.z;
				float feather=.15+.36*pixels;
				float core=length(d*vec2(1.,.691));
				float found=gentle*smoothstep(.425,.79,hash.z)*smoothstep(.09,.85,rainfall);
				lens=found*(1.-smoothstep(r*.47,r+feather,core));
				track=found*(1.-smoothstep(.09,.27+feather,abs(d.x)))*smoothstep(-.55,.77,d.y)*(1.-smoothstep(.6,r*5.34,d.y));
				// No new highlight across lashes, lips or the hairline.
				if(length(TANGENT)>.4 && length(BINORMAL)>.4){
					vec2 tilt=d*vec2(.35,.221)/r;
					NORMAL=normalize(NORMAL+(TANGENT*tilt.x+BINORMAL*tilt.y)*lens*coat);
				}
			}
			float shine_band=clamp((.25+.14*gland+.15*cheek+.06*forehead+.19*track+.64*lens),0.,1.);
			albedo*=1.-coat*(.078+.079*lens+.044*track+.029*patch);
			rough=mix(rough,min(rough,.516-.303*shine_band),coat);
			shine=min(.685,shine+coat*(.079+.203*shine_band));
		}
		albedo*=complexion;
	}else if(part<1.5){
		albedo=gaze(x,y,sign(UV2.x),albedo,NORMAL,VIEW);
		rough=.238+.08*lid;
		shine=.173*(1.-lid*.93);
	}else if(part<4.5){
		albedo=vec3(.482,.229,.142)*complexion*(1.-.21*smoothstep(-150.,-115.,y));
	}else{
		albedo=part>5.5?vec3(.058,.008,.009):vec3(.203,.09,.074);
		albedo*=complexion;
	}
	ALBEDO=albedo;
	ROUGHNESS=rough;
	SPECULAR=shine;
}
#endif
