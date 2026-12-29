shader_type spatial;
render_mode cull_disabled;
// The old atlas identifies surfaces only. UVs define openings, not
// the scale or colour of the render coat, lintels or brick courses.
uniform sampler2D end_walls : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D panels : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D fired : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fired_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glaze : repeat_enable, filter_linear_mipmap;
uniform vec2 weather;
uniform vec4 light_cycle; // daylight, frost, cloud, low sun
uniform vec3 skyline : source_color;
uniform vec3 sun_dir;
varying vec3 local;
varying vec3 metre;
varying flat float crest;
varying flat float house;
varying flat float local_face;
varying flat vec3 surface_axis;

void vertex(){
	local=VERTEX;
	crest=abs(INSTANCE_CUSTOM.b-.375)<.01 ? round(5.*INSTANCE_CUSTOM.r)*(INSTANCE_CUSTOM.g>.5 ? -1.:1.) : 0.;
	local_face=abs(NORMAL.x);
	metre=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	house=fract(dot(round(MODEL_MATRIX[3].xz*2.),vec2(.1537,.38123)));
	surface_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

// The coordinate crosses one seam per paving slab. Fade subpixel joints
// before they turn the pavement into a vibrating dark grid.
float masonry_gap(vec2 q,float w){
	vec2 edge=abs(fract(q+.5)-.5);
	vec2 aa=max(fwidth(q),vec2(.0001));
	vec2 joint=1.-smoothstep(vec2(.0),vec2(w)+.58*aa,edge);
	joint*=min(vec2(1.),vec2(w*2.)/aa);
	return max(joint.x,joint.y);
}
vec3 print_panel(int design,vec2 uv){
	vec2 start=vec2(float(design%4),float(design/4));
	vec2 size=vec2(textureSize(panels,0))*.25;
	// Project just one pane. Distant levels blend into the glass instead
	// of sampling bright letters or curtains from the next panel.
	float level=clamp(log2(max(.01,length(fwidth(uv)*size)))-.35,0.,log2(size.x/8.));
	vec2 pad=vec2(1.25*exp2(level))/size;
	return textureLod(panels,(start+clamp(uv,pad,1.-pad))*.25,level).rgb;
}

vec3 pane(vec2 uv,vec3 eye,vec3 normal,vec2 course,vec3 mist,out vec3 glint,out float glass){
	vec2 q=uv*vec2(1.,2.04);
	float aa=clamp(length(fwidth(q)),.001,.081);
	float edge=min(min(q.x,1.-q.x),min(q.y,2.04-q.y));
	float gate=min(edge-.056,min(abs(q.y-.542)-.019,abs(q.x-.5)-.022));
	glass=smoothstep(-aa*.4,aa*.56,gate);
	vec3 anchor=floor(local/vec3(3.,4.,3.)+vec3(.21,.0,.21));
	float code=fract(dot(anchor,vec3(.5637,.78593,.62783))+house*2.43);
	int k=int(floor(code*7.999));
	vec3 frame=mix(vec3(.12,.101,.078),vec3(.344,.332,.273),step(.432,house));
	frame*=.79+.42*smoothstep(-.047,-.026,gate)-.4*smoothstep(-.025,.0,gate);
	frame*=.67+.3*smoothstep(.008,.064,q.y);
	vec2 slope=vec2(dot(eye,cross(vec3(0.,1.,0.),normal)),eye.y);
	// Curtains sit deeper than the putty line. At an oblique angle the
	// jamb gradually hides them instead of stretching the last texel.
	float facing=max(.24,abs(dot(normal,eye)));
	vec2 recess=vec2(.5)+(uv-.5)*vec2(.7246,.8193)+vec2(.087,.044)*slope/facing;
	vec2 side_clear=min(recess,1.-recess);
	float room=smoothstep(-.03,.084,min(side_clear.x,side_clear.y));
	vec3 interior=print_panel(k,recess);
	interior*=mix(.25,1.,room);
	float apart=1.-smoothstep(.041,.145,aa);
	float edge_drop=1.-smoothstep(.0,.122,gate+.039*(mist.b-.56));
	float frost=light_cycle.y*edge_drop*smoothstep(.16,.87,mist.b);
	float trail=texture(glaze,course*vec2(.61,.043)+vec2(.013*mist.y,.011*TIME)).g;
	float wet=smoothstep(.473,.8,trail)*weather.x;
	float fresnel=pow(clamp(1.-abs(dot(eye,normal)),.0,1.),3.);
	vec3 tint=mix(vec3(.021,.038,.045),interior*.871+vec3(.006,.011,.012),apart*.892);
	tint*=.718+.342*room;
	tint*=1.-.22*edge_drop-.16*wet;
	tint=mix(tint,vec3(.316,.381,.415),frost*.688);
	// The reflection uses the same clock and cloud field as the world.
	vec3 reflected=reflect(-eye,normal);
	float west=pow(max(0.,dot(reflected,sun_dir)),6.)*(1.-light_cycle.z*.817);
	vec3 sky=mix(skyline,vec3(.812,.356,.128),west*light_cycle.w);
	vec2 ray=reflected.xz/max(.19,abs(reflected.y)+.19);
	vec3 canopy=texture(glaze,ray*.131+vec2(.00021*TIME,.1)).rgb;
	float banks=smoothstep(.269,.722,canopy.g*.66+canopy.r*.34);
	sky=mix(sky,vec3(.718,.748,.777),banks*(.36+.56*light_cycle.z));
	float lifted=smoothstep(-.101,.407,reflected.y+.084*(mist.b-.5));
	float veil=lifted*(.11+.336*fresnel+.046*mist.r+.068*wet);
	glint=glass*sky*veil*(.037+.71*light_cycle.x);
	return mix(frame,tint,glass);
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 n=abs(surface_axis);
	bool top=n.y>.64;
	bool end=n.x>n.z;
	vec2 course=top?metre.xz:vec2(end?metre.z:metre.x,-metre.y);
	vec2 a=UV*1024.;
	bool lights=a.y>127.5 && a.y<251. && ((a.x>127.5 && a.x<189.) || (a.x>400. && a.x<461.));
	bool door=a.x<124. && a.y>255.;
	bool brick=(a.x>400. && a.x<529. && a.y<128.) || (a.x>290. && a.x<378. && a.y>254.);
	bool coping=a.x>836. || (a.y>254. && !door && !brick);
	vec2 offset=vec2(.791,.533)*house;
	vec2 p=course+offset*5.;
	vec3 mist=texture(glaze,p*vec2(.077,.043)).rgb;
	float damp=texture(grain,p*vec2(.112,.034)).r;
	float age=clamp(.54*mist.r+.34*mist.b+.23*damp,.0,1.);
	vec3 nr=vec3(.5,.5,.79);
	vec3 col;
	if(UV.x<-.5){
		// Negative coordinates belong to the new reveal, projecting drip
		// and painted sash profiles. Shade in world metres even at corners.
		float channel=round(-UV.x);
		vec2 sample_at=course/3.93+offset;
		vec3 aggregate=texture(slab,sample_at).rgb;
		nr=texture(slab_nr,sample_at).rgb;
		vec3 cement=vec3(.297,.267,.221);
		if(channel<1.5){
			cement=mix(vec3(.282,.247,.214),vec3(.412,.387,.328),house);
			col=cement*(.38+.96*aggregate);
		}else if(channel<2.5){
			col=vec3(.324,.302,.261)*(.39+.858*aggregate);
		}else{
			col=mix(vec3(.12,.101,.078),vec3(.344,.332,.273),step(.432,house));
			col*=.816+.316*aggregate;
			nr.xy=.5+(nr.xy-.5)*.27;
			nr.b=.519;
			if(channel>3.5){col=vec3(.062,.057,.048);nr.b=.746;}
		}
		col*=UV.y*(.8+.34*age)*(1.-weather.x*.27);
		nr.b=clamp(nr.b-.215*weather.x,.188,.954);
		float cover=smoothstep(.003,.118,weather.y)*smoothstep(.76,.956,surface_axis.y);
		col=mix(col,vec3(.625,.674,.714)*(.871+.164*age),cover);
	}else if(lights){
		vec2 uv=(a-vec2(a.x<200.?129.:401.,129.412))/vec2(58.,118.65);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-metre);
		vec3 normal=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
		vec3 glint;
		float window;
		col=pane(uv,eye,normal,course,mist,glint,window);
		EMISSION=glint;
		nr.b=mix(.63,.322+.16*light_cycle.y-.121*weather.x,window);
	}else if(door){
		vec2 uv=a.y>404.? (a-vec2(4.,406.))/vec2(117.,141.) : (a-vec2(18.,260.))/vec2(91.,140.);
		int design=(a.y>404.?8:12)+int(3.999*house);
		vec3 paint=print_panel(design,uv);
		paint*=.902+.196*texture(grain,p*.634).r;
		col=paint*(.773+.406*age)*(.61+.39*smoothstep(.027,.492,local.y));
		nr=texture(slab_nr,p*.521).rgb;
		nr.xy=.5+(nr.xy-.5)*.23;
		nr.b=.615-.225*weather.x;
		METALLIC=.086;
	}else{
		vec2 bed=vec2(course.x+house*2.76,course.y);
		float seam=masonry_gap(vec2(bed.x/3.,local.y/4.),.008);
		if(brick){
			vec2 q=bed*vec2(1./3.12,1./3.12);
			vec3 stone=texture(fired,q).rgb;
			nr=texture(fired_nr,q).rgb;
			float fired_face=smoothstep(.279,.478,stone.g+.02*age);
			vec3 clinker=mix(vec3(.394,.202,.135),vec3(.348,.242,.171),house);
			if(house>.767)clinker=vec3(.467,.373,.255);
			col=mix(vec3(.297,.253,.201)*(.77+.483*stone),clinker*(.29+.84*stone),fired_face);
			nr.xy=.5+(nr.xy-.5)*.80;
		}else if(coping || top){
			vec2 q=p/6.74;
			vec3 cast=texture(slab,q).rgb;
			nr=texture(slab_nr,q).rgb;
			col=mix(vec3(.287,.298,.283),vec3(.511,.459,.362),house)*(.57+.684*cast);
			nr.xy=.5+(nr.xy-.5)*.53;
		}else{
			vec2 q=p/5.32;
			vec3 chalk=texture(lime,q).rgb;
			nr=texture(lime_nr,q).rgb;
			vec3 paint=mix(vec3(.342,.389,.356),vec3(.488,.417,.326),house);
			col=paint*(.482+.829*chalk)*(1.-.2*seam);
			nr.xy=.5+(nr.xy-.5)*.42;
		}
		if(abs(crest)>.5 && abs(local.z*sign(crest)-8.5)<.013 && !top && local_face<.2){
			// Old pigments soak into the original masonry. Do not place a
			// second quad over a wall; it would flicker across long streets.
			vec2 st=vec2(local.x*sign(crest),-local.y+8.56)/13.32+.5;
			float boundary=max(abs(st.x-.5),abs(st.y-.5));
			int id=int(round(abs(crest)))-1;
			vec2 start=vec2(float(id%2),float(id/2));
			float level=clamp(log2(max(.01,length(fwidth(st)*512.))),0.,5.);
			vec3 poster=textureLod(end_walls,(start+clamp(st,.025,.975))*.5,level).rgb;
			float pigment=smoothstep(.16,.437,.62*mist.r+.165*mist.b+.349*damp);
			float printed=1.-smoothstep(.488,.498,boundary+.005*(mist.g-.5));
			float tooth=clamp(.597+dot(col,vec3(.68,1.16,.57))+.076*damp,.53,1.33);
			vec3 paint=poster*.782+vec3(.049,.043,.027);
			col=mix(col,paint*tooth,printed*(.337+.514*pigment));
			nr.b=mix(nr.b,.783,.41*printed);
		}
		float floor_height=mod(local.y+.03,4.);
		float sill=(1.-smoothstep(.01,.285,floor_height))*.117;
		float base=1.-smoothstep(.116,1.022,local.y-.34*(age-.3));
		float channel=texture(glaze,p*vec2(.138,.0067)).g;
		float wash=smoothstep(.416,.724,channel)*(.056+weather.x*.069);
		// Broader rain shadows beneath openings. The horizontal distance is
		// measured in local metres, independent of orientation and facade UV.
		float run=fract(((local_face>.5?local.z:local.x)+1.5)/3.);
		float drip=1.-smoothstep(.146,.222,abs(run-.5)+.041*(mist.r-.5));
		float lintel=1.-smoothstep(.0,.78,1.36-floor_height+.23*mist.g);
		float streak=lintel*step(floor_height,1.36)*drip;
		float stain=.036+.128*smoothstep(.37,.876,mist.r);
		col*=.863+.337*age-.32*base-sill-.167*weather.x-wash-stain*streak;
		col=mix(col,col*vec3(.454,.553,.376),base*smoothstep(.21,.844,channel)*.71);
		// The western blocks have tarred felt laid in narrow overlapping rolls.
		if(top && local.y>10. && metre.x< -4500.){
			float lip=abs(fract(local.x*.944)-.5);
			float joins=1.-smoothstep(.014,.028+fwidth(local.x),lip);
			float patch=smoothstep(.397,.754,texture(glaze,course*.154).b);
			float slate=.061+.034*patch+.044*damp+.018*fract(floor(local.x*.944)*.627);
			col=mix(col,vec3(slate*.985,slate,slate*1.052),.89);
			col*=1.-.389*joins;
		}
		float cover=smoothstep(.003,.118,weather.y)*smoothstep(.65,.982,surface_axis.y);
		col=mix(col,vec3(.633,.683,.727)*(.873+.157*age),cover);
		nr.b=clamp(nr.b-weather.x*(.183+.089*age)+.337*cover,.36,.986);
	}
	vec3 right=normalize(VIEW_MATRIX[end && !top ? 2:0].xyz);
	vec3 down=top?VIEW_MATRIX[2].xyz:-VIEW_MATRIX[1].xyz;
	vec3 bump=right*(nr.x-.5)-down*(nr.y-.5);
	NORMAL=normalize(NORMAL+(bump-NORMAL*dot(NORMAL,bump))*1.66);
	ALBEDO=col;
	ROUGHNESS=nr.b;
}
