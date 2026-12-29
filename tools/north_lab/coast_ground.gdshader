shader_type spatial;
render_mode cull_disabled;
// @field_blend
uniform vec4 lines[16];
uniform int count;
uniform vec2 mine_mouth;
uniform vec4 weather; // annual season, snow depth, road film, black ice
uniform vec2 pad;
uniform int port;
uniform vec4 root_box;
uniform sampler2D root_field : filter_linear_mipmap, repeat_disable;
uniform vec4 borough; // XZ origin and the longitudinal street axis
uniform vec4 lanes[8];
uniform int lane_count;
uniform vec4 aprons[5];
uniform int apron_count;
uniform bool town_paving;
uniform sampler2D parcel_map : filter_linear_mipmap, repeat_disable;
uniform float boulevard_extent;
uniform bool quay_front;
uniform vec2 service_z;
uniform vec4 quay_streets[17];
uniform sampler2D quay_paths : repeat_disable, filter_linear_mipmap;
uniform bool western;
uniform sampler2D west_walk : repeat_disable, filter_linear_mipmap;
varying vec3 w;
// Never mix unrelated world UVs. Each exposure gets its own gradient,
// then the rock reflectance is blended across the fold.
vec3 cleavage(vec2 pos,float vein,out vec3 mineral){
	vec2 warp=land_map(pos*.0187).xy-.5;
	vec3 gneiss=sample_bed(gneiss_map,gneiss_nr,pos+warp*2.76,gneiss_metres*1.62,vein,mineral);
	vec3 bank=texture(gneiss_map,(pos+warp*4.)/53.).rgb;
	return mix(gneiss,bank*vec3(.827,.918,1.01),.42);
}
float seam_bed(float along){
	return (1.-smoothstep(.134,.401,abs(fract(along)-.5)))*(1.-smoothstep(.18,.993,fwidth(along)));
}
void vertex(){
	w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y-=.016;
}
void fragment(){
	vec2 p=w.xz;
	float rd=50.;
	float along=0.;
	for(int i=0;i<count;i++){
		vec2 d=lines[i].zw-lines[i].xy;
		vec2 a=p-lines[i].xy;
		float f=clamp(dot(a,d)/dot(d,d),0.,1.);
		float r=length(a-f*d);
		if (r<rd){rd=r;along=length(d)*f;}
	}
	if (p.x>-306. && p.x<134. && p.y>-353. && p.y<299. && rd>5.55) discard;
	vec3 norm=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	vec3 face=norm*sign(dot(norm,NORMAL));
	float rock_angle=1.-abs((INV_VIEW_MATRIX*vec4(face,0.)).y);
	NORMAL=normalize(mix(normalize(NORMAL),face,.037+.243*smoothstep(.17,.67,rock_angle)));
	vec3 exposure=mat3(INV_VIEW_MATRIX)*NORMAL;
	float slope=1.-abs(exposure.y);
	vec3 mass=land_map(p*.0691);
	vec3 patch=land_map(p*.211);
	vec3 broad=land_map(p.yx*.0126);
	float a=patch.b;
	float b=mass.r;
	float c=land_map(p*.638).b;
	float d=broad.y;
	// Wind scours crests, filling the hollows to their lee. Warp both
	// scales in metric space so a repeating threshold never reads as a net.
	vec2 folded=p*.00178+vec2(.083,-.094)*sin(.007*p.yx+.0017*p);
	vec3 cirque=land_map(folded);
	vec2 rift=vec2(p.x-.29*p.y,p.y+.29*p.x)*.0047+.237*(cirque.rg-.5);
	vec3 flake=land_map(rift);
	float drift=.52*cirque.x+.31*flake.b+.17*d;
	float high=smoothstep(309.,481.,w.y+39.*(b-.5)+159.*(drift-.5));
	float snow=clamp(weather.y*6.+high,0.,1.);
	float wet=weather.z;
	float ice=max(weather.w,smoothstep(325.,455.,w.y)*.57);
	vec3 bed;
	vec3 base=pasture(p,mass,weather.x,1.-smoothstep(5.,8.,rd),wet,bed);
	// A damp, irregular margin of litter below roots bleeds into the
	// surrounding pasture. Paving, gravel and snowfall are applied above it.
	if(root_box.z>0.){
		vec2 edge=(p-root_box.xy)*root_box.zw;
		float zone=texture(root_field,edge+(patch.rg-.5)*root_box.zw*.724).r;
		float litter=smoothstep(.061,.953,zone+.281*(b-.552)+.241*(a-.473));
		float fall=smoothstep(1.36,2.23,weather.x);
		vec3 mulch=mix(vec3(.084,.067,.032),vec3(.132,.071,.029),fall);
		vec3 bark=mulch*(.76+.373*c+.243*d)*(.95-.34*wet);
		base=mix(base*(1.-.173*zone),bark,litter*.784);
		bed.b-=.127*litter;
	}
	float cliffs=smoothstep(.043,.197,slope+.105*(d-.5)+high*.072+.073*(a-.5)+high*.103*(cirque.g-.5));
	if(cliffs>.0){
		vec3 mineral;
		vec3 gneiss=cleavage(p,mass.r,mineral);
		float side=smoothstep(.115,.48,slope);
		if(side>.0){
			vec3 ax=exposure*exposure;
			float east=ax.x/max(ax.x+ax.z,.00001);
			vec3 mx, mz;
			vec3 gx=cleavage(vec2(w.z,w.y+.127*w.x),mass.r,mx);
			vec3 gz=cleavage(vec2(w.x,w.y+.117*w.z),mass.r,mz);
			gneiss=mix(gneiss,mix(gz,gx,east),side);
			mineral=mix(mineral,mix(mz,mx,east),side);
		}
		if(high>.0){
			float layer=w.y*.047+dot(p,vec2(-.0081,.014))+.91*cirque.g+.23*flake.r+.068*c;
			float slip=abs(fract(layer)-.5);
			float outcrop=smoothstep(.045,.21,slip+.036*d);
			float shale=mix(.703,.916,outcrop)*(.725+.314*cirque.b+.12*flake.g);
			gneiss*=mix(vec3(1.),vec3(.804,.88,.952)*shale,high);
		}
		base=mix(base,gneiss*(.73+.48*d)*(1.-.38*wet),cliffs);
		bed=mix(bed,mineral,cliffs);
	}
	float tidal=UV.x*(1.-smoothstep(-17.1,-14.1,w.y+.63*(b-.5)));
	if(tidal>.0){
		vec3 sand_n;
		vec3 shore=sample_bed(dune_map,dune_nr,p,dune_metres,mass.g,sand_n);
		float swash=1.-smoothstep(-17.96,-17.49,w.y+.124*(a-.5)+.157*(c-.5)+.039*sin(TIME*.8));
		shore*=vec3(1.-.491*swash,1.-.428*swash,1.-.329*swash)*(.838+.229*b+.086*d);
		sand_n.b-=.628*swash;
		sand_n.xy*=.69-.57*swash;
		base=mix(base,shore,tidal);
		bed=mix(bed,sand_n,tidal);
	}
	if(UV2.x>.001 && p.x< -2450. && p.y< -2600.){
		vec3 gravel_n;
		vec3 rounded=sample_bed(scree_map,scree_nr,p,scree_metres,mass.b,gravel_n);
		float shore=smoothstep(.077,.83,UV2.x+.14*(a-.45))*(1.-cliffs*.94);
		float flood=UV2.y;
		rounded*=mix(vec3(.781,.753,.711),vec3(.21,.396,.411),flood)*(.82+.37*d+.23*b);
		base=mix(base,rounded,shore);
		bed=mix(bed,gravel_n,shore);
		snow*=1.-smoothstep(.29,.74,flood);
	}
	// Oblique bedding, runoff and dark wet rock at the spill. Local
	// coordinates preserve the fine ledges without a mountain-wide tile.
	if(p.x< -2700. && p.x> -3100. && p.y< -3770. && p.y> -4060.){
		vec2 r=p+vec2(2900.,3960.);
		float vicinity=(1.-smoothstep(137.,195.,abs(r.x)))*smoothstep(-97.,-48.,r.y)*(1.-smoothstep(120.,186.,r.y));
		if(cliffs*vicinity>.001){
			float h=w.y-174.;
			float fault=r.x+r.y*.23;
			vec3 grain=land_map(vec2(fault*.029,h*.042));
			float height=h+fault*.11+2.96*sin(fault*.056)+sin(fault*.148)*.85+2.115*sin(h*.13+fault*.034)+3.27*(grain.g-.5)+1.58*(grain.b-.49);
			float seam=fract(height/12.741);
			float ledge=smoothstep(.057,.27,seam)*(1.-smoothstep(.361,.584,seam));
			float fissure=1.-smoothstep(.007,.062+min(.11,fwidth(height)*.065),abs(seam-.218));
			vec2 vein=vec2(r.x+r.y*.56+grain.x*1.8,h)*vec2(.133,.017);
			vec3 veins=land_map(vein);
			float joint=1.-smoothstep(.012,.137,abs(veins.x-.372));
			float spray=1.-smoothstep(18.,56.,length(vec2(r.x,r.y*.545))+.096*h);
			float run=smoothstep(.33,.749,veins.g*.673+.49*grain.b);
			vec3 slab=base*mix(vec3(1.145,.965,.775),vec3(.732,.813,.924),smoothstep(.17,.78,grain.x));
			slab*=.947+.189*ledge+.237*veins.r-.267*fissure-.53*joint*grain.y;
			slab=mix(slab,slab*vec3(.473,.647,.71),spray*(.47+.51*run));
			float moss=smoothstep(.311,.73,.61*grain.r+.52*a)*(1.-smoothstep(.39,1.14,slope))*run;
			slab=mix(slab,vec3(.073,.081,.034)*(.62+.64*b),moss*.84);
			base=mix(base,slab,vicinity*cliffs);
			bed.b-=.416*spray*run*cliffs;
		}
		if(UV.y>.01){
			vec3 grit_n;
			vec3 scuff=sample_bed(scree_map,scree_nr,p*.946,scree_metres,mass.b,grit_n);
			float inner=abs(UV.x+.37*(d-.423));
			float track=UV.y*(1.-smoothstep(.68,1.96,inner+.47*(c-.44)+.76*(a-.44)));
			vec3 dust=mix(vec3(.174,.115,.069)*(.82+.44*b),scuff*vec3(1.049,.84,.695),.417+.33*a);
			base=mix(base,dust*(1.-wet*.37),track);
			bed=mix(bed,grit_n,track);
			snow*=1.-track*.603;
		}
	}
	if(mine_mouth.x<0. && distance(p,mine_mouth)<18.){
		vec2 haul=vec2(mine_mouth.x-p.x,p.y-mine_mouth.y);
		float skirt=max(abs(haul.x-.63)-1.73,max(-haul.y-1.2,haul.y-10.4));
		float gravel=1.-smoothstep(-.55,3.,skirt+.91*(a-.47)+1.1*(d-.34)+.33*c);
		vec3 yard_normal;
		vec3 scree=sample_bed(scree_map,scree_nr,p*.91,scree_metres,mass.b,yard_normal);
		base=mix(base,scree*vec3(.76,.673,.583)*(.651+.38*b+.21*c)*(1.-wet*.43),gravel);
		bed=mix(bed,yard_normal,gravel);
	}
	float apron=0.;
	if(port>0){
		vec2 q=p-pad;
		vec2 ext=port==2?vec2(71.,106.):vec2(25.,25.);
		if(port==2) q.x+=41.;
		vec2 border=abs(q)-ext;
		apron=1.-smoothstep(-.08,.09,max(border.x,border.y));
		vec2 grid=abs(fract(q/3.7)-.5);
		float crack=smoothstep(.488,.499,max(grid.x,grid.y))*(1.-smoothstep(.086,.281,length(fwidth(p))));
		float grain=.816+.153*a+.176*b-.217*crack;
		base=mix(base,vec3(.192,.187,.161)*grain,apron);
		bed=mix(bed,vec3((patch.xz-.5)*.108,.88),apron);
	}
	float edge=abs(rd-4.14);
	float pave=1.-smoothstep(4.42,4.63,rd+.11*(a-.5));
	float shoulder=(1.-smoothstep(4.87,5.99,rd+.31*(c-.5)+.48*(a-.5)))*(1.-apron);
	float scree=max(shoulder,tidal*(1.-apron)*smoothstep(.49,.72,.53*b+.327*d+.143*a));
	if(scree>.0){
		vec3 rocks_n;
		vec3 rocks=sample_bed(scree_map,scree_nr,p,scree_metres,mass.b,rocks_n);
		base=mix(base,rocks*(1.-.322*wet),scree);
		bed=mix(bed,rocks_n,scree);
	}
	vec2 q=p-vec2(4650.,1500.);
	float ground_trail=0.;
	if(q.x>565. && q.x<614. && q.y>=84. && q.y<194.){
		// Continued from the middle estate driveway. Match QuayRidge.path_x.
		float t=q.y-84.;
		float path=abs(q.x-578.-8.*sin(t*.062)-.224*t);
		float wear=1.-smoothstep(.48,1.42,path+b*.49-.24);
		float groove=1.-smoothstep(.09,.47,abs(path-.47));
		ground_trail=max(wear,1.-smoothstep(2.,5.2,length(q-vec2(602.6,188.))+.72*a));
		vec3 mud=vec3(.192,.137,.084)*(.58+.84*c+.16*b-.23*groove);
		base=mix(base,mud,ground_trail);
	}
	float zebra=0.;
	float hardstand=apron;
	if(q.x>-222. && q.x<1007. && abs(q.y)<152.){
		float side=min(abs(q.x+110.),abs(q.x-165.));
		float lane=1.-smoothstep(3.28,3.45,side);
		float walk=1.-smoothstep(8.5,8.6,rd);
		if(abs(q.y)<44.95 && q.x>28. && q.x<151. && q.y<0.)walk=1.;
		if(abs(q.y)<14. && abs(q.x+65.)<13. && q.y>0.)walk=1.;
		bool civic=q.y>0. && q.y<42.0 && q.x> -99.0 && q.x< -33.0;
		if(civic || (q.y>0. && q.y<=20. && abs(q.x-51.)<2.1))walk=1.;
		if(abs(q.y)<12. && q.x>330.)walk=1.;
		// Continue the hard surface beneath the painted ambulance
		// lanes and emergency canopy, up to the existing tiled floor.
		if(q.y<0. && q.y>=-24. && abs(q.x-364.)<17.9)walk=1.;
		if(side<6.)walk=1.;
		if(abs(q.y)<68. && ((q.y<0. && q.x>375. && q.x<514.) || (q.y>0. && q.x>717. && q.x<925.))) walk=.84;
		vec2 slab=abs(fract(q/vec2(1.28,1.55))-.5);
		float joint=smoothstep(.476,.497,max(slab.x,slab.y));
		vec3 pavement=vec3(.207,.197,.173)*(.88+.28*b-.48*joint);
		if(q.y<0. && q.x>28. && q.x<151.){
			float grit=land_map(q*.091).r;
			float wear=smoothstep(.47,.84,.68*grit+.32*c);
			float stain=fract(sin(dot(floor(q/vec2(1.28,1.55)),vec2(2.33,5.83)))*1148.1);
			pavement*=.88+.14*stain-.29*wear;
			if(q.y< -21.)pavement*=.78;
			float tactile=min(abs(q.x-66.),abs(q.x-123.));
			if(tactile<1.47 && q.y> -5.51 && q.y< -4.96){
				pavement=mix(pavement,vec3(.305,.227,.101),.79);
				pavement*=.77+.23*step(.22,length(fract(q*9.)-.5));
			}
			// A service cut and short parallel bays divide the old sheet of
			// concrete. Retain a continuous clear pedestrian route at -13 m.
			float depth=-q.y;
			float access=abs(q.x-95.4);
			float path=min(tactile, min(abs(q.x-78.45),abs(q.x-102.96)));
			float white=smoothstep(.075,.77,grit*.53+.47*b);
			float dx=max(length(fwidth(q)),.014);
			float paint_strength=white*(1.-smoothstep(.105,.51,dx));
			vec3 curbstone=vec3(.298,.279,.243)*(.86+.25*a);
			if(depth>4.61 && depth<21.45 && q.x>49. && q.x<140.){
				// No high-frequency stripes far down the footway.
				float edge_strip=abs(depth-9.43);
				if(edge_strip<.85){
					float stagger=mod(floor(depth/.289),2.)*.5;
					vec2 brick=abs(fract(q/vec2(.61,.289)+vec2(stagger,0.))-.5);
					float seam=smoothstep(.417,.483,max(brick.x,brick.y))*(1.-smoothstep(.028,.27,dx));
					pavement=vec3(.202,.153,.121)*(.91+b*.34-seam*.33);
				}
				if(abs(edge_strip-.857)<.088 || abs(depth-15.358)<.12)pavement=curbstone;
				if(path<.93 && depth>8.456 && depth<19.7){
					pavement=mix(pavement,vec3(.281,.264,.22),.33+.35*white);
					if(abs(path-.86)<.063)pavement*=.72;
				}
				// Four stretches of parallel parking with breaks for rails,
				// the alley, the lamp columns and both existing crossings.
				float bay=100.;
				if(q.x>68.9 && q.x<81.2)bay=mod(q.x-68.9,6.15);
				if(q.x>86.53 && q.x<92.68)bay=q.x-86.53;
				if(q.x>98.12 && q.x<104.27)bay=q.x-98.12;
				if(q.x>110.53 && q.x<116.68)bay=q.x-110.53;
				if(bay<6.15 && depth<8.53){
					float tracks=1.-smoothstep(.095,.374,abs(abs(depth-6.627)-.851));
					pavement=vec3(.125,.121,.111)*(.88+.36*b-.18*tracks);
					float stamp=min(min(bay,6.15-bay),abs(depth-8.082));
					float line=1.-smoothstep(.045,.096+dx*.23,stamp);
					pavement=mix(pavement,vec3(.606,.575,.467),line*paint_strength);
					if(depth>8.212)pavement=curbstone*(.88+.12*c);
				}
			}
			if(depth>4.61 && depth<44.95 && q.x>73. && q.x<114.){
				float apron_x=abs(q.x-101.58);
				if(access<2.72 || (depth>38.23 && apron_x<2.74) || (depth>38.44 && depth<43.02 && q.x>95.4 && q.x<102.)){
					float drive_x=mix(access,apron_x,smoothstep(31.,44.,depth));
					float line=1.-smoothstep(.09,.416,abs(drive_x-.95)+.097*a);
					vec3 track=vec3(.122,.123,.108)*(.91+.26*grit-.27*line);
					if(depth<15.39 && depth>10.31){
						track=mix(track,pavement,.65);
						float bars=step(.72,fract(depth*.862))*step(.88,fract((q.x-95.42)*.66));
						track=mix(track,vec3(.605,.488,.199),bars*paint_strength);
					}else if(access>2.57 && depth<37.6)track=curbstone;
					pavement=track;
				}
				if(depth>33.54 && depth<43.35 && q.x>105.84 && q.x<112.63){
					float rim=min(abs(q.x-106.07),abs(depth-34.15));
					float hatch=max(step(.78,fract((q.x+q.y)*1.25))*step(q.x,107.1),1.-smoothstep(.036,.086,rim));
					pavement=mix(pavement,vec3(.565,.355,.115),hatch*paint_strength);
				}
			}
		}
		if(abs(rd-4.79)<.16 && (q.y>0. || abs(q.x-95.4)>2.72))pavement=vec3(.31,.296,.27);
		if(civic){
			float noise=land_map(q*.136).r;
			float wear=smoothstep(.13,.65,.52*noise+.48*a);
			float lane_x=abs(q.x+91.5);
			pavement*=.67+.31*wear;
			if(lane_x<3.77 && q.y<22.){
				float tracks=1.-smoothstep(.08,.46,abs(lane_x-1.08));
				pavement=mix(pavement,vec3(.108,.108,.101)*(.69+.48*noise-.29*tracks),.91);
				float borders=step(3.43,lane_x);
				float stop_line=step(.62,fract((q.x+q.y)*.85))*step(abs(q.y-18.),1.23);
				pavement=mix(pavement,vec3(.55,.35,.086),max(borders,stop_line)*wear);
			}
			if(q.x> -45. && q.y>9. && q.y<14.2){
				float line=step(.966,fract((q.x+45.)/2.85));
				if(q.y>14.)line=1.;
				pavement=mix(pavement,vec3(.59,.56,.48),line*wear);
			}
		}
		if(q.x>390. && q.x<727. && abs(q.y)>4.6){
			// Parallel parking on the promenade. Motor access cuts across
			// the kerb only at the three residential drives and repair doors.
			float spur=q.y>0. ? min(abs(q.x-493.),min(abs(q.x-578.),abs(q.x-669.))) :
				min(abs(q.x-535.),min(abs(q.x-433.5),abs(q.x-422.5)));
			float wear=smoothstep(.165,.72,c*.71+b*.29);
			if(spur<3.49 && abs(q.y)<12.){
				float tracks=1.-smoothstep(.1,.42,abs(spur-.94));
				pavement=vec3(.119,.116,.101)*(.9+.23*a-.23*tracks);
				pavement=mix(pavement,vec3(.407,.327,.121),step(3.32,spur)*wear);
			}else if(spur>5. && q.y>7.41 && q.y<10.62){
				float line=max(step(10.49,q.y),step(.978,fract((q.x-400.)/6.)));
				pavement=mix(pavement,vec3(.61,.568,.41),line*wear);
			}
			if(q.y< -8. && q.y> -20. && q.x>458. && q.x<494.){
				float stripe=max(step(.975,fract((q.x-460.)/6.)),step(3.16,mod(-q.y-8.,5.98)) * step(mod(-q.y-8.,5.98),3.28));
				pavement=mix(pavement,vec3(.51,.44,.28),stripe*wear);
			}
			if(q.y< -19. && q.y> -61. && q.x>394. && q.x<440.){
				float oil=land_map(q*.818).r;
				float path=abs(abs(q.x-433.5)-.9);
				float track=1.-smoothstep(.09,.45,path+.11*oil);
				float spill=1.-smoothstep(.4,2.7,length((q-vec2(413.,-41.))*vec2(1.22,.7))+oil);
				pavement*=1.-.29*track-.55*spill;
			}
		}
		base=mix(base,pavement,walk*(1.-apron));
		bed=mix(bed,vec3((patch.xz-.5)*.111,.91),walk*(1.-apron));
		hardstand=max(walk,apron);
		pave=max(pave,lane);
		float crosswalk=min(min(abs(q.x-66.),abs(q.x-123.)),min(abs(abs(q.x)-10.),abs(q.x+65.)));
		crosswalk=min(crosswalk,abs(q.x-894.));
		crosswalk=min(crosswalk,min(abs(q.x-418.),min(abs(q.x-525.),abs(q.x-627.))));
		crosswalk=min(crosswalk,min(abs(q.x+48.),abs(q.x+84.)));
		zebra=(1.-smoothstep(1.48,1.57,crosswalk))*step(abs(q.y),4.)*step(.37,fract(q.y*1.32))*smoothstep(.16,.6,c);
	}
	// White Tide. Cast concrete panels and worn yellow aprons fade to
	// coarse gravel, with tire tracks and the road itself drawn on top.
	if(abs(p.x-5720.)<190. && abs(p.y+3990.)<196.){
		vec2 yard=p-vec2(5720.,-3990.);
		vec2 rim=abs(yard)-vec2(164.8,127.4);
		float front=max(abs(yard.x)-46.5,abs(yard.y-149.)-26.);
		float pad_d=min(max(rim.x,rim.y),front)+.37*(c-.5)+.7*(d-.5);
		float apron_w=1.-smoothstep(.15,1.37,pad_d);
		float apron_a=1.-smoothstep(-2.,5.71,pad_d);
		if(apron_a>.0){
			vec3 gr;
			vec3 gravel=sample_bed(scree_map,scree_nr,p*.845,scree_metres,mass.b,gr);
			vec2 t=yard/vec2(5.31,3.76);
			t.x+=floor(t.y)*.5;
			vec2 seam=abs(fract(t+.5)-.5);
			float grout=1.-smoothstep(.001,.006+clamp(fwidth(t.y),.001,.04),min(seam.x,seam.y));
			float pigment=.9+.11*fract(sin(dot(floor(t),vec2(31.23,73.741)))*1854.16);
			vec3 slab=vec3(.207,.203,.183)*pigment*(.63+.45*d+.39*b+.14*c)*(1.-.54*grout);
			float scar=1.-smoothstep(23.,67.,length((yard-vec2(55.,-31.))*vec2(.91,1.))-10.*(a-.5)-16.*(d-.5));
			slab*=mix(vec3(1.),vec3(.42,.37,.34),scar);
			float strip=min(abs(abs(yard.x)-5.78)+step(yard.y,55.)*2.,abs(abs(yard.y-50.)-6.01)+step(-6.5,yard.x)*2.);
			float yellow=(1.-smoothstep(.055,.096+clamp(fwidth(yard.y),.0,.11),strip))*smoothstep(.16,.74,c);
			if(abs(yard.y-142.3)<.34 && abs(yard.x)<5.6)yellow=smoothstep(.28,.76,c);
			slab=mix(slab,vec3(.521,.362,.137),yellow);
			base=mix(base,mix(gravel*.68,slab,apron_w),apron_a);
			bed=mix(bed,mix(gr,vec3((patch.xy-.5)*.172,.824),apron_w),apron_a);
			hardstand=max(hardstand,apron_w);
		}
	}
	if(western){
		vec2 u=p-vec2(-5070.,150.);
		vec2 inn=abs(u-vec2(0.,-45.))-vec2(336.,221.);
		float margin=max(inn.x,inn.y);
		if(margin<8.){
			float xx=abs(u.x);
			float v=min(abs(xx-336.),min(abs(xx-238.),abs(xx-132.)));
			float h=min(min(abs(u.y+266.),abs(u.y+178.)),min(abs(u.y+93.),min(abs(u.y-89.),abs(u.y-176.))));
			float lane=max(min(v,h),margin);
			float edging=min(rd-4.48,lane-3.766);
			float walkway=1.-smoothstep(2.73,2.91,edging+.092*(b-.5));
			vec2 town_uv=(u+vec2(344.,274.))/vec2(688.,458.);
			float paving=texture(west_walk,town_uv).r;
			float plaza=step(18.,u.x)*step(u.x,121.)*step(-85.,u.y)*step(u.y,-8.);
			float sidewalk=max(paving,walkway)*(1.-smoothstep(7.,8.,margin));
			float size=mix(1.53,.81,plaza);
			vec2 f=p/size;
			f.x+=.5*mod(floor(f.y),2.);
			vec2 cut=abs(fract(f)-.5);
			float seam=(1.-smoothstep(.083,.37,length(fwidth(p))))*smoothstep(.472,.497,max(cut.x,cut.y));
			float rel=fract(dot(floor(f),vec2(.443,.677)));
			float mottled=.772+.204*a+.194*b+.095*rel-.138*seam-.061*d;
			vec3 granite=mix(vec3(.187,.174,.152),vec3(.244,.233,.206),plaza);
			float lip=1.-smoothstep(.062,.158,abs(edging-.16));
			vec3 sidewalk_col=granite*mottled*(1.+lip*.36);
			if(plaza>.5){
				float seam_band=1.-smoothstep(.144,.201,abs(abs(u.x-70.5)-6.35));
				sidewalk_col*=1.-seam_band*.516;
			}
			base=mix(base,sidewalk_col,sidewalk);
			bed=mix(bed,vec3((patch.xz-.5)*.166,.776),sidewalk);
			hardstand=max(sidewalk,hardstand);
			// Suppress intersecting edge and centre stripes in junctions.
			float short_gap=min(rd,h);
			float crossing=step(.0,min(v,short_gap))*step(max(v,short_gap),5.);
			float on_artery=step(abs(u.y),4.14);
			float across=min(min(v,abs(u.x-70.5)),abs(u.x+23.));
			float zebra_c=1.-smoothstep(1.37,1.57,min(abs(across-8.22),abs(u.x-70.5)));
			zebra=on_artery*zebra_c*step(.358,fract(u.y*1.425))*smoothstep(.19,.642,c);
			if(lane<rd){
				rd=lane;
				edge=abs(lane-3.473);
				pave=1.-smoothstep(3.691,3.822,lane+.065*(c-.5));
				along=v<h?u.y+267.:u.x+337.;
			}
			if(crossing>.5){edge=20.;along=0.;}
		}
	}
	// Local service streets share the surveyed terrain, frost, runoff
	// and breaks in the main road paint. A farm lane has earth shoulders
	// and paired wheel ruts, not a miniature arterial road.
	float secondary=.0;
	float ruts=.0;
	float gravel_lane=.0;
	if(quay_front && q.x> -214. && q.x<334.){
		float dist=min(abs(q.y-service_z.x),abs(q.y-service_z.y));
		float link=1.-smoothstep(1.956,2.083,dist+.084*(d-.5));
		if(link>.001 && pave<.981){
			float rut=1.-smoothstep(.082,.399,abs(dist-.891+.151*(a-.5)));
			vec3 worn=vec3(.137,.129,.113)*(.74+.28*b+.188*c)*(1.-.214*rut);
			base=mix(base,worn,link);
			hardstand=max(link,hardstand);
			ground_trail=max(ground_trail,link*min(1.,.494+rut));
			bed=mix(bed,vec3((patch.xz-.5)*.139,.777),link);
		}
	}
	if(quay_front && abs(q.y)>139. && abs(q.y)<286. && q.x> -214. && q.x<332.){
		// The avenue and its sloping service streets have one shared
		// asphalt bed. Measure the union before marking the lane edge.
		vec2 uv=(q+vec2(214.,286.))/vec2(546.,572.);
		float plot=texture(quay_paths,uv).r;
		float boundary=100.;
		float across=100.;
		float width=.0;
		vec2 meeting=vec2(100.);
		for(int i=0;i<17;i++){
			vec4 rect=quay_streets[i];
			vec2 rel=abs(q-rect.xy);
			vec2 term=rel-rect.zw;
			float f=max(term.x,term.y);
			if(rect.z>rect.w)meeting.x=min(meeting.x,f);
			else meeting.y=min(meeting.y,f);
			if(f<boundary){
				boundary=f;
				width=min(rect.z,rect.w);
				across=rect.z>rect.w?rel.y:rel.x;
			}
		}
		float throat=1.-smoothstep(.2,1.96,max(meeting.x,meeting.y));
		float top=1.-smoothstep(-.054,.072,boundary+.081*(a-.5));
		float path=1.-smoothstep(1.61,1.81,boundary+.211*(d-.489));
		path=max(plot,path)*(1.-smoothstep(284.5,286.,abs(q.y)));
		vec2 sheet=p/vec2(1.426,1.164);
		sheet.x+=mod(floor(sheet.y),2.)*.5;
		vec2 uv1=abs(fract(sheet)-.5);
		float grout=(1.-smoothstep(.077,.274,length(fwidth(p))))*smoothstep(.476,.499,max(uv1.x,uv1.y));
		float frost_line=1.-smoothstep(.047,.126,abs(boundary-.126));
		float patina=.712+.28*b+.065*a+.214*d+.07*fract(dot(floor(sheet),vec2(.3417,.612)));
		vec3 flags=vec3(.205,.197,.172)*patina*(1.-.18*grout+.326*frost_line);
		base=mix(base,flags,path);
		bed=mix(bed,vec3((patch.xz-.5)*.119,.801-.122*grout),path);
		hardstand=max(hardstand,path);
		if(top>.0 && rd>3.52){
			edge=abs(across-width+.248)+throat*3.;
			if(width<2.81)edge=10.;
			along=.0;
			pave=max(pave,top);
			secondary=top;
			float track=abs(abs(across-width*.483)-.79);
			ruts=1.-smoothstep(.052,.369,track+.081*(c-.5));
		}
	}
	if(lane_count>0){
		vec2 delta=p-borough.xy;
		vec2 local=vec2(dot(delta,borough.zw),dot(delta,vec2(-borough.w,borough.z)));
		vec2 uv=local/(town_paving?512.:256.)+vec2(.5);
		float bound=max(abs(uv.x-.5),abs(uv.y-.5));
		vec2 warp=(patch.xz-.5)*vec2(.00071,.00049);
		vec4 parcel=texture(parcel_map,uv+warp)*(1.-smoothstep(.481,.499,bound));
		float drift_edge=.128*(a-.5)+.207*(d-.5);
		float closest=1e3;
		float across=100.;
		float mouth=1e3;
		for(int i=0;i<lane_count;i++){
			vec2 rel=abs(local-lanes[i].xy);
			vec2 side=rel-lanes[i].zw;
			float f=max(side.x,side.y);
			if(f<closest){
				closest=f;
				across=lanes[i].z>lanes[i].w?rel.y:rel.x;
			}
			mouth=min(mouth,f);
		}
		float frontage=smoothstep(boulevard_extent-8.,boulevard_extent+3.,abs(local.x));
		float block=1.-max(frontage,smoothstep(11.,12.,abs(local.y)));
		float walk=1.-smoothstep(1.45,1.56,closest);
		float path=1e3;
		for(int i=0;i<apron_count;i++){
			vec2 h=abs(local-aprons[i].xy)-aprons[i].zw;
			path=min(path,max(h.x,h.y));
		}
		float shop=max(parcel.r,1.-smoothstep(.0,.245,path+drift_edge));
		float bloom=parcel.b;
		if(bloom+parcel.g>.0){
			float strips=seam_bed(local.x*.963+.009*local.y);
			vec3 moss=mix(vec3(.139,.097,.062),vec3(.084,.114,.043),strips*(1.-smoothstep(2.31,3.,weather.x)));
			moss*=.581+.536*b+.294*c;
			base=mix(base,moss,bloom);
			vec3 silt_n;
			vec3 silt=sample_bed(scree_map,scree_nr,p,scree_metres*.894,b,silt_n);
			base=mix(base,silt*vec3(.85,.733,.621)*(.926-.247*wet),parcel.g);
			bed=mix(bed,silt_n,parcel.g);
		}
		float lead=1.-smoothstep(-.078,.148,closest+drift_edge);
		float track=abs(across-.803);
		ruts=1.-smoothstep(.089,.462,track+.083*(c-.5));
		secondary=lead;
		if(town_paving){
			float foot=max(max(walk,shop),block*(1.-smoothstep(9.04,9.73,rd+drift_edge)));
			float rim=min(abs(closest-.153),abs(rd-4.795)+frontage*5.);
			float curb=1.-smoothstep(.076,.116,rim);
			vec2 joints=abs(fract(local/vec2(1.489,1.247))-.5);
			float joint=smoothstep(.477,.493,max(joints.x,joints.y));
			vec3 concrete=vec3(.215,.209,.19)*(.79+.31*b+.148*a-.292*joint);
			concrete=mix(concrete,vec3(.338,.311,.274),curb*.802);
			float salt=smoothstep(.27,.474,c+.17*(a-.42));
			concrete*=.86+.175*salt;
			base=mix(base,concrete,foot);
			bed=mix(bed,vec3((patch.xz-.5)*.097,.866-.147*joint),foot);
			hardstand=max(hardstand,foot);
			pave=max(pave,lead);
			if(mouth<.583 && rd>3.46)edge=8.;
			if(mouth<.783 && rd<5.172)along=.0;
			float crossing=1.-smoothstep(1.287,1.454,abs(mouth-2.564));
			zebra=max(zebra,crossing*step(rd,3.94)*step(.41,fract(local.y*1.276))*smoothstep(.196,.74,c));
		}else{
			float earth=max(walk*.671,(1.-smoothstep(-.288,.833,closest+.782*drift_edge+.344*(b-.5))));
			earth=max(earth,block*(1.-smoothstep(5.2,7.68,rd+.488*(b-.5))));
			earth=max(earth,shop);
			vec3 ballast;
			vec3 dirt=sample_bed(scree_map,scree_nr,p*1.131,scree_metres,mass.b,ballast);
			dirt=mix(dirt,vec3(.204,.169,.126)*(.524+.656*b),.488);
			dirt*=1.-.248*ruts*lead-.261*wet;
			float slab=shop*(.508+.186*c);
			dirt=mix(dirt,vec3(.213,.212,.188)*(.78+.44*a),slab);
			base=mix(base,dirt,earth);
			bed=mix(bed,ballast,earth*.744);
			gravel_lane=lead;
			if(mouth<.189 && rd>3.84)edge=7.;
		}
		float urban_contact=parcel.a*(1.-parcel.r*.64);
		base*=1.-urban_contact*.445;
		if(town_paving && parcel.r>.38 && parcel.a>.23){
			float edge_bay=smoothstep(.381,.538,parcel.r)*(1.-smoothstep(.788,.929,parcel.r));
			base=mix(base,vec3(.143,.145,.142)*(.714+.418*c),parcel.r*.841);
			base=mix(base,vec3(.423,.416,.374),edge_bay*c);
		}
	}
	float fw=clamp(fwidth(rd),.008,.34);
	float stripe=1.-smoothstep(.069,.085+fw,edge);
	stripe=max(stripe,(1.-smoothstep(.055,.071+fw,rd))*step(2.,mod(along,5.7)));
	stripe*=smoothstep(.21,.76,c*.64+b*.36);
	stripe=max(stripe,zebra*.81);
	float tires=1.-smoothstep(.09,.62,abs(abs(rd-2.08)-.86));
	tires=mix(tires,ruts,secondary);
	float grazing=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	float pond=smoothstep(.29,.83,wet)*smoothstep(.527,.604,floods(p));
	base*=1.-wet*.24*hardstand;
	base+=vec3(.079,.116,.152)*pond*grazing*hardstand;
	bed.b-=hardstand*(.24*wet+.379*pond);
	bed.xy*=1.-.82*pond*hardstand;
	float pool=0.;
	if(pave>.0){
		vec3 tar_n;
		vec3 road=paved(p,mass,tires,wet,ice,grazing,tar_n,pool);
		road=mix(road,vec3(.511,.475,.371)*(1.-.24*wet),stripe);
		base=mix(base,road,pave);
		bed=mix(bed,tar_n,pave);
	}
	float tread=passage(p,hardstand,pave,wet,weather.x,base,bed);
	if(snow>.0){
		vec3 frost_n;
		vec3 frost=snow_bed(p,mass,frost_n);
		// Snow settles in hollows. Sun-facing broken rock thaws first.
		float lee=dot(exposure.xz,vec2(.55,-.83));
		float frost_mass=snow+.275*(b-.63)+.118*(c-.5)-slope*.98-cliffs*.39;
		float wind=dot(exposure.xz,vec2(-.899,.437));
		float ribs=land_map(vec2(rift.x*.939,rift.y*4.624+.107*flake.r)).g;
		float sweep=.27*lee-.19*wind+.213*(d-.53)+.82*(drift-.54)+.172*(ribs-.54);
		frost_mass+=high*(sweep+.08-.35*smoothstep(.124,.47,slope));
		frost*=mix(vec3(1.),vec3(.794,.907,.996)*(.761+.339*drift+.128*ribs+.06*lee),high);
		float pack=smoothstep(.029,.68,frost_mass);
		if(q.x>394. && q.x<440. && q.y< -31.5 && q.y> -58.5)pack=0.;
		pack*=1.-max(ground_trail*.32,tread);
		pack*=1.-gravel_lane*(.22+.542*ruts);
		pack*=1.-pave*clamp(.521+.442*tires+.138*(c-.5),.0,.998);
		base=mix(base,frost,pack);
		bed=mix(bed,frost_n,pack);
	}
	if(w.y< -17.58 && w.y> -18.31){
		vec4 skim=wash_band(p,w.y+18.-.016,TIME);
		base=mix(base,skim.rgb,skim.a);
		bed.b=mix(bed.b,.441,skim.a);
		bed.xy*=1.-skim.a;
	}
	ALBEDO=base;
	NORMAL=bed_normal(NORMAL,bed.xy,mat3(VIEW_MATRIX));
	ROUGHNESS=clamp(bed.b,.118,.987);
	SPECULAR=.242+.22*max(pool*pave,pond*hardstand);
}
