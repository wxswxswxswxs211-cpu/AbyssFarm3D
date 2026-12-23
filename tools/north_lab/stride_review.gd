extends RefCounted

func photo(g,name):
	for i in 3:await g.get_tree().process_frame
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://proof/p3e_"+name+".jpg"),.96)

func run(g):
	g.field_test=true
	preload("res://field_test.gd").start(g)
	g.pawn.position=g.START;g.first=false;g.note_time=0.
	g.camera_tick(1.);g.ui.status()
	await photo(g,"shoulder")
	g.street.stow()
	for clip in ["sprint","walk","jog","low","crouch","prone","crawl","air","land"]:
		g.play.posture(1 if clip in ["low","crouch"] else 2 if clip in ["prone","crawl"] else 0,true)
		var name="stride/"+clip
		g.anim.play(name,0.);g.anim.advance(0.);g.anim.pause()
		g.camera_tick(.4)
		for i in (8 if clip=="sprint" else 2):
			g.anim.seek(g.anim.current_animation_length*(i/8. if clip=="sprint" else .45 if i else 0.),true)
			var a=g.pawn.position+Vector3.UP*(.93 if g.play.stance==0 else .71 if g.play.stance==1 else .32)
			g.cam.look_at_from_position(a+Vector3(1.92,.17,-.83 if i%2==0 else .06),a)
			await photo(g,clip+str(i))
		g.camera_tick(.4)
		await photo(g,clip+"back")
	g.play.posture(0,true)
	g.street.select("sling1");g.guns.stop()
	g.anim.play("stride/sprint",0.);g.anim.seek(.27,true);g.anim.pause()
	g.anim.play("stride/sprint");g.gait.carry_motion(g,.22);g.anim.pause()
	g.camera_tick(1.)
	await photo(g,"armed")
	var a=g.pawn.position+Vector3.UP*.95
	g.cam.look_at_from_position(a+Vector3(1.88,.24,-1.),a)
	await photo(g,"armedside")
	g.first=true;g.camera_tick(.2)
	await photo(g,"runsight")
	g.first=false;g.gait.carry=0.;g.gait.sway=Vector3.ZERO
	g.play.posture(2,true)
	g.anim.play("stride/prone",0.);g.anim.advance(0.);g.anim.pause()
	g.camera_tick(.4)
	g.cam.look_at_from_position(g.pawn.position+Vector3(1.85,.44,-.92),g.pawn.position+Vector3.UP*.34)
	await photo(g,"armedprone")
	g.slots.paper="p3"
	g.play.map_toggle()
	await photo(g,"street")
	g.ui.atlas.page_input(KEY_PAGEDOWN)
	await photo(g,"region")
	g.ui.atlas.page_input(KEY_RIGHT)
	await photo(g,"route")
	g.play.map_toggle()
	g.get_tree().quit()
