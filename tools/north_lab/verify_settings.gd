extends "res://verify_demo_menu.gd"
const Pref=preload("res://north_options.gd")

func motion(pt):
	var e=InputEventMouseMotion.new()
	e.position=pt
	root.push_input(e,true)

func slide(pt,finish):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=pt
	root.push_input(e,true)
	motion(finish)
	e.pressed=false
	e.position=finish
	root.push_input(e,true)

func trip():
	directory=OS.get_environment("NORTH_QA_PROOF")
	if directory.is_empty() or Route.has_progress() or FileAccess.file_exists(Pref.PATH) or FileAccess.file_exists(Pref.PATH+".previous"):
		quit(2);return
	photos=DisplayServer.get_name()!="headless"
	Engine.set_meta(Route.KEY,0)
	change_scene_to_file(Route.MENU)
	await wait(6)
	var m=current_scene
	var page=m.settings
	await capture("metal_start")
	var initial=m.choice
	click(m.OPTIONS.get_center())
	expect(page.visible and m.choice==initial,"open settings from main menu")
	var buses=AudioServer.bus_count
	var master=AudioServer.get_bus_volume_db(0)
	key(KEY_LEFT)
	expect(page.pending.master==95 and AudioServer.get_bus_volume_db(0)<master,"volume preview")
	var tap=page.row(2).get_center()
	slide(Vector2(611,tap.y),Vector2(736,tap.y))
	expect(page.pending.air==50 and page.pending.music==Pref.factory().music and page.drag==-1,"drag changes only ambience")
	await capture("metal_sound")
	key(KEY_ESCAPE)
	expect(not page.visible and is_equal_approx(AudioServer.get_bus_volume_db(0),master) and not FileAccess.file_exists(Pref.PATH),"cancel returns all original gains without writing")
	key(KEY_F8)
	expect(page.visible and page.pending.master==100,"keyboard settings")
	slide(Vector2(608,page.row(1).get_center().y),Vector2(736,page.row(1).get_center().y))
	expect(page.pending.music==50 and page.pending.air==100,"music has its own gain")
	click(Vector2(590,page.row(5).get_center().y))
	expect(page.pending.report==0 and AudioServer.is_bus_mute(Pref.channel(Pref.AUDIO.report)),"mute firearms only")
	key(KEY_Q)
	expect(page.visible and page.tab==2,"cycle backwards")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	expect(page.pending.mouse==105 and page.pending.invert==1,"independent control options")
	await capture("metal_controls")
	click(page.tab_box(1).get_center())
	click(Vector2(1053,page.row(4).get_center().y))
	click(page.row(5).get_center())
	expect(page.pending.fov==72 and page.pending.reticle==0,"precise field and reticle")
	await capture("metal_display")
	click(page.APPLY.get_center())
	expect(not page.visible and m.choice==0 and m.loading==false,"apply never enters a route")
	expect(FileAccess.file_exists(Pref.PATH) and Pref.load_profile()==page.pending,"profile round trip")
	Engine.remove_meta(Pref.CACHE)
	var g=await open(7)
	expect(g!=null and g.pref.fov==72 and g.pref.mouse==105 and not g.ui.dot.visible,"new scene uses saved options")
	expect(is_equal_approx(g.mouse_turn(10),.02415) and is_equal_approx(g.mouse_turn(10,true),-.02415),"both view axes")
	expect(g.pref.music==50 and is_equal_approx(AudioServer.get_bus_volume_db(Pref.channel(Pref.AUDIO.music)),linear_to_db(.5)),"saved gain survives route loading")
	expect(g.zone.score.stream is AudioStreamPlaylist and g.zone.score.playing,"game uses automatic playlist")
	expect(g.guns.sound.bus==Pref.AUDIO.report and g.zone.wind.bus==Pref.AUDIO.air and g.zone.score.bus==Pref.AUDIO.music,"active sources routed to independent channels")
	await capture("metal_hud")
	key(KEY_TAB)
	await capture("metal_bag")
	key(KEY_TAB)
	var before=JSON.stringify(g.guns.ammo)
	key(KEY_ESCAPE)
	await wait(4)
	expect(g.frozen and g.ui.pause.visible,"pause")
	await capture("metal_pause")
	var index=g.ui.pause_codes.find(KEY_F8)
	expect(index>=0,"settings command in pause")
	click(g.ui.pause_keys[index].get_global_rect().get_center())
	page=g.ui.settings
	expect(page.visible and g.frozen,"open settings while paused")
	click(page.RESTORE.get_center())
	expect(page.pending.report==100 and page.pending.mouse==105,"only active page restored")
	key(KEY_E)
	click(Vector2(1056,page.row(3).get_center().y))
	expect(page.pending.brightness==105 and is_equal_approx(g.zone.env.adjustment_brightness,1.05),"brightness preview")
	key(KEY_F10);key(KEY_F9);key(KEY_F5)
	expect(g.frozen and page.visible and current_scene==g and not Route.has_progress(),"no save or menu shortcuts through settings")
	key(KEY_ESCAPE)
	expect(g.frozen and not page.visible and g.pref.report==0 and is_equal_approx(g.zone.env.adjustment_brightness,1.),"cancel goes back to pause")
	key(KEY_F8)
	for i in 3:
		click(page.tab_box(i).get_center())
		click(page.RESTORE.get_center())
	key(KEY_ENTER)
	expect(g.frozen and g.pref==Pref.factory() and Pref.load_profile()==Pref.factory(),"apply defaults while paused")
	click(g.ui.pause_keys[0].get_global_rect().get_center())
	await wait(3)
	expect(not g.frozen and not g.lock and JSON.stringify(g.guns.ammo)==before and g.ui.dot.visible,"resume consumes click and restores reticle")
	key(KEY_ESCAPE)
	key(KEY_F10)
	await wait(7)
	expect(current_scene.scene_file_path==Route.MENU and AudioServer.bus_count==buses and not Route.has_progress(),"no duplicated buses, no world save")
	var data=Pref.factory()
	data.mouse=145
	expect(Pref.save(data) and Pref.load_profile().mouse==145,"repeated writes and backup")
	var file=FileAccess.open(Pref.PATH,FileAccess.WRITE)
	file.store_string("{");file.close()
	expect(Pref.load_profile()==Pref.factory() and FileAccess.get_file_as_string(Pref.PATH)=="{","invalid file read falls back without mutation")
	for bad in [true,"24",null,-1,202,126.4,{},[]]:
		expect(Pref.validate({"version":1,"options":{"mouse":bad}}).is_empty(),"reject malformed profile "+str(bad))
	print("RESULT ",passes," checks, ",failed," failures")
	quit(1 if failed else 0)
