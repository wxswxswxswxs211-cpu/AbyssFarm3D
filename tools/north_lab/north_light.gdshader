shader_type spatial;
render_mode cull_disabled, unshaded, depth_test_disabled, depth_draw_never, fog_disabled;

// Native linear-HDR colour. Keep each fragment at its own sample
// position, including thin silhouettes, labels, hair and wire fences.
uniform sampler2D plate : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_plate : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool studio = false;
uniform sampler2D vapour : repeat_enable, filter_linear_mipmap;
uniform vec4 light_meter=vec4(0.);
uniform vec3 sun_arc=vec3(0.,1.,0.);
uniform vec3 air_tint : source_color=vec3(.7);
uniform float clock_arc=0.;
uniform float broken_light=0.;

uniform sampler2D contour_grid : filter_linear, repeat_disable;
uniform vec3 grid_base;
uniform vec2 veil;

// Atmospheric perspective is continuous from active terrain onto the
// coarser real survey. Very distant forests read as belts, not sprites.
vec3 long_view(vec3 scene,vec3 place,float gap,vec3 observer) {
	vec2 cell=(place.xz-grid_base.xy)/grid_base.z;
	vec2 dimensions=vec2(textureSize(contour_grid,0));
	vec2 uv=(cell+.5)/dimensions;
	vec4 field=textureLod(contour_grid,uv,0.);
	vec2 xz=(255.*field.ba-128.)/127.;
	vec3 n=vec3(xz.x,sqrt(max(.001,1.-dot(xz,xz))),xz.y);
	float rim=(1.-smoothstep(5360.,8100.,gap));
	float day=light_meter.x;
	float damp=light_meter.y;
	float mist=light_meter.z;
	float land=1.-smoothstep(.62,.998,mist);
	vec3 mist_hue=air_tint*mix(.363,1.246,day);
	vec3 dir=normalize(place-observer);
	float facing=max(dot(dir,sun_arc),0.);
	float gold=pow(facing,6.)*day*(1.-damp);
	vec3 rise=mist_hue*vec3(.905,.992,1.06)+vec3(.19,.123,.057)*gold;
	float snow=smoothstep(.05,.18,veil.y);
	float north=smoothstep(308.,576.,place.y);
	float open_sky=clamp(dot(n,sun_arc),.0,1.);
	float needle=textureLod(vapour,place.xz*vec2(.00215,.00167),2.31).r;
	float belts=textureLod(vapour,place.zx*.000619,2.19).g;
	float scrub=smoothstep(.24,.68,needle*.51+.49*belts);
	float edge=smoothstep(325.,496.,place.y-143.*(belts-.47));
	float shoulder=smoothstep(.025,.22,1.-n.y);
	float thaw=1.-smoothstep(.073,.26,(1.-n.y)+.104*(needle-.37));
	float wash=max(edge,.837*snow)*thaw;
	vec3 leaf=mix(vec3(.064,.091,.082),vec3(.114,.093,.054),step(1.5,veil.x));
	vec3 mass=mix(vec3(.167,.168,.098),leaf,scrub);
	mass=mix(mass,vec3(.108,.122,.137),max(shoulder,.72*north));
	mass=mix(mass,vec3(.433,.502,.584)*(.832+.32*needle),wash);
	if(place.y< -17.39)mass=vec3(.089,.152,.194);
	float shadow=clamp(.191+.776*open_sky+.177*belts,.14,1.17);
	mass*=mix(.933*shadow,.632,damp);
	mass=mix(mass*vec3(.672,.838,.998),mass,smoothstep(.07,.76,open_sky));
	vec3 steel=mix(vec3(.056,.092,.148),rise,.291+.172*damp);
	vec3 earth=mix(mass,steel,.186+.297*damp);
	float horizon=1.-smoothstep(.0,.39,abs(dir.y));
	float valley=1.-smoothstep(54.,428.,place.y);
	float density=.000163+.000087*valley+.000228*damp+.000109*horizon*valley;
	float weight=exp(-gap*density)*(.893-.21*damp)*rim;
	vec3 hill=mix(rise,earth,weight);
	hill=mix(mist_hue,hill,day*land*(1.-mist)*(1.-.413*damp));
	return mix(scene,hill,smoothstep(422.,857.,gap));
}

// Sample the two main cloud decks along the shaft of sunlight. Inverse
// projection is shared by distant haze. No periodic screen-space noise.
float shade_bank(vec3 p) {
	float cover=light_meter.y;
	vec2 ray=sun_arc.xz/(.105+.113*cover+sun_arc.y);
	vec2 mid=(p.xz/809.+ray)*vec2(.117,.092)-vec2(21.,6.)*clock_arc;
	vec2 low=(p.xz/541.+ray)*vec2(.176,.147)-vec2(38.,10.)*clock_arc;
	vec2 high_cloud=textureLod(vapour,mid,2.09).rg;
	float cumulus=textureLod(vapour,low,2.22).g;
	float amount=dot(high_cloud,vec2(.708,.066))+.226*cumulus;
	float edge=mix(.711,.215,cover);
	return smoothstep(edge-.029,edge+.121,amount);
}

void vertex() {
	POSITION = vec4(VERTEX.xy,1.0,1.0);
}

vec3 negative(vec3 linear) {
	vec3 scene=max(linear, vec3(0.));
	float light=dot(scene, vec3(.2126,.7152,.0722));
	// A slight cool sky fill in the toe and neutral high values. Carry
	// radiance over 1 into the environment's display transform unchanged.
	float shade=1.-smoothstep(.004,.145,light);
	float sun=smoothstep(.24,.91,light);
	vec3 balance=vec3(1.)+shade*vec3(-.021,.0,.039)+sun*vec3(.018,.005,-.011);
	float spread=max(scene.r,max(scene.g,scene.b))-min(scene.r,min(scene.g,scene.b));
	float sat=1.063-.094*smoothstep(.42,1.31,spread/(light+.082))-.061*sun;
	vec3 emulsion=(vec3(light)+(scene-vec3(light))*sat)*balance;
	return max(vec3(0.),mix(emulsion,scene,smoothstep(.84,2.31,light)));
}

void fragment(){
	vec2 uv=SCREEN_UV;
	if(studio && textureLod(depth_plate,uv,0.).r <= .000001) discard;
	vec3 scene=textureLod(plate,uv,0.).rgb;
	float z=textureLod(depth_plate,uv,0.).r;
	if (!studio && z>.000000001) {
		vec4 eye=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z,1.);
		vec3 v=eye.xyz/eye.w;
		vec3 p=(INV_VIEW_MATRIX*vec4(v,1.)).xyz;
		float range=length(v);
		float light=dot(scene,vec3(.2126,.7152,.0722));
		float weight=(1.-light_meter.z)*(1.-light_meter.w);
		if(broken_light>.002 && weight>.001) {
			float receivers=smoothstep(.019,.147,light)*(1.-smoothstep(.976,2.31,light));
			float shift=broken_light*weight*receivers*(1.-smoothstep(212.,642.,range));
			scene*=1.-vec3(.319,.276,.196)*(shade_bank(p)*shift);
		}
		// Pale blue scatter in hollows and restrained amber forward scatter.
		// Do not lift black values on nearby props, tools or the panel.
		float dist=1.-exp(-range*.00382);
		float altitude=1.-smoothstep(18.,187.,p.y);
		float haze=dist*(.026+.146*altitude)*smoothstep(11.,105.,range);
		float glint=pow(max(0.,dot(normalize(p-CAMERA_POSITION_WORLD),sun_arc)),8.);
		vec3 sky=air_tint*vec3(.779,.894,1.06);
		sky+=vec3(.375,.248,.126)*glint*(1.-light_meter.y);
		scene=mix(scene,sky,haze*light_meter.x*weight*(1.-smoothstep(1.13,2.51,light)));
		if(grid_base.z>.0 && range>422.){
			float ground_range=distance(p.xz,CAMERA_POSITION_WORLD.xz);
			if(ground_range>422.)scene=long_view(scene,p,ground_range,CAMERA_POSITION_WORLD);
		}
	}
	vec2 edge=uv-vec2(.5);
	float falloff=studio ? 1. : 1.-.095*dot(edge,edge);
	ALBEDO=negative(scene)*falloff;
}
