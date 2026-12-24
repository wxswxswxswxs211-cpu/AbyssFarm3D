extends RefCounted

# Coordinates taken from the garment in bind pose, before skinning.
# Markings stay attached to the fabric when the survivor crouches or aims.
const PATTERN="""
uniform int garment=0;
uniform int outfit=0;

vec3 starter(vec3 cloth,vec3 v){
	float x=v.x;
	float h=v.y;
	vec3 pale=vec3(.68,.625,.49);
	vec3 dark=vec3(.026,.038,.043);
	vec3 red=vec3(.34,.072,.036);
	vec3 col=cloth;
	bool top=garment==1;
	float hem=top?.96:.59;
	if(outfit==1){
		if(top){
			float stripe=step(.46,fract(h*22.));
			col=mix(dark+cloth*.27,pale*.68+cloth*.34,stripe);
		}else col=cloth*.66;
	}
	if(outfit==2){
		col=top?red*.69+cloth*.58:dark+cloth*.21;
		float band=abs(h-1.325);
		if(top && (band<.059 || abs(band-.078)<.006))col=pale*.79;
		if(!top && abs(v.z+.069)<.025 && x>.16)col=red;
		if(top && v.z>-.016 && x<.054 && band<.047){
			vec2 p=vec2(x,h-1.325);
			if(abs(p.x-.028)<.009 || abs(abs(p.y)-.036)<.008 && p.x<.033)col=dark;
		}
	}
	if(outfit==3){
		if(top && x>.131-(h-1.43)*.68)col=dark+cloth*.19;
		else if(top)col=cloth*.65+pale*.46;
		else if(x>.17 && abs(v.z+.058)<.021)col=pale*.8;
	}
	if(outfit==4){
		if(top){
			col=mix(vec3(.43,.169,.048)+cloth*.43,dark+cloth*.4,step(h,1.14));
			if(abs(h-1.187)<.024 || abs(h-1.395)<.013)col=pale;
			if(v.z>-.02 && x<.012)col=dark;
		}else if(abs(h-.625)<.017)col=pale*.63;
	}
	if(outfit==5){
		vec3 cell=floor(v*75.);
		float wave=sin(cell.x*.61+cell.y*.38)+cos(cell.z*.63+cell.y*.5)+sin(cell.x*.35-cell.y*.4);
		col=mix(vec3(.046,.069,.048),vec3(.186,.174,.103),step(-.21,wave));
		if(wave>1.16)col=dark;
		if(wave< -1.39)col=vec3(.245,.226,.132);
		col=col*.7+cloth*.53;
	}
	if(top){
		float collar=length(vec2(x,(v.z+.078)*.93));
		if(h>1.46 && collar<.111)col*=.55;
		if(x>.28 && h<1.305)col*=.67;
	}else if(h>.89 || h<.584)col*=.67;
	if(abs(h-hem)<.006)col*=1.32;
	return col;
}
"""
