extends "res://verify_portraits.gd"
func snapshot(id,k,heading):
	ui.yaw=heading
	ui.refresh_person()
	ui.toggle_focus(true)
	ui.anim.seek(.12,true)
	ui.anim.pause()
	ui.camera.size=.577
	ui.camera.position.y-=.049
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var image=ui.room.get_texture().get_image()
	var file=OS.get_environment("NORTH_QA_PROOF")+"/hood_"+str(id)+"_"+k+".jpg"
	t.check(image.get_size()==Vector2i(478,560) and image.save_jpg(file,.98)==OK,"worn hood "+str(id)+" "+k)

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene
	t.g=g
	g.set_physics_process(false)
	ui=g.studio()
	for id in [0,1]:
		ui.select_person(id)
		ui.draft.merge({"skin":1,"hair":8,"beard":3 if id==0 else 0},true)
		g.slots.mask="face"
		g.slots.cap="used"
		await snapshot(id,"front",0.)
		await snapshot(id,"turn",.69)
		await snapshot(id,"side",-1.58)
		await snapshot(id,"back",2.89)
		t.check(g.mask.visible and not g.looks.under.visible and not g.looks.hair.visible,"hood keeps hair inside")
		g.slots.cap="head"
		await snapshot(id,"wool",-.52)
		await snapshot(id,"nape",2.3)
		await snapshot(id,"profile",1.575)
		t.check(g.cap.visible and not g.looks.hem.visible and g.mask.visible,"covered crown with no fringe")
		g.slots.mask="p3"
		g.refresh()
		t.check(not g.mask.visible and g.looks.under.visible and g.looks.hem.visible,"removing mask keeps visible hair below wool")
		g.slots.cap="p6"
		g.refresh()
		t.check(g.looks.hair.visible and g.looks.under.visible,"uncovered hair restored")
		g.actor_change()
		g.slots.cap="head"
		g.refresh()
		var stock=g.zone.bounds(g.cap)
		var offset=Vector3(stock.get_center().x,stock.position.y,stock.get_center().z)
		t.check(g.cap.visible and not g.mask.visible and g.identity.watchcap.size.is_equal_approx(stock.size) and g.identity.watchcap.origin.is_equal_approx(offset),"no hood transform on a fresh body")
		g.slots.cap="p6"
		g.refresh()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
