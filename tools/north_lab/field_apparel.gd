extends RefCounted
# Sleeve, yoke, leg and clothing panels share the player's binding table.
# MPFB system garments retargeted to both survivor rigs. See field_apparel.txt.
const Ease=preload("res://wardrobe_fit.gd")
const Objects=preload("res://visage.gd")
const CUTS=["Shoes","Jacket","Shirt","Shin","Shorts"]
static var cuts={}
static var maps={}

static func cloth(id):
	if not maps.has(id):
		var im=Image.load_from_file("res://finishes/field_"+id+".png")
		im.generate_mipmaps()
		maps[id]=ImageTexture.create_from_image(im)
	return maps[id]

static func panels(female):
	if not cuts.has(female):
		var binding={}
		var piece=Objects.read_shape("field_suit_mira" if female else "field_suit_ilya",binding)
		var entries={}
		for i in piece.get_surface_count():entries[piece.surface_get_material(i).resource_name]=i
		cuts[female]=[piece,entries,binding]
	return cuts[female]

# All mapped primitives use the garment's joint order. Replace both
# sides of the bind, without mutating a shared skin or the view rig.
static func bind_actor(body:MeshInstance3D,sk:Skeleton3D,female:bool):
	var table=panels(female)[2]
	assert(table.joints.size()==body.skin.get_bind_count())
	for i in body.skin.get_bind_count():
		var key=body.skin.get_bind_name(i)
		if key==&"":key=sk.get_bone_name(body.skin.get_bind_bone(i))
		assert(table.joints[key]==i)
	for i in sk.get_bone_count():
		sk.set_bone_rest(i,table.rest[sk.get_bone_name(i)])
	sk.reset_bone_poses()
	body.skin=table.skin

static func mount(out,surface,mat,female,outer,long_legs,design=-1,id=0):
	var cut=preload("res://riding_pattern.gd").make(out,panels(female),female,id) if id else pattern(out,mat.resource_name,female,outer,long_legs,design)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,cut[0],cut[1])
	out.surface_set_material(surface,mat)

static func pattern(out,part,female,outer,long_legs,design=-1):
	var name_={"Shoes":"Ankle","Forearm":"Elbow","Gloves":"Palm","Jacket":"Yoke","Shirt":"Shell" if outer else "Cotton","Shin":"Legs","Shorts":"Denim" if long_legs else "Short"}[part]
	var source=panels(female)
	var m:ArrayMesh=source[0]
	var index=source[1][name_]
	var piece=Ease.panel(m,index) if name_ in ["Cotton","Shell","Denim","Short"] else [m.surface_get_arrays(index),m.surface_get_blend_shape_arrays(index)]
	if part=="Shirt" and design>=0:preload("res://city_thread.gd").tailor(piece,design,female)
	var a=piece[0]
	if name_ in ["Cotton","Shell","Denim","Short"]:Ease.hinge(a,source[2].joints,name_ in ["Denim","Short"])
	var coords=PackedColorArray()
	var pattern=PackedVector2Array()
	var ribs=Ease.border(m,index) if name_ in ["Cotton","Shell","Denim","Short"] else null
	for v in a[Mesh.ARRAY_VERTEX]:
		var trim=ribs[coords.size()] if ribs!=null else 1.
		coords.append(Color(absf(v.x),v.y*.5,v.z+.5,trim))
		pattern.append(Vector2(v.x,v.y))
	a[Mesh.ARRAY_COLOR]=coords
	a[Mesh.ARRAY_TEX_UV2]=pattern
	var neutral=[]
	neutral.resize(Mesh.ARRAY_MAX)
	for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:neutral[channel]=a[channel]
	var targets=piece[1]
	var shapes=[]
	for k in out.get_blend_shape_count():
		var key=out.get_blend_shape_name(k)
		var channel=-1
		for j in m.get_blend_shape_count():
			if m.get_blend_shape_name(j)==key:channel=j;break
		shapes.append(targets[channel] if channel>=0 else neutral)
	return [a,shapes]

static func dress(g,mesh,part,material):
	var source=g.kit.equipped("legs" if part in ["Shorts","Shin"] else "top")
	if part in ["Shirt","Shorts","Forearm"] and source in g.encounter.remains.wardrobe.catalog:
		var row=g.encounter.remains.wardrobe.catalog[source]
		preload("res://city_thread.gd").bind(material,row.avenue)
		material.set_shader_parameter("duty",row.job)
		material.set_shader_parameter("hue",row.hue)
		material.set_shader_parameter("long_coat",g.kit.coat_worn())
	material.set_shader_parameter("road_cut",g.riding.kind(source) if part in ["Shirt","Forearm","Shorts","Shin"] else 0)
	material.set_shader_parameter("road_mitts",g.riding.kind(g.kit.equipped("hands"))==8)
	if mesh!=g.skin:return
	var outer=g.kit.coat_worn()
	material.set_shader_parameter("outside",outer)
	if part in ["Forearm","Gloves","Jacket"]:
		material.set_shader_parameter("wrist_socket",g.rig.get_bone_global_rest(g.rig.find_bone("hand_l")).origin)
	if part=="Forearm":material.set_shader_parameter("anatomical",1)
	if part in ["Shin","Jacket"]:
		material.set_shader_parameter("anatomical",2 if part=="Jacket" else 3)
		if part=="Jacket" and g.identity.fitted:material.set_shader_parameter("tattoo",g.identity.style.tattoo)
		material.set_shader_parameter("under_legs",g.kit.long_pants())
		material.set_shader_parameter("skin_dye",Color(g.identity.SKINS[g.identity.style.skin]) if g.identity.fitted else Color.WHITE)
	if part not in ["Shirt","Shorts"]:return
	var file="denim" if part=="Shorts" else "outer" if outer and source not in g.riding.stock else "cotton"
	material.set_shader_parameter("mill",cloth(file))
	material.set_shader_parameter("cut_normal",cloth(file+"_na"))
	var weave="field_linen" if file=="cotton" else "field_twill"
	material.set_shader_parameter("weft",g.zone.materials.pigments[weave])
	material.set_shader_parameter("fibre_normal",g.zone.materials.grain[weave])
	var worn=g.kit.equipped("legs" if part=="Shorts" else "top")
	if worn in g.encounter.remains.wardrobe.catalog:material.set_shader_parameter("garment",0)
	material.set_shader_parameter("cloth_water",g.kit.stage(worn)/3.)
	material.set_shader_parameter("anatomical",4 if part=="Shorts" else 6 if outer else 5)

const FABRIC=preload("res://issued_fabric.gd").FIT+preload("res://city_textile.gd").SURFACE+"""
uniform int anatomical=0;
uniform bool outside=false;
uniform bool under_legs=false;
uniform vec3 skin_dye:source_color;
uniform sampler2D mill:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D cut_normal:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D weft:filter_linear_mipmap_anisotropic,repeat_enable;

uniform sampler2D fibre_normal:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float cloth_water=0.;

// Fade stitch contrast before the pinholes become individual screen
// pixels. Dye breaks and compression live in unanimated pattern space.
float needle(float line,float along,float pitch,float width,float px){
	float mark=abs(fract(along/pitch)-.5);
	float edge_fade=1.-smoothstep(.27,1.21,px/pitch);
	float stay=mix(.49,1.-smoothstep(.214,.348,mark),edge_fade);
	return stay*sewn(line,width,px)*(1.-smoothstep(.0011,.0065,px));
}
float binding(vec3 local,float seam,float px,bool shell,bool top){
	float x=abs(local.x);
	float h=local.y;
	float dz=local.z;
	float cuff=smoothstep(.203,.239,x);
	float neckline=top?(1.-smoothstep(.11,.185,x))*smoothstep(1.39,1.445,h):0.;
	float edge=mix(mix(.016,.012,cuff),.017,neckline);
	if(shell)edge=mix(.0065,.014,cuff);
	if(!top)edge=.0135;
	float along=local.x+.78*dz;
	if(shell && x<.17)along=h+local.x*.29;
	float band=1.-smoothstep(edge-px*.54,edge+.0012+px*.54,seam);
	float edge_fade=1.-smoothstep(.0018,.011,px);
	float line=sewn(seam-edge,.00135,px);
	float welt=sewn(seam-edge+.0026,.00122,px);
	float light=needle(seam-edge+.0031,along,.0038,.00069,px);
	light+=needle(seam-edge+.0063,along,.0038,.00068,px)*(1.-neckline);
	float cord=1.-band*(.064+neckline*.295);
	cord+=edge_fade*(.057*welt-.235*line+.084*sewn(seam-.0019,.00119,px));
	return cord+.326*light;
}
"""+preload("res://riding_fabric.gd").COAT
const LIGHT="""
	if(anatomical==1){
		vec3 part=hand_plane(rest);
		if(outside && part.z>.052)discard;
	}
	if(anatomical==2 || anatomical==3){
		// The parts tucked under a sleeve or inside a boot don't receive
		// the garment dye and mustn't poke through during elbow flexion.
		if(anatomical==2 && outside)discard;
		if(anatomical==3 && under_legs && rest.y>.155)discard;
		float shade=1.;
		if(anatomical==2){
			shade=1.-.2*smoothstep(1.25,1.367,rest.y);
		}else{
			shade=1.-.185*smoothstep(.505,.59,rest.y);
			shade-=.09*(1.-smoothstep(.009,.044,abs(rest.y-.50)));
		}
		ALBEDO=vec3(.509,.25,.156)*skin_dye*shade;
		if(anatomical==2){
			vec3 limb=hand_plane(rest);
			ALBEDO=dermis(ALBEDO,limb,clamp(length(fwidth(limb))*461.,.77,5.));
			if(tattoo>0)ALBEDO=arm_ink(ALBEDO,COLOR.rgb,wrist_socket);
		}
		ROUGHNESS=.845;
		skin_detail(anatomical==2?hand_plane(rest):rest.xzy,VERTEX,1.,ALBEDO,NORMAL,ROUGHNESS,SPECULAR);
	}
	if(anatomical>=4){
		bool top=anatomical!=4;
		bool shell=anatomical==6;
		vec2 st=UV;
		if(anatomical==4)st.y=(st.y*2048.-864.)/1184.;
		if(anatomical==5 || (top&&road_cut>0))st.y*=2.;
		vec3 n=texture(cut_normal,st).rgb;
		vec3 pigment=texture(mill,st).rgb;
		if(top && road_cut>0){
			// Fade the original short sleeve map out before the new
			// rings, including interpolated triangles crossing the UV seam.
			float sleeve=smoothstep(.178,.222,abs(UV2.x));
			float band=max(sleeve,smoothstep(1.437,1.488,UV2.y));
			n=mix(n,vec3(.5,.5,.989),band);
			pigment=mix(pigment,vec3(.31),band);
		}
		// Aligned fabric grain with a second, coarser frequency for the
		// dye. Both use mipmaps and the same unwrap as the normal map.
		vec2 loom=st*(shell?vec2(7.43,7.43):(top?vec2(5.33,2.665):vec2(6.84,3.91)));
		vec3 fibre=texture(weft,loom).rgb;
		vec2 nap=texture(fibre_normal,loom).rg;
		if(top && !shell)nap=pow(max(nap,vec2(.001)),vec2(2.2));
		vec2 macro=mat2(vec2(.79,.61),vec2(-.61,.79))*loom*.273+vec2(.25,.616);
		vec3 finish=texture(weft,macro).rgb;
		if(top && road_cut>0){
			float ease=smoothstep(.166,.213,abs(UV2.x));
			vec2 cut_uv=vec2(UV2.x-.17*rest.z,UV2.y+.68*rest.z);
			fibre=mix(fibre,texture(weft,cut_uv*8.63).rgb,ease);
			nap=mix(nap,texture(fibre_normal,cut_uv*8.63).rg,ease);
			finish=mix(finish,texture(weft,cut_uv*1.711).rgb,ease);
		}
		float weave=clamp(1.+(fibre.r-.534)*1.18+(finish.r-.534)*.356,.74,1.24);
		float ao=clamp(n.b,.24,1.)*clamp(.923+.119*(fibre.b-.274),.84,1.);
		float rough=.83;
		vec3 cloth=base.rgb;
		vec3 local=vec3(UV2,rest.z);
		float aa=clamp(length(fwidth(rest)),.0008,.014);
		if(!top){
			float faded=dot(pigment,vec3(.27,.59,.14));
			vec3 indigo=mix(vec3(.012,.016,.022),vec3(.18,.244,.298),smoothstep(.016,.44,faded));
			vec3 canvas=mix(vec3(.015,.020,.016),vec3(.17,.206,.175),smoothstep(.016,.421,faded));
			cloth=(cut==7?canvas:indigo)*mix(vec3(1.),base.rgb*8.7,cut==7?.48:.255);
			if(garment==2){
				float ridge=clamp(.266+1.62*smoothstep(.016,.472,faded),.215,1.87);
				cloth=summer_lower(local)*ridge;
			}
			// Indigo fades over crests while the thread at the side seam
			// catches light. Keep the original pocket/fly print in the map.
			float edge=abs(local.z+.059)+.009*sin(local.y*8.);
			float flank=smoothstep(.102,.166,abs(local.x));
			float stitch=needle(edge-.013,local.y,.004,.0008,aa);
			cloth*=1.+flank*(.16*stitch-.14*sewn(edge-.017,.0016,aa));
			rough=.772;
		}else if(!shell){
			cloth=garment>0?starter(cloth,local):cloth;
			cloth*=clamp(dot(pigment,vec3(.33))*1.53,.61,1.15);
			float x=abs(local.x);
			float set_in=x-.188+.26*(local.y-1.394)+.283*(local.z+.072);
			float join=smoothstep(1.25,1.346,local.y);
			cloth*=1.+join*(.23*needle(set_in-.003,local.y+local.z,.0031,.00062,aa)-.14*sewn(set_in,.0016,aa));
			rough=.852;
		}else{
			float value=dot(pigment,vec3(.299,.587,.114));
			float shell_tint=1.-smoothstep(.015,.042,pigment.r-pigment.g);
			vec3 neutral=base.rgb*vec3(.977,.898,.94)*clamp(value*15.91,.16,2.23);
			cloth=mix(pigment*.726,neutral,shell_tint);
			float stripe=abs(local.x+.001);
			float front=smoothstep(-.029,.027,local.z)*(1.-smoothstep(1.365,1.43,local.y));
			cloth*=1.+front*(.33*needle(stripe-.021,local.y,.0043,.00087,aa)-.17*sewn(stripe-.024,.0015,aa));
			rough=.683+.1*(1.-shell_tint);
		}
		if(duty>=0){
			if(top){
				float badge_metal=0.;
				cloth=issued_colors(cloth,local,aa,rough,badge_metal);
				METALLIC=badge_metal;
			}else{
				float value=dot(pigment,vec3(.28,.57,.15));
				if(duty==8)cloth=forest_print(local,hue,0.)*clamp(.24+2.7*value,.23,1.23);
				if(duty==2)cloth=mix(vec3(.012,.014,.023),vec3(.035,.046,.066),value);
				if(duty==10)cloth*=.47;
				if(duty==3)cloth=mix(cloth,vec3(.48,.452,.328),strip(local.y-.268,.034,aa));
			}
		}
		if(avenue>=0){
			if(top){
				float hardware=.0;
				cloth=city_coat(cloth,base.rgb,local,aa,rough,hardware);
				METALLIC=max(hardware,.0);
			}else{
				cloth=city_bottom(local,aa,fibre.r,COLOR.a>.49,rough);
				n.rg=vec2(.5);
				ao=1.;
			}
		}
		if(road_cut>0){
			float hardware=0.;
			if(top){
				cloth=road_top(local,base.rgb,pigment,aa,rough,hardware);
				vec3 ripple=road_relief(local,aa);
				n.rg+=ripple.rg;
				cloth*=ripple.b;
			}
			else cloth=road_legs(local,base.rgb,pigment,aa,rough,hardware);
			METALLIC=hardware;
		}
		float tape=(anatomical==5 && garment==1 && outfit==4)?road_tape(local):0.;
		float trim=COLOR.a*.052;
		float turned_edge=!top&&avenue>=0?1.:binding(local,trim,aa,shell&&road_cut==0,top);
		if(top && road_cut>0)turned_edge=mix(turned_edge,1.,smoothstep(.175,.221,abs(local.x)));
		float water=clamp(cloth_water*(1.+(finish.r-.534)*2.3+.25*(1.-ao)),0.,1.);
		ALBEDO=cloth*weave*mix(.39,1.,ao)*turned_edge*(1.-water*.092);
		AO=ao;
		float polish=(1.-smoothstep(.0,.018,trim))*.059+tape*.274;
		ROUGHNESS=clamp(rough+(fibre.g-.71)*.228+(finish.g-.71)*.149-polish-.22*water,.392,.97);
		SPECULAR=.348+water*.204+tape*.243;
		// Perturb the broad folds locally and leave the normal Z
		// channel for the renderer to reconstruct from X and Y.
		vec2 threads=(nap-.5)*(1.-tape*.618)*(shell?.724:(top?.564:.659));
		NORMAL_MAP=vec3(clamp(n.rg+threads,vec2(.046),vec2(.954)),1.);
		NORMAL_MAP_DEPTH=shell?1.045:.969;
		if(road_cut>0 && top && UV.x>1.5){
			// The upper half of the UV range carries our hardware ID.
			float crossway=abs(UV.y-.5);
			float edge=sewn(crossway-.39,.028,.011);
			float fall=smoothstep(.37,.49,crossway);
			float glint=cos(UV2.y*1324.)*(1.-smoothstep(.001,.006,aa));
			vec3 dye=base.rgb*(road_cut==4?1.52:1.08);
			float backing=.0;
			if(UV.x>4.5){
				dye=vec3(.014,.013,.014);
			}else if(UV.x>3.5){
				dye=vec3(.011,.0098,.0089);
				backing=1.-smoothstep(.136,.212,crossway);
			}else if(UV.x>2.5){
				dye=vec3(.037,.033,.029);
				backing=smoothstep(.11,.48,UV.y);
			}
			float relief=1.14+.206*cos(crossway*6.8)-.566*fall+.396*edge*(1.+glint*.4);
			ALBEDO=mix(dye*relief*weave,vec3(.374,.328,.271)*(.91+.094*glint),backing)*(1.-water*.01);
			METALLIC=.697*backing;
			SPECULAR=.398+.138*backing;
			ROUGHNESS=mix(.544-.16*water,.302,backing);
			NORMAL_MAP=vec3(.5+threads*.31,1.);
			AO=.973;
		}
	}
"""

# The shoulder webbing still follows movement through four weights per
# vertex. It only needs the neutral cut shared by all survivor profiles.
static var harnesses={}

static func raise_harness(data,shell,female):
	# Grade the curved shoulder, chest strap and side return independently.
	# The lower webbing runs outside the side panel, not above the pouches.
	var source=data[Mesh.ARRAY_VERTEX]
	for i in source.size():
		var p=source[i]
		var upper=smoothstep(1.306,1.514,p.y)
		var low=1.-smoothstep(1.158,1.251,p.y)
		var front=smoothstep(-.113,-.012,p.z)
		var rear=1.-smoothstep(-.254,-.112,p.z)
		var dz=front*(.047+.011*low-.034*upper)-.072*rear
		var broad=signf(p.x)
		var wide=(.019 if shell else .016)*low-.002*upper
		var top=.011 if shell else .015
		if female:top+=.006
		var q=p+Vector3(broad*wide,top*upper,dz)
		var behind=1.-smoothstep(1.13,1.356,p.y)
		var side=behind*smoothstep(-.271,-.126,p.z)
		var band_width=(.225 if shell else .198)-(.021 if female else .0)
		var bulge=Vector2(absf(q.x)/band_width,(q.z+.066)/(.163 if shell else .14))
		var scale_xy=lerpf(1.,clampf(1.021/maxf(.2,bulge.length()),.789,1.129),side)
		q.x*=scale_xy
		q.z=(q.z+.066)*scale_xy-.066
		# The top of the buckle follows the clavicle. Keep a small gap
		# for the stitched piping at the transition to the rigid plate.
		var nape=upper*smoothstep(-.259,-.173,p.z)*(1.-smoothstep(-.126,-.055,p.z))
		q.z+=.027*nape
		q.y-=.006*nape
		source[i]=q
	data[Mesh.ARRAY_VERTEX]=source

static func fit_pack(g):
	var skin=g.skin
	var node=skin.get_node_or_null("PackYoke")
	if g.kit.back.is_empty() or not g.kit.back[0].visible:
		if node:node.visible=false
		return
	var shell=g.kit.coat_worn()
	var armored=g.kit.equipped("vest")!=""
	var key=Vector3i(int(g.female),int(shell),int(armored))
	if not harnesses.has(key):
		var pair=panels(g.female)
		var source=pair[0]
		var idx=pair[1]["ShellRig" if shell else "CottonRig"]
		var m=ArrayMesh.new()
		var piece=Ease.panel(source,idx)[0]
		if armored:raise_harness(piece,shell,g.female)
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,piece)
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://field_straps.gdshader")
		mat.set_shader_parameter("fibre",g.zone.materials.pigments.field_twill)
		mat.set_shader_parameter("relief",g.zone.materials.grain.field_twill)
		m.surface_set_material(0,mat)
		harnesses[key]=m
	if not node:
		node=MeshInstance3D.new()
		node.name="PackYoke"
		skin.add_child(node)
		node.skin=skin.skin
		node.skeleton=node.get_path_to(g.rig)
	node.visible=true
	if node.mesh!=harnesses[key]:node.mesh=harnesses[key]
