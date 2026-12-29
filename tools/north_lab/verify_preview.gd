extends "res://verify_freight.gd"
func snap(p):
	if DisplayServer.get_name()=="headless":return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	t.check(im.save_jpg(ProjectSettings.globalize_path("res://../proof/"+p+".jpg"),.94)==OK,"capture "+p)
func trip():
	if not OS.get_cmdline_user_args().has("--crossing"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 16:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	t.check(g.field_test and g.quay_test and m.seat<0 and g.owns("glass") and g.loads.glass and g.owns("can_a"),"load hands")
	t.check(g.active=="glass" and g.quick[0]=="glass" and g.quick[1]=="can_a" and g.opened.can_a,"demo quickslots")
	await snap("first")
	g.note_time=0.;t.press_key(KEY_H)
	t.mouse_press(MOUSE_BUTTON_LEFT)
	for i in 24:g._physics_process(DT)
	t.check(g.play.holding=="glass" and g.play.hold>.36,"mouse held")
	await snap("hold")
	for i in 66:g._physics_process(DT)
	t.check(g.lock=="drink","in progress")
	await snap("glass")
	for i in 113:g._physics_process(DT)
	t.check(not g.loads.glass and g.hydration>56,"swallowed")
	t.press_key(KEY_2);t.mouse_press(MOUSE_BUTTON_LEFT)
	for i in 255:g._physics_process(DT)
	t.check(not g.owns("can_a") and g.food>65,"eating")
	t.press_key(KEY_F6)
	t.check(g.encounter.active and g.encounter.mob.size()==2,"approach wagon")
	m.sit(g,0)
	var hp=g.hp
	for i in 420:g.encounter.tick(DT)
	t.check(g.hp==hp and g.encounter.incoming==0,"both attackers reach seated visual")
	t.press_key(KEY_F6)
	t.check(not g.encounter.active and g.encounter.mob.is_empty(),"toggle off while seated")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
