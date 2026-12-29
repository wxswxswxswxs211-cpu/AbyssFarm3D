extends "res://verify_lightwalk.gd"
func trip():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--ward"):quit(1);return
	prefix="plain_" if flags.has("--before") else "lit_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	var p=Vector3.ZERO
	await walk_to(p)
	await frame(p,Vector3(.37,1.61,-1.688),Vector3(-2.42,1.38,2.16),"seat",69.)
	await frame(p,Vector3(-.17,1.64,2.16),Vector3(-3.24,1.32,-1.32),"counter",69.)
	await frame(p,Vector3(-1.743,1.65,.895),Vector3(3.561,1.38,.766),"stove",61.)
	await frame(p,Vector3(1.74,1.61,1.55),Vector3(-.15,1.49,-3.83),"radio",72.)
	await frame(p,Vector3(.187,1.59,-2.27),Vector3(3.696,1.337,-.65),"corner",67.)
	await frame(p,Vector3(-.56,1.68,-3.15),Vector3(1.454,1.31,3.56),"entrance",61.)
	await frame(p,Vector3(-.73,1.618,1.55),Vector3(-3.8,1.61,1.92),"glass",52.)
	await frame(p,Vector3(-5.823,1.61,.21),Vector3(-3.78,1.46,2.14),"outside")
	await frame(p,Vector3(1.81,4.24,.184),Vector3(3.613,2.867,.92),"pipe")
	var hut=Vector3(12.7,0.,-2.)
	await frame(hut,Vector3(.54,1.61,-.913),Vector3(-1.23,1.31,3.38),"house",69.)
	await frame(hut,Vector3(-.24,1.63,2.16),Vector3(.33,1.31,-3.12),"hut",67.)
	await frame(Vector3(-25.4,0.,-2.),Vector3(2.44,1.565,7.74),Vector3(.568,1.59,3.48),"cabin",68.)
	for ix in 4:
		var offset=Vector3([-25.4,-12.7,12.7,25.4][ix],0.,-2.)
		await frame(offset,Vector3(.088,1.588,3.14),Vector3(.14,1.235,-1.133),"entry"+str(ix),75.)
		await frame(offset,Vector3(-1.716 if ix!=2 else 3.718,1.556,8.16),Vector3(.012,1.77,3.514),"street"+str(ix),68.)
	sun(true)
	await frame(Vector3(-25.4,0.,-2.),Vector3(2.44,1.565,7.74),Vector3(.568,1.59,3.48),"evening",68.)
	await frame(p,Vector3(-5.823,1.61,.21),Vector3(-3.78,1.46,2.14),"night")
	var cafe=M.ORIGIN+ROW.HOUSE
	await walk_to(cafe)
	await frame(cafe,Vector3(-5.508,1.601,-1.049),Vector3(-4.638,1.284,-7.138),"cafe")
	await frame(cafe,Vector3(-4.746,1.629,-5.96),Vector3(-6.821,1.064,-7.117),"prep",61.)
	await frame(cafe,Vector3(-7.932,1.569,-4.648),Vector3(-4.317,1.346,-3.88),"service",68.)
	await frame(cafe,Vector3(-3.085,1.617,-5.903),Vector3(-6.187,1.641,-7.417),"urn")
	await frame(cafe,Vector3(-6.846,1.575,-6.185),Vector3(-5.441,1.222,-.54),"windows")
	await frame(cafe,Vector3(-5.278,1.61,-4.274),Vector3(-5.915,1.59,-7.224),"machine")
	await frame(cafe,Vector3(-4.949,1.61,-3.982),Vector3(-1.683,1.346,-2.764),"booth")
	sun(true)
	await frame(cafe,Vector3(-5.508,1.601,-1.049),Vector3(-4.638,1.284,-7.138),"closing")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
