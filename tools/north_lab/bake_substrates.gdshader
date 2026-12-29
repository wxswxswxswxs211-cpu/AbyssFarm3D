shader_type canvas_item;
// Neutral base for inspecting a scan by itself. The offline batch combines
// the part below END SOURCE with the appropriate print_base implementation.
render_mode unshaded, blend_disabled;
uniform int finish;
uniform int pass_id;
void print_base(vec2 point_uv, out vec4 coat) {
	coat=pass_id==2 ? vec4(.5,.5,.67,1.) : vec4(.55,.55,.55,1.);
}
// END SOURCE
// Preserve separate casts, paint, glaze and mortar. The photos supply
// small-scale grain, pores and the response of the surface to raking light.
uniform sampler2D negative : repeat_enable,filter_linear_mipmap;
uniform sampler2D normal_gl : repeat_enable,filter_linear_mipmap;
uniform sampler2D occlusion_roughness : repeat_enable,filter_linear_mipmap;
uniform vec3 weights;
uniform vec3 centre;
uniform bool apply_detail;
uniform bool terrain;
uniform float cycles;

float lum(vec3 inkcol) {
	return dot(inkcol,vec3(.2126,.7152,.0722));
}

void fragment() {
	vec4 base;
	print_base(UV,base);
	vec3 colour=base.rgb;
	if (apply_detail && pass_id!=1) {
		vec2 u=UV*cycles;
		// Turn board grain into the grain direction of the sawn timber.
		bool board=!terrain && finish==9;
		if(board) u=vec2(-u.y,u.x);
		// A window sits next to 82 mm courses. Vary the skin on each
		// brick independently and keep a single running bond.
		bool brick=!terrain && finish==11;
		if (brick) {
			vec2 p=UV*vec2(12.,38.)+.147;
			p.x+=.5*mod(floor(p.y),2.);
			vec2 id=mod(floor(p),vec2(12.,38.));
			vec2 jitter=fract(vec2(dot(id,vec2(.647,.944)),dot(id,vec2(.315,.71))));
			u=fract(p)*vec2(.131,.042)+jitter;
		}
		vec2 dx=dFdx(UV)*cycles;
		vec2 dy=dFdy(UV)*cycles;
		if (board) {dx=vec2(-dx.y,dx.x);dy=vec2(-dy.y,dy.x);}
		if (brick) {dx*=.795;dy*=.795;}
		vec3 mask=textureGrad(occlusion_roughness,u,dx,dy).rgb;
		vec3 plate=textureGrad(negative,u,dx,dy).rgb;
		vec3 low=textureGrad(negative,u,dx*23.,dy*23.).rgb;
		// Keep each stone, stalk and fissure. Attenuate only the highest
		// octave in the photos that shimmer under grazing views.
		if(terrain && (finish<=2 || finish==6)){
			float calm=finish==0?.22:(finish==1?.46:.35);
			plate=mix(plate,textureGrad(negative,u,dx*2.56,dy*2.56).rgb,calm);
		}
		vec3 etched=plate-centre;
		float detail=lum(plate-low);
		float form=lum(low-centre);
		vec2 tangent=textureGrad(normal_gl,u,dx,dy).rg*2.-1.;
		if(board)tangent=vec2(-tangent.y,tangent.x);
		if(terrain)tangent.y=-tangent.y;
		float pigment=detail+.838*form;
		float micro=1.;
		float curb=.0;
		if(brick){
			pigment=.76*detail+.52*form;
			micro=.875;
			curb=1.-smoothstep(.681,.771,lum(colour));
		}
		if(board) {
			pigment=.764*detail+.33*form;
			micro=.69;
		}
		if(terrain && finish==0){
			// Local desaturation in worn grass follows dry yellow stems.
			float stem=clamp(3.*(etched.r-etched.g),-.3,.33);
			etched+=vec3(.17,-.16,-.123)*stem;
		}
		if(pass_id==0) {
			vec3 local=etched-lum(etched);
			vec3 fiber=clamp(local,vec3(-.137),vec3(.137))*(terrain?.66:.43);
			float value=.229*tanh(4.36*weights.r*pigment);
			float contact=clamp(.94-mask.r,.0,.65);
			colour+=vec3(value)+fiber-vec3(contact*(terrain?.085:.11));
			if(brick)colour+=vec3(-.019,-.011,.014)*curb;
			colour=clamp(colour,vec3(.012),vec3(.996));
		}else {
			vec2 n=(colour.rg-.5)*2.+micro*tangent*weights.g;
			if(!terrain && (finish==3 || finish==10 || finish==16)){
				// Pores in the exposed grout are not glazed.
				colour.b+=.061*smoothstep(.22,.439,length(n));
			}
			colour.rg=.5+.5*normalize(vec3(n,1.)).xy;
			colour.b=clamp(mix(colour.b,mask.g,weights.b)-.25*pigment,.173,.985);
		}
	}
	COLOR=vec4(colour,1.);
}
