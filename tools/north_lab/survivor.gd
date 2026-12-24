extends RefCounted
const SkinMask=preload("res://skin_mask.gd")
const SKINS=["ffffff","f1ccb0","d49d78","aa7458","754833"]
const DYES=["ffffff","82b9c4","c57155","9dba74","736882","4e555e"]
const BASE={"id":0,"hair":0,"beard":0,"skin":0,"coat":0,"jaw":2,"brow":2,"nose":2,"chest":2,"height":175,"life":0}
const LIMITS={"id":37,"hair":3,"beard":3,"skin":4,"coat":5,"jaw":4,"brow":4,"nose":4,"chest":4,"height":195,"life":9999999}
const NAMES=["伊利亚","米拉","老猎人","特勤队员","鬼面","旅人","幸存者","秘书","防化哨兵","夜行者","侦察员","熊皮猎人","梅丽尔","骑士"]
const EXTRA=["安娜","佐娅","妮娜","薇拉","娜塔莎","柳达","索菲娅","叶莲娜","伊娃","伊琳娜","塔季扬娜","卡佳","安东","维克多","马克","谢尔盖","阿列克谢","瓦西里","列夫","罗曼","尼古拉","米沙","彼得","帕维尔"]
const IDS=[0,1,2,3,4,5,7,8,9,10,11,13]
# Imported faces use coarse triangles. Keep the extreme settings below
# the point where the lips and eyes fold over the surrounding skin.
const SHAPE_STEP={"Jaw":.31,"Brow":.26,"Nose":.25,"Chest":.48}
var style=BASE.duplicate()
var g
var bound=[]
var watchcap=preload("res://watchcap.gd").new()
var tint=Shader.new()
var locked=false
var auto_timer=45.
var respawn_time=0.
var marker:Label
var hunger_clock=0.
var thirst_clock=0.
var damage_clock=0.
var last_death=""
var finished=false
var fitted=false
var chosen_height=0.
func setup(game):
	g=game
	tint.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform sampler2D atlas:source_color,filter_nearest_mipmap,repeat_enable;
	uniform vec3 tone:source_color=vec3(1.);
	uniform vec3 dye:source_color=vec3(1.);
	uniform vec4 base:source_color=vec4(1.);
	uniform bool textured;
	uniform bool alpha_cut;
	uniform bool uniform_skin;
	uniform bool uniform_cloth;
	uniform bool mapped_skin;
	uniform int atlas_id;
	uniform int winter_piece=0;
	uniform float fit;
	varying float region;
	void vertex(){
		region=VERTEX.y;
		float shape=(1.-smoothstep(.0,.235,abs(VERTEX.y-1.326)))*(1.-smoothstep(.085,.29,abs(VERTEX.x)));
		VERTEX.z+=fit*shape*.069*smoothstep(-.12,.045,VERTEX.z);
		VERTEX.x+=fit*shape*.115*VERTEX.x;
	}
	// Coordinates are taken from the pattern before the skeleton bends it.
	// A double row of stitching, worn knee patch and turned-up boot cuff
	// must line up across both the old shorts and calf material islands.
	float tailoring(vec3 v){
		if(winter_piece==2){
			float wrist=dot(v-vec3(.533,1.107,-.027),vec3(-.67,.61,-.42));
			if(wrist<.052)return wrist>.038?1.4:.52;
			return wrist<.066?.71:1.;
		}
		float h=v.y;
		if(h<.178)return .42;
		if(h<.232)return h>.217 || h<.192?1.48:.70;
		if(h<.25)return .58;
		float seam=abs(v.z+.09-.065*h);
		float fold=abs(h-.517);
		float edge=max(fold-.090,max(abs(v.x-.136)-.065,-v.z-.007));
		if(edge<.012){
			if(edge>.0)return .51;
			return edge>-.012?1.86:1.36;
		}
		if(h>.878)return h<.90?1.27:.56;
		if(v.x>.157 && h>.655 && h<.817 && seam<.071){
			if(h>.767)return h<.781?.47:1.55;
			return h<.671 || seam>.055?.61:1.15;
		}
		if(seam<.011)return .56;
		if(seam<.022)return 1.41;
		if(fold<.04)return .68;
		return 1.;
	}
	void fragment(){
		vec4 p=base;
		float stitching=1.;
		if(winter_piece!=0){
			vec3 rest=COLOR.rgb*vec3(1.,2.,1.)-vec3(0.,0.,.5);
			vec2 weave=vec2(rest.x+rest.z*.63,rest.y)*1.24;
			p.rgb*=texture(atlas,weave).rgb;
			stitching=tailoring(rest)*1.12;
		}else if(textured){p*=texture(atlas,UV);}
		if(alpha_cut && p.a<.4){discard;}
		float mask=uniform_skin?1.:(mapped_skin?COLOR.r:0.);
		if(mapped_skin && COLOR.g>.5){
			// Mixed collar/sleeve islands only. Cool cloth and saturated
			// red patterns stay outside the complexion mask.
			mask=step(1.08*p.g,p.r)*step(1.02*p.b,p.g)*step(.30*p.r,p.g)*step(.038,p.g);
			if(atlas_id==5){
				vec2 texel=UV*256.;
				float neck=length((texel-vec2(36.,13.))/vec2(14.,10.));
				mask=max(1.-step(1.,neck),step(163.,texel.y));
			}
			if(atlas_id==24){
				vec2 xy=UV*512.;
				bool panel=xy.x<104. || (xy.x>160. && xy.y>455. && xy.y<475.);
				mask=panel?smoothstep(.025,.102,p.g)*smoothstep(.002,.022,p.g-p.b):1.;
			}
			if(atlas_id==32 && UV.x<.48){mask*=step(.105,p.g);}
		}
		float area=uniform_cloth?1.:smoothstep(.20,.45,region)*(1.-smoothstep(1.44,1.55,region));
		vec3 fabric=mix(p.rgb,vec3(dot(p.rgb,vec3(.30,.58,.12)))*dye,area*min(1.,length(dye-vec3(1.))*1.9));
		ALBEDO=mix(fabric*stitching,p.rgb*tone,mask);
		ROUGHNESS=.96;
	}"""
func display_name(index):
	return NAMES[index] if index<NAMES.size() else EXTRA[index-NAMES.size()]
func female_index(index):
	return index in [1,6,7,9,10,12] or (index>=14 and index<26)
func model(index):
	if index<2:return "mira" if index else "ilya"
	if index<14:return "cast_%02d_00"%IDS[index-2]
	return "cast_12_%02d"%(index-14)
func use_style(data):
	style=data.duplicate(true)
	g.female=female_index(style.id)
	var p=g.looks.profile()
	p.hair=maxi(0,style.hair-1)
	p.shirt=[0,0,1,2,0,2][style.coat]
	p.face=[style.jaw*.25,style.brow*.25,style.nose*.25]
func checked(d):
	if not d.has("survivor"):return not locked
	if not d.survivor is Dictionary:return false
	for k in LIMITS:
		var n=d.survivor.get(k)
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n!=floor(n):return false
		if n<(155 if k=="height" else 0) or n>LIMITS[k]:return false
	if d.female!=female_index(int(d.survivor.id)):return false
	if locked and not g.fixture:
		for k in LIMITS:
			if k not in ["hair","beard"] and d.survivor[k]!=style[k]:return false
	return true
func restore(d):
	if d.has("survivor"):
		style=BASE.duplicate()
		for k in LIMITS:style[k]=int(d.survivor[k])
		fitted=true
		g.female=female_index(style.id)
	else:
		style=BASE.duplicate();style.id=1 if g.female else 0
		style.height=169 if g.female else 175
		style.hair=int(g.looks.profile().hair)+1
		fitted=false
	hunger_clock=0.;thirst_clock=0.;damage_clock=0.
func factor():
	return float(style.height)/175. if fitted else (.963 if g.female else 1.)
func install():
	bound.clear()
	watchcap.attach(g,style.id if fitted else int(g.female))
	if not fitted:return
	if style.id>=2:
		var template=g.zone.make_asset(model(style.id))
		for m in template.find_children("*","MeshInstance3D",true,false):
			if not m.skin:continue
			m.owner=null
			m.get_parent().remove_child(m)
			g.rig.add_child(m)
			m.skeleton=NodePath("..")
			m.skin=g.skin.skin
			m.transform=Transform3D.IDENTITY
			preload("res://cast_arms.gd").fit(style.id,m,g.rig)
			SkinMask.install(style.id,m)
			if style.id==10:m.mesh=g.looks.workwear(m.mesh,-1)
			bound.append(m)
		template.free()
		g.skin.visible=bound.is_empty()
	update()
# The scout export lost the Blender suit colours. Restore them in linear
# RGB, then convert to sRGB for the shader's source_color uniform.
func rescue_color(label:String):
	if label=="Visor":return Color(.032,.042,.046)
	var part=label.to_lower()
	for tag in ["foot","hand","neck","base","calf"]:
		if tag in part:return Color(.063,.088,.095)
	if "arm" in part or "chest" in part:return Color(.36,.159,.062)
	return Color(.124,.17,.18)
func paint(mesh,i,base,skin_only=false,cloth_only=false,winter_piece=0):
	if not base is BaseMaterial3D:return
	var rescue=style.id==10 and (base.resource_name.begins_with("Rescue_") or base.resource_name=="Visor")
	var color=rescue_color(base.resource_name).linear_to_srgb() if rescue else base.albedo_color
	var sh=ShaderMaterial.new();sh.shader=tint
	sh.set_shader_parameter("textured",base.albedo_texture!=null)
	sh.set_shader_parameter("atlas",base.albedo_texture)
	sh.set_shader_parameter("alpha_cut",base.transparency!=0)
	sh.set_shader_parameter("base",color)
	var imported=not skin_only and not cloth_only
	sh.set_shader_parameter("uniform_skin",skin_only or (imported and SkinMask.channels(style.id,i,base)))
	sh.set_shader_parameter("mapped_skin",imported and SkinMask.ISLANDS.has(style.id))
	sh.set_shader_parameter("atlas_id",style.id)
	sh.set_shader_parameter("uniform_cloth",cloth_only or rescue)
	sh.set_shader_parameter("winter_piece",winter_piece)
	sh.set_shader_parameter("tone",Color(SKINS[style.skin]) if fitted and not cloth_only else Color.WHITE)
	sh.set_shader_parameter("dye",Color.WHITE if not fitted or (rescue and base.resource_name=="Visor") else Color(DYES[style.coat]))
	sh.set_shader_parameter("fit",(style.chest-2)*.5 if cloth_only and not winter_piece else 0.)
	mesh.set_surface_override_material(i,sh)
func winter_cloth(mesh,i,sleeve):
	var tone=g.kit.coat_color() if sleeve else g.kit.trouser_color()
	paint(mesh,i,g.zone.surf(tone.to_html(false),"cloth"),false,true,2 if sleeve else 1)
func dress_limbs():
	# Restore the long sleeves and trouser cuffs, without painting the
	# exposed hand, finger or face channels as part of the fabric.
	var base=g.zone.surf("bd896e")
	var gloves=g.kit.equipped("hands")
	var coat=g.kit.coat_worn()
	var pants=g.kit.equipped("legs")=="winter_pants"
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for m in [g.skin,hands]:
		var shape=m.find_blend_shape_by_name("Summer")
		if shape>=0:m.set_blend_shape_value(shape,0. if coat else 1.)
		var legs=m.find_blend_shape_by_name("BareLegs")
		if legs>=0:m.set_blend_shape_value(legs,0. if pants else 1.)
		for i in m.mesh.get_surface_count():
			var part=m.mesh.surface_get_material(i).resource_name
			if (coat and part=="Forearm") or (pants and part in ["Shin","Shorts"] and m==g.skin):
				winter_cloth(m,i,part=="Forearm")
				continue
			if part=="Forearm" or (part=="Shin" and m==g.skin) or (part=="Gloves" and not gloves):
				if fitted:paint(m,i,base,true)
				else:m.set_surface_override_material(i,base)
func update():
	dress_limbs()
	g.guns.arms_palette.update(g)
	if not fitted:return
	g.actor.scale=Vector3.ONE*factor()
	g.looks.face_mat.set_shader_parameter("complexion",Color(SKINS[style.skin]))
	g.looks.hair.visible=style.hair>0 and not g.cap.visible
	for m in bound:
		watchcap.wear(m,g.cap.visible)
		for j in m.mesh.get_surface_count():
			var mat=m.mesh.surface_get_material(j)
			# The scout is the only additional preset with separate leg
			# panels. Leave the one-piece skins and armour atlases intact.
			if style.id==10 and g.kit.equipped("legs")=="winter_pants" and (mat.resource_name.ends_with(" Calf") or mat.resource_name.ends_with(" Thigh")):
				winter_cloth(m,j,false)
			else:paint(m,j,mat)
		for attr in SHAPE_STEP:
			var k=m.find_blend_shape_by_name(attr)
			if k>=0:m.set_blend_shape_value(k,(style[attr.to_lower()]-2)*SHAPE_STEP[attr])
	for i in g.skin.mesh.get_surface_count():
		if g.skin.mesh.surface_get_material(i).resource_name in ["Shirt","Jacket","Shorts"]:
			paint(g.skin,i,g.skin.get_active_material(i),false,true)
	g.looks.grow(0.)
func choose(index):
	var d=BASE.duplicate()
	d.id=index;d.height=169 if female_index(index) else 175
	if index<2:d.hair=2 if index else 1
	return d
func roll():
	var female=randi_range(0,1)==1
	var pool=[]
	for i in 38:
		if female_index(i)==female and i!=style.id:pool.append(i)
	var data=choose(pool.pick_random())
	for k in ["skin","coat","jaw","nose","brow","chest"]:data[k]=randi_range(0,LIMITS[k])
	data.height=randi_range(160,190)
	if not female and data.id not in [3,4,8,11,13]:data.beard=randi_range(0,3)
	if data.id<2:data.hair=randi_range(1,3)
	return data

func tick(dt):
	if not locked:return
	hunger_clock+=dt*(1.75 if g.run or g.kit.temperature<35. else 1.)
	thirst_clock+=dt*((2. if g.run else 1.)+smoothstep(37.,38.6,g.kit.temperature)*1.6)
	if hunger_clock>=50.:g.food=maxi(g.food-1,0);hunger_clock-=50.
	if thirst_clock>=39.:g.hydration=maxi(g.hydration-1,0);thirst_clock-=39.
	if g.kit.temperature<33.5 or g.kit.temperature>39.1 or not g.food or not g.hydration:
		damage_clock+=dt
		if damage_clock>=6.:
			damage_clock=0.;g.hp=maxi(0,g.hp-2)
			last_death="体温过低" if g.kit.temperature<33.5 else "中暑" if g.kit.temperature>39.1 else "缺水" if not g.hydration else "饥饿"
	else:damage_clock=0.
	if g.hp<=0:
		respawn()
		return
	auto_timer-=dt
	if auto_timer<=0. and g.lock=="":
		g.store_game(g.auto_path());auto_timer=45.
func respawn():
	if not locked:return
	g.encounter.after_death()
	if g.night_walk:g.night_walk.fail()
	g.cancel();g.guns.reset();g.guns.live.clear()
	var site=g.pawn.position
	var old=display_name(style.id)
	var lost=[]
	for id in g.slots:
		if g.owns(id) and id not in ["shirt","trousers","shoes"]:lost.append(id)
	for i in lost.size():
		var id=lost[i]
		var p=site+Vector3(cos(i*2.4),0.,sin(i*2.4))*(.25+.047*sqrt(i))
		if not g.cast(g.eye(),p+Vector3.UP*.1).is_empty():p=site
		p.y+=.04
		g.life.drop(id,p)
		if id not in g.kit.storage:g.street.dropped[id]=[p.x,p.y,p.z]
	g.slots.shirt="top";g.slots.trousers="legs";g.slots.shoes="feet"
	for id in ["shirt","trousers","shoes"]:g.kit.wet[id]=0.
	g.kit.soles.shoes=100.;g.kit.temperature=36.8;g.kit.phase=0.
	g.active="";g.quick=["","","","",""];g.chosen="";g.goals=[false,false,false,false,false,false,false]
	g.lit=false;g.flash.hide();g.street.last_weapon="";g.street.reset_view()
	g.wild.long_wood=0;g.wild.twigs=0;g.wild.bark=0
	g.life.roast_id="";g.life.cooking=0.
	hunger_clock=0.;thirst_clock=0.;damage_clock=0.
	g.hp=100;g.energy=100.;g.food=54;g.hydration=41
	g.pawn.position=g.START;g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.START
	g.terrain.trail.clear()
	g.first=false;g.yaw=0.;g.pitch=-.108;g.jumped=false;g.portrait=false
	var next=roll()
	next.life=style.life+1
	use_style(next)
	g.looks.profile().age=0.;g.looks.profile().trim=0.
	g.play.exhausted=false;g.play.posture(0,true)
	g.actor_change();g.camera_tick(.2)
	g.store_game(g.auto_path())
	var retry="    F7 重试夜归" if g.night_walk else ""
	g.notify(old+"  /  "+(last_death if last_death else "死亡")+"     新幸存者   "+display_name(style.id)+retry,6.)
