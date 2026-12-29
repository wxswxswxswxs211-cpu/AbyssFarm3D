shader_type spatial;
render_mode cull_back;
// All building surfaces share one palette. Albedo, roughness and relief use
// continuous metre coordinates. The pane chart reserves 0..1 for the reveal.
uniform sampler2D fired : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fired_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D lime_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_nr : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glaze : repeat_enable, filter_linear_mipmap;
uniform vec3 skyline : source_color;
uniform vec3 sun_dir;
uniform vec4 climate; // wetness, snow depth, daylight, overcast
uniform sampler2D interior_field : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform vec2 floorplate=vec2(1.);
varying vec2 local_plane;
varying vec3 world_p;
varying vec3 wall_axis;
varying vec3 u_axis;
varying float level;
varying float seat;
void vertex(){
	local_plane=VERTEX.xz;
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wall_axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 local_u=abs(NORMAL.y)>.58?vec3(1.,0.,0.):cross(vec3(0.,1.,0.),NORMAL);
	u_axis=normalize(mat3(MODEL_MATRIX)*local_u);
	level=VERTEX.y;
	seat=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(.129,.079)))*217.);
}
float seam(float p,float w){
	float fw=max(fwidth(p),.001);
	return (1.-smoothstep(w*.65,w+fw,abs(fract(p+.5)-.5)))*(1.-smoothstep(.345,.794,fw));
}
vec3 glaze_pane(vec2 uv,float layout,vec3 eye,vec3 grainy,out vec3 glint){
	vec3 reflected=reflect(-eye,wall_axis);
	float facing=clamp(dot(eye,wall_axis),.0,1.);
	float rolloff=pow(1.-facing,3.);
	vec2 view=reflected.xz/(.823+max(.0,reflected.y));
	vec3 sky=texture(glaze,view*.153+vec2(.013+TIME*.000121,.125)).rgb;
	float curtain=fract(layout*.313+seat+.148);
	float opaque=step(curtain,.166);
	vec2 target=uv-.18*vec2(dot(eye,u_axis),eye.y)/max(.233,facing);
	vec2 gap=min(target,1.-target);
	float board=min(gap.x,gap.y);
	float draw=smoothstep(.092,.151,abs(target.x-.5)+.17*curtain)*step(curtain,.504);
	float louver=step(.67,curtain)*seam(target.y*18.,.124);
	float blinds=max(opaque,max(draw*(.69+.1*sin(target.x*64.)),louver*.52));
	vec3 room=mix(vec3(.024,.026,.023),vec3(.146,.122,.099),blinds);
	room*=.28+.72*smoothstep(-.14,.04,board);
	room*=.698+.7*grainy.g;
	float above=smoothstep(-.39,.297,reflected.y+sky.x*.17-.123);
	vec3 mirror=mix(vec3(.034,.043,.039),skyline*(.331+.343*sky.y),above);
	vec3 albedo=mix(room,mirror,.437+.496*rolloff);
	float hot=pow(clamp(dot(reflected,sun_dir),0.,1.),416.)*(1.-climate.w);
	float night=1.-smoothstep(.117,.49,climate.z);
	// A few occupied rooms remain on after dusk. Mullions never glow.
	float occupied=step(.893,fract(layout*.727+seat));
	float edge=min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y));
	float reveal=smoothstep(.0,.079,edge);
	float pane=1.-(1.-smoothstep(.012,.027,abs(uv.x-.5)));
	glint=vec3(1.,.855,.653)*hot*climate.z*.267;
	glint+=mirror*(.039+.106*rolloff)*climate.z;
	glint+=vec3(.632,.371,.138)*(.23+.31*blinds)*night*occupied*reveal*pane;
	return albedo*(.43+.57*reveal)*(.61+.39*pane);
}
void fragment(){
	float channel=round(UV2.x);
	vec2 u=UV;
	vec2 shift=vec2(seat*5.33,2.71*seat);
	vec3 noise=texture(glaze,u*vec2(.071,.047)+shift).rgb;
	vec3 sand=texture(grain,u*.183+shift).rgb;
	float wet=climate.x;
	float roof=smoothstep(.53,.847,wall_axis.y);
	float grime=.26*noise.r+.42*noise.b+.32*sand.g;
	float foot=1.-smoothstep(.0,1.017,level-.387*grime);
	vec3 stone=COLOR.rgb;
	vec3 nr=vec3(.5,.5,.893);
	vec3 gleam=vec3(.0);
	float spec=.257;
	float metal=.0;
	if(channel<.5){
		vec2 q=u/3.82+shift;
		vec3 limewash=texture(lime,q).rgb;
		nr=texture(lime_nr,q).rgb;
		stone*=.514+limewash*.781;
		stone*=.832+.223*noise.r+.193*sand.g;
		float stain=smoothstep(.411,.749,texture(glaze,vec2(q.x*1.29,q.y*.126)).b)*foot;
		stone*=1.-.357*stain;
	}else if(channel<1.5){
		vec2 q=u*vec2(.482,.516)+shift;
		vec3 brick=texture(fired,q).rgb;
		nr=texture(fired_nr,q).rgb;
		stone*=.298+2.91*brick;
		stone=mix(stone,vec3(.197,.189,.161),smoothstep(.196,.486,brick.g)*.674);
	}else if(channel<2.5 || channel==8. || channel>=10.){
		vec2 q=u/3.78+shift;
		vec3 concrete=texture(slab,q).rgb;
		nr=texture(slab_nr,q).rgb;
		stone*=.395+concrete*1.134;
		if(channel==8.){
			float joint=max(seam(u.y*2.34,.017),seam(u.x*1.397+floor(u.y*2.34)*.5,.018));
			stone*=.977-.32*joint;
		}else if(channel==10.){
			vec2 tile=u*mix(vec2(2.14),vec2(5.834,.843),UV2.y);
			float edge=max(seam(tile.x,.022),seam(tile.y+floor(tile.x)*.5*UV2.y,.019));
			stone*=.891+.187*noise.r-.276*edge;
			stone=mix(stone,stone*vec3(.589,.416,.303),UV2.y);
			vec2 room_uv=local_plane/floorplate+.5;
			vec3 shade=textureLod(interior_field,room_uv,1.39).rgb;
			vec3 broad=textureLod(interior_field,room_uv,3.18).rgb;
			vec3 stain=textureLod(interior_field,room_uv,4.05).rgb;
			float tracked=clamp(.538*broad.b+.486*stain.b,0.,1.);
			float corner=clamp(.331*shade.r+.382*broad.r+.267*stain.g,0.,.791);
			float tile_dye=fract(dot(floor(tile),vec2(.227,.417))+.12);
			stone*=vec3(.981,.984,.99)*(.913+.136*tile_dye);
			vec3 clay=mix(vec3(.185,.147,.108),vec3(.065,.056,.049),UV2.y);
			stone=mix(stone,clay,tracked*smoothstep(.21,.75,sand.g*.319+.757*noise.b)*.383);
			stone*=1.-corner;
			nr.b=clamp(.718-.233*tracked+.19*corner-.077*noise.r,.38,.872);
		}else if(channel==11.){
			nr.rg=mix(vec2(.5),nr.rg,.254);
		}
	}else if(channel==4.){
		vec3 eye=normalize(CAMERA_POSITION_WORLD-world_p);
		stone=glaze_pane(u,UV2.y,eye,noise,gleam);
		nr.b=.169+.164*grime;
		spec=.57;
	}else if(channel==5.){
		float board=u.y*5.79;
		float slope=fract(board);
		vec3 knots=texture(glaze,vec2(u.x*.067,u.y*.892)+shift).rgb;
		float grain_dark=seam(board,.024);
		stone*=.661+.433*knots.g+.261*noise.b-.492*grain_dark;
		stone*=.861+.147*slope;
		nr=vec3(.5+.041*(sand.r-.43),.497+.094*grain_dark,.771);
	}else{
		vec2 metal_tex=u*vec2(.314,.271)+shift;
		vec3 oxide=texture(slab,metal_tex).rgb;
		nr=texture(slab_nr,metal_tex).rgb;
		nr.xy=mix(vec2(.5),nr.xy,.193);
		stone*=.771+.474*oxide+.21*noise.b;
		metal=.123;
		nr.b=.528+.162*grime;
		if(channel==3.){
			float l=u.x*2.13;
			float fold=seam(l,.036);
			float hook=seam(l-.03,.019);
			stone*=1.-.331*fold+.144*hook;
			nr.x+=.239*fold-.156*hook;
			metal=.27;
		}else if(channel==9.){
			float row=u.y*3.887;
			float tile=u.x*4.269+floor(row)*.5;
			float mortar=max(seam(row,.032),seam(tile,.027));
			float tint=fract(sin(dot(floor(vec2(tile,row)),vec2(4.516,7.932)))*53.);
			stone*=.85-.46*mortar+.137*tint+.178*fract(row);
			nr.y+=.115*mortar;
			nr.b=.836;
			metal=.042;
		}else if(channel==7.){
			float ribs=seam(u.y*9.81,.093);
			stone*=1.-.366*ribs;
			nr.y+=.161*ribs;
		}
	}
	if(channel!=4. && channel<10.){
		float rain=wet*(.572+.429*roof);
		stone*=1.-.238*rain-.218*foot;
		nr.b-=.251*rain;
		float snow=smoothstep(.008,.141,climate.y)*roof*clamp(.737+.61*grime,.0,1.);
		stone=mix(stone,vec3(.644,.687,.714)*(.828+.36*grime),snow);
		nr.b=mix(nr.b,.914,snow);
		metal*=1.-snow;
	}
	vec3 v=cross(wall_axis,u_axis);
	vec3 bump=mat3(VIEW_MATRIX)*(u_axis*(nr.r-.5)+v*(nr.g-.5));
	NORMAL=normalize(NORMAL+(bump-NORMAL*dot(NORMAL,bump))*1.529);
	ALBEDO=clamp(stone,vec3(.007),vec3(.79));
	METALLIC=metal;
	ROUGHNESS=clamp(nr.b,.144,.984);
	SPECULAR=spec;
	EMISSION=gleam;
}
