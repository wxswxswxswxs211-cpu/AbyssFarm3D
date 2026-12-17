extends Node3D
const District=preload("res://district.gd")
const HUD=preload("res://journal.gd")
const SAVE="user://street_01.json"
const START=Vector3(2.045,.04,9.19)
const GLOVE="glove"
const MASK="mask"
const BINS=["p0","p1","p2","p3","p4","p5","p6","p7","p8","p9","p10","p11","p12","p13","p14","p15","p16","p17","p18","p19","p20","p21","p22","p23"]
const WATER=["pet","glass","flask"]
const CUP_ITEMS=["opener","flask","cap","flip"]
var wild=preload("res://outdoors.gd").new()
var looks=preload("res://looks.gd").new()
var kit=preload("res://tailor.gd").new()
var life=preload("res://life.gd").new()
var play=preload("res://motion.gd").new()
var active=""
var hp=80
var WORLD={
	"kit":["急救包","MedKit_Gdt",Vector3(-1.294,.856,-.717),.148],
	"pills":["药瓶","PillBottle_Gdt",Vector3(-.962,.857,-.748),.115],
	"scissors":["剪刀","scissors",Vector3(-1.729,.856,-.738),.146],
	"lighter":["塑料打火机","lighter",Vector3(2.332,.854,.011),.081],
	"flip":["翻盖打火机","flip",Vector3(.579,.535,-3.325),.081],
	"opener":["开罐器","opener",Vector3(.198,.958,-3.27),.071],
	"pet":["饮料瓶","pet",Vector3(.94,.854,-.428),.267],
	"glass":["玻璃瓶","glass",Vector3(-1.893,.852,-.777),.267],
	"flask":["水壶","flask",Vector3(.596,.958,-3.312),.267],
	"cap":["针织帽","knit",Vector3(.284,1.402,-3.331),.171],
	"can_a":["肉罐头","tin0",Vector3(1.61,.85,.01),.094],
	"can_b":["蔬菜罐头","tin3",Vector3(2.104,.85,-.02),.094],
	"can_c":["旅行罐头","tin6",Vector3(-.69,.853,-.879),.094],
	"mask":["防毒面罩","GasMask",Vector3(3.48,.729,-2.681),.247],
	"glove":["防寒手套","mitts",Vector3(.953,.852,.049),.095],
	"torch":["旧手电筒","Flashlight",Vector3(3.507,.734,-2.46),.132]
}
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
var step_delay=0.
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
var loads={"pet":false,"glass":false,"flask":false}
var opened={"can_a":false,"can_b":false,"can_c":false}
var motion=JSON.parse_string(FileAccess.get_file_as_string("res://art/motion.json"))
var frames=0
var lit=false
var flash=SpotLight3D.new()
var frozen=false
var prompts=""
var running_tests=false
var fixture=OS.get_cmdline_user_args().has("--bag")
func _ready():
	running_tests=OS.get_cmdline_user_args().has("--check") or OS.get_cmdline_user_args().has("--shots")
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
	kit.setup(self)
	add_child(life);life.setup(self)
	for id in WORLD:
		var entry=WORLD[id]
		drops[id]=item(id,zone,entry[2],entry[3])
		if not slots.has(id):slots[id]="world"
		if id in CUP_ITEMS or slots[id]!="world":drops[id].hide()
	for id in wild.ages:wild.color_fruit(id)
	play.setup(self)
	actor_change()
	add_child(ui);ui.setup(self)
	if not OS.get_cmdline_user_args().has("--shots"):zone.ambience()
	if not running_tests:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if fixture:call_deferred("bag_preview")
		else:notify("沿着门牌 12 进店，找桌上的两罐食物",6)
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
	actor.scale=Vector3.ONE*(.963 if female else 1.)
	actor.rotation.y=PI
	skin=actor.find_children("*","MeshInstance3D",true,false)[0]
	anim=actor.find_children("*","AnimationPlayer",true,false)[0]
	rig=actor.find_children("*","Skeleton3D",true,false)[0]
	for a in ["idle","walk","run","present","low","prone","duck","crawl","guard","brace","carry_long"]:anim.get_animation(a).loop_mode=Animation.LOOP_LINEAR
	anim.play("idle");anim.advance(0.)
	sock=BoneAttachment3D.new();rig.add_child(sock);sock.bone_name="hand_r"
	var belt=BoneAttachment3D.new();rig.add_child(belt);belt.bone_name="pelvis"
	var low=rig.get_bone_global_rest(rig.find_bone("pelvis")).basis.inverse()
	belt_lamp=zone.fit("Flashlight",belt,low*Vector3(.188,-.095,.011),.17)
	belt_lamp.basis=low
	var head=BoneAttachment3D.new();rig.add_child(head);head.bone_name="head"
	var basis=rig.get_bone_global_rest(rig.find_bone("head")).basis
	cap=zone.fit("knit",head,basis.inverse()*Vector3(0,.128,.011),.144)
	cap.basis=basis.inverse()
	mask=zone.fit("GasMask",head,basis.inverse()*Vector3(0,-.007,.122),.232)
	mask.basis=basis.inverse()*Basis(Vector3.UP,0.)
	for part in hand_view.get_children():part.free()
	var hands=zone.make_asset("mira" if female else "ilya")
	hand_view.add_child(hands)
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
	refresh()
func refresh():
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
	belt_lamp.visible=slots.torch=="belt"
	cap.visible=slots.cap=="head"
	mask.visible=slots[MASK]=="face"
	kit.garments();looks.hair.visible=not cap.visible
	for id in WORLD:drops[id].visible=slots[id]=="world" and (not id in CUP_ITEMS or zone.shutter>.94)
	if ui.is_inside_tree() and inspection:ui.redraw_bag()
func notify(text_,duration=2.45):
	note=text_;note_time=duration
func inside():
	var p=pawn.position
	return abs(p.x)<4.08 and abs(p.z)<4.
func eye():
	var crouch=.415*clampf(minf(elapsed,3.3-elapsed)*1.4,0.,1.) if lock=="fill" else 0.
	return pawn.position+Vector3.UP*((1.571 if female else 1.634)-crouch-[0.,.47,1.21][play.stance])
func cast(a,b,ignore=[]):
	var query=PhysicsRayQueryParameters3D.create(a,b)
	var exclude:Array[RID]=[pawn.get_rid()]
	for ob in ignore:exclude.append(ob.get_rid())
	query.exclude=exclude
	query.hit_from_inside=true
	return get_world_3d().direct_space_state.intersect_ray(query)
func near(id):
	if slots[id]!="world":return false
	if id in CUP_ITEMS:return zone.cabinet_open and zone.shutter>.94 and eye().distance_to(zone.CUP)<1.88 and cast(eye(),zone.CUP).is_empty()
	var dest=drops[id].position+Vector3.UP*WORLD[id][3]*.66
	return eye().distance_to(dest)<(2.23 if id in wild.ages else 1.935) and cast(eye(),dest).is_empty()
func focused():
	if pawn.position.distance_to(zone.STAND)<1.65 and -cam.global_basis.z.dot(cam.position.direction_to(zone.WELL+Vector3.UP))>.5:return "well"
	if pawn.position.distance_to(zone.WRECK)<2.98 and pawn.position.y<.2 and -cam.global_basis.z.dot(cam.position.direction_to(zone.WRECK+Vector3.UP))>.55:return "wreck"
	var best=""
	var limit=.0
	for id in WORLD:
		if not near(id):continue
		var pt=drops[id].position+Vector3.UP*WORLD[id][3]*.5
		var score=-cam.global_basis.z.dot(cam.position.direction_to(pt))
		if score>(.816 if first else .943) and score>limit:limit=score;best=id
	if best!="":return best
	if eye().distance_to(zone.CUP)<1.88 and -cam.global_basis.z.dot(cam.position.direction_to(zone.CUP))>.54 and cast(eye(),zone.CUP).is_empty():return "cabinet"
	var center=zone.hinge.to_global(Vector3(.68,1,0))
	if minf(eye().distance_to(zone.FRONT),eye().distance_to(center))<2.44 and -cam.global_basis.z.dot(cam.position.direction_to(center))>.25 and cast(eye(),center,[zone.hinge]).is_empty():return "door"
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
	if to=="grip":
		if old=="world" and not take(id):return false
		return kit.select(id)
	if not kit.relocate(id,to):return false
	if old=="world":
		goals[1]=true
		notify("收起了 "+WORLD[id][0])
		if (id.begins_with("can") or id in WATER) and "" in quick:quick[quick.find("")]=id
	if to=="hands":goals[2]=true
	if slots["torch"]!="belt":flash.visible=false;lit=false
	refresh();return true
func label(id):
	if id in wild.ages:return wild.fruit_name(id)
	var caption=WORLD[id][0]
	if id in WATER:return caption+(" · 满" if loads[id] else " · 空")
	if id.begins_with("can") and opened[id]:return caption+" · 开"
	return caption
func owns(id):
	return id in slots and slots[id] not in ["world","used"]
func take(id):
	var free=bag_slot()
	if free=="" or not near(id):return false
	return move_item(id,free)
func sequence(kind,arg=""):
	if lock!="":return false
	if kind!="present":portrait=false
	lock=kind;event=arg;elapsed=0.
	anim.play(kind,0.);anim.advance(0.)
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
		lid=Node3D.new();held.add_child(lid);lid.position=Vector3(0,h*.54,-h*.694)
		var top=MeshInstance3D.new();top.mesh=CylinderMesh.new()
		top.mesh.height=.003;top.mesh.radial_segments=12;top.mesh.top_radius=h*.712;top.mesh.bottom_radius=h*.712
		top.material_override=zone.surf("9d997f","steel");lid.add_child(top);top.position.z=h*.694
		var fill=MeshInstance3D.new();fill.mesh=top.mesh;held.add_child(fill)
		fill.position.y=h*.541;fill.material_override=zone.surf("572d18" if id!="can_b" else "626432")
		lid.visible=opened[id] or lock=="open_can"
		fill.visible=lid.visible
		if lock=="open_can":
			tool=zone.make_asset("opener");held.add_child(tool)
			tool.position=Vector3(-.061,.051,0)
	if id=="opener":model.position.x=-.062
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
		held.rotation.x=row[3]
		if tool:
			tool.rotation.y=PI+row[4]
			tool.visible=row[6]>.45 and elapsed<1.96
		if lid:lid.rotation.x=1.935 if opened[carry] else smoothstep(1.31,1.75,elapsed)*1.935
		if lock=="fill":
			down=row[6]
			zone.handle.rotation.x=-row[5]
			zone.water.visible=down>.94 and elapsed<2.67
			zone.water.scale.y=.89+.12*sin(elapsed*43.)
	arms.position=Vector3(.0,-1.425+.48*down,-.165)
func eat(id):
	if lock!="" or not id.begins_with("can") or not owns(id):return
	if not opened[id] and not owns("opener"):
		if inspection:ui.tips.text="罐头密封着。后墙的木柜里可能有开罐器。"
		notify("罐头还没开，去后墙的木柜找开罐器")
		return
	if inspection:toggle_bag()
	sequence("eat" if opened[id] else "open_can",id)
	show_prop(id)
func use(id):
	if id==null or id=="" or lock!="" or slots.get(id,"used")=="used":return
	if slots[id]=="world":take(id)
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
	elif id in ["kit","pills"]:
		if hp>=100:
			if inspection:ui.tips.text="当前生命已满。"
			return
		if inspection:toggle_bag()
		sequence("present",id);show_prop(id)
	elif id=="scissors":
		looks.edit(KEY_K)
		if inspection:ui.tips.text=note
	elif id in ["lighter","flip"]:
		if inspection:toggle_bag()
		life.fire_action("light")
	elif id.begins_with("can"):eat(id)
	elif id in WATER:
		if loads[id]:
			if inspection:toggle_bag()
			sequence("drink",id);show_prop(id)
		else:
			chosen=id
			notify("已选 "+label(id)+"，到商店外右侧压水井按 E")
			if inspection:ui.tips.text=note
	elif id=="opener":preview(id)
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
	sequence("present")
	show_prop(id)
	notify(label(id),1.17)
func refill():
	var vessel=""
	for id in [chosen,"pet","glass","flask"]:
		if id in WATER and owns(id) and not loads[id]:vessel=id;break
	if vessel=="":
		notify("需要一个空容器，去商店找瓶子或水壶")
		return false
	if pawn.position.distance_to(zone.STAND)>1.65 or not cast(eye(),zone.STAND+Vector3.UP).is_empty():
		notify("站在压杆前的空地上取水")
		return false
	if not sequence("fill",vessel):return false
	origin=pawn.position;initial_yaw=yaw;initial_pitch=pitch
	show_prop(vessel)
	return true
func interact():
	if portrait:portrait=false;return
	if lock!="":return
	var id=focused()
	if id in ["door","cabinet"]:sequence("reach",id)
	elif id=="well":refill()
	elif id=="wreck":climb()
	elif id=="" and life.nearby()>=0:toggle_bag()
	elif id!="":sequence("take",id)
func cancel(completed=false):
	if lock=="climb":pawn.position=play.target if completed else play.base;pawn.velocity=Vector3.ZERO
	if held:held.free()
	held=null;tool=null;lid=null;carry=""
	zone.finish_fill()
	event="";lock="";elapsed=0.
	anim.play("idle",.11)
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
		pawn.position=origin.lerp(zone.STAND,alpha);yaw=lerp_angle(initial_yaw,0.,alpha)
		pitch=lerpf(initial_pitch,-.245,alpha);pawn.rotation.y=yaw
	if event!="" and elapsed>=({"reach":.21,"take":.412,"eat":1.233,"open_can":1.74,"fill":2.67,"drink":1.31,"present":.93,"snack":.95}[lock]):
		var id=event;event=""
		match lock:
			"reach":
				if id=="cabinet":zone.cabinet_open=not zone.cabinet_open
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
				if id in ["kit","pills"]:
					hp=mini(100,hp+(35 if id=="kit" else 12));consume(id);notify("生命 "+str(hp))
			"eat":
				life.sound(id);food=mini(100,food+26);goals[4]=true
				consume(id)
				notify("已食用 "+WORLD[id][0]+"   /   饱腹 "+str(food)+"%")
	if elapsed>=anim.get_animation(lock).length-.015:cancel(true)
func climb():
	play.mount()
func toggle_bag():
	if lock!="":return
	play.clear();ui.cut_target=""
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
			zone.stop_sounds();get_tree().quit()
		KEY_F5:store_game()
		KEY_F9:restore()
	ui.status()
func _unhandled_input(e):
	if running_tests:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_M or play.atlas:
			if e.keycode in [KEY_M,KEY_ESCAPE]:play.map_toggle()
			return
		if e.keycode==KEY_ESCAPE:
			play.clear()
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
		if lock=="":
			match e.keycode:
				KEY_B:wild.split()
				KEY_C:play.posture(1)
				KEY_X:play.posture(2)
				KEY_G:life.fire_action("tinder")
				KEY_Y:life.fire_action("light")
				KEY_J,KEY_T,KEY_K,KEY_6,KEY_7,KEY_8:looks.edit(e.keycode)
		match e.keycode:
			KEY_V:first=not first;portrait=false
			KEY_O:first=false;portrait=not portrait
			KEY_P:zone.post.visible=not zone.post.visible
			KEY_N:zone.daylight(not zone.night)
			KEY_H:
				if lock=="":female=not female;actor_change()
			KEY_E:interact()
			KEY_R:use(active)
			KEY_SPACE:
				if pawn.is_on_floor() and lock=="" and play.stance==0:pawn.velocity.y=5.54;jumped=true
			KEY_F5:
				if lock=="":store_game()
			KEY_F9:
				if lock=="":restore()
			KEY_L:
				if slots.torch=="belt":use("torch")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
				var id=quick[e.keycode-KEY_1]
				if lock=="" and id:
					play.clear()
					if id==active:active="";refresh()
					else:kit.select(id)
	elif not inspection and not frozen and not play.atlas:
		if e is InputEventMouseMotion and lock!="fill":
			yaw-=e.relative.x*.0023
			pitch=clampf(pitch-e.relative.y*.0023,-1.21,1.025)
		if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:play.click(e.button_index==MOUSE_BUTTON_LEFT,e.pressed)
func camera_tick(dt):
	cam.rotation=Vector3(pitch,yaw,0)
	cam.fov=lerpf(cam.fov,38 if portrait else 46 if focus else 71,minf(dt*14,1))
	var a=eye()
	if portrait:
		var point=pawn.position+Vector3.UP*1.45
		var dest=point-cam.global_basis.z*1.53+cam.global_basis.x*.12
		var wall=cast(point,dest)
		if wall.is_empty():cam.look_at_from_position(dest,point)
		else:portrait=false;cam.position=a
	elif first:cam.position=a
	else:
		var goal=a+cam.global_basis.z*2.17+cam.global_basis.x*.379+Vector3.UP*.19
		var block=cast(a,goal)
		cam.position=goal if block.is_empty() else block.position+a.direction_to(goal)*-.16
	actor.visible=not first and cam.position.distance_to(a)>.51
	var held_view=lock in ["","swing","punch"]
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
		if play.long_item() and is_instance_valid(pov_prop):pov_prop.position.y=1.43 if play.guarding else 1.23
	pose(dt)
func _physics_process(dt):
	frames+=1
	if running_tests:return
	note_time-=dt
	anim.speed_scale=0 if (inspection or frozen or play.atlas) else 1
	if inspection or frozen or play.atlas:
		ui.status();return
	var input=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))).normalized()
	var moving=input.length()>.1
	if moving:portrait=false
	if moving and lock=="climb":cancel();notify("攀爬已中断")
	play.advance(dt)
	var speed=play.pace(moving,Input.is_key_pressed(KEY_SHIFT),dt)
	var velocity=Basis(Vector3.UP,yaw)*Vector3(input.x,0,input.y)*speed
	pawn.velocity.x=velocity.x;pawn.velocity.z=velocity.z
	pawn.rotation.y=yaw
	pawn.velocity.y-=10.5*dt
	var ground=pawn.is_on_floor()
	if lock!="climb":pawn.move_and_slide()
	if pawn.is_on_floor() and not ground:jumped=false;step_delay=0.
	var clip=play.clip(moving)
	if lock=="" and anim.current_animation!=clip:
		anim.play(clip,.11)
	if moving and lock=="" and pawn.is_on_floor() and pawn.get_real_velocity().length()>.1:
		step_delay-=dt
		if step_delay<=0:
			zone.step("Wood" if inside() else "Concrete" if abs(pawn.position.z-12.15)<3.8 else "Grass" if abs(pawn.position.x)>5 else "Gravel",run)
			step_delay=.333 if run else .48
	if zone.wind:zone.wind.volume_db=move_toward(zone.wind.volume_db,-36 if inside() or life.enclosed() else -16,dt*21)
	timeline(dt)
	zone.life(dt,pawn.position);wild.update(dt);looks.grow(dt);life.tick(dt);kit.tick(dt)
	for id in CUP_ITEMS:drops[id].visible=slots[id]=="world" and zone.shutter>.94
	if not zone.slide(dt,pawn.position):notify("门被挡住了，后退一步",.35)
	if inside():goals[0]=true
	camera_tick(dt)
	var target=focused()
	match target:
		"":prompts=""
		"door":prompts="E    关门" if zone.door_goal else "E    开门"
		"cabinet":prompts="E    关上木柜" if zone.cabinet_open else "E    打开木柜"
		"well":prompts="E    压井取水"
		"wreck":prompts="E    爬上废车"
		"bark":prompts="E    砍取木材" if active=="axe" else "E    收集树皮"
		_:prompts="E    取长树枝" if target.begins_with("bush") else "E    拿取   "+label(target)
	if target=="" and wild.near_camp():prompts="G    添柴      Y    点火 / 熄灭       "+str(ceili(wild.fuel))+" 秒"
	if target=="" and life.nearby()>=0:prompts="E    查看炉子    /    Tab    添加燃料"
	if play.holding:prompts="继续按住左键   "+str(int(100.*play.hold/.52))+" %"
	if life.roast_id:prompts="烤制中    "+str(ceili(6.-life.cooking))+" 秒"
	if portrait:prompts="H  换人物    J  发型    T  换装    6 / 7 / 8  五官    O  返回"
	if lock!="":prompts={"climb":"攀爬中   ·   移动或 Esc 中断","punch":"","swing":"","snack":"进食中","fill":"取水中","drink":"饮水中","present":"查看物品","open_can":"开罐中    ·    Esc 中断","take":"拾取中","reach":"开关门","eat":"进食中    ·    Esc 中断"}[lock]
	ui.status()
func path_save():
	return "user://automated.json" if running_tests else "user://backpack.json" if fixture else SAVE
func store_game():
	if lock!="":return
	var d={"version":4,"stance":play.stance,"clothes":kit.data(),"scene":life.data(),"active":active,"hp":hp,"wild":wild.save_data(),"looks":looks.save_data(),"loads":loads,"opened":opened,"hydration":hydration,"cup":zone.cabinet_open,"filter":zone.post.visible,"p":Array([pawn.position.x,pawn.position.y,pawn.position.z]),"yaw":yaw,"pitch":pitch,"first":first,"female":female,"items":slots,"quick":quick,"goals":goals,"food":food,"energy":energy,"night":zone.night,"door":zone.door_goal,"angle":zone.angle,"light":lit}
	var f=FileAccess.open(path_save(),FileAccess.WRITE)
	if not f:notify("存档失败");return
	f.store_string(JSON.stringify(d));f.close();notify("审核进度已保存")
func restore():
	if not FileAccess.file_exists(path_save()):notify("尚无审核存档");return
	var d=JSON.parse_string(FileAccess.get_file_as_string(path_save()))
	if typeof(d)!=TYPE_DICTIONARY or (d.get("version")!=3 and d.get("version")!=4) or not d.has_all(["wild","hp","looks","loads","opened","hydration","cup","filter","p","yaw","pitch","first","female","items","quick","goals","food","energy","night","door","angle","light"]) or not d.items is Dictionary or not d.quick is Array or not d.goals is Array or not d.p is Array or d.quick.size()!=5 or d.goals.size()!=7 or d.p.size()!=3 or not play.load_state(d):
		notify("审核存档不完整");return
	cancel()
	pawn.position=Vector3(d.p[0],d.p[1],d.p[2]);pawn.velocity=Vector3.ZERO;jumped=false
	portrait=false;yaw=d.yaw;pitch=d.pitch;first=d.first;female=d.female;slots=d.items;quick=d.quick;goals=d.goals
	active=d.active;play.posture(int(d.stance),true);play.exhausted=false;kit.restore(d.clothes);life.restore(d.scene)
	wild.restore(d.wild);looks.restore(d.looks);hp=int(d.hp)
	loads=d.loads;opened=d.opened;hydration=int(d.hydration);zone.cabinet_open=d.cup
	zone.shutter=1. if d.cup else 0.;zone.life(0.,pawn.position);zone.post.visible=d.filter
	food=int(d.food);energy=d.energy;zone.daylight(d.night)
	zone.door_goal=d.door;zone.angle=d.angle;zone.hinge.rotation.y=zone.angle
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
	var script=load("res://checks.gd").new()
	await script.run(self)
