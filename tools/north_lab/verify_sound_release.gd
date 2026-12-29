extends "res://verify_quay.gd"
# Isolated --quay. Exercise queued 3D audio and an active voice in the
# same frame as a real exit. --pause-exit uses the Q path instead.
func silent(root_node):
	var attached=[]
	for kind in ["AudioStreamPlayer","AudioStreamPlayer3D"]:
		for voice in root_node.find_children("*",kind,true,false):
			if voice.playing or voice.stream or voice.has_stream_playback():
				attached.append(str(voice.get_path()))
	if attached:print("PENDING ",attached)
	return attached.is_empty()

func trip():
	var flags=OS.get_cmdline_user_args()
	if "--quay" not in flags or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	var freight=g.region.port.freight
	var outside=AudioStreamPlayer.new()
	root.add_child(outside)
	outside.stream=g.zone.audio["Wood4.ogg"]
	freight.knock(g,g.pawn.position,4.,.87)
	g.zone.steps.contact("Wood","stride/sprint",0,.25,0.)
	g.life.sound("can_a")
	g.life.crackle.play()
	t.check(freight.sound.stream==g.zone.audio["Wood2.ogg"] and freight.sound.playing,"latch playback queued")
	t.check(g.zone.steps.voices.ground[g.zone.steps.cursor].playing and g.life.bite.playing,"live sprint and eating channels")
	await t.wait_frames(2)
	t.check(freight.sound.has_stream_playback(),"latch reached spatial player")
	g.zone.stop_sounds()
	t.check(silent(g.zone),"district releases latch, wind, score and layered footsteps")
	t.check(g.life.bite.stream!=null and g.life.crackle.stream!=null,"district cleanup preserves sibling streams")
	freight.knock(g,g.pawn.position,38.,.68)
	t.check(freight.sound.stream==outside.stream and freight.sound.playing,"fracture requested on final tick")
	g.set_physics_process(true)
	var paused_exit="--pause-exit" in flags
	if paused_exit:g.pause_action(KEY_Q)
	else:g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	t.check(not g.is_physics_processing(),"no physics restart after exit request")
	t.check(silent(g),"immediate scene release on "+("menu quit" if paused_exit else "window close"))
	t.check(outside.stream!=null,"unrelated audio outside the game survives")
	g.silence_for_exit()
	t.check(silent(g),"repeated shutdown safe")
	outside.free()
	if not paused_exit:
		await t.wait_frames(4)
		t.check(silent(g),"no queued voice resumes on next physics frames")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)
