extends Node3D
const District=preload("res://district.gd")
const HUD=preload("res://journal.gd")
const SAVE="user://street_01.json"
const START=Vector3(2.045,.04,9.19)
const GLOVE="glove"
const MASK="mask"
const BINS=["p0","p1","p2","p3","p4","p5","p6","p7","p8","p9","p10","p11","p12","p13","p14","p15","p16","p17","p18","p19","p20","p21","p22","p23"]
const WATER=["pet","glass","flask","pet_flat"]
const CUP_ITEMS=["opener","flask","cap","flip"]
var wild=preload("res://outdoors.gd").new()
var looks=preload("res://looks.gd").new()
var kit=preload("res://tailor.gd").new()
var life=preload("res://life.gd").new()
var guns=preload("res://firearms.gd").new()
var identity=preload("res://survivor.gd").new()
var creator=preload("res://creator.gd").new()
var street=preload("res://street_actions.gd").new()
var play=preload("res://motion.gd").new()
var active=""
var hp=80
var WORLD={
	"kit":["急救包","MedKit_Gdt",Vector3(-1.294,.856,-.717),.148],
	"pills":["药瓶","PillBottle_Gdt",Vector3(-.962,.857,-.748),.115],
	"scissors":["剪刀","scissors",Vector3(-1.729,.856,-.738),.146],
	"lighter":["塑料打火机","lighter",Vector3(2.332,.854,.011),.081],
	"flip":["翻盖打火机","flip",Vector3(.579,.535,-3.325),.081],
	"opener":["开罐器","opener",Vector3(.198,.958,-3.27),.048],
	"pet":["饮料瓶","pet",Vector3(.94,.854,-.428),.267],
	"glass":["玻璃瓶","glass",Vector3(-1.893,.852,-.777),.267],
	"flask":["水壶","flask",Vector3(.596,.958,-3.312),.267],
	"cap":["针织帽","watchcap",Vector3(.284,1.402,-3.331),.171],
	"can_a":["肉罐头","tin0",Vector3(1.61,.85,.01),.094],
	"can_b":["蔬菜罐头","tin3",Vector3(2.104,.85,-.02),.094],
	"can_c":["旅行罐头","tin6",Vector3(-.69,.853,-.879),.094],
	"mask":["防毒面罩","GasMask",Vector3(3.48,.729,-2.681),.247],
	"glove":["防寒手套","mitts",Vector3(.953,.852,.049),.095],
	"torch":["旧手电筒","Flashlight",Vector3(3.507,.734,-2.46),.132]
}
var stockroom=preload("res://district_stock.gd").new()
var zone=District.new()
var pawn=CharacterBody3D.new()
var cam=Camera3D.new()
var ui=HUD.new()
var yaw=0.
var pitch=-.108
var first=false
var portrait=false
var female=false
var focus=false
var actor:Node3D
var anim:AnimationPlayer
var rig:Skeleton3D
var skin:MeshInstance3D
var belt_lamp:Node3D
var hand_prop:Node3D
var pov_prop:Node3D
var held:Node3D
var sock:BoneAttachment3D
var hand_view=Node3D.new()
var mask:Node3D
var inspection=false
var note=""
var note_time=0.
var food=54
var energy=100.
var elapsed=0.
var lock=""
var event=""
var carry=""
var jumped=false
var run=false
var gait=preload("res://stride.gd").new()
var foot_step=preload("res://foot_step.gd").new()
var burden=preload("res://burden.gd").new()
var breath=preload("res://exertion.gd").new()
var encounter=preload("res://encounter.gd").new()
var legs
var orbit=preload("res://shoulder.gd").new()
var slots={}
var quick=["","","","",""]
var drops={}
var goals=[false,false,false,false,false,false,false]
var cap:Node3D
var tool:Node3D
var lid:Node3D
var origin:Vector3
var initial_yaw=0.
var initial_pitch=0.
var hydration=41
var chosen=""
var loads={"pet":false,"glass":false,"flask":false,"pet_flat":false}
var opened={"can_a":false,"can_b":false,"can_c":false}
var motion=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
var frames=0
var lit=false
var flash=SpotLight3D.new()
var frozen=false
var prompts=""
var running_tests=false
var field_test=false
var season_test=OS.get_cmdline_user_args().has("--seasons") or OS.get_cmdline_user_args().has("--return")
var season_spot=0
var night_walk
var fitting=OS.get_cmdline_user_args().has("--fitting")
var body_shadow=preload("res://body_shadow.gd").new()
var portrait_age=0.
var fixture=OS.get_cmdline_user_args().has("--bag")
var terrain=preload("res://terrain_cycle.gd").new()
func _ready():
	running_tests=OS.get_cmdline_user_args().has("--check") or OS.get_cmdline_user_args().has("--shots") or OS.get_cmdline_user_args().has("--cast") or OS.get_cmdline_user_args().has("--rifle")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--winter") or OS.get_cmdline_user_args().has("--motion")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--stride")
	running_tests=running_tests or OS.get_cmdline_user_args().has("--field-review")
	field_test=not running_tests and (season_test or fitting or OS.get_cmdline_user_args().has("--range") or OS.get_cmdline_user_args().has("--dusk"))
	preload("res://pantry.gd").new().build(zone)
	add_child(zone);zone.street();zone.shop()
	add_child(wild);wild.grow(self);looks.init(self)
	add_child(pawn);pawn.position=START
	var cs=CollisionShape3D.new()
	cs.shape=CapsuleShape3D.new();cs.shape.height=1.795;cs.shape.radius=.286
	pawn.add_child(cs);cs.position=Vector3(0,.899,0)
	pawn.floor_snap_length=.178
	add_child(cam);cam.near=.039;cam.far=260;cam.current=true
	zone.camera_filter(cam)
	cam.add_child(hand_view);cam.add_child(flash);flash.position=Vector3(.11,-.048,0.)
	flash.spot_angle=26;flash.spot_range=14;flash.light_energy=7.2;flash.shadow_enabled=true;flash.visible=false
	identity.setup(self)
	street.setup(self)
	kit.setup(self)
	add_child(guns);guns.setup(self)
	add_child(life);life.setup(self)
	kit.cover_roofs()
	zone.loft.stock(self)
	street.add_hall()
	street.add_flat()
	preload("res://south_line.gd").stock(self)
	street.locker.setup(self)
	stockroom.setup(self)
	for id in WORLD:
		var entry=WORLD[id]
		drops[id]=item(id,zone,entry[2],entry[3])
		if not slots.has(id):slots[id]="world"
		if id in CUP_ITEMS or slots[id]!="world" or street.locker.hidden(self,id):drops[id].hide()
	for id in wild.ages:wild.color_fruit(id)
	play.setup(self)
	breath.setup(self)
	actor_change()
	add_child(ui);ui.setup(self)
	ui.add_child(creator);creator.setup(self);guns.ui_setup()
	add_child(encounter);encounter.setup(self)
	terrain.setup(self)
	if not OS.get_cmdline_user_args().has("--shots"):zone.ambience()
	if not running_tests:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if fixture:call_deferred("bag_preview")
		else:call_deferred("start_life")
	else:call_deferred("verify")
func item(id,parent,p,h):
	if WORLD[id][1]!="mitts":return zone.fit(WORLD[id][1],parent,p,h)
	var pair=Node3D.new()
	parent.add_child(pair);pair.position=p;pair.scale=Vector3.ONE*h/.095
	for sign_ in [-1,1]:
		var x=sign_*.055
		zone.box(Vector3(x,.031,0),Vector3(.091,.051,.146),"49352b","cloth",false,pair)
		zone.box(Vector3(x,.031,.067),Vector3(.106,.063,.054),"765640","cloth",false,pair)
		zone.box(Vector3(x+sign_*.046,.024,-.008),Vector3(.033,.042,.086),"513626","cloth",false,pair).rotation.y=-.29*sign_
		for j in 4:zone.box(Vector3(x+.022*(j-1.5),.031,-.081),Vector3(.019,.046,.061),"382824","cloth",false,pair)
	return pair
func actor_change():
	if actor:
		pawn.remove_child(actor);actor.free()
	actor=zone.make_asset("mira" if female else "ilya")
	pawn.add_child(actor)
	if not identity.fitted:actor.scale=Vector3.ONE*identity.factor()
	actor.rotation.y=PI
	skin=actor.find_children("*","MeshInstance3D",true,false)[0]
	anim=actor.find_children("*","AnimationPlayer",true,false)[0]
	rig=actor.find_children("*","Skeleton3D",true,false)[0]
	gait.install(rig,anim)
	orbit.reset()
	for a in ["idle","walk","run","present","low","prone","duck","crawl","guard","brace","carry_long"]:anim.get_animation(a).loop_mode=Animation.LOOP_LINEAR
	anim.play("idle");anim.advance(0.)
	if identity.fitted:
		var body_length=preload("res://stature.gd").new()
		body_length.name="Stature"
		body_length.centimetres=identity.style.height
		rig.add_child(body_length)
	preload("res://grip.gd").new().bind(self,rig,false)
	legs=preload("res://leg_turn.gd").new()
	rig.add_child(legs)
	sock=BoneAttachment3D.new();sock.name="RightHandProp"
	rig.add_child(sock);sock.bone_name="hand_r"
	var belt=BoneAttachment3D.new();rig.add_child(belt);belt.bone_name="pelvis"
	var low=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.inverse()
	belt_lamp=zone.fit("Flashlight",belt,low*Vector3(.188,-.095,.011),.17)
	belt_lamp.basis=low
	var head=BoneAttachment3D.new();rig.add_child(head);head.bone_name="head"
	var basis=rig.get_bone_global_rest(rig.find_bone("head")).basis
	cap=zone.fit("watchcap",head,basis.inverse()*Vector3(0,.128,.011),.144)
	cap.basis=basis.inverse()
	mask=zone.fit("GasMask",head,basis.inverse()*Vector3(0,-.007,.122),.232)
	mask.basis=basis.inverse()*Basis(Vector3.UP,0.)
	for part in hand_view.get_children():part.free()
	var hands=zone.make_asset("mira" if female else "ilya")
	hand_view.add_child(hands)
	preload("res://grip.gd").new().bind(self,hands.find_children("*","Skeleton3D",true,false)[0],true)
	var hs=hands.find_children("*","MeshInstance3D",true,false)[0]
	var invisible=StandardMaterial3D.new()
	invisible.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	invisible.albedo_color=Color(0,0,0,0)
	for i in hs.mesh.get_surface_count():
		if hs.mesh.surface_get_material(i).resource_name not in ["Gloves","Sleeve"]:hs.set_surface_override_material(i,invisible)
	hs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hands.rotation.y=PI
	hands.position=Vector3(-.06,-1.645,-.119)
	looks.attach(head);kit.attach()
	identity.install()
	refresh()
func refresh():
	guns.sync()
	if is_instance_valid(hand_prop):hand_prop.free()
	if is_instance_valid(pov_prop):pov_prop.free()
	if active:
		var h=WORLD[active][3]
		anim.play("carry_long" if play.long_item() else "present",0.);anim.advance(0.)
		var q=rig.get_bone_global_pose(rig.find_bone("hand_r")).affine_inverse()
		var grip=Vector3(-.115,1.275-.46*h,.323)
		var rotation=Basis.IDENTITY
		if play.long_item():
			grip=Vector3(-.218,1.247,.361)
			rotation=Basis(Vector3.FORWARD,PI*.499)
			grip.x-=.16*h
		elif h>.73:
			rotation=Basis(Vector3.RIGHT,1.31)
			grip=Vector3(-.122,1.226,.203)
		hand_prop=item(active,sock,q*grip,h)
		hand_prop.basis=q.basis*rotation
		var arms=hand_view.get_child(0)
		pov_prop=item(active,arms,grip,h);pov_prop.basis=rotation
		if active in WATER:chosen=active
		pov_prop.visible=first and lock==""
	if active!="torch" and slots.torch!="belt":lit=false;flash.visible=false
	belt_lamp.visible=slots.torch=="belt"
	cap.visible=slots.cap=="head"
	mask.visible=slots[MASK]=="face"
	kit.garments();looks.hair.visible=not cap.visible
	identity.update()
	body_shadow.invalidate()
	for id in WORLD:drops[id].visible=slots[id]=="world" and (not id in CUP_ITEMS or id in street.dropped or zone.shutter>.94)
	street.locker.refresh(self)
	if ui.is_inside_tree() and inspection:ui.redraw_bag()
func notify(text_,duration=2.45):
	note=text_;note_time=duration
func inside():
	var p=pawn.position
	return abs(p.x)<4.08 and abs(p.z)<4.
func eye():
	var crouch=.415*clampf(minf(elapsed,3.3-elapsed)*1.4,0.,1.) if lock=="fill" else 0.
	return pawn.position+Vector3.UP*((1.634-[0.,.47,1.21][play.stance])*identity.factor()-crouch)
func cast(a,b,ignore=[]):
	# Locomotion bodies are on layer 2. Only geometry may obstruct a
	# barrel or cover a target; precise combat uses the animated hit zones.
	var query=PhysicsRayQueryParameters3D.create(a,b,1)
	var exclude:Array[RID]=[pawn.get_rid()]
	for ob in ignore:exclude.append(ob.get_rid())
	query.exclude=exclude
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query)
func near(id):
	if slots[id]!="world":return false
	if street.locker.hidden(self,id):return false
	if id in CUP_ITEMS and id not in street.dropped:return zone.cabinet_open and zone.shutter>.94 and eye().distance_to(zone.CUP)<1.88 and cast(eye(),zone.CUP).is_empty()
	var dest=drops[id].position+Vector3.UP*WORLD[id][3]*.66
	var reach=2.23 if id in wild.ages else 1.935
	if id in street.locker.HIDDEN and id not in street.dropped:reach=2.16
	return eye().distance_to(dest)<reach and cast(eye(),dest).is_empty()
func focused():
	var pump=zone.nearby_pump(pawn.position)
	if pump and -cam.global_basis.z.dot(cam.position.direction_to(pump.point+Vector3.UP))>.5:return "well"
	var best=""
	var limit=.0
	for id in WORLD:
		if not near(id):continue
		var pt=drops[id].position+Vector3.UP*WORLD[id][3]*.5
		var score=-cam.global_basis.z.dot(cam.position.direction_to(pt))
		if score>(.816 if first else .943) and score>limit:limit=score;best=id
	if zone.beacons.targeted(self,limit):return "feeder"
	if street.locker.handle_focused(self,limit):return "locker"
	if best!="":return best
	if street.locker.targeted(self):return "locker"
	if eye().distance_to(zone.CUP)<1.88 and -cam.global_basis.z.dot(cam.position.direction_to(zone.CUP))>.54 and cast(eye(),zone.CUP).is_empty():return "cabinet"
	var center=zone.hinge.to_global(Vector3(.68,1,0))
	if minf(eye().distance_to(zone.FRONT),eye().distance_to(center))<2.44 and -cam.global_basis.z.dot(cam.position.direction_to(center))>.25 and cast(eye(),center,[zone.hinge]).is_empty():return "door"
	if zone.loft.targeted(self):return "loft"
	var cabin=street.door_target()
	if cabin:return cabin
	return wild.nearest()
func bag_slot():
	return kit.space()
func fits(id,to):
	return to=="grip" or kit.allowed(id,to)
func move_item(id,to):
	if not slots.has(id) or slots[id]=="used" or lock!="":return false
	var old=slots[id]
	if old=="world" and not near(id):return false
	if to.begins_with("q"):
		if old=="world":return false
		var index=int(to.substr(1))
		if index>=quick.size() or index<0:return false
		var j=quick.find(id)
		if j!=-1:quick[j]=quick[index]
		quick[index]=id;refresh();return true
	if not fits(id,to):return false
	if old=="world" and id=="bark_hut":
		# Loose bark shares the same pouch as bark scraped from a tree.
		wild.bark+=1;slots[id]="used";goals[1]=true
		street.dropped.erase(id);refresh()
		notify("收集树皮  × "+str(wild.bark))
		return true
	if to=="grip":
		if old=="world" and not take(id):return false
		return kit.select(id)
	if not kit.relocate(id,to):return false
	if old=="world":
		street.dropped.erase(id)
		wild.long_wood=kit.count("pole")
		goals[1]=true
		notify("收起了 "+WORLD[id][0])
		if (id.begins_with("can") or id in WATER or id in guns.GUNS) and "" in quick:quick[quick.find("")]=id
	if to=="hands":goals[2]=true
	if slots["torch"]!="belt" and active!="torch":flash.visible=false;lit=false
	refresh();return true
func label(id):
	if id in wild.ages:return wild.fruit_name(id)
	var caption=WORLD[id][0]
	var rounds=guns.stock(id)
	if rounds>=0:return caption+" · "+str(rounds)
	if id in WATER:return caption+(" · 满" if loads[id] else " · 空")
	if id.begins_with("can") and opened[id]:return caption+" · 开"
	return caption
func owns(id):
	return id in slots and slots[id] not in ["world","used"]
func take(id):
	if id=="bark_hut" and slots.get(id)=="world":return move_item(id,"grip")
	var free=bag_slot()
	if free=="" or not near(id):return false
	return move_item(id,free)
func sequence(kind,arg=""):
	if lock!="":return false
	if kind!="present":portrait=false
	lock=kind;event=arg;elapsed=0.
	anim.play(play.body_clip(kind),0.);anim.advance(0.)
	anim.pause()
	return true
func show_prop(id):
	carry=id
	held=Node3D.new()
	actor.add_child(held)
	var h=WORLD[id][3]
	var model=item(id,held,Vector3(0,-h*.46,0),h)
	if id.begins_with("supper"):model.position.y=-.91*h
	if id in wild.ages and wild.state(id)>0:
		for part in model.find_children("*","MeshInstance3D",true,false):part.material_override=zone.surf("805338" if wild.state(id)==1 else "3c3a24","cloth")
	if id.begins_with("can"):
		lid=model.find_child("Seal",true,false)
		lid.rotation.x=-2.84 if opened[id] else 0.
		if lock=="open_can":
			tool=zone.make_asset("opener");held.add_child(tool)
			tool.position=Vector3(-.054,.048,0)
	if WORLD[id][1]=="opener":model.rotation.y=PI
	if id=="torch":model.rotation.x=1.49;model.position.y=0;model.position.z=-.064
func pose(dt):
	if lock=="":return
	anim.seek(elapsed,true)
	var arms=hand_view.get_child(0)
	var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
	if ap.assigned_animation!=lock:
		ap.play(lock,0.)
		ap.pause()
	ap.seek(elapsed,true)
	var frame=motion[lock]
	var down=0.
	if held and frame.size()>0:
		var sample=clampf(elapsed*30.,0.,frame.size()-1.)
		var i=int(sample)
		var row=frame[i].duplicate()
		for j in row.size():row[j]=lerpf(row[j],frame[mini(i+1,frame.size()-1)][j],sample-i)
		var host=arms if first else actor
		if held.get_parent()!=host:held.reparent(host,false)
		held.position=Vector3(row[0],row[2],-row[1])
		if lock=="eat":held.position.x+=.039*smoothstep(.08,.48,elapsed)
		held.rotation.x=row[3]
		if tool:
			tool.rotation.y=PI+row[4]
			tool.visible=row[6]>.45 and elapsed<1.96
		if lid:lid.rotation.x=-2.84 if opened[carry] else smoothstep(1.31,1.75,elapsed)*-2.84
		if lock=="fill":
			down=row[6]
			zone.handle.rotation.x=-row[5]
			zone.water.visible=down>.94 and elapsed<2.67
			zone.water.scale.y=.89+.12*sin(elapsed*43.)
	arms.position=Vector3(.0,-1.425+.48*down,-.165)
	if first and lock in ["eat","snack","drink"]:
		# Keep the wrist and object together, below the near plane as the hand
		# reaches the mouth. Do not push the can bottom through the camera.
		var lift=smoothstep(.09,.51,elapsed)*(1.-smoothstep(1.26 if lock!="snack" else .98,1.82 if lock!="snack" else 1.47,elapsed))
		arms.position+=Vector3(.048,-.302,-.045)*lift
func eat(id):
	if lock!="" or not id.begins_with("can") or not owns(id):return
	if not opened[id] and not (owns("opener") or owns("opener_yard") or owns("opener_flat")):
		var hint="罐头还没开，找找货场库房的办公桌" if pawn.position.z>80. else "罐头还没开，去后墙的木柜找开罐器"
		if pawn.position.z< -25.:hint="罐头还没开，找找 14 号楼的客厅茶几"
		if inspection:ui.tips.text=hint
		notify(hint)
		return
	if inspection:toggle_bag()
	sequence("eat" if opened[id] else "open_can",id)
	show_prop(id)
func use(id):
	if id==null or id=="" or lock!="" or slots.get(id,"used")=="used":return
	if slots[id]=="world":take(id)
	elif id.begins_with("pole"):
		wild.split(id)
		if inspection:ui.redraw_bag()
	elif id.begins_with("supper"):
		if inspection:toggle_bag()
		sequence("snack",id);show_prop(id)
	elif id in wild.ages:
		if wild.state(id)==2:
			if inspection:ui.tips.text="已经腐烂。按住 Shift 双击可丢弃这份果实。"
			if Input.is_key_pressed(KEY_SHIFT):consume(id)
			else:notify("果实已腐烂")
			return
		if inspection:toggle_bag()
		sequence("snack",id);show_prop(id)
	elif WORLD[id][1] in ["MedKit_Gdt","PillBottle_Gdt"]:
		if hp>=100:
			if inspection:ui.tips.text="当前生命已满。"
			return
		if inspection:toggle_bag()
		sequence("present",id);show_prop(id)
	elif id in looks.GROOM_TOOLS:
		looks.groom_menu(id)
	elif id in life.LIGHTERS:
		if inspection:toggle_bag()
		life.fire_action("light")
	elif id.begins_with("can"):eat(id)
	elif id in WATER:
		if loads[id]:
			if inspection:toggle_bag()
			sequence("drink",id);show_prop(id)
		else:
			chosen=id
			notify("已选 "+label(id)+("，到 14 号楼对面压水井按 F" if pawn.position.z< -97. else "，到商店外右侧压水井按 F"))
			if inspection:ui.tips.text=note
	elif WORLD[id][1]=="opener":preview(id)
	elif id=="torch" and slots[id]=="belt":
		flash.visible=not flash.visible;lit=flash.visible
	elif id.begins_with("gauze"):
		if hp<100:hp=mini(100,hp+15);consume(id)
	elif id.begins_with("spit"):
		if not life.warm():kit.info("靠近已点燃的火源进行烤制");return
		if inspection:toggle_bag()
		kit.select(id);life.roast_id=id;life.cooking=0.
	elif id in kit.home:
		var key=kit.home[id]
		if slots[id] in kit.WORN:key=kit.space(slots[id])
		elif key=="back1" and kit.equipped("back1") and not kit.equipped("back2"):key="back2"
		elif key=="back2" and kit.equipped("back2") and not kit.equipped("back1"):key="back1"
		if not key or not move_item(id,key):kit.info("剩余容量不足，无法更换装备");return
		if id=="torch" and slots[id]=="belt":flash.visible=true;lit=true
	else:kit.select(id)
func preview(id):
	if not owns(id) or lock!="":return
	if inspection:toggle_bag()
	if id in guns.GUNS:
		kit.select(id);guns.inspect_weapon();return
	sequence("present")
	if id!=active or (not play.long_item() and id!="knife"):show_prop(id)
	notify(label(id),1.17)
func refill():
	var vessel=""
	for id in [chosen]+WATER:
		if id in WATER and owns(id) and not loads[id]:vessel=id;break
	if vessel=="":
		notify("需要一个空容器，找找 14 号楼餐桌" if pawn.position.z< -97. else "需要一个空容器，去商店找瓶子或水壶")
		return false
	var pump=zone.nearby_pump(pawn.position)
	if not pump or not cast(eye(),pump.spot+Vector3.UP).is_empty():
		notify("站在压杆前的空地上取水")
		return false
	if not sequence("fill",vessel):return false
	zone.select_pump(pump)
	origin=pawn.position;initial_yaw=yaw;initial_pitch=pitch
	show_prop(vessel)
	return true
func interact():
	if portrait:portrait=false;return
	if lock!="":return
	var id=focused()
	if id in ["door","cabinet","loft","locker","feeder"] or id.begins_with("home:"):sequence("reach",id)
	elif id=="well":refill()
	elif id!="":sequence("take",id)
	elif life.nearby()>=0:
		var stove=life.stoves[life.nearby()]
		if stove.on or (stove.kind and stove.loaded):life.fire_action("light")
		else:toggle_bag()
	elif wild.near_camp():life.fire_action("light")
	elif street.weapon(active):preview(active)
	elif active and not play.edible():use(active)
func cancel(completed=false):
	if lock=="climb":pawn.position=play.target if completed else play.base;pawn.velocity=Vector3.ZERO
	if held:held.free()
	held=null;tool=null;lid=null;carry=""
	zone.finish_fill()
	event="";lock="";elapsed=0.
	anim.play(play.clip(false) if play.stance else "idle",.11)
func consume(id):
	if active==id:active=""
	slots[id]="used"
	for i in quick.size():
		if quick[i]==id:quick[i]=""
	refresh()
func timeline(dt):
	if lock=="":return
	elapsed+=dt;play.timed()
	if lock=="fill":
		var alpha=smoothstep(0.,.54,elapsed)
		pawn.position=origin.lerp(zone.fill_spot,alpha);yaw=lerp_angle(initial_yaw,0.,alpha)
		pitch=lerpf(initial_pitch,-.245,alpha);pawn.rotation.y=yaw
	if event!="" and elapsed>=({"reach":.21,"take":.412,"eat":1.233,"open_can":1.74,"fill":2.67,"drink":1.31,"present":.93,"snack":.95}[lock]):
		var id=event;event=""
		match lock:
			"reach":
				if id.begins_with("home:"):street.turn_door(id)
				elif id=="locker":street.locker.toggle(self)
				elif id=="feeder":zone.beacons.use(self)
				elif id=="loft":
					if zone.loft.targeted(self):zone.loft.opened=not zone.loft.opened
				elif id=="cabinet":zone.cabinet_open=not zone.cabinet_open
				else:zone.door_goal=not zone.door_goal
			"take":
				lock=""
				if id=="bark":life.gather_tree()
				elif id.begins_with("bush"):wild.gather(id)
				elif not take(id):notify("物品已超出范围，或背包已满")
				lock="take"
			"open_can":
				opened[id]=true;goals[3]=true
				notify("已开罐，再次使用即可进食")
			"fill":
				loads[id]=true;goals[5]=true
				notify("装满了 "+WORLD[id][0])
			"drink":
				loads[id]=false;hydration=mini(100,hydration+32);goals[6]=true
				notify("喝完了水，空容器可以再次使用")
			"snack":
				goals[4]=true;life.sound(id)
				if id.begins_with("supper"):
					food=mini(100,food+40)
					if not kit.replace_one(id,kit.free_of("spear")):consume(id)
					refresh()
				else:food=mini(100,food+(18 if wild.state(id)==1 else 11));consume(id)
				notify("已吃掉 "+WORLD[id][0])
			"present":
				if WORLD[id][1] in ["MedKit_Gdt","PillBottle_Gdt"]:
					hp=mini(100,hp+(35 if WORLD[id][1]=="MedKit_Gdt" else 12));consume(id);notify("生命 "+str(hp))
			"eat":
				life.sound(id);food=mini(100,food+26);goals[4]=true
				consume(id)
				notify("已食用 "+WORLD[id][0]+"   /   饱腹 "+str(food)+"%")
	if elapsed>=anim.get_animation(lock).length-.015:cancel(true)
func climb():
	play.mount()
func toggle_bag():
	if lock!="":return
	play.clear();street.reset_view();ui.cut_target=""
	inspection=not inspection
	focus=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if inspection else Input.MOUSE_MODE_CAPTURED
	ui.bag.visible=inspection
	if inspection:
		if is_instance_valid(hand_prop):hand_prop.show()
		actor.hide();hand_view.hide()
		if is_instance_valid(pov_prop):pov_prop.hide()
		ui.redraw_bag()
	else:
		ui.clear_drag();ui.room.render_target_update_mode=SubViewport.UPDATE_DISABLED
		camera_tick(0.)
func pause_action(code):
	match code:
		KEY_ESCAPE:
			frozen=false;Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		KEY_Q:
			if identity.locked:store_game(auto_path())
			zone.stop_sounds();get_tree().quit()
		KEY_F5:store_game()
		KEY_F9:restore()
	ui.status()
func _unhandled_input(e):
	if not running_tests and not creator.visible:route_input(e)
func route_input(e):
	if creator.visible:return
	if guns.input(e):return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F11:
			var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
		if e.keycode==KEY_M or play.atlas:
			if e.keycode in [KEY_M,KEY_ESCAPE]:play.map_toggle()
			elif play.atlas:ui.atlas.page_input(e.keycode)
			return
		if e.keycode==KEY_ESCAPE:
			play.clear();street.reset_view()
			if inspection:toggle_bag()
			elif lock!="":cancel()
			else:
				frozen=not frozen;focus=false
				Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if frozen else Input.MOUSE_MODE_CAPTURED
			return
		if frozen:
			pause_action(e.keycode)
			return
		if e.keycode==KEY_TAB:toggle_bag();return
		if inspection:return
		if night_walk and e.keycode==KEY_F7:
			# Reload the trial from fresh scene data, even after a death.
			if get_tree().reload_current_scene()!=OK:notify("重试失败，请重新进入夜归巡览")
			return
		if field_test and season_test and e.keycode in [KEY_F1,KEY_F2,KEY_F3,KEY_F4]:
			if lock=="":preload("res://field_test.gd").seek(self,e.keycode)
			return
		if encounter.practice and e.keycode in [KEY_F6,KEY_F7]:
			encounter.drill((encounter.course+1)%encounter.ROUTES.size() if e.keycode==KEY_F6 else encounter.course)
			return
		if e.keycode in [KEY_H,KEY_V]:
			first=not first;portrait=false;street.reset_view()
			return
		if lock!="":return
		match e.keycode:
			KEY_C:play.posture(1)
			KEY_X:play.posture(2)
			KEY_Z:street.stow()
			KEY_G:street.drop_active()
			KEY_F:interact()
			KEY_K:looks.groom_menu()
			KEY_F8:
				if fitting and field_test and identity.locked:
					identity.last_death="试穿重生";identity.respawn()
			KEY_O:first=false;portrait=not portrait;street.reset_view()
			KEY_N:
				zone.shift.skip_to_next(not zone.night)
				zone.paint_sky();terrain.tick(self)
			KEY_SPACE:play.jump_or_climb()
			KEY_F5:store_game()
			KEY_F9:restore()
			KEY_L:
				if slots.torch=="belt" or active=="torch":
					lit=not lit;flash.visible=lit
				else:notify("先拿出手电，或装到照明栏")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:street.select(quick[e.keycode-KEY_1])
	elif not inspection and not frozen and not play.atlas:
		if e is InputEventMouseMotion and lock!="fill":
			if Input.is_key_pressed(KEY_ALT) and not portrait and lock=="":
				street.glance=clampf(street.glance-e.relative.x*.0023,-1.52,1.52)
				street.tilt=clampf(street.tilt-e.relative.y*.0023,-.82,.82)
			else:
				yaw-=e.relative.x*.0023
				pitch=clampf(pitch-e.relative.y*.0023,-1.21,1.025)
		if e is InputEventMouseButton:
			if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
				play.click(e.button_index==MOUSE_BUTTON_LEFT,e.pressed)
			elif e.pressed:
				match e.button_index:
					MOUSE_BUTTON_MIDDLE:first=not first;portrait=false;street.reset_view()
					MOUSE_BUTTON_WHEEL_UP:street.wheel(-1)
					MOUSE_BUTTON_WHEEL_DOWN:street.wheel(1)
func camera_tick(dt):
	play.guard_tick(dt)
	cam.rotation=Vector3(clampf(pitch+street.tilt,-1.21,1.025),yaw+street.glance,-.096*street.lean)
	guns.prepare_view(dt)
	cam.fov=lerpf(cam.fov,42 if portrait else 46 if focus else 71,minf(dt*14,1))
	var a=street.leaning_eye()
	a=orbit.height(self,a,dt)
	if portrait:
		portrait_age+=dt
		var h=identity.factor()
		var point=pawn.position+Vector3.UP*(1.264-[0.,.44,.95][play.stance])*h
		var arc=.26+.19*sin(portrait_age*.67)
		var dest=point+Vector3(sin(arc),.099,-cos(arc)).rotated(Vector3.UP,yaw)*1.63*h
		var wall=cast(point,dest)
		if wall:
			var safe=wall.position+wall.position.direction_to(point)*.13
			if safe.distance_to(point)>.61:dest=safe
			else:portrait=false;cam.position=a
		if portrait:cam.look_at_from_position(dest,point)
	if not portrait:portrait_age=0.
	if not portrait and (first or guns.ads):cam.position=a
	elif not portrait:
		cam.position=orbit.shoulder(self,a,dt)
	actor.visible=not first and cam.position.distance_to(a)>.51
	var held_view=lock in ["","swing","punch"] or (lock=="present" and not held)
	if is_instance_valid(pov_prop):pov_prop.visible=first and held_view
	if is_instance_valid(hand_prop):hand_prop.visible=held_view
	hand_view.visible=first and (lock!="" or play.guarding or is_instance_valid(pov_prop))
	if hand_view.visible and lock=="":
		var arms=hand_view.get_child(0)
		var ap=arms.find_children("*","AnimationPlayer",true,false)[0]
		var which=("brace" if play.long_item() else "guard") if play.guarding else ("carry_long" if play.long_item() else "present")
		if ap.assigned_animation!=which:
			ap.play(which,0.);ap.seek(.45,true);ap.pause()
		arms.position=Vector3(.027,-1.569 if play.guarding else -1.466,-.107)
	pose(dt)
	if play.long_item() and lock in ["","swing","present"] and not held:
		hand_view.get_child(0).position=Vector3(0,-1.546,-.248)
	play.weapon_view()
	guns.view()
	body_shadow.sync(self)
func _physics_process(dt):
	frames+=1
	if running_tests:return
	if creator.visible:
		breath.tick(dt,energy,false,0.,true)
		return
	note_time-=dt
	anim.speed_scale=0 if (inspection or frozen or play.atlas) else 1
	if inspection or frozen or play.atlas:
		breath.tick(dt,energy,false,burden.factor,true)
		ui.status();return
	var input=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var moving=input.length()>.1
	if moving:portrait=false
	if lock=="climb" and (input.y>0 or (input.y==0 and input.x!=0)):cancel();notify("攀爬已中断")
	play.advance(dt);guns.tick(dt)
	street.view(dt)
	travel(dt,input,Input.is_key_pressed(KEY_CTRL),Input.is_key_pressed(KEY_SHIFT))
	breath.tick(dt,energy,run,burden.factor,false)
	update_street(dt)

func ground_velocity(desired:Vector3,dt:float)->Vector3:
	if not pawn.is_on_floor() or jumped or lock!="":return desired
	var pos=pawn.position
	var depth=terrain.drift(pos)*zone.shift.snow_depth
	if depth>.015:
		var drag=clampf(depth/.36,0.,1.)
		if run:energy=maxf(0.,energy-dt*drag*2.2)
		return desired*(1.-drag*.48)
	if zone.shift.ice<.15 or not terrain.road(pos):return desired
	# Slew the horizontal velocity, not position. Walls and kerbs still
	# resolve through the same collision path as on dry asphalt.
	var shoe=kit.equipped("feet")
	var grip=1.42 if shoe and WORLD[shoe][1]=="boots" else 1.
	if play.slow or play.stance!=0:grip*=1.45
	var traction=lerpf(44.,5.,sqrt(zone.shift.ice))*grip
	return pawn.velocity.slide(Vector3.UP).move_toward(desired,dt*traction)
func travel(dt,input,walking,sprint):
	var previous=pawn.position
	var moving=input.length()>.1
	var old_energy=energy
	var speed=play.pace(moving,sprint,dt,walking)
	var velocity=Basis(Vector3.UP,yaw)*Vector3(input.x,0,input.y)*speed
	var ground=pawn.is_on_floor()
	if ground:velocity=ground_velocity(velocity,dt)
	if not ground and jumped:
		# A released movement key should not cancel an airborne stride.
		var drift=Vector2(pawn.velocity.x,pawn.velocity.z).move_toward(Vector2(velocity.x,velocity.z),dt*4.4)
		velocity.x=drift.x;velocity.z=drift.y
	pawn.velocity.x=velocity.x;pawn.velocity.z=velocity.z
	pawn.rotation.y=yaw
	pawn.velocity.y-=play.GRAVITY*dt
	var fall=pawn.velocity.y
	if lock!="climb":foot_step.move(self,dt)
	var actual=pawn.get_real_velocity().slide(Vector3.UP)
	var advancing=moving and actual.length()>.16
	var landed=pawn.is_on_floor() and not ground and fall < -3. and lock=="" and play.stance==0
	if pawn.is_on_floor() and fall<=0.:jumped=false
	terrain.trail.stride(self,previous,moving,landed,dt)
	if run and not advancing and pawn.is_on_floor():energy=old_energy;run=false
	play.landing_time=.215 if landed and not advancing else move_toward(play.landing_time,0.,dt)
	if advancing:play.landing_time=0.
	if lock=="":
		gait.drive(self,play.clip(advancing),actual,speed,advancing,landed,dt)
	else:
		legs.angle=0.
		gait.last_beat=-1
	gait.carry_motion(self,dt)

func update_street(dt):
	zone.beacons.post.advance(dt)
	zone.shift.tick(self,dt)
	terrain.tick(self)
	timeline(dt)
	zone.life(dt,pawn.position);wild.update(dt);looks.grow(dt);life.tick(dt);kit.tick(dt)
	encounter.tick(dt)
	stockroom.tick(self,dt)
	terrain.trail.tick(self,dt)
	for id in CUP_ITEMS:drops[id].visible=slots[id]=="world" and (id in street.dropped or zone.shutter>.94)
	if not zone.slide(dt,pawn.position):notify("门被挡住了，后退一步",.35)
	if inside():goals[0]=true
	camera_tick(dt)
	prompts=action_hint(focused())
	if play.holding:prompts="继续按住左键   "+str(int(100.*play.hold/.52))+" %"
	if life.roast_id:prompts="烤制中    "+str(ceili(6.-life.cooking))+" 秒"
	if portrait:prompts="O    返回街道"
	if lock!="":prompts={"climb":"攀爬中   ·   S 或 Esc 中断","punch":"","swing":"","snack":"进食中","fill":"取水中","drink":"饮水中","present":"查看物品","open_can":"开罐中    ·    Esc 中断","take":"拾取中","reach":"开关门","eat":"进食中    ·    Esc 中断"}[lock]
	if lock=="reach" and (event=="feeder" or (not event and zone.beacons.targeted(self))):prompts="扳动开关"
	identity.tick(dt)
	if night_walk:night_walk.advance(self,dt)
	ui.status()
func action_hint(target):
	match target:
		"feeder":return "F    拉闸 · 关闭北路雾灯" if zone.beacons.powered else "F    合闸 · 点亮北路雾灯"
		"loft":return "F    关门" if zone.loft.opened else "F    开门"
		"door":return "F    关门" if zone.door_goal else "F    开门"
		"cabinet":return "F    关上木柜" if zone.cabinet_open else "F    打开木柜"
		"locker":return "F    关上铁柜" if street.locker.opened else "F    拉开铁柜"
		"well":return "F    压井取水"
		"bark":return "F    砍取木材" if active=="axe" else "F    收集树皮"
	if target.begins_with("home:"):
		return "F    关门" if street.panel_for(int(target.get_slice(":",1))).open else "F    开门"
	if target!="":return "F    取长树枝" if target.begins_with("bush") else "F    拿取   "+label(target)
	var index=life.nearby()
	if index>=0:
		var stove=life.stoves[index]
		if not stove.kind or not stove.loaded:return "F    查看炉子，添加燃料"
		return "F    熄灭炉火" if stove.on else "F    点燃炉火"
	if wild.near_camp():return "F    点火 / 熄灭     Tab    添柴      "+str(ceili(wild.fuel))+" 秒"
	if play.landing()!=null:return "空格    攀爬"
	if active in guns.GUNS:return "左键 开火    右键 瞄准    R 装填    长按 R 卸弹    F 检查"
	if street.weapon(active):return "F    检查   "+label(active)
	if play.edible():return "长按左键    "+("开罐" if active.begins_with("can") and not opened[active] else "食用")
	if active:return "F    "+("折成两段" if active.begins_with("pole") else "使用   "+label(active))
	return ""
func auto_path():
	return "user://automated_auto.json" if running_tests else "user://tishina_auto.json"
func start_life():
	if field_test and season_test:preload("res://field_test.gd").seasons(self);return
	if field_test and fitting:creator.open();return
	if field_test and OS.get_cmdline_user_args().has("--outbreak"):
		encounter.drill(0);return
	if field_test and OS.get_cmdline_user_args().has("--patrol"):
		preload("res://field_test.gd").patrol(self);return
	if field_test and OS.get_cmdline_user_args().has("--dusk"):
		preload("res://field_test.gd").dusk(self);return
	if field_test:preload("res://field_test.gd").start(self);return
	if FileAccess.file_exists(auto_path()):
		restore(auto_path())
		if identity.fitted:
			identity.locked=true;return
	creator.open()
func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and identity and identity.locked and not running_tests:
		if lock!="":cancel()
		store_game(auto_path())
func path_save():
	return "user://automated.json" if running_tests else "user://backpack.json" if fixture else SAVE
func store_game(file_path=""):
	if field_test:
		if file_path=="":notify("试用模式不读写存档")
		return
	if lock!="":return
	var d={"version":4,"guns":guns.ammo,"survivor":identity.style if identity.fitted else identity.choose(1 if female else 0),"street":street.save_data(),"stance":play.stance,"clothes":kit.data(),"scene":life.data(),"active":active,"hp":hp,"wild":wild.save_data(),"looks":looks.save_data(),"loads":loads,"opened":opened,"hydration":hydration,"cup":zone.cabinet_open,"filter":zone.post.visible,"p":Array([pawn.position.x,pawn.position.y,pawn.position.z]),"yaw":yaw,"pitch":pitch,"first":first,"female":female,"items":slots,"quick":quick,"goals":goals,"food":food,"energy":energy,"night":zone.night,"door":zone.door_goal,"angle":zone.angle,"light":lit}
	if not identity.fitted:d.survivor.hair=int(looks.profile().hair)+1
	d.shift=zone.shift.save(self)
	d.climate=zone.shift.save_climate()
	d.scene.warmth=life.residual.duplicate()
	d.stockroom=stockroom.save_data()
	encounter.save_into(d)
	if file_path=="":file_path=path_save()
	var f=FileAccess.open(file_path,FileAccess.WRITE)
	if not f:notify("存档失败");return
	f.store_string(JSON.stringify(d));f.close()
	if file_path!=auto_path():
		if identity.locked:store_game(auto_path())
		notify("已保存当前进度")
func restore(file_path=""):
	if field_test:
		if file_path=="":notify("试用模式不读写存档")
		return
	if file_path=="":file_path=path_save()
	if not FileAccess.file_exists(file_path):notify("尚无审核存档");return
	var d=JSON.parse_string(FileAccess.get_file_as_string(file_path))
	if not d is Dictionary or not d.has("night") or not zone.shift.valid(d) or not encounter.valid(d):
		notify("审核存档不完整");return
	if d.get("p") is Array:
		for n in d.p:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n):
				notify("审核存档不完整");return
	if typeof(d)!=TYPE_DICTIONARY or (d.get("version")!=3 and d.get("version")!=4) or not d.has_all(["wild","hp","looks","loads","opened","hydration","cup","filter","p","yaw","pitch","first","female","items","quick","goals","food","energy","night","door","angle","light"]) or not d.items is Dictionary or not d.quick is Array or not d.goals is Array or not d.p is Array or d.quick.size()!=5 or d.goals.size()!=7 or d.p.size()!=3 or not guns.valid(d) or not identity.checked(d) or not street.valid(d) or not play.load_state(d):
		notify("审核存档不完整");return
	cancel()
	pawn.position=Vector3(d.p[0],d.p[1],d.p[2]);pawn.velocity=Vector3.ZERO;jumped=false
	portrait=false;yaw=d.yaw;pitch=d.pitch;first=d.first;female=d.female;slots=d.items;quick=d.quick;goals=d.goals
	active=d.active;play.exhausted=false;kit.restore(d.clothes);life.restore(d.scene);street.restore(d)
	play.clear()
	wild.restore(d.wild);wild.long_wood=kit.count("pole");looks.restore(d.looks);identity.restore(d);guns.restore(d);play.posture(int(d.stance),true);hp=int(d.hp)
	loads=d.loads;opened=d.opened;hydration=int(d.hydration);zone.cabinet_open=d.cup
	zone.shutter=1. if d.cup else 0.;zone.life(0.,pawn.position);zone.post.visible=d.filter
	food=int(d.food);energy=d.energy;zone.shift.restore(self,d)
	terrain.trail.clear()
	terrain.tick(self)
	zone.door_goal=d.door;zone.angle=d.angle;zone.hinge.rotation.y=zone.angle
	stockroom.restore(self,d)
	encounter.restore(d)
	lit=d.light;flash.visible=lit
	pawn.rotation.y=yaw;actor_change();camera_tick(.1)
	notify("已读取旧审核存档，原文件未改" if play.restored_legacy_stoves else "已恢复审核进度")
func bag_preview():
	await get_tree().physics_frame
	pawn.position=Vector3(1.7,0,1.351);first=true;pitch=-.35;yaw=0.
	female=true;actor_change()
	zone.door_goal=true;zone.slide(1.,pawn.position)
	camera_tick(1.)
	slots.merge({"can_a":"p0","glove":"hands","opener":"p1","scissors":"p3","kit":"p4","glass":"p2","ruck":"pack","sling1":"back1","sling2":"back2","boots":"p24","cloth1":"p25","axe":"p28","knife":"p16","paper":"p26","pet":"p13","flask":"p14","cap":"head","torch":"belt"},true)
	active="glass";quick=["can_a","knife","pet","kit","axe"]
	goals=[true,true,true,false,false,false,false]
	refresh();toggle_bag();ui.status()
func verify():
	if OS.get_cmdline_user_args().has("--field-review"):
		await preload("res://field_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--stride"):
		await preload("res://stride_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--motion"):
		await preload("res://motion_review.gd").new().run(self);return
	if OS.get_cmdline_user_args().has("--rifle"):
		await guns.photos();return
	if OS.get_cmdline_user_args().has("--cast"):
		await creator.photos();return
	var script=load("res://checks.gd").new()
	await script.run(self)
