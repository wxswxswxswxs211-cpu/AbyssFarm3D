extends "res://verify_hand_room.gd"
var zoo
var air
const U=Vector3.UP

func start(flag,prefix):
	if not OS.get_cmdline_user_args().has("--"+flag) or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	filter=prefix+"_"
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(6)
	await t.wait_frames(4)
	g.set_physics_process(false);g.first=true
	g.hand_view.hide()
	g.pawn.hide()
	zoo=g.region.fauna
	air=g.zone.shift
	await t.wait_frames(3)

func show_at(label,eye,target,fov=46.):
	if not photos:return
	g.cam.fov=fov
	g.cam.near=.016
	g.cam.look_at_from_position(eye,target)
	g.hand_view.hide();g.pawn.hide()
	await process_frame;await process_frame
	await picture(label)

func calendar(day,mins):
	air.set_day(day)
	air.set_time(mins);g.zone.paint_sky()
	g.kit.raining=false
	g.terrain.tick(g)
	g.region.weather(g)
	await process_frame

func warp(pos):
	g.pawn.position=pos;g.cam.position=pos+U*1.6
	g.region.ensure(g)
	await t.wait_frames(4)
	zoo.tick(g,.016)

func end():
	g.zone.stop_sounds(g)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
