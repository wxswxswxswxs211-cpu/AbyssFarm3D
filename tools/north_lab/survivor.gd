extends RefCounted
const Marks=preload("res://wear_marks.gd")
const Apparel=preload("res://field_apparel.gd")
const FaceParts=preload("res://face_parts.gd")
const Wardrobe=preload("res://starter_clothes.gd")
const SKINS=["ffffff","f2e1cc","d7bda5","b09584","796862"]
const DYES=["ffffff","82b9c4","c57155","9dba74","736882","4e555e"]
const NAMES=["伊利亚","米拉"]
const ASIAN_NAMES=["陆川","林岚"]
# Keep the legacy fields in the save schema for earlier lives. Both
# survivor rigs use the neutral 1.79 m bind, including arm reach and eyes.
const HEIGHT=179
const BUILD={"height":HEIGHT,"weight":2,"chest":2}
const BASE={"origin":0,"id":0,"hair":1,"beard":0,"skin":0,"coat":0,"jaw":2,"brow":2,"nose":2,"chest":2,"height":HEIGHT,"life":0,
	"eyes":2,"ears":2,"weight":2,"tattoo":0,"outfit":0,"iris":0,"pigment":0}
const LIMITS={"origin":1,"id":1,"hair":9,"beard":3,"skin":4,"coat":5,"jaw":4,"brow":4,"nose":4,"chest":4,"height":195,"life":9999999,
	"eyes":4,"ears":4,"weight":4,"tattoo":5,"outfit":5,"iris":6,"pigment":7}
# Zero preserves the original art direction of a pre-colour save.
const TONES=["iris","pigment"]
const NEW_FIELDS=["eyes","ears","weight","tattoo","outfit"]
var style=BASE.duplicate()
# Character draws must not reseed the weather, wildlife or loot streams.
var casting=RandomNumberGenerator.new()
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
	casting.randomize()
	tint.code="""shader_type spatial;
	render_mode cull_disabled;
	uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
	uniform vec3 tone:source_color=vec3(1.);
	uniform vec4 base:source_color=vec4(1.);
	uniform bool textured;
	uniform bool alpha_cut;
	uniform bool uniform_skin;
	uniform bool ankle_rib;
	uniform bool bare_foot;
	uniform bool open_collar;
	instance uniform vec4 bare_film=vec4(0.);
	instance uniform vec2 wrist_film=vec2(0.);
	uniform bool on_hand=false;
	uniform int limb_kind=0;
	uniform sampler2D palm_fiber:filter_linear_mipmap_anisotropic,repeat_enable;
	uniform bool wrapped_palm=false;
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
	"""+FaceParts.INK_SHADER+preload("res://arm_finish.gd").SURFACE+Wardrobe.PATTERN+Wardrobe.FINISH+Apparel.FABRIC+preload("res://hand_finish.gd").SURFACE+Marks.THREADS+Marks.WEAVE+"""
	void fragment(){
		vec4 p=base;
		float stitching=1.;
		vec3 rest=COLOR.rgb*vec3(1.,2.,1.)-vec3(0.,0.,.5);
		if(winter_piece!=0){
			stitching=tailoring(rest);
		}else if(textured && cut==0){p*=texture(atlas,UV);}
		if(alpha_cut && p.a<.4){discard;}
		vec3 fabric=p.rgb;
		if(anatomical<4 && garment>0)fabric=starter(fabric,vec3(UV2,rest.z));
		if(anatomical<4 && cut>0)fabric=tailor_cloth(fabric,vec3(UV2,rest.z));
		ALBEDO=uniform_skin?p.rgb*tone:fabric*stitching;
		if(bare_foot){
			float z=rest.z;
			float dx=abs(UV2.x)-.184-z*.12;
			float edge=smoothstep(.07,.095,z+.12*dx);
			float underside=1.-smoothstep(.005,.025,UV2.y);
			float tendons=1.-smoothstep(.001,.008,abs(dx+.016+z*.06));
			float toes=abs(fract((dx+.02+z*.22)*45.)-.5);
			float gap=(1.-smoothstep(.016,.132,toes))*edge;
			float tone_down=1.-smoothstep(.042,.144,UV2.y);
			float clear=1.-smoothstep(.002,.012,length(fwidth(rest)));
			ALBEDO*=mix(vec3(1.),vec3(1.,.864,.8),tone_down);
			ALBEDO*=1.-.286*underside+clear*(.088*tendons-.367*gap-.114*sewn(z-.078+.17*dx,.002,.002));
		}
		if(ankle_rib){
			if(rest.y<.079)discard;
			float yarn=sin(rest.x*581.+rest.z*438.)*(1.-smoothstep(.001,.009,length(fwidth(rest))));
			ALBEDO=base.rgb*(.78+.085*yarn+.28*smoothstep(.143,.146,rest.y));
		}
		if(anatomical<4 && open_collar){
			float neck_edge=1.476+max(0.,rest.x-.012)*.43;
			if(rest.x<.078 && rest.y>neck_edge){
				float below_chin=smoothstep(1.47,1.54,rest.y)*(1.-smoothstep(.033,.079,rest.x));
				ALBEDO=neck*(1.-.34*below_chin);
			}
			else if(rest.x<.102 && rest.y>neck_edge-.013) ALBEDO*=.54;
		}
		ROUGHNESS=.96;
		SPECULAR=.5;
		if(bare_foot)skin_detail(rest.xzy,VERTEX,.792,ALBEDO,NORMAL,ROUGHNESS,SPECULAR);
		if(limb_kind>0){
			vec3 limb=hand_plane(rest);
			float aa=clamp(length(fwidth(limb))*461.,.77,5.);
			if(limb_kind==1){
				ALBEDO=dermis(ALBEDO,limb,aa);
				skin_detail(limb,VERTEX,1.,ALBEDO,NORMAL,ROUGHNESS,SPECULAR);
				if(tattoo>0)ALBEDO=arm_ink(ALBEDO,COLOR.rgb,wrist_socket);
			}else if(limb_kind==2){
				ALBEDO=work_cuff(ALBEDO,limb,aa);
				if(duty==8)ALBEDO=forest_print(limb,hue,0.)*.85;
				if(road_cut>0){
					vec3 cloth_arm=hand_plane(vec3(abs(UV2.x),UV2.y,rest.z));
					road_cuff(base.rgb,cloth_arm,aa,VERTEX,NORMAL,ALBEDO,ROUGHNESS,SPECULAR);
				}
			}else{
				ALBEDO=handwear(base.rgb,limb,aa,limb_kind==4);
				// Use material coordinates in the closed hand's bind
				// pose so the grain follows the wrist through recoil.
				vec2 panel=vec2(limb.y+.46*limb.x,limb.z-.073*limb.x);
				vec3 nap=texture(palm_fiber,panel*(limb_kind==3?4.37:3.11)).rgb;
				float grip=smoothstep(.03,.075,-limb.z);
				ALBEDO*=max(.42,1.+(nap.r-.529)*2.11);
				if(limb_kind==3){
					float facing=smoothstep(-.025,.012,limb.x);
					ALBEDO*=mix(vec3(.53,.58,.63),vec3(1.375,1.19,.993),.26+.74*facing);
					ALBEDO*=1.-grip*.11;
				}
				AO=nap.b;
				ROUGHNESS=clamp(nap.g*.54+(limb_kind==3?.377:.55),.48,.98);
			}
			if(wrapped_palm){
				vec3 pattern=vec3((COLOR.a-.5)*160.,UV2);
				float soften=clamp(length(fwidth(pattern))*.48,.29,4.5);
				if(limb_kind==1){
					dorsal_plane(pattern,UV,soften,ALBEDO,ROUGHNESS,SPECULAR,AO);
				}else{
					riding_glove(pattern,UV,soften,ALBEDO,ROUGHNESS,AO);
					if(road_mitts && limb_kind==3){ALBEDO=road_grip(ALBEDO,pattern,soften);ROUGHNESS=.513;}
				}
			}
		}
	"""+Apparel.LIGHT+Marks.FINISH+"""
		// Garments read the saturation of their own item. Exposed skin
		// reads the same film for the field and near-camera skeletons.
		if(limb_kind==1 || anatomical==2 || anatomical==3 || bare_foot){
			float water=bare_foot?bare_film.w:(anatomical==3?bare_film.z:(on_hand?bare_film.y:bare_film.x));
			if(water>.002){
				vec3 flow=wrapped_palm?vec3(UV2,(COLOR.a-.5)*160.):rest*1000.;
				float strand=.5+.5*sin(.267*flow.y+.087*flow.z+.533*sin(.196*flow.x));
				float film=water*(.639+.29*strand);
				ALBEDO*=1.-.074*film;
				ROUGHNESS=mix(ROUGHNESS,min(.408,ROUGHNESS),film);
				SPECULAR=min(.637,SPECULAR+film*.142);
			}
		}else if(limb_kind>=2){
			float water=(limb_kind==2?wrist_film.y:wrist_film.x);
			ALBEDO*=1.-water*(limb_kind==3?.172:.236);
			ROUGHNESS=mix(ROUGHNESS,min(ROUGHNESS,limb_kind==3?.362:.638),water);
		}
	}"""
func display_name(index,origin=-1):
	if origin<0:origin=style.get("origin",0) if index==style.id else int(index==1)
	return ASIAN_NAMES[index] if origin==1 else NAMES[index]
func portrait_key():
	return style.get("origin",0) if fitted else 0
func female_index(index):
	# The additional P3M ids survive only as a migration table.
	return index in [1,6,7,9,10,12] or (index>=14 and index<26)
static func standard(data):
	var fitted_style=data.duplicate(true)
	fitted_style.merge(BUILD,true)
	for key in TONES:
		if not fitted_style.has(key):fitted_style[key]=0
	return fitted_style

func use_style(data):
	style=standard(data)
	g.female=style.id==1
	var p=g.looks.profile()
	p.hair=maxi(0,style.hair-1)
	p.shirt=[0,0,1,2,0,2][style.coat]
	p.face=[style.jaw*.25,style.brow*.25,style.nose*.25]

func normalized(raw):
	if not raw is Dictionary or raw.has("iris")!=raw.has("pigment"):return {}
	var old=true
	for k in NEW_FIELDS:
		if raw.has(k):old=false
	var result=BASE.duplicate()
	for k in LIMITS:
		if old and k in NEW_FIELDS:continue
		if k in TONES and not raw.has(k):continue
		# Before the portrait selector both saved faces used the first socket.
		if k=="origin" and not raw.has(k):continue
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
	result.merge(BUILD,true)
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
	return 1.
func install():
	watchcap.attach(g,style.id if fitted else int(g.female))
	if fitted:update()
# A swatch specifies dry dye. Tint once, in display colour space, before
# the cloth shader applies weave or either camera applies its lighting.
# Keep the brightness changes from rain, including at the wrist seams.
func cloth_tint(origin:Color,lower=false)->Color:
	if not fitted or style.coat==0:return origin
	var tinting=Color(DYES[style.coat])
	var body=clampf(origin.get_luminance()/.525,.08,1.)
	var wool=Color(tinting.r*body,tinting.g*body,tinting.b*body,origin.a)
	return origin.lerp(wool,.47 if lower else .903)

func paint(mesh,i,base,skin_only=false,winter_piece=0):
	if not base is BaseMaterial3D:return
	var part=mesh.mesh.surface_get_material(i).resource_name
	var sh=ShaderMaterial.new();sh.shader=tint
	if skin_only or part in ["Shin","Jacket"]:preload("res://skin_fields.gd").bind(sh)
	sh.set_shader_parameter("textured",base.albedo_texture!=null)
	sh.set_shader_parameter("atlas",base.albedo_texture)
	sh.set_shader_parameter("alpha_cut",base.transparency!=0)
	var pigment=base.albedo_color
	if not skin_only and part in ["Shirt","Jacket","Forearm","Shorts","Shin"]:
		var worn_id=g.kit.equipped("legs" if part in ["Shorts","Shin"] else "top")
		if worn_id not in g.encounter.remains.wardrobe.catalog and worn_id not in g.riding.stock:
			pigment=cloth_tint(pigment,part in ["Shorts","Shin"])
	sh.set_shader_parameter("base",pigment)
	sh.set_shader_parameter("uniform_skin",skin_only)
	var cut=0
	if part=="Shirt":
		var top=g.kit.equipped("top")
		if top=="shirt":cut=1
		elif top:cut={"fold_blue":2,"fold_red":3,"fold_green":4}.get(g.WORLD[top][1],1)
		else:cut=5
		sh.set_shader_parameter("packed_back",not g.kit.back.is_empty() and g.kit.back[0].visible)
	elif part=="Shorts" or (part=="Shin" and winter_piece):cut=7 if winter_piece else 6
	elif part=="Forearm" and winter_piece:cut=8
	if cut:
		sh.set_shader_parameter("cut",cut)
		sh.set_shader_parameter("atelier",g.zone.materials.pigments.tailor)
	if part=="Shoes":
		sh.set_shader_parameter("ankle_rib",not skin_only)
		sh.set_shader_parameter("bare_foot",skin_only)
	if part=="Shirt" and not g.kit.coat_worn():
		sh.set_shader_parameter("open_collar",true)
		sh.set_shader_parameter("neck",Color("bd896e")*Color(SKINS[style.skin]))
	if part in ["Forearm","Gloves"]:
		var kind=1 if skin_only else 2 if part=="Forearm" else 3 if g.kit.protective_hands(g.kit.equipped("hands")) else 4
		sh.set_shader_parameter("limb_kind",kind)
		sh.set_shader_parameter("on_hand",part=="Gloves")
		if kind>=3:
			sh.set_shader_parameter("palm_fiber",g.zone.materials.pigments["field_saddle" if kind==3 else "field_linen"])
		sh.set_shader_parameter("wrapped_palm",part=="Gloves" and mesh.mesh.resource_name=="ArticulatedHand")
	sh.set_shader_parameter("winter_piece",winter_piece)
	sh.set_shader_parameter("tone",Color(SKINS[style.skin]) if fitted and skin_only else Color.WHITE)
	sh.set_shader_parameter("tattoo",style.tattoo if fitted and skin_only and part=="Forearm" else 0)
	if fitted and not winter_piece:
		if (part=="Shirt" and g.kit.equipped("top")=="shirt") or (part=="Shorts" and g.kit.equipped("legs")=="trousers"):
			sh.set_shader_parameter("garment",1 if part=="Shirt" else 2)
			sh.set_shader_parameter("outfit",style.outfit)
	if mesh!=g.skin and part in ["Forearm","Gloves"] and mesh.find_blend_shape_by_name("CoverMouth")>=0:
		# The empty view uses the same elbow and glove as the field suit.
		Apparel.dress(g,g.skin,part,sh)
	else:Apparel.dress(g,mesh,part,sh)
	Marks.fabric(g,part,sh,skin_only)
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
	var pants=g.kit.long_pants()
	var shod=g.kit.equipped("feet")
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for m in [g.skin,hands]:
		var shape=m.find_blend_shape_by_name("Summer")
		if shape>=0:m.set_blend_shape_value(shape,0. if coat else 1.)
		var legs=m.find_blend_shape_by_name("BareLegs")
		if legs>=0:m.set_blend_shape_value(legs,0. if pants else 1.)
		for i in m.mesh.get_surface_count():
			var part=m.mesh.surface_get_material(i).resource_name
			if m==g.skin and part=="Shoes":
				var yarn="392e28" if shod and g.WORLD[shod][1]=="boots" else "786b51" if shod.begins_with("wrap") else "767567"
				paint(m,i,g.zone.surf(yarn) if shod else base,shod.is_empty())
				continue
			if (coat and part=="Forearm") or (pants and part in ["Shin","Shorts"] and m==g.skin):
				winter_cloth(m,i,part=="Forearm")
				continue
			if part in ["Gloves","Forearm"]:
				if part=="Gloves" and gloves!="":
					paint(m,i,g.zone.surf(g.kit.hand_dye(gloves)))
				else:paint(m,i,base,true)
				continue
			if (part=="Shin" and m==g.skin) or (part=="Jacket" and not coat and m==g.skin):
				if fitted:paint(m,i,base,true)
				else:m.set_surface_override_material(i,base)
	g.signs.runoff.dress(g,gloves,coat,pants,shod)
func update():
	dress_limbs()
	g.guns.arms_palette.update(g)
	for i in g.skin.mesh.get_surface_count():
		if g.skin.mesh.surface_get_material(i).resource_name in ["Shirt","Jacket","Shorts"]:
			paint(g.skin,i,g.skin.get_active_material(i))
	if not fitted:
		Apparel.fit_pack(g)
		g.outfitter.dress(g)
		return
	g.looks.expression("complexion",Color(SKINS[style.skin]))
	g.looks.cover()
	FaceParts.apply(g.skin,g.looks.face_mat,style)
	g.looks.fibre_mat.set_shader_parameter("opening",g.looks.face_mat.get_shader_parameter("opening"))
	var hands=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for m in [g.skin,hands]:
		for key in ["Chest","Build","Frame"]:
			var n=m.find_blend_shape_by_name(key)
			m.set_blend_shape_value(n,0.)
	Apparel.fit_pack(g)
	g.outfitter.dress(g)
	g.looks.grow(0.)
func signature_hair(sex,origin):
	return ([9,2] if sex else [1,5])[origin]
func choose(index,origin=-1):
	var d=BASE.duplicate()
	d.id=int(female_index(index))
	d.origin=d.id if origin<0 else origin
	d.hair=signature_hair(d.id,d.origin)
	return d
func roll():
	var data=BASE.duplicate()
	for k in ["id","origin","skin","coat","jaw","nose","brow","hair","eyes","ears","outfit","tattoo"]:
		data[k]=casting.randi_range(0,LIMITS[k])
	if not data.id:data.beard=casting.randi_range(0,LIMITS.beard)
	for key in TONES:data[key]=casting.randi_range(1,LIMITS[key])
	return data

func fresh(life=0):
	var data=roll()
	data.life=clampi(life,0,LIMITS.life)
	fitted=true
	locked=true
	use_style(data)
	g.looks.profile().age=0.
	g.looks.profile().trim=0.
	auto_timer=45.
	hunger_clock=0.;thirst_clock=0.;damage_clock=0.

func tick(dt):
	if not locked:return
	g.nutrition.advance(g,dt)
	thirst_clock+=dt*((2. if g.run else 1.)+smoothstep(37.,38.6,g.signs.reading())*1.6)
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
	if auto_timer<=0. and g.lock=="" and g.toss.flights.is_empty():
		g.store_game(g.auto_path());auto_timer=45.
func respawn():
	if not locked:return
	g.breath.reset()
	g.signs.restore({})
	g.zone.steps.silence()
	g.toss.cancel()
	g.toss.settle(g)
	g.placing.cancel()
	if g.region.port.freight.carrying:g.region.port.freight.lower(g,true)
	g.rest_seat.leave(g)
	if g.motor.seat>=0:
		g.motor.speed=0.;g.motor.leave(g)
		if g.motor.seat>=0:
			var roof=g.motor.position+Vector3.UP*1.47
			g.motor.release(g)
			g.pawn.position=roof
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
	for id in ["shirt","trousers","shoes"]:
		if g.motor.storage.is_bin(g.slots[id]):continue
		g.slots[id]=g.kit.home[id];g.kit.wet[id]=0.
		g.upkeep.set_value(id,100.)
	g.upkeep.tears=0
	g.kit.temperature=36.8;g.kit.phase=0.
	g.region.works.dust.clear_body()
	g.active="";g.quick=["","","","",""];g.chosen="";g.goals=[false,false,false,false,false,false,false]
	g.lit=false;g.flash.hide();g.street.last_weapon="";g.street.reset_view()
	g.wild.long_wood=0;g.wild.twigs=0;g.wild.bark=0
	g.life.roast_id="";g.life.cooking=0.
	hunger_clock=0.;thirst_clock=0.;damage_clock=0.
	g.hp=100;g.energy=100.;g.food=54;g.hydration=41
	g.nutrition.digestion=0.
	g.pawn.position=g.START;g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.START
	g.terrain.trail.clear()
	g.first=false;g.yaw=0.;g.pitch=-.108;g.jumped=false;g.portrait=false
	fresh(style.life+1)
	g.play.exhausted=false;g.play.posture(0,true)
	g.actor_change();g.camera_tick(.2)
	g.store_game(g.auto_path())
	var retry="    F7 重试" if g.night_walk else ""
	g.notify(old+"  /  "+(last_death if last_death else "死亡")+"     新幸存者   "+display_name(style.id)+retry,6.)
