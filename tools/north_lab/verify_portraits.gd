extends SceneTree
# The same rig, maker, lighting, idle frame and material bindings as
# character creation. Fixed angles keep the two builds comparable.
var t=preload("res://checks.gd").new()
var g
var ui
var prefix="face_"
func _initialize():call_deferred("run")

func portrait(key:String,heading:float,changes:Dictionary,studio:=false):
	ui.yaw=heading
	ui.draft.merge(changes,true)
	ui.refresh_person()
	ui.toggle_focus(true)
	ui.anim.seek(.04,true)
	ui.anim.pause()
	g.looks.fix_lids(1. if key=="blink" else 0.)
	if not studio:
		ui.camera.size=.43 if prefix in ["former_","wool_"] else .329
		ui.camera.position.y+=.018 if prefix in ["former_","wool_"] else .015
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var image=ui.room.get_texture().get_image()
	var file=ProjectSettings.globalize_path("res://../proof/"+prefix+str(ui.selected)+"_"+key+".jpg")
	t.check(image.get_size()==Vector2i(478,560) and image.save_jpg(file,.98)==OK,"studio capture "+str(ui.selected)+" "+key)
	return image

func mean_face(image):
	var sum=0.
	for y in range(175,355,3):
		for x in range(183,295,3):sum+=image.get_pixel(x,y).get_luminance()
	return sum/(60*38)

func check_blink(open,closed,id):
	var changed=0
	var misplaced=0
	var bounds=Rect2i()
	for y in range(0,560,2):
		for x in range(0,478,2):
			var d=absf(open.get_pixel(x,y).get_luminance()-closed.get_pixel(x,y).get_luminance())
			if d<.032:continue
			var v=Vector2i(x,y)
			bounds=bounds.expand(v) if bounds.has_area() else Rect2i(v,Vector2i.ONE)
			if abs(x-239)>=13 and abs(x-239)<106 and y>=244 and y<354:changed+=1
			else:misplaced+=1
	print("EYELIDS ",id," visible samples ",changed," outside ",misplaced," bounds ",bounds)
	t.check(changed>35 and misplaced<4,"blink only changes the eyelids "+str(id))

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		quit(2);return
	if OS.get_cmdline_user_args().has("--before"):prefix="prior_"
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g
	g.set_physics_process(false)
	ui=g.studio()
	for id in [0,1]:
		ui.select_person(id)
		var open
		var previous=2.
		for skin in 5:
			var image=await portrait("skin"+str(skin),-.06,{"skin":skin})
			if not skin:open=image
			var val=mean_face(image)
			print("TONE ",id," ",skin," ",val)
			t.check(val<previous-.021 and val>.08,"distinct complexion "+str(skin)+" head "+str(id))
			previous=val
			var actor=ui.display.get_node(g.actor.get_path_to(g.skin))
			var m=actor.get_active_material(preload("res://skin_checks.gd").surface(actor,"Face"))
			var hand=actor.get_active_material(preload("res://skin_checks.gd").surface(actor,"Forearm"))
			t.check(m==g.looks.face_mat and m.get_shader_parameter("mira")==bool(id) and m.get_shader_parameter("complexion")==hand.get_shader_parameter("tone"),"face and skin agree in editor "+str(skin)+" head "+str(id))
		var closed=await portrait("blink",-.06,{"skin":0})
		check_blink(open,closed,id)
		await portrait("three",.77,{"skin":0})
		await portrait("right",-1.39,{"hair":0,"nose":4,"ears":4})
		await portrait("left",1.28,{"skin":2,"eyes":4,"nose":0,"ears":0,"hair":7 if id else 4})
		await portrait("slim",-.38,{"skin":1,"eyes":0,"height":155,"brow":0,"jaw":0,"beard":0 if id else 1})
		await portrait("broad",.3,{"skin":3,"eyes":4,"height":195,"brow":4,"jaw":4,"nose":4,"hair":8 if id else 5})
		if id==0:
			ui.select_person(0)
			for cut in range(1,4):
				await portrait("trim%d"%cut,.05,{"beard":cut,"hair":4})
				await portrait("chin%d"%cut,1.13,{"beard":cut,"hair":4})
				t.check(g.looks.beard.visible and (g.looks.beard.mesh!=null)==(cut>1),"painted & grown cut "+str(cut))
			for shape in [0,4]:
				await portrait("jaw%d"%shape,-.84,{"jaw":shape})
			g.slots.mask="face"
			await portrait("mask",.56,{})
			t.check(not g.looks.beard.visible and g.looks.face_mat.get_shader_parameter("whiskers")==0.,"respirator masks the entire beard")
			g.slots.mask="world"
			await portrait("back",.56,{})
			t.check(g.looks.beard.visible and g.looks.face_mat.get_shader_parameter("whiskers")>.9,"removing respirator restores same growth")
		ui.select_person(id)
		await portrait("focus",-.44,{},true)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
