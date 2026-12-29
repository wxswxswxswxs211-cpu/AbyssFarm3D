extends "res://verify_frontage.gd"
# Exterior, window, interior and flow comparisons share a world-space lens.
func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--quay"):quit(1);return
	var before=OS.get_cmdline_user_args().has("--before")
	prefix="old_" if before else "new_"
	change_scene_to_file("res://review.tscn")
	for j in 13:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	var shop=port.arcade
	var base=shop.ENTRY
	g.pawn.position=base+Vector3(.32,.03,-3.6)
	g.region.ensure(g)
	await t.wait_frames(2)
	shop.opened=true;shop.angle=shop.OPEN;shop.pose()
	for night in [false,true]:
		var key="pm_" if night else "am_"
		sun(night)
		port.road.get_node("HarborEast/Clothiers").update_weather()
		await frame(base,Vector3(2.804,1.6,-6.81),Vector3(.12,2.1,.224),key+"shop",67.)
		await frame(base,Vector3(-3.967,1.662,20.421),Vector3(1.886,1.749,17.069),key+"dock",66.)
		await frame(base,Vector3(.637,1.594,2.616),Vector3(1.161,1.413,9.819),key+"floor",70.)
		await frame(base,Vector3(2.484,1.6,5.401),Vector3(.715,1.345,10.719),key+"lane",70.)
		if not night:
			await frame(base,Vector3(.602,1.63,2.205),Vector3(-4.872,1.476,4.149),"desk",71.)
			await frame(base,Vector3(3.066,1.594,5.241),Vector3(4.718,1.56,9.041),"fitting",76.)
			await frame(base,Vector3(1.334,1.56,7.482),Vector3(-5.314,1.172,8.67),"rack",71.)
		if before:continue
		await frame(base,Vector3(1.017,1.546,10.306),Vector3(.903,1.246,16.569),key+"newdock",70.)
		await frame(base,Vector3(.991,1.537,12.483),Vector3(-3.547,1.315,14.312),key+"table",70.)
		await frame(base,Vector3(3.794,1.541,14.179),Vector3(5.387,1.323,11.618),key+"boots",68.)
	if not before:
		shop.receiving=true;shop.rear_angle=shop.OPEN;shop.pose()
		await frame(base,Vector3(-.496,1.619,19.314),Vector3(1.085,1.416,12.985),"towards",66.)
		await frame(base,Vector3(.093,1.684,12.807),Vector3(1.382,1.462,18.567),"outside",67.)
		sun(false)
		port.road.get_node("HarborEast/Clothiers").update_weather()
		await frame(base,Vector3(.892,1.625,16.722),Vector3(1.013,1.457,8.339),"back",71.)
		await frame(base,Vector3(-2.944,1.57,11.983),Vector3(-3.776,1.126,13.361),"tools",67.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
