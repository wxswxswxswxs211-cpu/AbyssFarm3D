extends "res://verify_portraits.gd"

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene
	t.g=g
	g.set_physics_process(false)
	ui=g.studio()
	var sources=[]
	var prior=g.slots.cap
	for id in [0,1]:
		ui.select_person(id)
		prefix="comb_"
		var shades=[]
		for i in 10:
			await portrait("c%d"%i,.12,{"hair":i,"skin":1,"beard":0})
			var actor=ui.display.get_node(g.actor.get_path_to(g.skin))
			var slot=preload("res://skin_checks.gd").surface(actor,"Face")
			var a=actor.mesh.surface_get_arrays(slot)
			var fg=a[Mesh.ARRAY_VERTEX]
			var count=actor.mesh.surface_get_array_index_len(slot)/3
			var coarse=actor.mesh.get_meta("face_lods").values()[0]
			var valid=coarse.size()%3==0 and coarse.size()/3<10000 and coarse.size()/3>8400
			for n in coarse:valid=valid and n>=0 and n<fg.size()
			t.check(valid and fg.size()>13000 and count>25000 and count<29000 and fg.size()==a[Mesh.ARRAY_TEX_UV].size(),"near and distant topology and UVs "+str(id)+"/"+str(i))
			var face=g.looks.face_mat.get_shader_parameter("atlas")
			shades.append(face)
			t.check(face.get_size()==Vector2(1024,1536) and face.get_image().has_mipmaps(),"face atlas "+str(id)+"/"+str(i))
			var comb=ui.display.find_child("Cut%d"%i,true,false)
			var hair=comb.get_active_material(0).get_shader_parameter("strands")
			var shader=comb.get_active_material(0)
			var grain=shader.get_shader_parameter("grain")
			var sheen=shader.get_shader_parameter("sheen")
			t.check(grain.get_size()==hair.get_size() and sheen.get_size()==hair.get_size() and hair!=grain and grain!=sheen,"normal and sheen maps "+str(id)+"/"+str(i))
			var inside=ui.display.find_child("InnerHair",true,false)
			t.check(inside.visible and inside.get_blend_shape_value(0)==float(id) and inside.get_active_material(0).get_shader_parameter("inside"),"fitted to scalp "+str(id)+"/"+str(i))
			t.check(comb.visible and comb.get_blend_shape_value(0)==float(id) and hair.get_size()==Vector2(1024,1024),"head and cut "+str(id)+"/"+str(i))
			if id==0:sources.append(hair)
			else:t.check(sources[i]==hair,"both scalp shapes share fibres "+str(i))
			await portrait("s%d"%i,-1.14,{})
		t.check(shades.count(shades[0])==10,"reuse portrait textures "+str(id))
		prefix="layer_"
		g.slots.cap="head"
		await portrait("cap",-.82,{"hair":2 if id else 1})
		var root=ui.display.find_child("InnerHair",true,false)
		t.check(g.cap.visible and not g.looks.hair.visible and root.is_visible_in_tree() and root.get_active_material(0).get_shader_parameter("covered"),"cap keeps the nape "+str(id))
		t.check(g.looks.hem.visible==bool(id),"keep cut below cap "+str(id))
		await portrait("rear",-2.7,{})
		await portrait("braid",2.36,{"hair":8})
		t.check(g.looks.hem.visible and g.looks.hem.mesh==g.looks.hair.get_child(8).mesh,"braid wears cap "+str(id))
		g.slots.cap=prior
		await portrait("front",-.1,{"hair":2 if id else 1})
		t.check(not g.cap.visible and g.looks.hair.visible and not g.looks.under.get_active_material(0).get_shader_parameter("covered"),"restore after removing cap "+str(id))
		await portrait("side",.95,{})
		for cut in [3,7,8,9]:
			await portrait("tail%d"%cut,2.47,{"hair":cut})
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
