extends SceneTree
var g
var t=preload("res://checks.gd").new()
const H=preload("res://household.gd")
const TOOLS=preload("res://hand_tools.gd")
var album=OS.get_environment("NORTH_QA_PROOF")
var photos=false
var collected=[]
func _initialize():call_deferred("start")
func start():
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE ONLY");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(3)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"ordinary new game without character selection")
	await t.wait_frames(4)
	t.check(g.identity.locked and g.active=="" and g.pawn.position.distance_to(g.START)<.1,"empty-handed on shop street")
	await run()
	g.set_physics_process(false)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()

func photo(id):
	if not photos:return
	g.ui.status()
	for k in 3:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(album+"/loot_"+id+".jpg",.93)
func at(pos):
	g.pawn.position=pos;g.pawn.velocity=Vector3.ZERO
	g.kit.previous=pos
	g.region.ensure(g)
	await t.wait_frames(3)
func aim(pt):
	var v=g.eye().direction_to(pt)
	t.head(g.pawn.position,atan2(-v.x,-v.z),asin(v.y))
func click(button,down):
	var e=InputEventMouseButton.new()
	e.button_index=button;e.pressed=down
	g.route_input(e)
func advance_lock():
	for i in 110:
		if not g.lock:break
		g.timeline(1./60.)
	g.camera_tick(.05)
func collect(id,offset,photo_key=""):
	var at_point=g.drops[id].position
	var floor_y=-15.76 if at_point.x>1000. else .035
	await at(Vector3(at_point.x+offset.x,floor_y,at_point.z+offset.y))
	var dest=at_point+Vector3.UP*g.drop_height(id)*.51
	var before=g.identity.style.height
	g.first=true
	for h in [155,195]:
		g.identity.style.height=h
		aim(dest)
		var focus=g.focused()
		var reach=g.near(id)
		var ok=focus==id and reach
		t.check(ok,"reach %d cm "%h+id)
		if not ok:print("MISS ",id," at ",g.eye()," -> ",dest," got ",focus," reach ",reach," block ",g.cast(g.eye(),dest))
	g.identity.style.height=before
	aim(dest)
	g.prompts=g.action_hint(g.focused())
	if photo_key:await photo(photo_key)
	var source=g.slots[id]
	t.press_key(KEY_F)
	advance_lock()
	var taken=source=="world" and g.owns(id) and not g.drops[id].visible
	t.check(taken,"F takes "+id)
	if not taken:return
	collected.append(id)
	t.check(g.ui.icon_for(id)!=null,"icon "+id)
	if g.bag_slot()=="":
		t.check(false,"inventory capacity")
func sample_homes():
	var empty=0
	var long_arms=0
	var sidearms=0
	var melee=0
	var armed_rows=0
	for i in g.street.doors.size():
		var node=g.street.doors[i].body.get_parent()
		var row=[]
		var guns=[]
		var hand=[]
		for id in g.WORLD:
			if g.slots[id]!="world":continue
			var pt=node.to_local(g.drops[id].position)
			if absf(pt.x)>3.94 or absf(pt.z)>3.46 or pt.y<-.1 or pt.y>2.9:continue
			var model=g.WORLD[id][1]
			row.append(model)
			if model in TOOLS.TOOLS:hand.append(id)
			if g.guns.is_gun(id):guns.append(model)
		if row.is_empty():empty+=1
		if hand:melee+=1
		if "sling2" in guns or "double12" in guns:long_arms+=1
		if "pistol" in guns:sidearms+=1
		if guns or hand:armed_rows+=1
		print("CABIN ",i," ",row)
		t.check("sling1" not in row and guns.size()<=1,"civilian distribution "+str(i))
	print("CENSUS homes=9 empty=",empty," melee=",melee," sidearms=",sidearms," shotguns=",long_arms," with_weapons=",armed_rows)
	t.check(empty==0 and melee>=4 and sidearms>=2 and long_arms>=2 and armed_rows<9,"room for unarmed households")
func rooms():
	g.first=true
	for i in g.street.doors.size():
		var node=g.street.doors[i].body.get_parent()
		var from=node.to_global(Vector3(.37,.011,2.428))
		await at(from)
		aim(node.to_global(Vector3(-1.438,1.,-.816)))
		var low=from+Vector3.UP*.518
		t.check(g.cast(low,node.to_global(Vector3(.06,.511,-2.25))).is_empty(),"clear main aisle "+str(i))
		g.prompts="";g.note_time=0.
		await photo("entry_"+str(i))
func loot():
	await collect("ruck",Vector2(.334,.174))
	t.check(g.move_item("ruck","pack"),"wear actual pack before stock sweep")
	for id in H.HOME:
		var side=1. if H.HOME[id][0]<4 else -1.
		var offset=Vector2(.051,.709)*side
		if id=="bat_home":offset=Vector2(.521,.788)
		await collect(id,offset,id)
	await collect("mag9_far",Vector2(.0,-.742))
	await collect("ammo9_far",Vector2(.0,-.742))
	await collect("sling2",Vector2(-.167,-.784),"single")
	await collect("sling2_hut",Vector2(.114,.836),"hut")
	await collect("bird12_hut",Vector2(.073,.719))
	await collect("hunter_hut",Vector2(-.083,.754))
	await collect("pistol_works",Vector2(0.,.754),"works")
	await collect("mag9_works",Vector2(0.,.812))
	await collect("ammo9_works",Vector2(0.,.836))
	await collect("lug_service",Vector2(-.14,-.787),"service")
	await collect("sling1",Vector2(-.092,-.848),"police")
	await collect("cleaver_port",Vector2(-.125,-.67),"city")
	await collect("paring_port",Vector2(-.822,.175),"breakfast")
	await collect("double12_angling",Vector2(0.,1.043),"angling")
	await collect("pistol_angling",Vector2(.078,.823))
	await collect("slug12_angling",Vector2(-.11,.775))
	await collect("hunter_angling",Vector2(.065,.71))
	await collect("mag9_angling",Vector2(.042,.722))
	await collect("ammo9_angling",Vector2(.043,.817))
	t.check(g.stockroom.extension.all(func(k):return k in collected),"all new loot physically collected")
func equip(id):
	var ok=g.kit.select(id)
	t.check(ok and g.active==id,"equip "+id)
	g.guns.tick(1.)
	g.camera_tick(.14)
	return ok
func hand_test():
	await at(g.START)
	g.encounter.breathing_room=0.
	g.hp=100;g.energy=100.
	for id in ["cleaver_home","paring_home","folding_home","hunter_hut","bat_home","lug_service"]:
		if not equip(id):continue
		var kind=g.WORLD[id][1]
		var spec=TOOLS.TOOLS[kind]
		t.check(g.drops[id].find_children("*","MeshInstance3D",true,false)[0].mesh==g.hand_prop.find_children("*","MeshInstance3D",true,false)[0].mesh,"single prop "+id)
		t.check(g.street.weapon(id) and is_equal_approx(g.burden.weigh(g,id),spec[2]) and g.play.melee_reach()==spec[3] and g.play.melee_damage()==spec[4],"weapon stats "+id)
		t.head(g.START,0.,-.08)
		g.prompts="";g.note_time=0.
		await photo(kind+"_0ready")
		click(MOUSE_BUTTON_RIGHT,true);g.camera_tick(.33)
		t.check(g.play.guarding and g.hand_view.visible,"raised "+id)
		await photo(kind+"_1guard")
		var health=g.hp
		g.encounter.recovery=0.
		g.encounter.hurt(g.pawn.position+Vector3.FORWARD,10,3.,"test")
		t.check(g.hp==health-(2 if kind in TOOLS.CLUBS else 3),"block "+id)
		click(MOUSE_BUTTON_RIGHT,false)
		await t.wait_frames(2)
		var enemy=g.encounter.spawn(0,g.START+Vector3.FORWARD*.935)
		await t.wait_frames(2)
		var start_hp=enemy.hp
		click(MOUSE_BUTTON_LEFT,true);click(MOUSE_BUTTON_LEFT,false)
		var length=g.anim.get_animation(g.lock).length
		var contact=.232 if kind in TOOLS.BLADES else length*.495
		g.timeline(contact-.01)
		t.check(not g.play.struck and enemy.hp==start_hp,"wind-up "+id)
		g.timeline(.025);g.camera_tick(.01)
		var after=enemy.hp
		t.check(g.play.struck and after<start_hp,"contact "+id)
		await photo(kind+"_2strike")
		advance_lock()
		t.check(after==enemy.hp,"single hit "+id)
		g.encounter.mob.erase(enemy)
		enemy.free()
		g.first=false
		t.head(g.START,0.,-.11)
		await photo(kind+"_3world")
		g.first=true
		g.preview(id);g.timeline(.62);g.camera_tick(.02)
		t.check(g.lock=="present" and not g.held and g.pov_prop.visible,"inspect "+id)
		await photo(kind+"_4look")
		advance_lock()
		t.check(g.street.drop_active() and not g.owns(id) and g.drops[id].visible,"drop "+id)
		aim(g.drops[id].position+Vector3.UP*g.drop_height(id)*.5)
		t.check(g.near(id) and g.take(id),"pick up again "+id)
		for stance in [1,2,0]:
			g.play.posture(stance,true)
			if not g.kit.select(id):break
			click(MOUSE_BUTTON_LEFT,true);click(MOUSE_BUTTON_LEFT,false)
			t.check(g.lock==("swing" if kind in TOOLS.CLUBS else "punch"),"swing %d "%stance+id)
			advance_lock()
		if kind in TOOLS.BLADES:
			g.slots.pole0=g.bag_slot()
			g.kit.select("pole0")
			t.check(g.kit.recipe("pole0",id)=="spear","sharpen "+id)
			g.active="";g.slots.pole0="used"
	g.play.posture(0,true)
func load_gun(id,cap):
	if not equip(id):return
	var f=g.guns
	var i=f.equipped
	if i<0:t.check(false,"missing rig "+id);return
	f.reload(false)
	t.check(f.mode=="reload","load "+id)
	f.tick(f.duration+.02)
	var a=f.supply.state(g,f.ammo,i)
	t.check(a.rounds==cap,"physical rounds "+id+" "+str(a))
	t.head(g.START,0.,-.04)
	click(MOUSE_BUTTON_LEFT,true);click(MOUSE_BUTTON_LEFT,false)
	t.check(a.rounds==cap-1,"fire "+id+" "+f.mode)
	f.tick(1.5)
func independent():
	var f=g.guns
	var units=f.ammo[2].extra
	await at(g.START)
	for id in ["pistol_home","pistol_works","pistol_angling"]:
		load_gun(id,15)
	var mags=[]
	for id in ["pistol_home","pistol_works","pistol_angling"]:
		var a=units[id]
		t.check(a.rounds==14 and a.mag and a.mag not in mags and f.stock(a.mag)==14 and g.slots.get(a.mag)=="used","separate magazine "+id)
		mags.append(a.mag)
	t.check(not f.ammo[2].mag and not f.ammo[2].duty.mag and f.supply.available(g,f.ammo,"ammo9")==51,"three magazines, 45 rounds taken from 4 boxes")
	t.check(is_equal_approx(g.burden.weigh(g,"pistol_works"),.83+.18+.011*14.),"seated ammo carried once")
	load_gun("sling2_hut",1)
	t.check(f.stock("bird12_hut")==5 and f.ammo[1].rounds==1 and f.ammo[1].reserve==12,"ranger has no free reserve")
	t.check(equip("double12_angling"),"select counter double")
	t.press_key(KEY_B)
	t.check(units.double12_angling.choice=="slug12" and f.ammo[3].choice=="buck12","private shell selector")
	load_gun("double12_angling",2)
	t.check(f.stock("slug12_angling")==4 and f.ammo[3].rounds==0 and units.double12_angling.rounds==1,"independent breech")
	g.active="";g.refresh()
	t.check(g.move_item("sling2","back1") and g.move_item("sling2_hut","back2") and g.kit.back[2].visible and g.kit.back[4].visible,"two copies can sling simultaneously")
	g.kit.select("sling2_hut")
	t.check(g.kit.back[2].visible and not g.kit.back[4].visible,"draw hides exactly one")
func saves():
	var path="user://shelves.json"
	g.active="";g.refresh()
	t.check(g.store_game(path),"write carried weapons")
	var raw=FileAccess.get_file_as_string(path)
	var current=JSON.parse_string(raw)
	t.check(g.guns.valid(current) and g.street.valid(current) and g.play.load_state(current),"canonical stock")
	for fault in ["missing","aliased","invented","capacity","free reserve","extra model","type","floor","clock","marker","no actions","truncated"]:
		var d=JSON.parse_string(raw)
		var units=d.guns[2].extra
		match fault:
			"missing":units.erase("pistol_home")
			"aliased":units.pistol_home.mag=units.pistol_works.mag
			"invented":units.pistol_home.mag="boots"
			"capacity":units.double12_angling.rounds=3
			"free reserve":units.sling2_hut.reserve=1
			"extra model":units.another={}
			"type":units.pistol_home.rounds=3.7
			"floor":d.scene.drops.lug_service=[0,0,0]
			"clock":d.stockroom.ammo9_home=-.002
			"marker":d.erase("shelves")
			"no actions":d.erase("guns")
			"truncated":d.guns.resize(2)
		t.check(not g.guns.valid(d) or not g.street.valid(d),"reject "+fault)
	var proof_file=album+"/prior.json"
	if album and FileAccess.file_exists(proof_file):
		var previous=FileAccess.get_file_as_bytes(proof_file)
		g.restore(proof_file)
		t.check(g.note.begins_with("已恢") and g.guns.ammo[2].extra.pistol_home.rounds==0 and g.slots.lug_service=="world" and g.near("pistol_home")==false,"prior ordinary save adds stock")
		t.check(g.drops.sling1.position.distance_to(Vector3(-3.45,.02,1.85))<.01 and g.slots.sling1=="world" and g.slots.sling2=="world","no relocation of old long guns")
		t.check(previous==FileAccess.get_file_as_bytes(proof_file),"read-only import")
	g.restore(path)
	t.check(g.note.begins_with("已恢") and g.owns("lug_service") and g.slots.sling2_hut=="back2" and g.slots.sling2=="back1","restored weapons and slots "+g.note)
	t.check(g.guns.ammo[2].extra.pistol_home.rounds==14 and g.guns.stock("bird12_hut")==5 and g.guns.ammo[2].extra.double12_angling.rounds==1,"round trip independent ammunition")
	t.check(g.drops.cleaver_home.visible==false and not g.near("cleaver_home") and g.stockroom.extension.all(func(k):return g.slots[k]!="world"),"no reappearance after load")
func run():
	g.set_physics_process(false)
	photos=album!="" and DisplayServer.get_name()!="headless"
	sample_homes()
	for id in g.WORLD:
		var item=g.drops[id]
		if not item.has_meta("pickup_size"):continue
		var bounds=g.zone.bounds(item)
		if id in ["ns_cross","ns_recurve"]:
			var lines=preload("res://bow_line.gd")
			var loaded=item.get_meta("well",0)==1
			lines.display(item,id,not loaded)
			t.check(g.zone.bounds(item).is_equal_approx(bounds),"cord travel stays inside frame "+id)
			lines.display(item,id,loaded)
		print("FLAT ",id," ",bounds.size)
		# A crossbow or a box-fed weapon on its narrow side can be more
		# than 12 cm tall. Check its measured axes as well as the limit.
		var holder=item.get_child(0)
		var raw=g.zone.bounds(holder).size*holder.scale.abs()
		var max_thickness=.202 if id in ["ns_cross","ns_recurve"] else .13 if id in ["ns_m249","ns_pkm"] else .12
		t.check(is_equal_approx(bounds.size.y,minf(raw.x,raw.z)) and bounds.size.y<max_thickness,"narrow side down "+id)
		t.check(absf(bounds.position.y)<.002 and absf(bounds.get_center().x)<.002 and absf(bounds.get_center().z)<.002 and bounds.size.is_equal_approx(item.get_meta("pickup_size")) and is_equal_approx(bounds.size.y,g.drop_height(id)),"rests on surface "+id)
	await rooms()
	await loot()
	await hand_test()
	await independent()
	saves()
