extends "res://verify_demo_menu.gd"

func trip():
	var args=OS.get_cmdline_user_args()
	directory=OS.get_environment("NORTH_QA_PROOF")
	if not "--range-entry" in args or directory=="" or Route.has_progress() or FileAccess.file_exists("user://street_01.json"):quit(2);return
	photos=DisplayServer.get_name()!="headless"
	var direct=args.has("--open-gallery")
	if not direct:Engine.set_meta(Route.KEY,Route.SURVIVAL)
	change_scene_to_file(Route.MENU)
	if direct:
		for tick in 12:
			if get_first_node_in_group(Route.LOADER):break
			await process_frame
		expect(Engine.has_meta(Route.KEY),"direct entry registers just once")
	else:
		await wait(6)
		var menu=current_scene
		expect(menu.hit(menu.GALLERY.get_center())==-5,"entry available beside old routes")
		await capture("range")
		if photos:click(menu.GALLERY.get_center())
		else:key(KEY_F6)
	var progress=get_first_node_in_group(Route.LOADER)
	if not progress:quit(2);return
	expect(progress.gallery,"loading independent room")
	await wait(2)
	key(KEY_ESCAPE)
	var end=Time.get_ticks_msec()+70000
	while get_first_node_in_group(Route.LOADER) and Time.get_ticks_msec()<end:await process_frame
	await wait(6)
	var g=current_scene
	expect(g and g.scene_file_path=="res://range_room.tscn","loaded actual gallery")
	if failed:quit(1);return
	expect(g.gallery.ready and not g.frozen and g.field_test and g.demo_route>=0,"live input isolated")
	key(KEY_TAB);await wait(2)
	expect(g.frozen and g.gallery.panel.page=="list","Tab opens catalogue")
	click(g.gallery.panel.box(32).get_center())
	await wait(3)
	expect(not g.frozen and g.gallery.current==32 and not g.guns.trigger_held,"first-person inventory close without discharge")
	key(KEY_F5);key(KEY_ESCAPE);await wait(2)
	expect(g.frozen and not FileAccess.file_exists(Route.AUTO),"practice leaves no survival data")
	if photos:click(g.gallery.panel.EXIT.get_center())
	else:key(KEY_F10)
	await wait(10)
	expect(current_scene.scene_file_path==Route.MENU and not Route.has_progress(),"leaves to a clean menu")
	print("RESULT ",passes," checks, ",failed," failures")
	quit(1 if failed else 0)
