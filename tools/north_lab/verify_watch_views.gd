extends "res://verify_watch.gd"

# These are stills of regular patrols in the world. Do not move a guard
# for a better angle. A daytime and an evening frame share the same lens.
func frame(key,eye,look,fov=64.):
	g.cam.fov=fov
	g.cam.look_at_from_position(P.ORIGIN+eye,P.ORIGIN+look)
	g.kit.weather(true)
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	var path=proof.path_join("watch_"+key+".jpg")
	t.check(img.save_jpg(path,.96)==OK,"stored "+key)

func visit(p,night=false):
	await arrive(p)
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	var shift=g.zone.shift
	shift.set_day(10);shift.set_time(1308. if night else 796.)
	shift.set_weather(g,1,true)
	for i in 24:
		e.near_outposts()
		if i<8:
			g.region.tick(g,.2)
			shift.tick(g,.19)
	g.zone.paint_sky();g.region.weather(g)
	for n in 98:
		for id in e.outposts:
			var z=e.outposts[id]
			if z.hp>0:z.tick(D)
		if n%12==0:await physics_frame

func run():
	if DisplayServer.get_name()=="headless" or not proof or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE WITH GRAPHICS AND PROOF DIRECTORY REQUIRED");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g
	await t.wait_frames(3)
	await t.wait_frames(5)
	g.set_physics_process(false)
	t.check(e.active and g.identity.locked and not g.field_test,"ordinary life")
	await visit(where(79.,-2.1))
	await frame("walk",Vector3(82.02,1.63,-10.75),Vector3(62.1,1.46,-13.86))
	await frame("corner",Vector3(54.,1.60,-6.46),Vector3(68.3,1.59,-12.21),60.)
	await frame("queue",Vector3(64.2,1.65,-14.68),Vector3(68.27,1.31,-16.49),52.)
	await frame("coffee",Vector3(76.4,1.61,-22.49),Vector3(78.93,1.2,-24.42),62.)
	await visit(where(-60.,4.1))
	await frame("west",Vector3(-41.7,1.63,9.06),Vector3(-57.03,1.4,16.103))
	await frame("police",Vector3(-50.1,1.64,25.51),Vector3(-47.11,1.21,28.38),53.)
	await visit(where(357.,-1.5))
	await frame("emergency",Vector3(374.66,1.715,-5.43),Vector3(358.1,1.38,-19.05),64.)
	await frame("intake",Vector3(364.53,1.584,-26.87),Vector3(364.42,1.395,-37.87),67.)
	await frame("theatre",Vector3(364.8,1.6,-37.6),Vector3(363.28,1.22,-44.7),56.)
	await visit(where(424.,-21.))
	await frame("bay",Vector3(426.17,1.63,-36.18),Vector3(421.94,1.29,-37.55))
	await visit(where(85.,-2.1),true)
	await frame("evening",Vector3(82.02,1.63,-10.75),Vector3(62.1,1.46,-13.86))
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
