extends RefCounted
# Material age follows the equipment id. Bind coordinates are measured
# before the skeleton bends, so a frayed seam bends with its owner.
const SOURCE=preload("res://burnished.gdshader")
const SLOTS={"Shirt":"top","Shorts":"legs","Forearm":"top","Gloves":"hands","Shoes":"feet"}

# Inventory photos are cached across drag events. Ignore fractional
# damage inside a band. Rebuild just when the worn finish or dampness
# can change on the mannequin, even if all slot names remain identical.
static func outfit_stamp(g):
	var code=0
	for slot in ["top","legs","hands","head","feet","back1","back2","grip"]:
		var id=g.active if slot=="grip" else g.kit.equipped(slot)
		code=code<<4
		if g.upkeep.tracked(id):code|=(g.upkeep.grade(id)<<2) | g.kit.stage(id)
	return code

static func state(g,id):
	if not id or not g.upkeep.tracked(id):return Vector2.ZERO
	var severity=[.0,.48,.88,1.][g.upkeep.grade(id)]
	if not severity:return Vector2.ZERO
	return Vector2(severity,float(posmod(hash("grain/"+id),1009))/1009.)

static func fabric(g,piece,mat,skin):
	var where=SLOTS.get(piece,"")
	if not where or skin:return
	var id=g.kit.equipped(where)
	mat.set_shader_parameter(&"fray",state(g,id))

# Receivers and barrels can share meshes, textures and materials even
# while the same model is displayed at two different grades of wear.
const DUST=preload("res://road_soil.gdshader")
const JERSEY=preload("res://knit.gdshader")
const MITTEN=preload("res://supplies.gdshader")

static func sole(mesh,mat,stamp):
	if stamp.x<.001:
		if mesh.material_overlay is ShaderMaterial and mesh.material_overlay.shader==DUST:mesh.material_overlay=null
		return
	if mesh.material_overlay and (not mesh.material_overlay is ShaderMaterial or mesh.material_overlay.shader!=DUST):return
	if not mesh.material_overlay:
		var dust=ShaderMaterial.new()
		dust.shader=DUST
		var box=mesh.mesh.get_aabb()
		dust.set_shader_parameter("span",box.size)
		dust.set_shader_parameter("origin_",box.position)
		dust.set_shader_parameter("hide_upper",mat.resource_name=="OiledNubuck")
		mesh.material_overlay=dust
	mesh.material_overlay.set_shader_parameter("stamp",stamp)

static func imprint(mesh,stamp,gun):
	if not mesh.mesh or mesh.mesh.get_surface_count()==0:return
	var material=mesh.get_active_material(0)
	if material is ShaderMaterial:
		# The starter garments compile a dye variation of the same shader.
		if (gun and material.shader==SOURCE) or (not gun and (material.shader in [JERSEY,MITTEN] or material.resource_name=="Outfit")):
			mesh.set_instance_shader_parameter(&"field_age",stamp)
	elif not gun and material is StandardMaterial3D and material.resource_name in ["OiledNubuck","CourtCanvas"]:
		sole(mesh,material,stamp)

static func mark(g,id,holder):
	if not is_instance_valid(holder) or not g.upkeep.tracked(id):return
	var stamp=state(g,id)
	var folded=holder.has_meta(&"laid_out_civilian")
	if stamp==holder.get_meta(&"worn_finish",Vector2(-1.,0.) if folded else Vector2.ZERO):return
	holder.set_meta(&"worn_finish",stamp)
	var gun=id in g.upkeep.weapons
	if folded:
		holder.get_child(0).material_override.set_shader_parameter("street_age",stamp)
		return
	if holder is MeshInstance3D:imprint(holder,stamp,gun)
	for piece in holder.find_children("*","MeshInstance3D",true,false):
		imprint(piece,stamp,gun)

static func recoat(g,id):
	if not g.upkeep.tracked(id):return
	mark(g,id,g.drops.get(id))
	if id=="sling1" and g.guns.views:mark(g,id,g.guns.views[0])
	if g.active==id:
		mark(g,id,g.pov_prop)
		mark(g,id,g.hand_prop)
	if id in g.upkeep.fabric:
		if id=="cap":mark(g,id,g.cap)
		if id in g.encounter.remains.wardrobe.catalog:g.encounter.remains.wardrobe.rethread(id)
		return
	var k=g.kit.BACK_ITEMS.find(id)
	if k>0 and k<g.kit.back.size():mark(g,id,g.kit.back[k])

static func reset(g):
	for id in g.upkeep.weapons:recoat(g,id)
	for id in g.upkeep.fabric:recoat(g,id)

# This treatment is shared by the arm attached to the body, the empty
# camera rig and the service rifle rig. Both use the same wrist frame.
const THREADS="""
uniform vec2 fray=vec2(0.);
float rubbed_patch(vec2 xy,vec2 radius){
	vec2 inner=xy/radius;
	return 1.-smoothstep(.085,1.07,dot(inner,inner));
}
// Short warp fibres span the opening. Only the finest threads disappear
// with distance. The backing cloth stays dark with the shell still opaque.
void split_weft(vec2 point,float aa,float size,float ageing,float strength,inout vec3 dye,inout float rough){
	vec2 q=point/size;
	if(abs(q.x)>69. || abs(q.y)>25.)return;
	float px=clamp(aa/size,.19,8.);
	float fade=1.-smoothstep(2.5,7.8,px);
	float grain=sin(q.x*.431)+.47*sin(.921*q.x+2.2)+.34*sin(1.52*q.x+1.5);
	float split=clamp(sin(.087*q.x-.367)+cos(.121*q.x+1.81),-1.,1.);
	float centre=q.y+.68*grain+.0016*q.x*q.x+1.04*split;
	float side=abs(q.x)/(18.+43.*ageing);
	float endcap=1.-smoothstep(.64,1.,side);
	float spread=(.85+4.35*ageing*ageing)*endcap*(.869+.203*grain+.21*split);
	float seam=abs(centre)-spread;
	float influence=clamp(fade*ageing*endcap*strength,0.,1.);
	float cavity=(1.-smoothstep(-px,px,seam))*influence;
	float welt=(1.-smoothstep(.36,1.02+px,abs(seam-.86)))*influence;
	float nap=(1.-smoothstep(.81,3.8+px,abs(seam-2.1)))*influence;
	float warp=q.x-q.y*.12+.28*grain+.42*sin(q.y*.6+q.x*.143);
	float thread=abs(fract(warp*.22)-.5)*4.5;
	float strand=(1.-smoothstep(.34,.53+px,thread))*smoothstep(-.86,.21,cos(q.x*.563)+.29*grain);
	strand*=1.-smoothstep(.38,1.7,px);
	float flutter=sin(1.62*q.x+.51*q.y)*.5+.5;
	vec3 fibre=mix(dye,vec3(.48,.392,.276),.25+.25*flutter);
	vec3 lining=vec3(.0062,.0054,.0049)+.075*dye;
	dye=mix(dye,lining,cavity);
	dye=mix(dye,fibre,clamp(welt*.74+nap*(.072+.205*flutter)+strand*cavity*.62,.0,.95));
	rough=clamp(rough+.1*welt-.142*cavity,.32,.984);
}

void worn_cuff(vec3 coord,vec2 stamp,bool on_glove,inout vec3 dye,inout float rough){
	vec3 v=coord*1000.;
	float aa=clamp(length(fwidth(v))*.54,.19,10.);
	float edge=on_glove?abs(v.z+9.+v.y*.12):abs(v.z-37.);
	float rim=1.-smoothstep(4.,18.,edge);
	vec2 fold=on_glove?v.yz-vec2(-5.,-90.):v.yz-vec2(3.,119.);
	float high=rubbed_patch(fold,on_glove?vec2(43.,37.):vec2(73.,88.));
	float salt=stamp.y*6.283;
	float grain=sin(v.y*.381+v.z*.11+salt)*.5+.5;
	float rub=stamp.x*(.13+.53*high+.27*rim)*(.66+.34*grain);
	vec3 raised=on_glove?vec3(.264,.169,.086):vec3(.264,.24,.18);
	dye=mix(dye,raised,rub*(on_glove?.326:.204));
	rough=mix(rough,on_glove?.47:.882,rub);
	fold.y+=fold.x*(.28-.61*stamp.y);
	fold.x+=stamp.y*11.;
	split_weft(fold,aa,on_glove?.38:.73,stamp.x,.97,dye,rough);
}
"""

const WEAVE="""
void worn_fabric(vec3 pos,vec2 stamp,bool top,inout vec3 dye,inout float rough,inout vec3 nap){
	vec3 p=pos*1000.;
	float aa=clamp(length(fwidth(p))*.56,.23,13.);
	float s=stamp.y;
	float life=stamp.x;
	float fold=sin(s*6.283+1.36);
	float side=s>.53?-1.:1.;
	float front=smoothstep(-76.,-5.,p.z);
	vec2 point=vec2(side*p.x,p.y);
	vec2 high=point-vec2(126.+fold*17.,top?1395.:511.);
	vec2 low=point-vec2(-138.,top?1109.:516.);
	float shoulder=rubbed_patch(high,vec2(108.,top?117.:103.));
	float left=rubbed_patch(low,vec2(103.,top?135.:109.));
	float band=top?abs(p.y-944.+.061*p.x):abs(p.y-220.);
	float edge=1.-smoothstep(.7,37.,band);
	float dirt=smoothstep(.08,.86,life)*(top?.32:.62)*(1.-smoothstep(0.,top?175.:248.,band));
	float patch=noise3(pos*17.+vec3(s*4.87,1.,2.));
	float grain=noise3(pos*86.+vec3(1.,s*8.62,6.));
	float mark=smoothstep(.21,.74,patch*.61+grain*.39);
	float highspot=clamp(.64*shoulder+.52*left+.54*edge,.0,1.);
	// Short trousers end above the natural crease of the knee.
	// Fold pressure and a smaller torn edge follow the pocket instead.
	if(!top){
		highspot+=.61*rubbed_patch(point-vec2(-153.,706.),vec2(105.,92.));
	}
	float bare=life*clamp(highspot,.0,1.)*(.26+.74*mark);
	dye=mix(dye,dye*1.46+vec3(.063,.049,.036),bare*.84);
	dye=mix(dye,vec3(.068,.042,.024),mark*dirt);
	rough=clamp(rough-.185*bare+.109*dirt*mark,.38,.96);
	// Two separate stresses. Shoulder or upper pocket versus a knee,
	// then a smaller diagonal pull at the opposite hip or trouser leg.
	vec2 first=point-(top?vec2(94.+17.*fold,1248.+54.*fold):vec2(126.,517.+fold*23.));
	first.y+=first.x*(top?.26+.12*fold:.08-.18*fold);
	vec2 second=low+vec2(-14.,top?4.:18.);
	second.y-=second.x*(.17+.13*fold);
	if(front>.004){
		split_weft(first,aa,top?.969:1.13,life,front,dye,rough);
		if(!top){
			vec2 pocket=point-vec2(-146.,712.+11.*fold);
			pocket.y+=pocket.x*(.35+.19*s);
			split_weft(pocket,aa,.738,life,front*.97,dye,rough);
		}
		split_weft(second,aa,.712,life*life,.88*front,dye,rough);
	}
	vec2 back=point-(top?vec2(-114.,1340.-s*58.):vec2(116.,797.));
	back.y+=back.x*.484;
	if(front<.992)split_weft(back,aa,.896,life,(1.-front)*.91,dye,rough);
	nap.xy=clamp(nap.xy+(vec2(grain,patch)-.5)*bare*.126,vec2(.015),vec2(.985));
}
"""

const FINISH="""
	if(fray.x>.001 && !uniform_skin){
		if(anatomical>=4){
			worn_fabric(vec3(UV2,rest.z),fray,anatomical!=4,ALBEDO,ROUGHNESS,NORMAL_MAP);
		}else if(limb_kind>=2){
			// Independent of the finger pose. The articulated hand stores
			// its flattened cutting pattern (mm), wrist toward fingertips.
			vec3 blank=wrapped_palm?vec3((COLOR.a-.5)*.16,UV2.x*.001,-UV2.y*.001):hand_plane(rest);
			worn_cuff(blank,fray,limb_kind>=3,ALBEDO,ROUGHNESS);
		}
	}
"""
