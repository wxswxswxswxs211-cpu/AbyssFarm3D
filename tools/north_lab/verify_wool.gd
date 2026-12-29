extends "res://verify_portraits.gd"

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--fitting"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 9:await physics_frame
	g=current_scene
	t.g=g
	g.set_physics_process(false)
	ui=g.studio()
	var before=OS.get_cmdline_user_args().has("--before")
	prefix="former_" if before else "wool_"
	var shared
	var pieces=[]
	for id in [0,1]:
		ui.select_person(id)
		g.slots.cap="head"
		var cut=2 if id else 1
		await portrait("front",.0,{"skin":1,"hair":cut,"beard":0})
		await portrait("turn",-.62,{})
		await portrait("side",1.42,{})
		await portrait("back",2.74,{"hair":8})
		await portrait("right",.645,{"hair":cut})
		await portrait("wide",-.41,{},true)
		if before:continue
		var frames=g.cap.find_children("*","MeshInstance3D",true,false)
		t.check(frames.size()==1 and g.cap.visible,"single layer of clothing "+str(id))
		var mesh=frames[0].mesh
		var ink=mesh.surface_get_material(0)
		t.check(ink.resource_name=="Skagen" and ink is ShaderMaterial,"dedicated wool "+str(id))
		if not shared:shared=ink
		t.check(shared==ink,"reused knit textures "+str(id))
		for name in ["yarn","normal_gl","depth","nap"]:
			var texture=ink.get_shader_parameter(name)
			t.check(texture and texture.get_width()>=1024 and texture.get_image().has_mipmaps(),"wool texture "+name)
		var a=mesh.surface_get_arrays(0)
		var valid=true
		var verts=a[Mesh.ARRAY_VERTEX]
		var normals=a[Mesh.ARRAY_NORMAL]
		for i in verts.size():
			if not normals[i].is_normalized() or not verts[i].is_finite():valid=false;break
		t.check(valid and a[Mesh.ARRAY_TANGENT].size()==4*verts.size(),"finite smooth tangent frame")
		var b=(g.rig.get_bone_global_rest(g.rig.find_bone("head"))*g.cap.transform)*g.zone.bounds(g.cap)
		print("WORN ",id," ",b," TRI ",mesh.surface_get_array_index_len(0)/3)
		t.check(b.position.y>=1.6 and b.position.y<1.662 and b.end.y>1.784 and b.end.y<1.885 and b.size.x>.174 and b.size.x<.224 and b.size.z>.215 and b.size.z<.295,"brim, crown and head width "+str(id))
		t.check(mesh not in pieces,"individual head pattern "+str(id))
		pieces.append(mesh)
		g.slots.cap="used"
		g.refresh()
		t.check(not g.cap.visible and g.looks.hair.visible,"remove without clipping the haircut "+str(id))
	if not before:
		var flat=g.zone.make_asset("watchcap")
		var m=flat.find_children("*","MeshInstance3D",true,false)[0].mesh
		t.check(m not in pieces and m.surface_get_material(0)==shared,"separate ground shape shares the wool")
		print("PACKED ",g.zone.bounds(flat))
		flat.free()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
