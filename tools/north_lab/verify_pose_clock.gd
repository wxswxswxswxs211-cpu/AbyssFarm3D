extends SceneTree
var t=preload("res://checks.gd").new()
var g
func _initialize():call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--range"):
		quit(2)
		return
	change_scene_to_file("res://review.tscn")
	for j in 10:await physics_frame
	g=current_scene
	g.set_physics_process(false)
	g.running_tests=true
	t.g=g
	var fx=g.guns
	var field=g.rig.find_children("*","SkeletonModifier3D",false,false).filter(func(m):return m.has_method("preview"))[0]
	var arms=g.hand_view.find_children("*","SkeletonModifier3D",true,false)[0]
	var limit=Engine.max_fps
	Engine.max_fps=12
	g.kit.select("sling2")
	g.first=false
	fx.stop()
	fx.ammo[1].rounds=0
	fx.reload(false)
	fx.tick(fx.duration*.32)
	g.camera_tick(.12)
	for i in 3:await process_frame
	t.check(fx.mode=="reload" and field.joint_open>.76,"hinge physically open before unload")
	fx.tick(4.)
	await physics_frame
	fx.reload(true)
	fx.tick(fx.duration*.83)
	g.camera_tick(.12)
	var then=Engine.get_process_frames()
	await t.wait_pose()
	print("hinge frames ",Engine.get_process_frames()-then," angle ",field.joint_open)
	t.check(not fx.part_visible() and field.joint_open<.01 and fx.ammo[1].rounds>0,"hinge closed at 83 percent of unload")
	fx.tick(1.)
	g.kit.select("axe")
	g.first=true
	g.camera_tick(.14)
	for i in 3:await process_frame
	await physics_frame
	g.play.click(false,true)
	g.camera_tick(.064)
	g.camera_tick(.2)
	then=Engine.get_process_frames()
	await t.wait_pose()
	print("guard frames ",Engine.get_process_frames()-then," cos ",arms.last_model.basis.y.x)
	for rig in [arms,field]:
		t.check(rig.last_left.distance_to(rig.last_right)>.39 and rig.last_model.basis.y.x>.94 and maxf(rig.primary_error,rig.support_error)<.035,"axe guard fp="+str(rig==arms))
	Engine.max_fps=limit
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
