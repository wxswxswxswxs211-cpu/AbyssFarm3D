extends SceneTree
# Run only against a fresh, disposable user profile.
const Route=preload("res://demo_routes.gd")
var passes=0
var failed=0
var photos=false
var directory=""
func _initialize():call_deferred("trip")
func expect(ok,label):
	passes+=1
	if not ok:failed+=1
	print("PASS  " if ok else "FAIL  ",label)
func wait(n):
	for i in n:await process_frame
func key(k):
	for pressed in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k;e.pressed=pressed
		root.push_input(e,true)
func click(pt):
	var e=InputEventMouseMotion.new();e.position=pt
	root.push_input(e,true)
	for pressed in [true,false]:
		var p=InputEventMouseButton.new()
		p.position=pt;p.button_index=MOUSE_BUTTON_LEFT;p.pressed=pressed
		root.push_input(p,true)
func capture(tag):
	if not photos:return
	await wait(3)
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	expect(im.save_jpg(directory+"/route_"+tag+".jpg",.96)==OK,"image "+tag)
func open(i):
	var menu=current_scene
	key(KEY_0 if i==9 else (KEY_1+i))
	await wait(1)
	expect(menu.choice==i and menu.photos.has(i),"route %d artwork"%i)
	var tag="new" if i==Route.SURVIVAL and not menu.has_save else "%02d"%i
	await capture(tag+"_menu")
	if i%3==1:click(menu.row(i).get_center())
	elif i%3==2:click(menu.ACTION.get_center())
	else:key(KEY_ENTER)
	var progress=get_first_node_in_group(Route.LOADER)
	expect(progress!=null and progress.select==i,"loading shield "+str(i))
	if i==0 and photos:await capture("00_loading")
	key(KEY_ESCAPE)
	var end=Time.get_ticks_msec()+180000
	var last_stage=false
	while get_first_node_in_group(Route.LOADER)!=null and Time.get_ticks_msec()<end:
		if progress.step==progress.STEPS.size()-1 and not last_stage:
			last_stage=true
			key(KEY_ENTER)
			key(KEY_ESCAPE)
		await process_frame
	expect(last_stage and not get_first_node_in_group(Route.LOADER),"all loading stages exited "+str(i))
	await wait(5)
	var g=current_scene
	if g==null or g.scene_file_path!=Route.GAME:
		expect(false,"loaded game for route "+str(i))
		quit(1);return
	expect(g.demo_route==i and g.flags==PackedStringArray(Route.FLAGS[i]),"flags "+str(i))
	expect(g.field_test==(i!=Route.SURVIVAL),"session type "+str(i))
	for j in 14:await physics_frame
	expect(g.ui.pause_codes.has(KEY_F10) and g.ui.pause_codes.has(KEY_F5)==(i==Route.SURVIVAL),"pause commands "+str(i))
	print("SPAWN ",i," ",g.pawn.position," yaw ",g.yaw," feet ",g.pawn.is_on_floor()," seat ",g.motor.seat," hud ",g.ui.hud.visible)
	if i!=Route.SURVIVAL:
		expect(g.identity.locked and g.portrait_stage==null and g.ui.hud.visible,"player ready "+str(i))
		expect(g.motor.seat>=0 or g.pawn.is_on_floor(),"grounded or seated "+str(i))
	await capture(tag+"_game")
	return g
func leave(g,i):
	key(KEY_ESCAPE)
	await wait(3)
	expect(g.frozen and g.ui.pause.visible,"pause "+str(i))
	if i in [0,9]:await capture("%02d_pause"%i)
	if i==0:
		key(KEY_F8);await wait(2)
		expect(g.ui.settings.visible and g.frozen,"pause to options")
		key(KEY_ESCAPE);await wait(2)
		expect(g.frozen and not g.ui.settings.visible,"options to pause")
	if i in [7,9]:
		var ammo=JSON.stringify(g.guns.ammo)
		click(g.ui.pause_keys[0].get_global_rect().get_center())
		expect(not g.frozen and g.lock=="" and g.guns.mode!="fire" and JSON.stringify(g.guns.ammo)==ammo,"resume click cannot punch or shoot "+str(i))
		key(KEY_ESCAPE);await wait(2)
	if i%2==0:
		var j=g.ui.pause_codes.find(KEY_F10)
		click(g.ui.pause_keys[j].get_global_rect().get_center())
	else:key(KEY_F10)
	await wait(6)
	expect(current_scene and current_scene.scene_file_path==Route.MENU and current_scene.choice==i,"return "+str(i))
	if current_scene==null or current_scene.scene_file_path!=Route.MENU:
		quit(1);return
	expect(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"uncaptured cursor "+str(i))
func visit(i):
	var g=await open(i)
	if not g:return
	var port=g.region.port
	match i:
		0:
			expect(port.arcade.door and g.pawn.position.distance_to(port.arcade.ENTRY)<5. and not port.arcade.opened,"outside 55")
			expect(port.freight.at.distance_to(port.arcade.ENTRY+Vector3(.95,.034,18.45))<.02 and not port.freight.carrying,"single crate in yard")
			g.pawn.position=port.arcade.ENTRY+Vector3(.124,.04,-1.887)
			for j in 3:await physics_frame
			var aim=g.eye().direction_to(port.arcade.door.to_global(Vector3(1.437,1.142,0.)))
			g.yaw=atan2(-aim.x,-aim.z);g.pawn.rotation.y=g.yaw;g.pitch=asin(aim.y)
			g.camera_tick(.24)
			expect(g.focused()==port.arcade.KEYS[0],"aim at street latch")
			key(KEY_F);g.timeline(1.05);port.arcade.tick(g,1.)
			expect(port.arcade.opened and port.arcade.angle>1.3,"open street door with F")
		1:
			expect(g.pawn.position.distance_to(port.MAP.ORIGIN+Vector3(78.45,0.,-21.))<6.2 and port.market.doors.size()==5,"beside the cafe")
			key(KEY_F6);expect(g.encounter.active,"street patrol on")
			key(KEY_F6);expect(not g.encounter.active,"street patrol off")
		2:expect(g.region.stop==14 and port.leaves.size()>=6,"hospital entrance")
		3:expect(g.motor_test and g.pawn.position.distance_to(g.region.landmarks[11].position)<5. and not g.motor.ready_to_move(),"forecourt shop with repair car")
		4:expect(g.pawn.position.distance_to(preload("res://housing_block.gd").ENTRY)<5. and g.life.enclosed(),"inside no. 14")
		5:
			expect(g.motor.seat==0 and g.motor.ready_to_move(),"operational wagon")
			key(KEY_TAB);await wait(3)
			expect(g.inspection and g.ui.bag.visible,"cabin tab")
			key(KEY_TAB)
		6:expect(g.active=="glass" and g.loads.glass and g.opened.can_a,"drinking and sprint supplies")
		7:
			expect(g.encounter.practice and g.quick==["sling1","double12","axe","knife","pistol"],"arsenal and live practice")
			key(KEY_F6);expect(g.encounter.course==1,"next target")
			key(KEY_6)
			expect(g.encounter.long_range and g.quick.slice(0,3)==["eagle","awm","barrett"] and g.active=="eagle","new firearm set")
			await wait(7)
			await capture("07_arsenal")
			key(KEY_6);expect(not g.encounter.long_range and g.quick[0]=="sling1","back to standard kit")
		8:
			expect(g.coast_test and g.region.stop==0,"coastal route")
			key(KEY_F4);expect(g.region.stop==1,"shipyard")
			key(KEY_F1);key(KEY_F2);key(KEY_F3)
			expect(g.region.stop==1 and g.season_test,"time controls")
			for stop in 4:
				key(KEY_F7)
				await wait(6)
				expect(g.region.nature.index==stop and not g.frozen,"coast fauna "+str(stop))
			await capture("08_den")
			for n in range(25,28):
				key(KEY_F6);await wait(9)
				expect(g.region.airport.root and g.region.stop==n and g.pawn.is_on_floor(),"airport stop "+str(n))
				var label=g.ui.msg
				expect(label.get_line_count()==2 and label.size.x<=815. and label.position.x>=272. and label.get_rect().end.y<g.ui.help.position.y,"two lines clear of survival indicators and tips "+str(n))
				await capture("08_landing_"+str(n))
	key(KEY_F5)
	expect(not FileAccess.file_exists(Route.AUTO) and not FileAccess.file_exists(g.path_save()),"no save in practice "+str(i))
	await leave(g,i)
func story():
	var i=Route.SURVIVAL
	var g=await open(i)
	expect(g.identity.locked and g.identity.fitted and g.portrait_stage==null and g.ui.hud.visible and FileAccess.file_exists(Route.AUTO) and g.lock=="","random life is ready without a selector or a stray punch")
	var same=g.identity.style.duplicate()
	expect(g.female==(same.id==1) and same.life==0 and g.identity.standard(same)==same,"automatic assignment")
	key(KEY_F5);await wait(3)
	var file=g.path_save()
	expect(FileAccess.file_exists(file),"manual save")
	var data=FileAccess.get_file_as_string(file)
	await leave(g,i)
	expect(current_scene.has_save,"continue option")
	g=await open(i)
	expect(g.identity.locked and g.portrait_stage==null and not g.field_test and same==g.identity.style,"continue survivor after visiting menu")
	key(KEY_F9);await wait(3)
	expect(FileAccess.get_file_as_string(file)==data,"manual save not modified on read")
	await leave(g,i)
	var auto_data=FileAccess.get_file_as_string(Route.AUTO)
	g=await open(0)
	key(KEY_F9);key(KEY_F5)
	await leave(g,0)
	expect(FileAccess.get_file_as_string(file)==data and FileAccess.get_file_as_string(Route.AUTO)==auto_data,"preview cannot load or change survival files")
	# Simulate a torn autosave, then a disk that will not accept a new file.
	expect(FileAccess.file_exists(Route.AUTO+".previous"),"previous complete save retained")
	var bad=FileAccess.open(Route.AUTO,FileAccess.WRITE)
	bad.store_string("{}");bad.close()
	g=await open(i)
	expect(g.demo_recovered and g.identity.locked and same==g.identity.style and g.portrait_stage==null,"automatic recovery from previous save")
	expect(FileAccess.get_file_as_string(Route.AUTO)=="{}","recovery does not write the primary")
	var dir=DirAccess.open("user://")
	var pending="tishina_auto.json.pending"
	if dir.make_dir(pending)==OK:
		key(KEY_ESCAPE);await wait(2)
		key(KEY_F10);await wait(3)
		expect(current_scene==g and g.frozen and not g.leaving and g.note.contains("保存失败"),"blocked write stays paused")
		expect(FileAccess.get_file_as_string(Route.AUTO)=="{}" and FileAccess.get_file_as_string(file)==data,"blocked save preserves files")
		expect(dir.remove(pending)==OK,"remove empty test directory")
		key(KEY_ESCAPE);await wait(2)
	else:expect(false,"simulate read-only output")
	await leave(g,i)
	expect(FileAccess.get_file_as_string(Route.AUTO+".damaged")=="{}" and FileAccess.get_file_as_string(file)==data,"retain damaged original and independent manual save")
	expect(FileAccess.get_file_as_string(Route.AUTO).length()>100 and not FileAccess.file_exists(Route.AUTO+".pending"),"recovered save complete")
func trip():
	directory=OS.get_environment("NORTH_QA_PROOF")
	if directory=="" or Route.has_progress() or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(Route.AUTO+".pending") or FileAccess.file_exists(Route.AUTO+".damaged"):quit(2);return
	photos=DisplayServer.get_name()!="headless"
	Engine.set_meta(Route.KEY,0)
	change_scene_to_file(Route.MENU)
	await wait(6)
	var menu=current_scene
	expect(menu.choice==0 and not menu.has_save,"fresh menu")
	key(KEY_F8);await wait(3)
	expect(menu.settings.visible and menu.settings.tab==0,"title opens sound panel")
	await capture("settings")
	key(KEY_E);expect(menu.settings.tab==1,"image page")
	key(KEY_E);expect(menu.settings.tab==2,"control page")
	key(KEY_ESCAPE);await wait(2)
	expect(not menu.settings.visible and current_scene==menu,"options close without leaving menu")
	key(KEY_UP);expect(menu.choice==9,"previous wraps")
	key(KEY_DOWN);expect(menu.choice==0,"next wraps")
	var args=OS.get_cmdline_user_args()
	if not "--story-only" in args:
		for i in 9:
			await visit(i)
			if failed>4:break
	if not "--trips-only" in args and not failed:await story()
	print("RESULT ",passes," checks, ",failed," failures")
	quit(1 if failed else 0)
