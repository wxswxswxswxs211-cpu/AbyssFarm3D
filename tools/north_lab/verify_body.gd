extends SceneTree
func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		push_error("Use a graphics display and -- --fitting");quit(2);return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
	var g=load("res://review.tscn").instantiate()
	root.add_child(g)
	for i in 6:await physics_frame
	g.set_physics_process(false)
	var t=load("res://checks.gd").new();t.g=g
	var ui=g.studio()
	for id in [0,1]:
		ui.select_person(id)
		ui.yaw=-.39
		ui.draft.merge({"height":182 if id==0 else 169,"hair":4 if id==0 else 7,"outfit":4 if id==0 else 1,"beard":1 if id==0 else 0,"tattoo":5 if id==0 else 3,"weight":3 if id==0 else 2,"ears":3,"chest":3,"eyes":2,"nose":1},true)
		ui.refresh_person()
		await t.snap("studio"+str(id))
		ui.toggle_focus(true)
		await t.snap("portrait"+str(id))
		ui.toggle_focus(false)
		ui.yaw=-1.29
		ui.draft.beard=0
		ui.draft.hair=0
		ui.draft.height=175
		ui.draft.outfit=3
		ui.draft.weight=2
		var sample=[]
		for k in [0,4]:
			ui.draft.chest=k
			ui.refresh_person()
			ui.anim.seek(.0,true);ui.anim.pause()
			# Freeze the blink for both silhouettes. verify_portraits exercises
			# the lid morph separately, including the profile lashes.
			g.looks.fix_lids(0.)
			var mesh=g.skin.mesh
			for j in mesh.get_surface_count():
				if mesh.surface_get_material(j).resource_name!="Face":continue
				var v=mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
				var targets=mesh.surface_get_blend_shape_arrays(j)
				for channel in ["Chest","Build","Frame"]:
					var slot=g.skin.find_blend_shape_by_name(channel)
					t.check(slot>=0 and v==targets[slot][Mesh.ARRAY_VERTEX],"unchanged head vertices "+str(id)+" "+str(k)+" "+channel)
			for n in 6:await process_frame
			await RenderingServer.frame_post_draw
			var img=ui.room.get_texture().get_image()
			img.save_jpg("res://proof/chest%s_%s.jpg"%[id,k],.98)
			sample.append(img)
		var face_diff=0;var body_diff=0
		# At 179 cm and the fixed full-body camera, the first 150 rows
		# contain the entire head. Compare coverage, not lit pixel colors.
		for y in 500:
			for x in 478:
				var a=sample[0].get_pixel(x,y)
				var b=sample[1].get_pixel(x,y)
				if (a.a>.5)!=(b.a>.5):
					if y<150:face_diff+=1
					elif y<232:body_diff+=1
		g.looks.fix_lids(0.,true)
		print("COVERAGE ",id," face difference ",face_diff," torso difference ",body_diff)
		t.check(face_diff<3 and body_diff<3 and g.identity.style.chest==2,"fixed head and torso coverage "+str(id))
		ui.yaw=-.6
		ui.draft.height=155 if not id else 195
		ui.draft.weight=0 if not id else 4
		ui.draft.outfit=3 if not id else 5
		ui.draft.chest=0 if not id else 4
		ui.draft.hair=1 if not id else 8
		ui.refresh_person()
		await t.snap("body"+str(id))
	ui.confirm()
	t.check(g.identity.style.height==179 and g.identity.locked and g.actor.scale==Vector3.ONE,"studio to world keeps stature")

	g.toggle_bag()
	await t.snap("inventory")
	var m=g.ui.mannequin.get_node(g.actor.get_path_to(g.skin))
	t.check(g.ui.mannequin.get_node(g.actor.get_path_to(g.rig)).has_node("Stature") and m.mesh==g.skin.mesh and m.get_blend_shape_value(m.find_blend_shape_by_name("Build"))==0.,"bag preserves fixed frame")
	g.toggle_bag()
	g.first=false;g.camera_tick(.1)
	await t.snap("world")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
