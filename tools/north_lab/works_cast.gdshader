shader_type spatial;
render_mode cull_disabled;
// Poured rings of concrete. UV.x wraps in metres; UV.y is the height of
// the actual pour, including a broken rim. Colour.a is freshly exposed rock.
uniform vec3 ash_colour:source_color=vec3(.30,.29,.271);
uniform float scorched=.0;

float grit(vec2 q){
	vec3 n=fract(vec3(q.xyx)*vec3(.1031,.103,.0973));
	n+=dot(n,n.yzx+33.33);
	return fract((n.x+n.y)*n.z);
}

float stain(vec2 q){
	vec2 cell=floor(q),f=fract(q);
	f=f*f*(3.-2.*f);
	return mix(mix(grit(cell),grit(cell+vec2(1.,0.)),f.x),
		mix(grit(cell+vec2(0.,1.)),grit(cell+vec2(1.)),f.x),f.y);
}

void fragment(){
	vec2 p=UV;
	vec2 texel=max(fwidth(p),vec2(.006));
	float band=stain(p*vec2(.244,.061));
	float drip=stain(p*vec2(1.56,.206)+band*2.51);
	float grain=stain(floor(p*12.)*.373);
	float fade=1.-smoothstep(.23,1.42,max(texel.x,texel.y));
	float panel=grit(vec2(floor(p.x/3.87),floor(p.y/2.768)));
	vec2 seam=abs(fract(p/vec2(3.87,2.768)+.5)-.5);
	float grout=1.-smoothstep(.001,.012+min(.085,.17*texel.y),min(seam.x,seam.y));
	float rain=smoothstep(.42,.85,band*.52+drip*.53);
	vec3 tint=COLOR.rgb*(.891+.072*panel+.14*band+.13*(grain-.51)*fade);
	tint*=1.-.198*rain-.26*grout*fade;
	tint=mix(tint,ash_colour,smoothstep(.498,.902,rain*.82+.493*COLOR.a)*scorched);
	tint*=1.-.53*COLOR.a;
	ALBEDO=max(tint*mix(.34,1.,abs(dot(NORMAL,VIEW))*.12+.88*(FRONT_FACING?1.:0.)),vec3(.009));
	NORMAL=faceforward(NORMAL,-VIEW,NORMAL);
	ROUGHNESS=.86;
	SPECULAR=.21;
}
