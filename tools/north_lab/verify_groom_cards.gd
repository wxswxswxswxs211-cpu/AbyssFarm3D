extends "res://verify_aperture_skin.gd"
# Same live actor, age, exposure and pose for all cuts. --before runs
# against the previous fitting room without assuming its surface count.
func visible_copy(part:MeshInstance3D):
	# Generated node names can change when the rig is duplicated.
	for node in ui.display.find_children("*","MeshInstance3D",true,false):
		if node.mesh==part.mesh and node.is_visible_in_tree():return node
	return null

func check_fit(part:MeshInstance3D,which,covered,id):
	if previous:return
	var snapshot=visible_copy(part)
	t.check(snapshot!=null and snapshot.is_visible_in_tree() and snapshot.mesh==part.mesh and snapshot.get_blend_shape_value(0)==float(which),"visible copy "+id)
	var amount=part.mesh.get_surface_count()
	t.check(amount==2 and part.get_blend_shape_value(0)==float(which),"paired meshes "+id)
	var main=part.get_active_material(0)
	var edge=part.get_active_material(1)
	t.check(main!=edge and main.shader!=edge.shader and main.get_shader_parameter("comb_plate")==edge.get_shader_parameter("comb_plate"),"independent shading "+id)
	t.check(main.get_shader_parameter("fibre")==edge.get_shader_parameter("fibre") and main.get_shader_parameter("maturity")==edge.get_shader_parameter("maturity"),"tint and growth "+id)
	for layer in [main,edge]:
		t.check(layer.get_shader_parameter("head_fit")==float(which) and (layer.get_shader_parameter("covered")==true)==covered,"same brim "+id+" "+str(layer==edge))

func run():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--fitting"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	ui.room.size=RES
	previous=flags.has("--before")
	quick=flags.has("--quick")
	prefix="block_" if previous else "comb_"
	for sex in 2:
		ui.select_person(sex)
		for origin in 2:
			g.slots.cap="used"
			ui.select_person(sex)
			ui.select_person(ui.selected,origin)
			await process_frame
			var name_=str(sex)+str(origin)
			var base=ui.draft.hair
			var entry=name_+"_"+str(base)
			await shot(entry+"_turn",.71,{"beard":0,"skin":0},.341,.026)
			await shot(entry+"_front",-.04,{},.315,.054)
			check_fit(g.looks.hair.get_child(base),sex,false,entry)
			check_fit(g.looks.under,sex,false,"scalp "+entry)
			if quick:continue
			await shot(entry+"_neck",2.413,{},.368,-.012)
			await shot(entry+"_side",-1.251,{},.385,.041)
			g.slots.cap="head"
			await shot(entry+"_hat",-.77,{},.391,.021)
			check_fit(g.looks.under,sex,true,entry+" covered")
			if g.looks.hem.visible:check_fit(g.looks.hem,sex,true,entry+" tucked")
			g.slots.cap="used"
			if origin==1:continue
			for index in 10:
				var id=str(sex)+"_"+str(index)
				await shot(id+"_plain",-.114,{"hair":index,"skin":1},.471,.036)
				check_fit(g.looks.hair.get_child(index),sex,false,id)
				await shot(id+"_rear",2.39,{},.471,.024)
				g.slots.cap="head"
				await shot(id+"_covered",1.8,{},.437,.024)
				var tucked=index in [2,3,6,8,9]
				t.check(g.looks.hem.visible==tucked,"long section remains below the brim "+id)
				if tucked:check_fit(g.looks.hem,sex,true,"drape "+id)
				g.slots.cap="used"
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
