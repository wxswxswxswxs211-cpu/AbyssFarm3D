extends "res://verify_motor.gd"
var photos=false
func snap(tag):
	if photos:await t.snap("field_"+tag)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://street_01.json") or OS.get_environment("NORTH_QA_PROOF").is_empty():
		quit(2);return
	photos=DisplayServer.get_name()!="headless"
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	g.note_time=0.
	g.frames=700
	approach(14.,10.24)
	action("0",Vector3(0,.87,-2.11))
	g.ui.status()
	var ui=g.ui
	var dash=ui.dashboard
	var d=dash.dials
	t.check(dash.panel.visible and m.opened[0] and not d.visible,"working on engine")
	t.check(not dash.panel.get_rect().intersects(ui.condition.get_rect()),"condition and engine panel do not overlap")
	g.camera_tick(.4)
	await snap("bonnet")
	action("0",Vector3(0,1.86,-1.29))
	for i in m.parts.size():m.parts[i]=true
	m.fuel=9.3
	m.sit(g,0)
	g.note_time=0.
	g.first=false
	for sample in [[7.1,1331,1],[-2.8,1056,-1],[16.1,3954,3],[22.6,6397,4]]:
		m.speed=sample[0];m.rpm=sample[1];m.gear=sample[2]
		g.camera_tick(1.)
		g.prompts=m.hint(g,"")
		ui.status()
		t.check(d.visible and not dash.panel.visible and ui.condition.seated and not ui.dot.visible,"seated cluster, no aiming dot")
		t.check(d.kmh==roundi(absf(sample[0])*3.6) and absi(d.rev-sample[1])<=5 and d.kmh<d.SPEED_END and d.rev<d.RPM_END,"true dials within sweep")
		t.check(not d.get_rect().intersects(ui.condition.get_rect()) and not d.get_rect().intersects(ui.plates.back().get_rect()),"right column clears other controls")
		if m.gear==3:await snap("motor")
	m.speed=0.;m.rpm=850.;m.gear=0
	g.prompts=m.hint(g,"")
	ui.status()
	await snap("idle")
	t.press_key(KEY_TAB);ui.status()
	t.check(g.inspection and ui.storage_button.visible and not d.is_visible_in_tree(),"vehicle storage replaces dashboard")
	await snap("boot")
	t.press_key(KEY_TAB);ui.status()
	t.check(d.is_visible_in_tree(),"dash returns after inventory")
	m.release(g);ui.status()
	t.check(not d.is_visible_in_tree() and not ui.condition.seated,"foot status restored")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
