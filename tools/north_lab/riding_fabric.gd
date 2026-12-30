extends RefCounted
# Coordinates are bound to the garment, not to a camera or bone position.
# All three first-person arms and both world skins share this wrist pattern.
const ARM="""
uniform int road_cut=0;
uniform bool road_mitts=false;

vec3 road_grip(vec3 c,vec3 mm,float aa){
	// A low hard shell over the four dorsal pads. The hook-and-loop
	// strap turns back towards the thumb with a short coloured tab.
	float back=1.-smoothstep(-10.,3.,mm.x);
	float guard=length(vec2(mm.z-91.+.054*abs(mm.y),mm.y*.262));
	float shell=1.-smoothstep(13.-aa,17.+aa,guard);
	float welt=trace_arm(guard-16.,1.8,aa);
	float ribs=trace_arm(mm.z-52.-.17*mm.y,1.92,aa)+trace_arm(mm.z-61.-.17*mm.y,1.92,aa);
	float arch=length(vec2(mm.z-91.,mod(mm.y+3.,20.)-10.));
	float pad=1.-smoothstep(7.5-aa,9.1+aa,arch);
	vec3 hide=mix(c,c*.52+vec3(.052,.056,.062)*(.96-pad*.647),shell*back);
	hide*=1.+back*(.65*ribs-.28*welt);
	// Separate the thumb gusset from the padded palm on a closed grip.
	float turn=mm.y+.32*mm.z-42.5;
	float seam=trace_arm(turn,1.25,aa);
	float sew=trace_arm(turn+2.45,.63,aa)*(.52+.48*sin(mm.z*1.57));
	float crown=trace_arm(mm.z-54.,37.,aa)*smoothstep(-3.,7.,mm.x);
	hide*=1.+crown*(.29*sew-.43*seam+.36*smoothstep(-3.,5.,turn));
	float belt=mm.z-13.-.048*mm.y;
	float tab=trace_arm(belt,7.4,aa)*smoothstep(14.,20.,mm.y);
	hide=mix(hide,vec3(.246,.030,.018),tab);
	hide=mix(hide,vec3(.254,.233,.201),trace_arm(belt+3.,.67,aa)*tab);
	return hide;
}

// Raise just the welts, gathered folds and stitching in view space. The
// pattern itself stays in wrist coordinates through movement and recoil.
vec3 cuff_relief(vec3 n,vec3 point,float mm){
	vec3 a=cross(dFdy(point),n);
	vec3 b=cross(n,dFdx(point));
	float det=dot(dFdx(point),a);
	vec3 grad=a*dFdx(mm)+b*dFdy(mm);
	return normalize(n-.001*sign(det)*grad/max(1.e-12,abs(det)));
}

void road_cuff(vec3 dye,vec3 limb,float aa,vec3 point,inout vec3 n,inout vec3 c,inout float rough,inout float spec){
	vec3 m=limb*1000.;
	float edge=m.z-.094*m.y;
	float top=smoothstep(-14.,11.,-m.x+.27*m.y);
	float rim=trace_arm(edge-37.,1.75,aa);
	float finish=trace_arm(edge-32.,.94,aa);
	float rib=sin(m.y*2.52+m.x*.85)*(1.-smoothstep(.58,1.72,aa));
	float band=1.-smoothstep(35.-aa,37.+aa,edge);
	float fall=m.z+.373*m.y+.0084*m.y*m.y+.26*m.x;
	float pressure=trace_arm(fall-78.,41.,aa)+trace_arm(fall-193.,45.,aa);
	float crease=sin(fall*.19+.78*sin(fall*.13))*.65+.35*cos(fall*.318+.03*m.x);
	float fine=1.-smoothstep(.75,1.87,aa);
	float seam=m.y-.077*m.z+6.6;
	float thread=.5+.5*cos(edge*1.22);
	float darts=trace_arm(abs(seam)-6.,.95,aa)*thread*fine;
	float lift=pressure*crease*(road_cut==3?.38:.81)-.72*rim+.23*finish;
	c=dye;
	spec=.355;
	rough=.71;
	if(road_cut==1){
		// Tapered brass zipper terminating at a turned leather cuff.
		float run=trace_arm(edge-81.,59.,aa)*top;
		float zip=trace_arm(seam,2.48,aa)*run;
		float teeth=.6+.4*sin(edge*2.6)*fine;
		float pull=trace_arm(edge-48.,12.,aa)*trace_arm(seam+2.1,4.,aa)*top;
		pull*=1.-trace_arm(edge-43.,3.7,aa)*trace_arm(seam+2.1,1.7,aa);
		c*=1.-.29*band+.374*finish-.73*trace_arm(seam,5.2,aa)*run+.81*darts*run;
		c=mix(c,vec3(.237,.211,.17),zip*teeth);
		c=mix(c,vec3(.29,.247,.184),pull);
		lift+=.42*zip+.82*pull-.47*trace_arm(abs(seam)-4.1,1.1,aa)*run;
		rough=.528-.153*max(zip,pull);
	}else if(road_cut==2){
		// Form the red shoulder panel around the outside of the forearm.
		float yoke=edge+.37*m.y-.22*m.x;
		float line=yoke-94.;
		float panel=smoothstep(2.,6.,line)*top;
		float welt=trace_arm(line,3.17,aa)*top;
		float channel=trace_arm(line+5.,.75,aa)*top;
		float holes=cos(.994*m.y+.37*m.x)*cos(yoke*.917);
		float perf=smoothstep(.46,.97,holes)*fine*panel;
		c=mix(c,vec3(.265,.038,.026),panel);
		c=mix(c,vec3(.519,.46,.391),welt);
		c*=1.-.39*band+.52*finish-.35*channel-.39*perf;
		rough=.63+.14*perf-.214*welt;
		lift+=.61*welt-.313*channel-.035*perf;
	}else if(road_cut==3){
		c*=1.-.21*band+.76*trace_arm(seam,1.32,aa)*top;
		lift+=.18*trace_arm(seam,1.32,aa)*top;
	}else{
		c*=1.+band*(.221*rib-.47)+finish*.206;
		lift+=.088*rib*band;
	}
	c*=1.-.51*rim+.067*pressure*crease+.09*trace_arm(edge-41.,2.,aa);
	n=cuff_relief(n,point,lift);
}
"""

const COAT="""
float road_flags(vec2 v,vec2 size,float radius,float aa){
	float e=panel_sdf(v,size)-radius;
	return 1.-smoothstep(-aa*.6,aa*.6,e);
}
float road_teeth(float d,float h,float aa){
	float zipper=sewn(d,.0036,aa);
	float tooth=sin(h*1521.+d*211.)*(1.-smoothstep(.00076,.0022,aa));
	return zipper*(.834+.144*tooth);
}

float road_rivet(vec2 v,float aa){
	float d=length(v);
	return sewn(d-.0047,.0023,aa)+.33*sewn(d,.0021,aa);
}

vec3 road_relief(vec3 p,float aa){
	float x=abs(p.x);
	float arm=smoothstep(.142,.218,x);
	float front=smoothstep(-.06,.018,p.z);
	float chest=front*(1.-arm);
	float arc=p.y+.23*abs(p.z+.074)+.347*x;
	float ridges=cos(arc*73.)*.32+.31*sin(arc*107.+sin(p.x*58.));
	ridges*=smoothstep(.139,.187,x)+.38*sewn(p.y-.998,.057,aa);
	float sleeve=sin(arc*209.+p.x*65.)*sewn(x-.417,.067,aa)*.217;
	float zip=road_cut==1?-p.x+.026+clamp((p.y-1.255)*.36,-.043,.083):p.x+.002;
	float tooth=road_cut==3?0.:sewn(zip,.011,aa)*chest;
	if(road_cut==1)tooth*=sewn(p.y-1.161,.23,aa);
	float welt=sewn(abs(zip)-.0082,.003,aa)*tooth;
	float line=needle(abs(zip)-.009,p.y,.004,.001,aa);
	// Compression fans out from the lower arms towards the fastener.
	// Use the same continuous coordinates on the front, sides and back.
	float waist=sewn(p.y-1.114,.179,aa)*smoothstep(.02,.116,x)*(1.-arm);
	float diagonal=p.y-.37*x+.036*sin(21.*p.x+7.*p.y);
	float fold=sin(diagonal*97.+2.48*sin(p.y*37.))*waist;
	float tension=cos(139.*p.x+18.*p.y+3.3*sin(28.*p.y))*.36*sewn(x-.114,.087,aa);
	float pleat=arm*(.12*ridges+.185*sleeve)+.087*fold+.075*tension;
	float light=1.+(ridges*.096+sleeve*.14+fold*.139+tension*.17)*(road_cut==3?.31:1.);
	light*=1.+tooth*(.526*line-.123*welt+.22*cos(1521.*p.y)*(1.-smoothstep(.001,.003,aa)));
	light*=1.-.23*sewn(x-.191,.024,aa)*sewn(p.y-1.305,.066,aa);
	return vec3(.113*sign(zip)*welt,pleat,light);
}

vec3 road_top(vec3 p,vec3 dye,vec3 original,float aa,inout float gloss,inout float metal){
	float x=abs(p.x);
	float h=p.y;
	float u=p.z;
	float front=smoothstep(-.082,-.017,u);
	float arm=smoothstep(.177,.238,x);
	float back=1.-smoothstep(-.159,-.098,u);
	float chest=front*(1.-arm);
	float waist=h-.972+.008*cos(12.*x);
	float axilla=x-.145+.59*max(.0,1.23-h);
	float ridge=smoothstep(1.34,1.48,h)*smoothstep(.078,.185,x);
	float shoulder=sewn(h-1.398+max(.0,x-.215)*.786,.072,aa)*smoothstep(.155,.202,x);
	float collar=sewn(h-1.479-.35*x,.058,aa)*(1.-smoothstep(.086,.116,x));
	float zip=p.x+.002;
	float light=clamp(.485+dot(original,vec3(.25,.66,.09))*3.47,.39,1.57);
	float shade=.706+.251*light+.09*ridge;
	float zipper=0.;
	float studs=0.;
	float selvedge=0.;
	vec3 felt=dye;
	vec3 hide=vec3(.014,.013,.014);
	vec3 piping=vec3(.585,.518,.399);
	vec3 red=vec3(.289,.042,.028);
	float knit=sin(758.*p.x+342.*u)*(1.-smoothstep(.0012,.0036,aa));
	float flap=abs(p.x+.003)-.105;
	if(road_cut==1){
		// An asymmetric zip, overlapping collar, small snaps and two
		// slant pockets. Keep the back panel clean along the spine.
		gloss=.515;
		float lap=abs(p.x-.003)-clamp((h-1.206)*.47,.0,.129);
		float tipped=sewn(h-1.363,.147,aa)*chest;
		float label=sewn(lap,.0025,aa)*tipped;
		zip=-p.x+.026+clamp((h-1.255)*.36,-.043,.083);
		float run=sewn(h-1.166,.246,aa)*chest;
		float pocket=h-1.098-.895*flap;
		float pocket_edge=sewn(flap,.049,aa)*chest;
		shade*=1.+.226*label-.331*sewn(lap-.009,.003,aa)*tipped;
		float inside=chest*smoothstep(-aa,aa,-lap)*smoothstep(1.225,1.263,h);
		felt=mix(felt,vec3(.013,.014,.018),inside);
		float facing=sewn(x-.041,.0021,aa)*sewn(h-1.398,.068,aa);
		shade*=1.+.426*facing*inside;
		shade*=1.-.61*sewn(zip,.0102,aa)*run-.48*sewn(pocket,.012,aa)*pocket_edge;
		zipper=road_teeth(zip,h,aa)*run+.72*road_teeth(pocket,x,aa)*pocket_edge;
		studs+=front*road_rivet(vec2(x-.172,h-1.418),aa);
		float across=h-1.349+.347*x;
		selvedge+=back*sewn(across,.0026,aa);
		selvedge+=sewn(h-.983,.0028,aa)*(1.-arm);
		selvedge+=.79*sewn(x-.127+.045*cos(h*6.),.0024,aa)*back;
		shade+=needle(h-.988,p.x,.005,.0009,aa)*.56;
		felt=mix(felt,hide,shoulder*.256+collar*.35);
	}else if(road_cut==2){
		gloss=.532;
		float track=h-1.303-.286*min(x,.205)+max(.0,x-.205)*.814;
		float yoke=smoothstep(-aa,aa,track)*smoothstep(.109,.143,x)*(1.-collar);
		float spine=h-1.305+.124*x;
		float guard=sewn(h-1.257,.084,aa)*smoothstep(.301,.337,x);
		felt=mix(felt,red,clamp(yoke+.8*guard,.0,1.));
		felt=mix(felt,piping,sewn(track,.0051,aa)*(1.-back)*smoothstep(.026,.04,x));
		felt=mix(felt,piping,back*sewn(spine,.0057,aa)*(1.-arm));
		float badge=road_flags(vec2(p.x+.085,h-1.286),vec2(.030,.007),.005,aa)*chest;
		felt=mix(felt,red,badge);
		float letters=sewn(p.x+.092+(h-1.286)*.47,.0026,aa)+sewn(p.x+.084+(h-1.286)*.47,.0026,aa)+sewn(p.x+.076+(h-1.286)*.47,.0026,aa);
		felt=mix(felt,piping,badge*letters*.84);
		float groin=sewn(axilla,.019,aa)*sewn(h-1.161,.127,aa);
		felt=mix(felt,hide,clamp(shoulder*.72+groin+.8*collar,.0,1.));
		shade*=1.+(.214*knit-.083)*(shoulder+guard);
		float detail=sewn(h-1.359+.99*max(.0,x-.237),.031,aa)*arm;
		shade*=1.-detail*.216*(.5+.5*sin(h*437.+x*231.))*(1.-smoothstep(.002,.008,aa));
		zipper=.654*road_teeth(zip,h,aa)*chest;
		selvedge=sewn(zip,.011,aa)*chest+.7*sewn(h-1.132-flap,.008,aa)*sewn(flap,.052,aa)*chest;
		selvedge+=sewn(waist,.011,aa)*(1.-arm);
	}else if(road_cut==3){
		gloss=.722;
		float seam_a=x-.045-(1.479-h)*.68;
		float seam_b=x-.124+.033*cos(9.14*h);
		float seam=mix(seam_b,seam_a,smoothstep(1.281,1.355,h));
		// Flatlock stitching, elastic cuffs and vented side panels.
		felt=mix(felt,hide,clamp(.54*smoothstep(.0,.011,seam)*(1.-arm)*smoothstep(-.21,-.16,u)+collar,.0,1.));
		felt=mix(felt,vec3(.205,.214,.236),sewn(seam,.0014,aa)*.83);
		selvedge=sewn(seam-.0045,.0017,aa)+sewn(h-.957,.002,aa);
		selvedge+=sewn(x-.364,.005,aa);
		float rib=sewn(p.x-.075+.44*(h-1.327),.0026,aa)+sewn(p.x-.066+.44*(h-1.327),.0026,aa);
		felt=mix(felt,piping,rib*sewn(h-1.327,.009,aa)*chest);
		shade+=.168*needle(seam+.003,h,.003,.0009,aa);
	}else{
		gloss=.632;
		float cuff_edge=clamp(collar+sewn(waist+.027,.036,aa)*(1.-arm),.0,1.);
		float gusset=road_flags(vec2(x-.11,h-1.109-.437*flap),vec2(.043,.009),.008,aa)*chest;
		float pocket=road_flags(vec2(p.x-.277,h-1.334+.85*(x-.277)),vec2(.029,.052),.013,aa);
		float sleeve=sewn(p.x-.274,.033,aa)*sewn(h-1.37+.823*(x-.277),.0052,aa);
		felt=mix(felt,hide,cuff_edge*.792);
		felt=mix(felt,vec3(.142,.042,.024),sleeve);
		shade*=1.+cuff_edge*knit*.251+.235*pocket+.351*gusset;
		zipper=.838*road_teeth(zip,h,aa)*chest;
		selvedge=sewn(zip,.0094,aa)*chest+.81*sewn(h-1.094-.437*flap,.0032,aa)*sewn(flap,.049,aa)*chest;
		selvedge+=sewn(p.x-.252,.003,aa)*pocket;
	}
	float glint=clamp(studs+zipper,.0,1.);
	metal=.675*glint;
	gloss=mix(gloss,.319,glint);
	float seam=sewn(axilla,.0029,aa)*sewn(h-1.225,.167,aa);
	felt*=max(.28,shade*(1.-.343*selvedge-.22*seam));
	return mix(felt,vec3(.204,.187,.158),glint);
}

vec3 road_legs(vec3 p,vec3 dye,vec3 original,float aa,inout float gloss,inout float metal){
	float x=abs(p.x);
	float h=p.y;
	float u=p.z;
	float knee=h-.466;
	float mid=.148-(h-.46)*.132;
	float front=smoothstep(-.067,-.008,u);
	float side=sewn(u+.067,.0024,aa);
	float back=1.-smoothstep(-.131,-.058,u);
	float leg=abs(x-mid);
	float hem=sewn(h-.187,.0032,aa);
	float shade=clamp(.743+dot(original,vec3(.287,.59,.117))*3.11,.51,1.51);
	vec3 felt=dye;
	float seam=sewn(u+.071,.007,aa);
	float stitches=needle(u+.061,h,.004,.00083,aa)+needle(u+.079,h,.004,.0008,aa);
	float folds=sewn(h-.489+leg*.21,.107,aa);
	float belt=sewn(h-.898,.021,aa);
	float welt=sewn(h-.739-.346*(x-.079),.0046,aa)*front*sewn(x-.14,.064,aa);
	if(road_cut==5){
		gloss=.543;
		float brace=road_flags(vec2(x-mid,knee),vec2(.031,.052),.025,aa)*front;
		float outer=road_flags(vec2(x-mid,knee),vec2(.036,.061),.034,aa)*front;
		float gusset=sewn(h-.594,.044,aa)*front;
		float stripe=sewn(leg-.063+.08*knee,.006,aa)*sewn(knee,.103,aa)*front;
		felt=mix(felt,vec3(.011,.012,.014),outer);
		felt=mix(felt,vec3(.066,.063,.06),brace);
		felt=mix(felt,vec3(.279,.038,.027),stripe);
		shade*=1.+gusset*(.27*cos(h*439.)*(1.-smoothstep(.001,.007,aa))-.25);
		shade*=1.-brace*.6*sewn(fract((h+.03*leg)*80.)-.5,.159,aa*53.)*sewn(leg-.024,.014,aa)*sewn(knee,.023,aa);
		shade*=1.-.37*sewn(knee,.127,aa)*back;
	}else if(road_cut==6){
		gloss=.441;
		float turned=sewn(h-.529+.23*leg,.0036,aa);
		shade*=1.+.193*folds-.446*turned+.089*seam;
		float ankle=sewn(h-.273,.068,aa)*smoothstep(.152,.176,x);
		metal=road_teeth(u+.044,h,aa)*ankle;
		felt=mix(felt,vec3(.31,.31,.323),metal);
	}else{
		gloss=.823;
		float chalk=front*(.234*folds+.164*sewn(h-.676,.059,aa));
		float thread=clamp(stitches+needle(h-.193,p.x,.004,.0009,aa)+.53*welt,.0,1.);
		felt=mix(felt,vec3(.416,.252,.103),thread*.674);
		felt+=vec3(.053,.069,.083)*chalk;
		float edge=panel_sdf(vec2(x-.094,h-.774),vec2(.048,.063));
		felt=mix(felt,vec3(.207,.143,.074),back*sewn(edge,.00172,aa));
		shade*=1.-.173*back*sewn(edge,.005,aa);
	}
	shade*=1.-.316*side-.29*hem-.364*welt-.29*belt;
	return felt*shade;
}
"""
