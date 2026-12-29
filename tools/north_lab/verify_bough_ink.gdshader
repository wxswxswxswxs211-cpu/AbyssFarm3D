shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Sprays point in +u with the base at (0, .5). R is light on the
// leaflets, G keeps the branch skeleton, B is the foliage silhouette.
// Bark studies instead use RGB for dry pigment and a second normal plate.
uniform int finish;
uniform int pass_id;
uniform float size_px;
uniform sampler2D elevation : repeat_enable, filter_nearest;
vec3 ink(vec2 pos) {
	vec3 seed=fract(pos.xyx*vec3(.131,.317,.165)+vec3(.121,.815,.627));
	seed+=dot(seed,seed.yzx+33.33);
	return fract((seed.xxy+seed.yzz)*seed.zyx);
}
vec3 pigment(vec2 v,vec2 count) {
	vec2 at=v*count;
	vec2 a=floor(at);
	vec2 f=fract(at);
	f=f*f*(3.-2.*f);
	vec3 l0=ink(mod(a,count)),l1=ink(mod(a+vec2(1.,0.),count));
	vec3 l2=ink(mod(a+vec2(0.,1.),count)),l3=ink(mod(a+vec2(1.),count));
	return 2.*mix(mix(l0,l1,f.x),mix(l2,l3,f.x),f.y)-1.;
}
float swipe(float q,float width,float blur) {
	return 1.-smoothstep(width,width+blur,abs(q));
}
float stem(vec2 pos,vec2 a,vec2 b,float w) {
	vec2 ray=b-a;
	float t=clamp(dot(pos-a,ray)/max(dot(ray,ray),.000001),0.,1.);
	float distance_to_stem=length(a+ray*t-pos);
	return swipe(distance_to_stem,w*(1.-.72*t),.0036);
}
// The four quarters carry four distinct branching rhythms. R stores
// diffuse value, G the winter skeleton, B the projected leafy crown.
void leaves(vec2 p,vec2 axis,float shade,inout vec2 current,bool scrub){
	vec2 a=axis/max(.00002,dot(axis,axis));
	vec2 uv=vec2(dot(p,a),dot(p,vec2(-a.y,a.x)));
	float x=clamp(uv.x,.0,1.);
	float side=abs(uv.y);
	float tooth=.023*fract(6.1*x-side*2.);
	float span=sqrt(max(0.,4.*x*(1.-x)))*(scrub?.358-.115*x:.471-.353*x);
	span-=tooth+.064*smoothstep(.65,.96,x);
	float cover=swipe(side,max(.0,span),.035)*smoothstep(-.01,.07,uv.x)*(1.-smoothstep(.94,1.,uv.x));
	float vein=.094*swipe(side,.0,.041)+.041*swipe(mod(uv.x-side*.713,.213)-.08,.0,.026);
	float light=clamp(.072+shade+.073*sign(uv.y)+vein+.073*x,.0,.914);
	current=vec2(mix(current.r,light,cover),max(current.g,cover));
}
vec3 spread(vec2 p,bool pine,bool scrub,float set){
	float bend=.026*sin(set*4.13+float(finish));
	vec2 elbow=vec2(.48,.5+bend);
	vec2 far=vec2(.959,.498-.47*bend);
	float trunk=max(stem(p,vec2(-.002,.5),elbow,.014),stem(p,elbow,far,.0077));
	vec2 crown=vec2(.0);
	for(int side=0;side<2;side++){
		float dir=side==0?-1.:1.;
		for(int i=0;i<9;i++){
			vec3 branch=ink(vec2(float(i)+.817+set*2.357,float(side)+float(finish)*7.));
			float at=.062+.093*float(i)+.057*branch.b;
			if(branch.b<.096 && i!=0)continue;
			float dx=min(.95-at,(.17+.19*(1.-at))*(.51+.548*branch.r));
			float dy=(.082+.324*(1.-at)+.047*sin(at*3.14))*(.47+.498*branch.y);
			vec2 start=at<.48?mix(vec2(.0,.5),elbow,at/.48):mix(elbow,far,(at-.48)/.479);
			vec2 twig=vec2(dx,dir*dy);
			vec2 hook=start+twig*vec2(.35+.12*branch.g,.61+.073*branch.x);
			vec2 tip=start+twig;
			trunk=max(trunk,stem(p,start,hook,.0062-.0027*at));
			trunk=max(trunk,stem(p,hook,tip,.0039-.0018*at));
			vec2 turn=vec2(-twig.y,twig.x)*dir;
			for(int j=0;j<10;j++){
				float f=(float(j)+.64)*.1;
				vec3 r=ink(vec2(float(i*10+j)+.724+.813*set,float(side)+23.85+set*16.));
				float cross_side=mod(float(j),2.)<1.?1.:-1.;
				vec2 root=f<.5?mix(start,hook,2.*f):mix(hook,tip,2.*f-1.);
				vec2 axis=normalize(twig*(.48+1.19*r.y)+turn*(.97-.367*f)*cross_side);
				float level=.123+.272*r.x+.126*f+.077*at+.124*branch.g;
				if(pine) {
					vec2 spur=axis*(.037+.048*r.z+.037*(1.-at));
					float bush=stem(p,root,root+spur,.009+.0065*r.g);
					float light=level;
					for(int k=0;k<6;k++){
						float v=float(k)*.142;
						vec2 rotate=vec2(-axis.y,axis.x)*(.024-.009*v)*(mod(float(k),2.)<1.?1.:-1.);
						float blade=stem(p,root+spur*v,root+spur*(v+.445)+rotate,.0045);
						bush=max(bush,blade);
						light+=blade*(.027+.027*v);
					}
					crown=vec2(mix(crown.x,light,bush),max(crown.y,bush));
				}else{
					vec2 slip=.046*axis;
					vec2 leaf=axis*(.054+.061*r.z)*(scrub?1.32:1.);
					trunk=max(trunk,stem(p,root,root+slip,.0019));
					leaves(p-root-slip*.61,leaf,level,crown,scrub);
					vec2 third=normalize(axis+normalize(twig)*1.71);
					leaves(p-root-slip*.36,third*(.05+.043*r.x),level*.746,crown,scrub);
				}
			}
		}
	}
	float rim=min(min(p.x+.043,1.-p.x),min(p.y,1.-p.y));
	float alpha=smoothstep(.009,.032,rim);
	return vec3(.086+.053*p.x+crown.x*alpha,trunk*alpha,crown.y*alpha);
}
void trunk_paint(vec2 v,out vec3 pigment_,out float h,out float roughness) {
	vec3 spread_=pigment(v,vec2(5.,3.));
	vec3 body=pigment(v,vec2(16.,13.));
	vec3 tuft=pigment(v,vec2(66.,49.));
	vec2 curved=v+spread_.rg*vec2(.035,.023)+body.gb*.008+tuft.rg*.0028;
	vec3 furrow=pigment(curved,vec2(27.,6.));
	vec3 fibres=pigment(curved,vec2(102.,18.));
	vec3 ridges=pigment(v,vec2(13.,97.));
	vec3 fine=pigment(v,vec2(143.,165.));
	float wear=.49*body.b+.2*tuft.g+.31*spread_.g;
	vec3 c;
	if(finish==3) {
		// Deep reddish fissures in the pine, raised ridges between them.
		float seam=swipe(furrow.r+tuft.b*.093,.067,.143)*smoothstep(-.71,.284,body.b);
		float plate=smoothstep(.21,.57,furrow.g+.27*body.g);
		float bark=.21*spread_.b+.336*furrow.g+.19*fibres.r+.19*body.g+.12*tuft.r;
		float cleft=swipe(furrow.b+fibres.b*.127+.219*spread_.g,.035,.085)*smoothstep(-.163,.46,body.g);
		c=vec3(.333,.263,.189)+vec3(.133,.111,.092)*bark-.079*seam+.033*plate+.046*wear+.016*fine.r-.116*cleft;
		c=mix(c,vec3(.353,.357,.237)+.046*body.r,smoothstep(.317,.699,wear+.38*tuft.b)*.67);
		h=.438-.14*cleft+.192*bark-.175*seam+.116*plate+.059*fibres.r+.026*fine.g;
		roughness=.893-.063*plate+.089*seam+.052*fibres.b;
	}else{
		// The thin paper layers run around the tree, not up the grain.
		float mark=smoothstep(.378,.649,ridges.g+tuft.b*.117+.368*body.g);
		float torn=smoothstep(.319,.698,wear+.18*furrow.r+.112*ridges.r);
		float peel=swipe(body.b+.228*tuft.g+.1*ridges.b,.038,.11)*smoothstep(.095,.334,spread_.r);
		float layers=.39*spread_.r+.28*body.b+.245*ridges.b+.114*fine.g;
		float eye=swipe(ridges.r+.066*tuft.b,.073,.154)*smoothstep(.184,.53,body.g+.52*tuft.r+.2*spread_.b);
		float gap=smoothstep(.25,.309,body.g+.243*tuft.b+.098*fine.r+spread_.g*.71+.21*ridges.r);
		float scar=gap*smoothstep(.139,.42,tuft.g*.217+.29*body.b+.26*spread_.r+.569*ridges.g);
		c=vec3(.723,.695,.628)+.104*layers+.048*wear-.124*mark-.19*torn+.063*peel-.231*eye-.341*scar;
		c=mix(c,vec3(.204,.194,.139)+.032*tuft.r,smoothstep(.437,.738,mark*torn+.46*peel)*.77);
		h=.486-.134*eye-.184*scar+.13*layers+.043*peel-.104*mark-.186*torn+.044*ridges.g;
		roughness=.848+.061*layers+.071*torn-.063*peel;
	}
	pigment_=clamp(c,vec3(.025),vec3(.97));
}
void fragment(){
	if(finish<3){
		vec2 tile=floor(UV*2.);
		COLOR=vec4(spread(fract(UV*2.),finish==0,finish==2,tile.x+2.*tile.y),1.);
	}else if(pass_id==2){
		vec2 dx=vec2(1./size_px,0.);
		float nx=texture(elevation,UV-dx).r-texture(elevation,UV+dx).r;
		float ny=texture(elevation,UV-dx.yx).r-texture(elevation,UV+dx.yx).r;
		vec3 n=normalize(vec3(nx,ny,.638));
		COLOR=vec4(.5+.5*n.xy,texture(elevation,UV).g,1.);
	}else{
		vec3 colour;
		float height,roughness;
		trunk_paint(UV,colour,height,roughness);
		COLOR=pass_id==0?vec4(colour,1.):vec4(height,roughness,.0,1.);
	}
}
