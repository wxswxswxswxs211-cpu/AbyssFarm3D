extends RefCounted
# Only invoked with -- north-test. This slot is separate from the player's file.
var g
var failures:=[]
var steps:=0
var report:PackedStringArray=[]
var graphics:=DisplayServer.get_name()!="headless"
func expect(value:bool,msg:String):
	steps+=1
	if not value:
		failures.append(msg)
		print("FAIL ",msg)
	report.append(("✓ " if value else "× ")+msg)
func shot(name:String):
	if not graphics:return
	g.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var im:Image=g.get_viewport().get_texture().get_image()
	var result:=im.save_jpg("user://north_"+name+".jpg",.93)
	if result!=OK:failures.append("截图 "+name)
func frames(n:int):
	for i in n:await g.get_tree().physics_frame
func run(root):
	g=root
	await frames(3)
	await shot("title")
	g.begin(0)
	await frames(22)
	await shot("play")
	expect(g.hero.is_on_floor() and absf(g.hero.position.y-g.land.camp_pos(0).y)<.15,"出生碰撞")
	expect(g.count("荧光棒")==1 and g.first(g.db.food)!="" and g.first(g.db.drinks)!="" and g.pack.size()==3,"初始食物、饮料、荧光棒")
	expect(g.foes.size()==3 and g.db.infected.runner<g.db.stride,"周边三类感染者及速度上限")
	g.handle_key(KEY_E)
	expect(g.count("木料")==24 and g.count("指南针")==1,"营地搜寻")
	g.handle_key(KEY_E)
	expect(g.count("木料")==24,"当天不重复领取")
	var box=g.settlements.crates["camp0"]
	expect(box.get_node("Body_box_camp0").collision_layer==0,"已搜补给箱取消碰撞")
	g.handle_key(KEY_V)
	g.linger=0.
	await frames(3)
	await shot("player")
	g.handle_key(KEY_TAB)
	await frames(2)
	await shot("bag")
	g.handle_key(KEY_TAB)
	g.use("蓝色工装")
	g.use("背包")
	g.handle_key(KEY_M)
	await frames(2)
	await shot("map")
	g.choose()
	expect(g.goal=="hospital" and g.outfit=="blue" and "背包" in g.extra,"地图标记和换装")
	g.handle_key(KEY_Z)
	expect(g.zoom,"望远镜")
	g.handle_key(KEY_Z)
	g.handle_key(KEY_V)
	g.handle_key(KEY_R)
	expect(g.rested and TimeManager.hour>21.,"营火休息推进夜晚")
	g.handle_key(KEY_5)
	await frames(4)
	await shot("night")
	g.handle_key(KEY_5)
	TimeManager.hour=11.
	g.yaw=PI
	g.handle_key(KEY_B)
	await frames(2)
	await shot("build")
	print("PLACEMENT ",g.housing.candidate," ",g.housing.reason)
	g.housing.place()
	expect(g.housing.pieces.size()==1 and g.count("木料")==6,"整屋搭建及扣料")
	g.housing.toggle(false)
	for i in range(1,g.housing.recipes.size()):
		var n=g.housing.make(g.housing.recipes.keys()[i],true)
		expect(n.get_child_count()>0,"模块 "+g.housing.recipes.keys()[i])
		n.free()
	g.hero.position=g.fleet.cars[0].position+Vector3.LEFT*1.95
	g.handle_key(KEY_X)
	await frames(2)
	await shot("car")
	g.fleet.change(1)
	expect(g.count("轮胎")==1 and not g.fleet.can_run(g.fleet.selected),"缺轮阻止启动")
	g.fleet.change(1)
	g.handle_key(KEY_X)
	g.handle_key(KEY_F)
	expect(g.fleet.driving!=null,"装回轮胎、上车")
	var start:Vector3=g.hero.position
	if g.fleet.driving:
		g.fleet.driving.speed=12.
		await frames(19)
		await shot("drive")
		expect(g.hero.position.distance_to(start)>1.,"车辆移动")
		g.fleet.driving.speed=0.
		g.handle_key(KEY_F)
		expect(not g.fleet.driving,"安全下车")
	g.fleet.leave(true)
	g.hero.position=g.fleet.cars[4].position+Vector3.LEFT*1.92
	g.fleet.charge()
	expect(g.fleet.cars[4].fuel==100.,"充电站补电")
	g.hero.position=g.settlements.point("hospital").p+Vector3.FORWARD*2.
	g.yaw=PI
	g.pitch=.06
	g.hero.velocity=Vector3.ZERO
	g.handle_key(KEY_E)
	g.use("防化服")
	await frames(7)
	g.hero.position=g.settlements.point("hospital").p+Vector3(-2,0,-12)
	g.yaw=PI+.26
	g.pitch=.17
	g.linger=0.
	await frames(3)
	await shot("town")
	g.hero.position=g.land.get_node("hospital").position+Vector3(.25,.1,-2.9)
	g.yaw=PI+.67
	g.pitch=-.12
	g.light=2
	await frames(4)
	await shot("ward")
	g.light=0
	expect(g.count("血包")==1 and g.outfit=="hazmat","医院物资及防护服")
	g.nearby=g.settlements.point("relay")
	g.hero.position=g.nearby.p
	g.survive(3.,false)
	var safe:float=g.rad
	g.outfit="field"
	g.rad=0.
	g.survive(3.,false)
	expect(g.rad>safe and safe>0.,"辐射累积与防护减免")
	g.use("抗辐射药")
	g.blood=48.
	g.use("血包")
	g.bleeding=true
	g.use("绷带")
	expect(g.rad==0 and g.blood>80 and not g.bleeding,"药品、血包与止血")
	g.hero.position=g.land.camp_pos(0)+Vector3.UP*.11
	g.hero.velocity=Vector3.ZERO
	g.save_run()
	g.save_run()
	g.hero.health=8.
	g.origin=6
	g.pack.clear()
	g.housing.reset([])
	g.load_run()
	expect(g.origin==0 and g.hero.health>8. and g.pack.size()>1 and g.housing.pieces.size()==1 and g.taken.has("hospital"),"重复保存及物资、建造、地点读回")
	await frames(2)
	for i in range(1,9):
		g.hero.position=g.land.camp_pos(i)+Vector3.UP*.1
		g.hero.velocity=Vector3.ZERO
		await frames(9)
		expect(g.hero.is_on_floor(),"出生点落地 "+str(i+1))
	g.advance_clock(24.)
	expect(g.settlements.crates["camp0"].visible,"物资跨日刷新")
	expect(AudioKit.missing.is_empty(),"声音资源完整")
	g.begin(1)
	await frames(14)
	var initial:Vector3=g.hero.position
	for i in 12:
		g.walk(1./60.,Vector2.RIGHT,true)
		await frames(1)
	expect(g.hero.position.x>initial.x+.7 and g.breath<100.,"步行冲刺与耐力")
	g.clear_foes()
	g.spawn_foe("walker",g.hero.position+Vector3.FORWARD*1.2,"check_target")
	await frames(4)
	expect(g.hero.health<100.,"感染者近身伤害")
	g.repel()
	expect(g.foes[0].health<100.,"近身击退")
	g.clear_foes()
	var gear:="消防员套装"
	g.add(gear)
	g.use(gear)
	g.hero.health=100.
	g.fire_dist=.45
	g.survive(.5,false)
	expect(absf(g.hero.health-96.4)<.1,"消防员套装火焰减伤")
	for site in g.db.sites:
		var poi:Dictionary=g.settlements.point(site.id)
		g.hero.position=poi.p+Vector3.FORWARD*1.9
		g.search()
		expect(g.taken.has(site.id),"地点物资 "+site.name)
	for vehicle in g.fleet.cars:
		var valid:=true
		for i in g.db.cars[vehicle.kind].parts.size():
			var part:String="battery" if vehicle.kind=="ev" and i==12 else g.fleet.NODES[i]
			if not vehicle.avatar.has_node(part):valid=false
		expect(valid,"部件节点 "+vehicle.kind)
	g.hero.health=0.
	await frames(3)
	expect(g.mode=="dead","死亡状态")
	g.begin()
	expect(g.mode=="play" and g.hero.health==100. and g.housing.pieces.is_empty(),"随机重开")
	var summary:="NORTH CHECKS %d/%d  "%[steps-failures.size(),steps]+str(failures)
	print(summary)
	report.append(summary)
	var file:=FileAccess.open("user://north_report.txt",FileAccess.WRITE)
	file.store_string("\n".join(report))
	file.close()
	g.switch("pause")
	g.atmo.set_process(false)
	AudioKit.set_process(false)
	for child in AudioKit.get_children():
		if child.has_method("stop"):child.stop()
	# The headless fixed tick test can finish before the audio mixer sees a stop.
	if not graphics:OS.delay_msec(160)
	await frames(4)
	g.get_tree().quit(0 if failures.is_empty() else 1)
