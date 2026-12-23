extends RefCounted

func run(test):
	var g=test.g
	var guns=g.guns
	var wall=guns.clearance
	g.field_test=true
	g.cancel();g.play.clear();g.street.reset_view()
	guns.restore({});g.active="";g.refresh()
	preload("res://field_test.gd").start(g)
	g.zone.door_goal=false;g.zone.slide(1.,Vector3(8.,0.,8.))
	await test.wait_frames(2)
	var close=Vector3(2.,.005,4.475)
	var far=Vector3(2.,.005,6.8)
	for i in 2:
		var id=guns.GUNS[i]
		g.kit.select(id);guns.stop()
		g.first=true
		test.head(far,0.,0.)
		var pose=guns.views[i].transform
		test.mouse_press(MOUSE_BUTTON_RIGHT)
		g.camera_tick(.2)
		test.check(guns.ads and g.focus and not wall.blocked,"clear approach permits sights "+id)
		test.head(close,0.,0.)
		test.check(wall.blocked and wall.tuck>.81 and not guns.ads and not g.focus,"closed door breaks sights "+id)
		test.check(guns.mark.text=="枪口受阻" and not guns.views[i].transform.is_equal_approx(pose),"obstruction lowers rig and displays hint "+id)
		var before=guns.ammo.duplicate(true)
		test.mouse_press(MOUSE_BUTTON_LEFT)
		test.check(not guns.live and guns.ammo==before and guns.mode=="" and not guns.flash.visible,"blocked shot has no side effects "+id)
		g.first=false;g.camera_tick(.1)
		test.mouse_press(MOUSE_BUTTON_LEFT)
		test.check(wall.blocked and not guns.views[i].visible and not guns.live and guns.ammo==before,"shoulder camera cannot bypass door "+id)
		g.zone.door_goal=true;g.zone.slide(1.,g.pawn.position)
		await test.wait_frames(2)
		g.camera_tick(.016)
		test.check(not wall.blocked and wall.tuck>.55 and not guns.ads,"door opens before rifle fully rises "+id)
		g.camera_tick(.35)
		test.check(guns.ads and g.focus and is_zero_approx(wall.tuck),"held sights recover once clear "+id)
		g.zone.door_goal=false;g.zone.slide(1.,Vector3(8.,0.,8.))
		await test.wait_frames(2)
		# Bypass camera_tick deliberately: trigger must revalidate on its own.
		guns.fire()
		test.check(wall.blocked and not guns.ads and guns.ammo==before and not guns.live,"trigger rechecks newly closed door "+id)
		var release=InputEventMouseButton.new()
		release.button_index=MOUSE_BUTTON_RIGHT;release.pressed=false
		g.route_input(release)
		guns.reload(true);guns.tick(.21);g.camera_tick(.1)
		test.check(guns.mode=="unload" and guns.ammo==before,"obstruction allows unloading without early transfer "+id)
		guns.stop()
		test.head(far,0.,0.)
		test.check(wall.ready() and not guns.ads and not g.focus and guns.ammo==before,"lowered reload cancellation and aim release "+id)
		guns.fire()
		test.check(guns.live.size()==(6 if i else 1) and guns.ammo[i].rounds==before[i].rounds-1,"unobstructed firearm fires correct group "+id)
		guns.tick(1.3)
		test.head(close,0.,0.)
		g.kit.select("axe")
		test.check(not wall.blocked and is_zero_approx(wall.tuck) and not wall.held,"swap clears obstruction "+id)
	guns.restore({});g.active="";g.refresh()
	g.field_test=false
