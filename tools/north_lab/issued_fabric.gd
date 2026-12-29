extends RefCounted
# A single pattern scale and insignia placement for the deceased and the survivor.
const WEAVE="""
float hash3(vec3 v){
	v=fract(v*vec3(.113,.311,.181));
	v+=dot(v,v.yxz+23.31);
	return fract((v.x+v.z)*v.y);
}
float noise3(vec3 p){
	vec3 i=floor(p);vec3 t=fract(p);t=t*t*(3.-2.*t);
	vec3 x=vec3(1.,0.,0.);vec3 y=x.yxz;vec3 z=x.yzx;
	return mix(mix(mix(hash3(i),hash3(i+x),t.x),mix(hash3(i+y),hash3(i+x+y),t.x),t.y),mix(mix(hash3(i+z),hash3(i+x+z),t.x),mix(hash3(i+y+z),hash3(i+vec3(1.)),t.x),t.y),t.z);
}
float haze(vec3 v){
	return noise3(v)*.61+noise3(v*2.31+1.62)*.264+noise3(v*5.42+3.12)*.126;
}
float brush(vec2 p,vec2 r){vec2 q=p/r;return exp(-dot(q,q));}
float strip(float x,float width,float softness){return 1.-smoothstep(width-softness,width+softness,abs(x));}


vec3 forest_print(vec3 p,float seed,float lod){
	// A shared scale for the smock, trouser legs, crown and pouches.
	vec3 v=p*vec3(12.,18.,13.)+vec3(seed*21.,.293,seed+.847);
	float t=haze(v);
	float g=noise3(v*1.85+vec3(2.52,.73,1.3));
	float aa=.021+lod*.037;
	float islands=smoothstep(.513-aa,.513+aa,t+.193*(g-.43));
	float light=smoothstep(.628-aa,.628+aa,haze(v+vec3(.37,17.,.22)));
	float soil=smoothstep(.649-aa,.649+aa,g*.69+t*.395);
	vec3 col=mix(vec3(.088,.106,.058),vec3(.034,.048,.025),islands);
	col=mix(col,vec3(.152,.135,.079),light);
	col=mix(col,vec3(.029,.024,.016),soil);
	return col;
}
"""
const PATCH="""
float cross_badge(vec2 v,float d){
	float a=strip(v.x,.007,d)*strip(v.y,.021,d);
	float b=strip(v.y,.007,d)*strip(v.x,.021,d);
	return max(a,b);
}
vec3 issued_colors(vec3 c,vec3 p,float d,inout float rough,inout float metal) {
	float x=abs(p.x);
	float y=p.y;
	float hem=strip(y-(long_coat?.918:.95),.005,d);
	float near_collar=smoothstep(1.407,1.503,y);
	float arm=smoothstep(.187,.261,x);
	float centre=1.-arm;
	float front=smoothstep(-.031,.042,p.z)*centre;
	c*=1.-.11*hem-.093*near_collar;
	float badge=0.;
	float tape=0.;
	float panel=0.;
	if(duty==1||duty==7){
		// The clinic tunic has a double-edged V, a breast pocket and badge.
		if(duty==1){
			float v=(y-1.333)-1.13*x;
			c*=1.-front*(.44*smoothstep(-.008,.001,v)+.36*strip(v+.012,.003,d));
			vec2 q=p.xy-vec2(.093,1.271);
			float patch=strip(q.x,.044,d)*strip(q.y,.054,d)*front;
			c*=1.-patch*.19;
			c=mix(c,vec3(.528,.532,.408),patch*strip(q.y-.043,.007,d)*.84);
			badge=cross_badge(q,d)*patch;
		}else{
			vec2 cloth=p.xy*vec2(26.,18.);
			float rib=strip(fract(cloth.x)-.5,.047,d*27.);
			c*=1.-.37*rib-.134*strip(fract(cloth.y)-.5,.053,d*18.);
		}
	}else if(duty==3||duty==6){
		// Two reflective strips on the turnout coat. On arms, bands follow
		// distance down the rest sleeve instead of cutting horizontally.
		float along=length(vec2(x-.187,y-1.427));
		float a=mix(y,1.51-along,arm);
		float edge=abs(a-(duty==3?1.036:1.155));
		if(duty==3)edge=min(edge,abs(a-1.298));
		tape=strip(edge,.036,d);
		c=mix(c,vec3(.488,.448,.113),tape*.92);
		tape*=strip(edge,.021,d);
		panel=front*strip(p.x-.101,.051,d)*strip(y-1.351,.036,d);
		c=mix(c,vec3(.29,.296,.242),panel*.93);
		badge=panel*cross_badge(p.xy-vec2(.101,1.353),d);
	}else if(duty==2||duty==4){
		float yoke=smoothstep(1.335,1.34,y)*centre+strip(x-.277,.033,d)*.72;
		c*=1.-.29*yoke;
		vec2 q=vec2(x-.097,y-1.28);
		float pocket=strip(q.x,.051,d)*strip(q.y,.052,d)*front;
		c*=1.-.154*pocket-.387*strip(q.y-.025,.006,d)*pocket;
		tape=strip(y-1.373,.0065,d)*centre*.84;
		if(duty==4)c=mix(c,vec3(.18,.162,.113),tape);
		else{
			float crest=strip(p.x+.102,.031,d)*strip(y-1.318,.035,d)*front;
			c=mix(c,vec3(.254,.214,.119),crest*.88);
			metal=max(metal,crest*.42);
		}
	}else if(duty==8){
		float epaulette=strip(x-.29,.048,d)*strip(y-1.358,.078,d);
		float l=dot(c,vec3(.3,.5,.2));
		c=forest_print(p,hue,float(level))*clamp(.432+l*5.8,.447,1.43);
		c*=1.-.34*epaulette-.31*strip(x-.016,.009,d)*front;
		vec2 f=vec2(x-.275,y-1.371);
		float patch=strip(f.x,.029,d)*strip(f.y,.033,d);
		c=mix(c,vec3(.204,.185,.116),patch*strip(f.y,.017,d));
	}else if(duty==9){
		float trail=length(vec2(x-.193,y-1.48));
		float piping=strip(trail-.177,.009,d)*arm;
		c=mix(c,vec3(.442,.41,.303),.77*piping);
		c*=1.-.341*smoothstep(1.334,1.412,y+arm*.21);
		c*=1.-.61*front*strip(p.x,.007,d);
	}else if(duty==10){
		float yoke=strip(y-1.382,.005,d);
		float buttons=strip(x-.066,.007,d)*strip(mod(y+.027,.057)-.028,.007,d);
		c=mix(c,vec3(.582,.55,.468),.376);
		c*=1.-.69*front*max(yoke,buttons);
	}else if(duty==5){
		float apron=front*max(strip(p.x,.134,d)*(1.-smoothstep(1.32,1.33,y)),strip(x-.114,.016,d)*smoothstep(1.25,1.32,y));
		c=mix(c,vec3(.047,.087,.075),apron*.856);
	}
	c=mix(c,vec3(.232,.028,.019),badge*.91);
	float reflect=tape*.78;
	c=mix(c,vec3(.459,.455,.377),reflect);
	rough=mix(rough,.476,reflect);
	metal=max(metal,.185*reflect);
	return c;
}
"""
const FIT="""
uniform int duty=-1;
uniform float hue=0.;
uniform bool long_coat=false;
const int level=0;
"""+WEAVE+PATCH

static func source():
	var code=FileAccess.get_file_as_string("res://fever_surface.gdshader")
	return code.replace("// DUTY_WEAVE",WEAVE).replace("// DUTY_PATCH",PATCH).replace("// STREET_SURFACE",preload("res://city_textile.gd").SURFACE)
