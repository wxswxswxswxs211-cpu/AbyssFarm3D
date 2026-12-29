extends "res://verify_portraits.gd"
# Raw camera exposures from the live wardrobe. No illustration or retouch.
# Use --fitting --before for A, --fitting for B. Same live rig, expression,
# head basis, lights, field of view, resolution and age in both captures.
# For older revisions without fix_lids, set the single face uniform directly.
var previous=false
var quick=false
const RES=Vector2i(1195,1400)

func shot(label:String,angle:float,changes:Dictionary={},size_=.374,offset=.016):
	ui.draft.merge(changes,true)
	ui.yaw=angle
	ui.refresh_person()
	ui.toggle_focus(true)
	ui.anim.seek(.04,true)
	ui.anim.pause()
	var amount=1. if label.ends_with("shut") else 0.
	if g.looks.has_method("fix_lids"):g.looks.fix_lids(amount)
	else:
		g.looks.face_mat.set_shader_parameter("breathe",false)
		g.looks.face_mat.set_shader_parameter("close_lids",amount)
	ui.camera.size=size_
	ui.camera.position.y+=offset
	await t.wait_frames(5)
	await RenderingServer.frame_post_draw
	var pic=ui.room.get_texture().get_image()
	var output=proof_path(label)
	t.check(pic.get_size()==RES and pic.save_png(output)==OK,"full-size portrait "+label)
	var sum=0.
	var count=0
	var white=0
	var black=0
	for y in range(8,RES.y,9):
		for x in range(8,RES.x,9):
			var sample=pic.get_pixel(x,y)
			if sample.a<.87:continue
			var value=sample.get_luminance()
			if value>.99:white+=1
			if value<.008:black+=1
			count+=1
			sum+=value
	t.check(count>1340 and white<count*.032 and black<count*.32 and sum/count>.061 and sum/count<.83,"face exposed "+label)
	print("LIGHT ",label," valid ",count," mean ",sum/max(1,count)," blown ",white," black ",black)
	return pic

func proof_path(label):
	var folder=OS.get_environment("NORTH_QA_PROOF")
	if not folder.is_absolute_path():folder=ProjectSettings.globalize_path("res://../proof/")
	return folder.path_join(prefix+label+".png")

func run():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--fitting"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	ui.room.size=RES
	previous=flags.has("--before")
	quick=flags.has("--quick")
	prefix="shell_" if previous else "dermis_"
	var names=[["ilya","chuan"],["mira","lan"]]
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			var label=names[sex][origin]
			g.slots.cap="used"
			ui.select_person(sex)
			ui.select_person(ui.selected,origin)
			await process_frame
			t.check(ui.draft.origin==origin and g.female==bool(sex),"active face "+label)
			await shot(label,-.062,{"beard":0,"skin":0})
			await shot(label+"_turn",.684)
			if quick:continue
			await shot(label+"_profile",-1.387,{},.366)
			await shot(label+"_eye",.101,{},.139,-.009)
			await shot(label+"_shut",.101,{},.139,-.009)
			await shot(label+"_shade",-.577,{"skin":3},.416,-.011)
			await shot(label+"_close",.322,{"skin":1,"hair":0},.326)
			await shot(label+"_nape",2.48,{},.329,-.092)
			g.slots.cap="head"
			await shot(label+"_wool",-.397,{"skin":1,"hair":g.identity.choose(sex,origin).hair},.458,.007)
			await shot(label+"_coat",-.247,{},.897,-.244)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
