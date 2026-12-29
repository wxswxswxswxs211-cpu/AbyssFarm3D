extends "res://verify_portraits.gd"

func screen(tag):
	await t.wait_frames(2)
	await RenderingServer.frame_post_draw
	var file=ProjectSettings.globalize_path("res://../proof/"+tag+".jpg")
	t.check(root.get_texture().get_image().save_jpg(file,.973)==OK,"selector capture "+tag)

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(10)
	g.set_physics_process(false)
	ui=g.studio()
	var identity=g.identity
	var atlases=[]
	var names=[]
	var meshes=[]
	var choices=[]
	g.slots.cap="used"
	for sex in 2:
		ui.select_person(sex)
		var original=identity.choose(sex)
		var saved=original.duplicate()
		saved.erase("origin")
		t.check(identity.normalized(saved).get("origin",-1)==0,"before head selector "+str(sex))
		for bad in [-1,2,1.5,"1",true,null]:
			saved.origin=bad
			t.check(identity.normalized(saved).is_empty(),"reject invalid origin "+str([sex,bad]))
		for origin in 2:
			var tag=str(sex)+"_"+str(origin)
			ui.select_person(ui.selected,origin)
			await process_frame
			t.check(ui.draft==identity.choose(sex,origin) and ui.draft==identity.style,"signature hair and body "+tag)
			t.check(ui.mouse_filter==Control.MOUSE_FILTER_IGNORE and not ui.has_method("activate"),"no player controls "+tag)
			t.check(ui.draft==identity.normalized(JSON.parse_string(JSON.stringify(ui.draft))),"save roundtrip "+tag)
			var name_=identity.display_name(sex)
			t.check(name_ not in names and name_==identity.display_name(sex,origin),"distinct survivor "+name_)
			names.append(name_)
			prefix="cast_"
			var open=await portrait(str(origin)+"front",-.035,{})
			var face=g.looks.face_mat
			var atlas=face.get_shader_parameter("atlas")
			t.check(atlas not in atlases and face.get_shader_parameter("mira")==bool(sex) and face.get_shader_parameter("east")==bool(origin),"independent maps "+tag)
			atlases.append(atlas)
			var actor=ui.display.get_node(g.actor.get_path_to(g.skin))
			var slot=preload("res://skin_checks.gd").surface(actor,"Face")
			var tri=actor.mesh.surface_get_array_index_len(slot)/3
			var lod=actor.mesh.get_meta("face_lods").values()[0]
			var count=actor.mesh.surface_get_array_len(slot)
			var valid=lod.size()%3==0 and lod.size()/3<10000 and lod.size()/3>8400
			for n in lod:valid=valid and n>=0 and n<count
			t.check(tri>25000 and tri<29000 and valid and tri not in meshes,"four unique near meshes and distance LOD "+tag)
			meshes.append(tri)
			print("PROFILE ",tag," ",name_," triangles ",tri," far ",lod.size()/3)
			var closed=await portrait("blink",-.035,{})
			check_blink(open,closed,tag)
			await portrait(str(origin)+"turn",.642,{})
			await portrait(str(origin)+"side",1.28,{})
			await portrait(str(origin)+"reverse",-.965,{})
			await portrait(str(origin)+"focus",-.226,{},true)
			await screen("choose"+tag)
			ui.toggle_focus(false)
			await screen("dress"+tag)
			g.slots.cap="head"
			await portrait(str(origin)+"cap",-.142,{"skin":1})
			t.check(g.cap.visible and not g.looks.hair.visible,"covered head "+tag)
			await portrait(str(origin)+"rear",2.86,{})
			g.slots.cap="used"
			await portrait(str(origin)+"buzz",-.45,{"skin":0,"hair":0})
			t.check(not g.cap.visible and g.looks.hair.visible,"remove cap "+tag)
			ui.draft.merge({"height":183,"hair":8,"origin":1-origin},true)
			ui.refresh_person()
			t.check(ui.draft.hair==8 and ui.draft.height==179,"keep cut and ignore legacy height "+tag)
			ui.select_person(sex,origin)
			t.check(ui.draft==identity.choose(sex,origin),"preset is independent "+tag)
		ui.select_person(sex,1-sex)
		choices.append(ui.draft.duplicate())
	ui.confirm()
	await t.wait_frames(8)
	t.check(identity.style==choices[1] and identity.locked and g.looks.face_mat.get_shader_parameter("atlas")==atlases[2],"studio to world retains nondefault head")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
