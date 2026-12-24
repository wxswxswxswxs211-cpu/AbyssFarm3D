extends RefCounted
const FaceParts=preload("res://face_parts.gd")
const Wardrobe=preload("res://starter_clothes.gd")
const SKINS=["ffffff","f1ccb0","d49d78","aa7458","754833"]
const DYES=["ffffff","82b9c4","c57155","9dba74","736882","4e555e"]
const NAMES=["伊利亚","米拉"]
const BASE={"id":0,"hair":1,"beard":0,"skin":0,"coat":0,"jaw":2,"brow":2,"nose":2,"chest":2,"height":175,"life":0,
	"eyes":2,"ears":2,"weight":2,"tattoo":0,"outfit":0}
const LIMITS={"id":1,"hair":9,"beard":3,"skin":4,"coat":5,"jaw":4,"brow":4,"nose":4,"chest":4,"height":195,"life":9999999,
	"eyes":4,"ears":4,"weight":4,"tattoo":5,"outfit":5}
const NEW_FIELDS=["eyes","ears","weight","tattoo","outfit"]
var style=BASE.duplicate()
var g
var watchcap=preload("res://watchcap.gd").new()
var tint=Shader.new()
var locked=false
var auto_timer=45.
var hunger_clock=0.
var thirst_clock=0.
var damage_clock=0.
var last_death=""
var fitted=false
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
	uniform bool open_collar;
	uniform vec3 neck:source_color;
	uniform int winter_piece=0;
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
	"""+FaceParts.INK_SHADER+Wardrobe.PATTERN+"""
	void fragment(){
		vec4 p=base;
		float stitching=1.;
		vec3 rest=COLOR.rgb*vec3(1.,2.,1.)-vec3(0.,0.,.5);
		if(winter_piece!=0){
			vec2 weave=vec2(rest.x+rest.z*.63,rest.y)*1.24;
			p.rgb*=texture(atlas,weave).rgb;
			stitching=tailoring(rest)*1.12;
		}else if(textured){p*=texture(atlas,UV);}
		if(alpha_cut && p.a<.4){discard;}
		vec3 fabric=mix(p.rgb,vec3(dot(p.rgb,vec3(.30,.58,.12)))*dye,min(1.,length(dye-vec3(1.))*1.9));
		if(garment>0)fabric=starter(fabric,rest);
		ALBEDO=uniform_skin?p.rgb*tone:fabric*stitching;
		if(open_collar){
			float neck_edge=1.476+max(0.,rest.x-.012)*.43;
			if(rest.x<.078 && rest.y>neck_edge) ALBEDO=neck;
			else if(rest.x<.102 && rest.y>neck_edge-.013) ALBEDO*=.54;
		}
		if(tattoo>0)ALBEDO=arm_ink(ALBEDO,COLOR.rgb);
		ROUGHNESS=.96;
	}"""
func display_name(index):
	return NAMES[index]
func female_index(index):
	# The additional P3M ids survive only as a migration table.
	return index in [1,6,7,9,10,12] or (index>=14 and index<26)
func use_style(data):
	style=data.duplicate(true)
	g.female=style.id==1
	var p=g.looks.profile()
	p.hair=maxi(0,style.hair-1)
	p.shirt=[0,0,1,2,0,2][style.coat]
	p.face=[style.jaw*.25,style.brow*.25,style.nose*.25]

func normalized(raw):
	if not raw is Dictionary:return {}
	var old=true
	for k in NEW_FIELDS:
		if raw.has(k):old=false
	var result=BASE.duplicate()
	for k in LIMITS:
		if old and k in NEW_FIELDS:continue
		var n=raw.get(k)
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n!=floor(n):return {}
		var ceiling=LIMITS[k]
		if old and k=="id":ceiling=37
		if old and k=="hair":ceiling=3
		if n<(155 if k=="height" else 0) or n>ceiling:return {}
		result[k]=int(n)
	if old:
		result.id=int(female_index(result.id))
		if result.hair==0:result.hair=2 if result.id else 1
	return result

func checked(d):
	if not d.has("survivor"):return not locked
	var data=normalized(d.survivor)
	if data.is_empty() or d.female!=(data.id==1):return false
	if locked and not g.fixture:
		for k in LIMITS:
			if k not in ["hair","beard"] and data[k]!=style[k]:return false
	return true
func restore(d):
	if d.has("survivor"):
		use_style(normalized(d.survivor))
		fitted=true
	else:
		style=choose(int(g.female))
		style.hair=int(g.looks.profile().hair)+1
		fitted=false
	hunger_clock=0.;thirst_clock=0.;damage_clock=0.
func factor():
	return float(style.height)/179. if fitted else (.963 if g.female else 1.)
func install():
	watchcap.attach(g,style.id if fitted else int(g.female))
	if fitted:update()
func paint(mesh,i,base,skin_only=false,winter_piece=0):
	if not base is BaseMaterial3D:return
	var part=mesh.mesh.surface_get_material(i).resource_name
	var sh=ShaderMaterial.new();sh.shader=tint
	sh.set_shader_parameter("textured",base.albedo_texture!=null)
	sh.set_shader_parameter("atlas",base.albedo_texture)
	sh.set_shader_parameter("alpha_cut",base.transparency!=0)
	sh.set_shader_parameter("base",base.albedo_color)
	sh.set_shader_parameter("uniform_skin",skin_only)
	if part=="Shirt" and not g.kit.coat_worn():
		sh.set_shader_parameter("open_collar",true)
		sh.set_shader_parameter("neck",Color("bd896e")*Color(SKINS[style.skin]))
	sh.set_shader_parameter("winter_piece",winter_piece)
	sh.set_shader_parameter("tone",Color(SKINS[style.skin]) if fitted and skin_only else Color.WHITE)
	sh.set_shader_parameter("dye",Color(DYES[style.coat]) if fitted and not skin_only else Color.WHITE)
	sh.set_shader_parameter("tattoo",style.tattoo if fitted and skin_only and part=="Forearm" else 0)
	if fitted and not winter_piece:
		if (part=="Shirt" and g.kit.equipped("top")=="shirt") or (part=="Shorts" and g.kit.equipped("legs")=="trousers"):
			sh.set_shader_parameter("garment",1 if part=="Shirt" else 2)
			sh.set_shader_parameter("outfit",style.outfit)
	mesh.set_surface_override_material(i,sh)
func winter_cloth(mesh,i,sleeve):
	var tone=g.kit.coat_color() if sleeve else g.kit.trouser_color()
	paint(mesh,i,g.zone.surf(tone.to_html(false),"cloth"),false,2 if sleeve else 1)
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
			if part=="Forearm" or (part=="Shin" and m==g.skin) or (part=="Gloves" and not gloves) or (part=="Jacket" and not coat and m==g.skin):
				if fitted:paint(m,i,base,true)
				else:m.set_surface_override_material(i,base)
func update():
	dress_limbs()
	g.guns.arms_palette.update(g)
	if not fitted:return
	g.looks.face_mat.set_shader_parameter("complexion",Color(SKINS[style.skin]))
	g.looks.hair.visible=not g.cap.visible
	FaceParts.apply(g.skin,g.looks.face_mat,style)
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for m in [g.skin,hands]:
		for key in ["Chest","Build","Frame"]:
			var n=m.find_blend_shape_by_name(key)
			var value=0.
			match key:
				"Chest":value=[-.37,-.17,0.,.5,1.][style.chest]
				"Build":value=(style.weight-2)*.5
				"Frame":value=(style.height-175)*.05
			m.set_blend_shape_value(n,value)
	for i in g.skin.mesh.get_surface_count():
		if g.skin.mesh.surface_get_material(i).resource_name in ["Shirt","Jacket","Shorts"]:
			paint(g.skin,i,g.skin.get_active_material(i))
	g.looks.grow(0.)
func choose(index):
	var d=BASE.duplicate()
	d.id=int(female_index(index));d.height=169 if d.id else 175
	d.hair=2 if d.id else 1
	return d
func roll():
	var data=choose(randi_range(0,1))
	for k in ["skin","coat","jaw","nose","brow","chest","hair","eyes","ears","weight","outfit","tattoo"]:
		data[k]=randi_range(0,LIMITS[k])
	data.height=randi_range(160,190)
	if not data.id:data.beard=randi_range(0,3)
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
	next.life=mini(style.life+1,LIMITS.life)
	use_style(next)
	g.looks.profile().age=0.;g.looks.profile().trim=0.
	g.play.exhausted=false;g.play.posture(0,true)
	g.actor_change();g.camera_tick(.2)
	g.store_game(g.auto_path())
	var retry="    F7 重试夜归" if g.night_walk else ""
	g.notify(old+"  /  "+(last_death if last_death else "死亡")+"     新幸存者   "+display_name(style.id)+retry,6.)
