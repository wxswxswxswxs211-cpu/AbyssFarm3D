extends Node3D
const Body=preload("res://scripts/north/body.gd")
const Human=preload("res://scripts/art/humanoid.gd")
const FieldHand=preload("res://scripts/art/field_hand.gd")
const MEDS=["绷带","血包","抗辐射药","消毒剂","止痛片"]
const ACCESSORIES=["墨镜","背包","毛帽"]
var land:=preload("res://scripts/world/north_region.gd").new()
var kit:=land.kit
var db:Dictionary=kit.db
var settlements:=preload("res://scripts/north/settlements.gd").new()
var fleet:=preload("res://scripts/north/fleet.gd").new()
var housing:=preload("res://scripts/north/housing.gd").new()
var atmo:=preload("res://scripts/world/atmosphere.gd").new()
var hud:=preload("res://scripts/north/hud.gd").new()
var hero:=Body.new()
var cam:=Camera3D.new()
var lamp:=SpotLight3D.new()
var handheld:=FieldHand.new()
var glow:=OmniLight3D.new()
var stick:Node3D
var mode:="title"
var testing:=OS.get_cmdline_user_args().has("north-test")
var slot:="user://north_verify.dat" if testing else "user://north_08.dat"
var ready_world:=false
var pack:Dictionary={}
var outfit:="field"
var extra:Array=[]
var origin:=0
var goal:=""
var taken:Dictionary={}
var nearby:Dictionary={}
var foes:Array=[]
var defeated:Dictionary={}
var ration:=100.
var drink:=100.
var breath:=100.
var rad:=0.
var blood:=100.
var bleeding:=false
var fire_dist:=INF
var threat:=0.
var yaw:=0.
var pitch:=-.13
var third:=false
var zoom:=false
var light:=0
var timer:=0.
var scrape:=0.
var step:=0.
var bat:=0.
var flash:=0.
var toast:=""
var linger:=0.
var hits:=0
var fire_clock:=0.
var route_seen:=false
var rested:=false
var stamina_lock:=false

func _ready():
	for node in [SaveManager,TimeManager,Survival,LevelManager]:
		node.set_process(false)
		node.set_process_input(false)
	SaveManager.set_test_mode(true)
	var canvas:=CanvasLayer.new()
	add_child(canvas)
	hud.game=self
	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	await get_tree().process_frame
	add_child(land)
	land.build()
	add_child(settlements)
	settlements.build(land)
	add_child(fleet)
	fleet.init(self)
	add_child(housing)
	housing.init(self)
	hero.setup(land.camp_pos(0)+Vector3.UP*.15,Vector3(.63,1.79,.63))
	hero.add_to_group("player")
	add_child(hero)
	add_child(cam)
	cam.near=.037
	cam.far=1800.
	cam.current=true
	cam.add_child(handheld)
	stick=kit.model("goods_glow")
	cam.add_child(stick)
	stick.position=Vector3(.212,-.333,-.46)
	stick.rotation.z=.32
	cam.add_child(glow)
	glow.light_color=Color("7cffae")
	glow.light_energy=2.7
	glow.omni_range=9.
	glow.position=Vector3(.19,-.18,-.39)
	cam.add_child(lamp)
	lamp.light_color=Color("fff1d6")
	lamp.spot_range=36.
	lamp.spot_angle=26.
	lamp.spot_angle_attenuation=.66
	lamp.shadow_enabled=true
	lamp.light_energy=9.4
	lamp.spot_attenuation=.67
	atmo.lamp_lights=settlements.streets
	add_child(atmo)
	hud.make_map()
	update_view()
	ready_world=true
	hud.queue_redraw()
	if testing:
		var test=preload("res://scripts/north/checks.gd").new()
		await test.run(self)

func begin(spawn:=-1):
	clear_foes()
	housing.reset([])
	origin=randi()%db.spawn.size() if spawn<0 else spawn
	fleet.populate(origin)
	hero.position=land.camp_pos(origin)+Vector3.UP*.17
	land.update_collision(hero.position)
	hero.velocity=Vector3.ZERO
	hero.health=100.
	pack={db.starter:1}
	add(db.food.pick_random())
	add(db.drinks.pick_random())
	extra=[]
	outfit="field"
	wear()
	ration=89.
	drink=86.
	breath=100.
	blood=100.
	bleeding=false
	rad=0.
	light=0
	third=false
	zoom=false
	yaw=0.
	pitch=-.145
	flash=0.
	timer=0.
	fire_clock=0.
	hits=0
	rested=false
	route_seen=false
	fire_dist=INF
	stamina_lock=false
	goal="camp"+str(origin)
	taken={}
	defeated={}
	nearby=settlements.point(goal)
	reset_boxes()
	TimeManager.from_dict({"day":1,"hour":15.75,"weather":0})
	switch("play")
	linger=0.
	update_view()
func wear():
	hero.dress(kit.outfit(outfit,"墨镜" in extra,"背包" in extra,"ushanka" if "毛帽" in extra else ""))
	hero.avatar.visible=third and not fleet.driving
func switch(next:String):
	mode=next
	zoom=false
	if mode!="play":linger=0.
	if next!="play":
		housing.toggle(false)
		AudioKit.stop_loop("engine_loop")
	elif fleet.driving:AudioKit.loop("engine_loop",-16.)
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if next=="play" else Input.MOUSE_MODE_VISIBLE
	hud.cursor=0
	hud.hover=-1
	hud.queue_redraw()
func note(txt:String):
	toast=txt
	linger=3.
	hud.queue_redraw()
func count(id:String)->int:return pack.get(id,0)
func add(id:String,n:=1):
	pack[id]=count(id)+n
	if pack[id]<=0:pack.erase(id)
func clothing(id:String)->String:
	for k in db.outfits:
		if id==db.outfits[k][0]:return k
	return ""
func icon_id(id:String)->String:
	var uniform:=clothing(id)
	if uniform!="":return "wear_"+uniform
	if id in db.food:return "goods_fruit" if id!="方便面" else "goods_supply"
	if id in db.drinks:return "goods_drink"
	if id in MEDS:return "goods_aid"
	if id in ["木料","铁钉","锤子","手电筒","车门","轮胎","毛帽"]:return "goods_tools"
	return {"墨镜":"goods_shades","指南针":"goods_compass","水壶":"goods_flask","望远镜":"goods_binoculars","荧光棒":"goods_glow","电池":"goods_power","收音机":"prop_radio"}.get(id,"goods_supply")
func first(ids:Array)->String:
	for item in ids:
		if count(item)>0:return item
	return ""
func quick(i:int)->String:
	match i:
		1:return "荧光棒"
		2:return first(db.food)
		3:return first(db.drinks+["水壶"])
		4:
			if rad>18 and count("抗辐射药"):return "抗辐射药"
			return first(MEDS)
	return "手电筒"
func use(id:String):
	if not count(id):
		note("背包里没有这件物资")
		return
	var suit:=clothing(id)
	if suit!="":
		add(db.outfits[outfit][0])
		outfit=suit
		wear()
	elif id in ACCESSORIES:
		if id in extra:extra.erase(id)
		else:extra.append(id)
		wear()
		note(("已佩戴 " if id in extra else "已取下 ")+id)
		return
	elif id in ["荧光棒","手电筒"]:
		var on:=1 if id=="荧光棒" else 2
		light=0 if light==on else on
		AudioKit.play("ui_click")
		return
	elif id in db.food:
		ration=minf(100.,ration+(48. if id=="方便面" else 30.))
		AudioKit.play("eat")
	elif id in db.drinks or id=="水壶":
		drink=minf(100.,drink+45.)
		AudioKit.play("drink")
		if id=="水壶":
			add("空水壶")
	elif id=="空水壶":
		if nearby.id not in ["lake","market","farm","cafe"] or hero.position.distance_to(nearby.p)>10.:
			note("到湖滨、农场、商店或咖啡店灌水")
			return
		add("水壶")
	elif id=="抗辐射药":rad=maxf(0.,rad-54.)
	elif id=="血包":
		blood=minf(100.,blood+46.)
		hero.health=minf(100.,hero.health+18.)
	elif id in ["绷带","消毒剂","止痛片"]:
		if id!="止痛片":bleeding=false
		hero.health=minf(100.,hero.health+23.)
	elif id=="望远镜":
		switch("play")
		zoom=true
		return
	elif id in ["地图","指南针"]:
		open_map()
		return
	elif id in ["铁钉","木料","锤子"]:
		switch("play")
		housing.toggle(true)
		return
	else:
		note("已收纳 "+id+"  ·  展示物资或备用零件")
		return
	add(id,-1)
	note(("已穿上 " if suit!="" else "已使用 ")+id)
func reset_boxes():
	for id in settlements.crates:
		var crate=settlements.crates[id]
		crate.visible=taken.get(id,-1)!=TimeManager.day
		for body in crate.find_children("*","StaticBody3D",true,false):
			body.collision_layer=1 if crate.visible else 0
func search():
	var door:=housing.close_to(hero.position,"木门",2.2)
	if door>=0:
		housing.pieces[door].open=not housing.pieces[door].open
		housing.update_door(door)
		AudioKit.play("door")
		return
	nearby=settlements.nearest(hero.position)
	if hero.position.distance_to(nearby.p)>3.75:
		note("靠近红白补给箱再搜索")
		return
	if taken.get(nearby.id,-1)==TimeManager.day:
		note("今天已经搜过，次日可再来")
		return
	taken[nearby.id]=TimeManager.day
	var choices:Array=nearby.loot.duplicate()
	var foods:=first_of(choices,db.food)
	var drinks:=first_of(choices,db.drinks)
	var found:=[]
	for id in choices:
		if id in db.food and id!=foods:continue
		if id in db.drinks and id!=drinks:continue
		var number:=24 if id=="木料" else 16 if id=="铁钉" else 1
		add(id,number)
		found.append(id)
	AudioKit.play("pickup")
	reset_boxes()
	if not nearby.id.begins_with("camp"):route_seen=true
	if nearby.id==goal:goal="hospital" if nearby.id.begins_with("camp") else ""
	note("取得 "+"、".join(found.slice(0,3))+" 等 %d 种物资  ·  Tab 查看"%found.size())
func first_of(items:Array,pool:Array)->String:
	var options:=[]
	for i in items:
		if i in pool:options.append(i)
	return "" if options.is_empty() else options.pick_random()
func rest():
	if fire_dist>4.8 and housing.close_to(hero.position,"护林小屋",2.58)<0:
		note("靠近营火或进入自建小屋才可休息")
		return
	if ration<14. or drink<18. or bleeding:
		note("先补充饮食并止血")
		return
	for a in foes:
		if not a.dead and a.position.distance_to(hero.position)<12.:
			note("感染者离得太近")
			return
	drink-=16.
	ration-=12.
	hero.health=minf(100.,hero.health+25.)
	blood=minf(100.,blood+12.)
	advance_clock(6.)
	rested=true
	note("休息了 6 小时  ·  体力恢复")
	breath=100.
func advance_clock(hours:float):
	TimeManager.hour+=hours
	if TimeManager.hour>=24.:
		TimeManager.hour-=24.
		TimeManager.day+=1
		TimeManager.set_weather(randi()%3)
		reset_boxes()
		defeated.clear()
func hurt(amount:float):
	hero.health=maxf(0.,hero.health-amount)
	flash=.45
	if bat<=0:
		AudioKit.play("hurt",-6.)
		bat=1.4
func survive(d:float,running:bool):
	advance_clock(d*.04)
	drink=maxf(0,drink-d*(.21 if running else .112))
	ration=maxf(0,ration-d*(.16 if running else .084))
	var suit:Array=db.outfits[outfit]
	var dist:=hero.position.distance_to(nearby.p)
	threat=nearby.rad*(1.-smoothstep(14.,86.,dist))
	if threat>0:rad=minf(100.,rad+d*threat*.18*(1.-float(suit[5])))
	if not fleet.driving and fire_dist<.82:hurt(18.*d*(1.-float(suit[4])))
	if bleeding:blood=maxf(0.,blood-d*.39)
	if rad>65. or drink<=0 or ration<=0 or blood<28.:hurt(d*(2.3 if rad>90. else .95))
	if hero.health<=0.:
		switch("dead")
		AudioKit.stop_loop("fire_loop")
func clear_foes():
	for a in foes:a.free()
	foes.clear()
func spawn_foe(kind:String,p:Vector3,uid:String):
	var a:=Body.new()
	a.kind=kind
	a.set_meta("uid",uid)
	a.setup(p,Vector3(.6,.77 if kind=="crawler" else 1.74,.6))
	a.rotation.y=PI
	a.add_to_group("zombie")
	a.dress(Human.create(kind))
	add_child(a)
	foes.append(a)
func stream():
	land.update_collision(hero.position)
	nearby=settlements.nearest(hero.position)
	for a in foes.duplicate():
		if a.position.distance_to(hero.position)>108. or (a.dead and a.delay<0):
			foes.erase(a)
			a.free()
	if nearby.p.distance_to(hero.position)>82.:return
	for i in 3:
		var key:String=nearby.id+"_"+str(i)
		if defeated.has(key):continue
		var found:=false
		for a in foes:
			if a.get_meta("uid")==key:found=true
		if found:continue
		var camp:bool=nearby.id.begins_with("camp")
		var off:Vector3=[Vector3(-7,0,-19),Vector3(13,0,-22),Vector3(-8,0,-27)][i] if camp else [Vector3(-6,0,-5),Vector3(11,0,-3),Vector3(-9,0,6)][i]
		var p:Vector3=nearby.p+off
		spawn_foe(["crawler","walker","runner"][i],land.ground(p.x,p.z)+Vector3.UP*.12,key)
func enemies(d:float):
	for a in foes:
		a.delay-=d
		if a.dead:continue
		var delta:Vector3=hero.position-a.position
		delta.y=0
		var dist:=delta.length()
		var dir:=delta.normalized()
		var speed:float=db.infected[a.kind]
		if dist<(16. if a.kind=="runner" else 18.) and not fleet.driving:
			a.rotation.y=atan2(-dir.x,-dir.z)
			if dist<1.38 and absf(hero.position.y-a.position.y)<1.55:
				speed=0.
				if a.delay<=0 and visible_to(a):
					a.avatar.play_attack()
					AudioKit.play_at("zombie_attack",a.position)
					hurt(8.)
					hits+=1
					if hits%3==0:bleeding=true
					a.delay=1.85
		else:speed=0.
		a.advance(d,dir*speed+a.momentum)
		a.momentum=a.momentum.move_toward(Vector3.ZERO,22.*d)
func visible_to(a)->bool:
	var from:=hero.position+Vector3.UP*1.1
	var ray:=PhysicsRayQueryParameters3D.create(from,a.position+Vector3.UP*.54,1,[hero.get_rid(),a.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
func repel():
	if scrape>0 or breath<9.:return
	hero.avatar.play_attack()
	breath-=9.
	scrape=.48
	var best=null
	var r:=2.7
	for a in foes:
		if a.dead:continue
		var v:Vector3=a.position-hero.position
		if v.length()<r and v.normalized().dot(-hero.basis.z)>.24 and visible_to(a):
			best=a
			r=v.length()
	if best:
		var dir:Vector3=best.position-hero.position
		dir.y=0.
		best.momentum=dir.normalized()*11.
		best.delay=1.32
		best.health-=37.
		best.avatar.play_hit()
		AudioKit.play_at("hit_flesh",best.position)
		if best.health<=0:
			best.dead=true
			defeated[best.get_meta("uid")]=true
			best.delay=6.
			best.collision_layer=0
			best.collision_mask=0
			best.avatar.play_death()
			AudioKit.play_at("zombie_death",best.position)

func keys()->Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()
func walk(d:float,input:Vector2,sprint:bool)->bool:
	hero.rotation.y=yaw
	if breath<1.:stamina_lock=true
	if breath>24.:stamina_lock=false
	var running:=input.length()>.1 and sprint and not stamina_lock and not zoom
	breath=clampf(breath+d*(-7.1 if running else 6.),0.,100.)
	var change:Vector3=hero.basis*Vector3(input.x,0,input.y)*(db.stride if running else 1.55 if zoom else 3.55)
	hero.advance(d,change)
	if hero.is_on_floor() and input.length()>.1:
		step-=d
		if step<=0.:
			AudioKit.play("step_dirt",-9.)
			step=.32 if running else .48
	return running
func update_view():
	var ride=fleet.driving
	var pivot:=hero.position+Vector3.UP*(float(db.cars[ride.kind].height)+.68 if ride else 1.64)
	cam.rotation=Vector3(pitch,yaw,0)
	var chase:bool=ride!=null or (third and not zoom)
	cam.position=pivot
	if chase:
		var wanted:=pivot+cam.basis*Vector3(0. if ride else .55,.33,4.8+float(db.cars[ride.kind].length)*.53 if ride else 3.46)
		var excluded: Array[RID]=[hero.get_rid()]
		if ride:excluded.append(ride.get_rid())
		var ray:=PhysicsRayQueryParameters3D.create(pivot,wanted,1,excluded)
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		cam.position=hit.position-cam.basis.z*.17 if hit else wanted
	if hero.avatar:hero.avatar.visible=chase and ride==null and cam.position.distance_to(pivot)>.58
	cam.fov=18. if zoom else 72.
	glow.visible=light==1 and not ride
	lamp.visible=light==2 and not ride
	handheld.visible=lamp.visible and not chase and not zoom
	stick.visible=glow.visible and not chase and not zoom
	handheld.rotation.x=-.37*maxf(scrape,0.)
	if chase:
		glow.global_position=pivot-hero.basis.z*.45
		lamp.global_position=pivot-hero.basis.z*.47
	else:
		glow.position=Vector3(.19,-.18,-.39)
		lamp.position=Vector3.ZERO
func _physics_process(d:float):
	if not ready_world:return
	if mode!="play":
		if linger>0:
			linger=maxf(0.,linger-d)
			if linger==0.:hud.queue_redraw()
		return
	timer+=d
	for key in ["scrape","bat","linger","flash"]:set(key,maxf(0.,get(key)-d))
	var running:=false
	if fleet.driving:fleet.tick(d)
	else:running=walk(d,keys(),Input.is_key_pressed(KEY_SHIFT))
	if timer>=fire_clock:
		stream()
		fire_clock=timer+.36
	fire_dist=settlements.update_fire(hero.position,timer)
	if fire_dist<10.:AudioKit.loop("fire_loop",-8.-fire_dist*3.4)
	else:AudioKit.stop_loop("fire_loop")
	enemies(d)
	survive(d,running)
	update_view()
	housing.refresh()
	hud.queue_redraw()

func save_run():
	if fleet.driving:
		note("请下车后保存")
		return
	var file:=FileAccess.open(slot+".tmp",FileAccess.WRITE)
	if not file:
		note("存档写入失败")
		return
	var record:={"version":8,"pos":hero.position,"hp":hero.health,"clock":TimeManager.to_dict(),"pieces":housing.pieces,"cars":fleet.records()}
	for key in SAVE_KEYS:record[key]=get(key)
	file.store_var(record)
	file.close()
	var err:=DirAccess.rename_absolute(slot+".tmp",slot)
	note("北岸进度已保存" if err==OK else "存档替换失败")
const SAVE_KEYS=["pack","outfit","extra","origin","goal","taken","defeated","ration","drink","breath","rad","blood","bleeding","yaw","pitch","third","light","timer","hits","route_seen","rested"]
func load_run():
	if not FileAccess.file_exists(slot):
		note("没有北岸存档")
		return
	var file:=FileAccess.open(slot,FileAccess.READ)
	if not file:return
	var saved=file.get_var()
	if not saved is Dictionary or saved.get("version")!=8 or not saved.has_all(SAVE_KEYS):
		note("没有可识别的北岸进度")
		return
	clear_foes()
	for key in SAVE_KEYS:set(key,saved[key])
	TimeManager.from_dict(saved.clock)
	fleet.populate(origin,saved.cars)
	housing.reset(saved.pieces)
	hero.position=saved.pos
	hero.velocity=Vector3.ZERO
	hero.health=saved.hp
	wear()
	nearby=settlements.nearest(hero.position)
	reset_boxes()
	fire_clock=0.
	flash=0.
	switch("play")
	update_view()
	note("已读入北岸进度")
func rest_hint()->String:
	if fire_dist<=4.8 or housing.close_to(hero.position,"护林小屋",2.58)>=0:
		return "R   休息 6 小时"
	return ""
func open_map():
	switch("map")
	for i in settlements.points.size():
		if settlements.points[i].id==goal:hud.cursor=i
func choose():
	match mode:
		"title","dead":begin()
		"pause":switch("play")
		"map":
			var dest:Dictionary=settlements.points[hud.cursor]
			goal=dest.id
			switch("play")
			note("标记了 "+dest.name)
		"bag":
			if not pack.is_empty():use(pack.keys()[clampi(hud.cursor,0,pack.size()-1)])
		"car":fleet.change(hud.cursor)
func move_cursor(dir:int):
	var n:=pack.size()
	if mode=="map":n=settlements.points.size()
	if mode=="car":n=db.cars[fleet.selected.kind].parts.size()
	hud.cursor=posmod(hud.cursor+dir,maxi(n,1))
	hud.queue_redraw()
func _input(e:InputEvent):
	if not ready_world:return
	if e is InputEventMouseMotion:
		if mode=="play":
			yaw-=e.relative.x*(.00065 if zoom else .00245)
			pitch=clampf(pitch-e.relative.y*(.00065 if zoom else .00245),-1.35,1.35)
		else:hud.point(e.position,false)
	elif e is InputEventMouseButton and e.pressed:
		if mode!="play" and e.button_index==MOUSE_BUTTON_LEFT:hud.point(e.position,true)
		elif e.button_index==MOUSE_BUTTON_LEFT and not fleet.driving:
			if housing.active:housing.place()
			else:repel()
		elif e.button_index==MOUSE_BUTTON_RIGHT and mode=="play":
			if housing.active:housing.toggle(false)
			else:zoom=not zoom and count("望远镜")>0 and not fleet.driving
		elif e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var dir:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			if housing.active:housing.preview(dir)
			elif mode in ["bag","car","map"]:move_cursor(dir)
	elif e is InputEventKey and e.pressed and not e.echo:
		handle_key(e.keycode)
func handle_key(k):
	if k==KEY_F11:
		var full:=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if k==KEY_F9:
		load_run()
		return
	if mode!="play":
		if k==KEY_ENTER or k==KEY_KP_ENTER:choose()
		elif k==KEY_ESCAPE and mode in ["dead","title"]:get_tree().quit()
		elif k==KEY_ESCAPE or (k==KEY_M and mode=="map") or (k==KEY_TAB and mode=="bag") or (k==KEY_X and mode=="car"):switch("play")
		elif k in [KEY_UP,KEY_DOWN] and mode in ["map","car","bag"]:move_cursor(1 if k==KEY_DOWN else -1)
		elif mode=="pause" and k==KEY_F5:save_run()
		elif mode=="pause" and k==KEY_Q:get_tree().quit()
		return
	match k:
		KEY_ESCAPE:
			if housing.active:housing.toggle(false)
			elif zoom:zoom=false
			else:switch("pause")
		KEY_F:fleet.enter()
		KEY_F5:save_run()
		KEY_M:open_map()
		KEY_C:fleet.charge()
		KEY_X:
			if fleet.driving:
				note("先停车下车")
				return
			fleet.selected=fleet.nearest()
			if fleet.selected:switch("car")
			else:note("靠近车辆检查部件")
		_:
			if fleet.driving:return
			match k:
				KEY_TAB:switch("bag")
				KEY_SPACE:
					if hero.is_on_floor():hero.velocity.y=5.9
				KEY_V:third=not third
				KEY_Z:
					if count("望远镜"):zoom=not zoom
					else:note("需要望远镜")
				KEY_B:housing.toggle(not housing.active)
				KEY_R:
					if housing.active:housing.turn=posmod(housing.turn+1,4)
					else:rest()
				KEY_E:search()
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:use(quick(k-KEY_0))
				KEY_Q:
					if housing.active:housing.preview(1)
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and ready_world and mode=="play" and not testing:switch("pause")
