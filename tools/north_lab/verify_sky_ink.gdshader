shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform int finish;
uniform float size_px;
uniform int pass_id;

vec3 tuft(vec2 at) {
	vec3 w=fract(at.xyx*vec3(.1597,.2377,.173)+vec3(.32,.61,.18));
	w+=dot(w,w.zyx+32.271);
	return fract((w.yxz*1.7+w.zzy)*w.xzy);
}
vec3 curl(vec2 uv,vec2 count) {
	vec2 i=floor(uv*count);
	vec2 f=fract(uv*count);
	f=f*f*f*(10.+f*(6.*f-15.));
	vec3 a=tuft(mod(i,count));
	vec3 b=tuft(mod(i+vec2(1.,0.),count));
	vec3 c=tuft(mod(i+vec2(0.,1.),count));
	vec3 d=tuft(mod(i+vec2(1.),count));
	return 2.*mix(mix(a,b,f.x),mix(c,d,f.x),f.y)-1.;
}
float mass(vec2 uv,vec2 count) {
	vec2 i=floor(uv*count);
	vec2 f=fract(uv*count);
	float blanket=1.4;
	for(int x=-1;x<=1;x++){
		for(int y=-1;y<=1;y++){
			vec2 v=vec2(float(x),float(y));
			vec3 n=tuft(mod(i+v,count));
			float dist=length(v+.19+n.xy*.62-f);
			blanket=min(blanket,dist-.31*n.z);
		}
	}
	return 1.-1.63*blanket;
}
void fragment() {
	vec2 v=UV;
	vec3 span=curl(v,vec2(5.,4.));
	vec3 sky=curl(v+span.rb*.021,vec2(10.,9.));
	vec3 fine=curl(v,vec2(82.,76.));
	vec2 smudged=v+span.rg*.015+sky.gb*.012+fine.gb*.0021;
	vec3 mid=curl(smudged,vec2(24.,18.));
	vec2 body=smudged+mid.rb*.0053;
	vec3 detail=curl(body,vec2(46.,41.));
	vec3 flake=curl(body,vec2(166.,163.));
	// Billows break on different scales. Warp finer lobes behind
	// broad vapour fields so they remain part of the same front.
	vec2 broken=body+detail.gr*.0031+flake.gb*.00137;
	vec3 lace=curl(broken,vec2(354.,293.));
	vec3 frost=curl(broken+.000443*lace.rb,vec2(679.,582.));
	float crown=mass(broken,vec2(87.,71.));
	float pillow=mass(body,vec2(12.,11.));
	float billow=mass(body+detail.xy*.002,vec2(35.,29.));
	float low=.461+.219*span.b+.184*sky.g+.086*mid.g+.042*detail.g+.017*flake.g;
	float volumes=.221*pillow+.122*billow+.046*fine.g+.035*flake.r;
	// R is the main cloud field, G a second turbulent field; B catches
	// high streaks which the atmosphere sweeps above the broken layer.
	float edge=(.025*(crown-.58)+.021*lace.b+.009*frost.r);
	float nimbus=low+.645*volumes+edge;
	float under=.476+.224*span.r+.161*sky.b+.112*mid.b+.071*detail.r+.065*volumes+ .024*flake.g+.013*lace.g+.007*frost.g;
	vec2 high=v+vec2(.1*sky.r+.25*span.b,.023*span.g+.006*mid.b+.001*fine.r);
	float veil=.48+.242*span.g+.165*sky.r+.153*curl(high,vec2(8.,65.)).y+.117*curl(high,vec2(10.,129.)).b+.043*curl(high,vec2(24.,216.)).b+
		.027*curl(high+.0007*flake.rg,vec2(51.,464.)).r+.009*lace.r;
	COLOR=vec4(clamp(vec3(nimbus,under,veil),vec3(.0),vec3(1.)),1.);
}
