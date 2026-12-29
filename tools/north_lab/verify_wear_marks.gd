extends "res://verify_mending.gd"
# Validate the actual material on the player's body and on every item
# instance. An optional camera observes the same dropped props in fixed light.
const Age=preload("res://wear_marks.gd")
var studio:SubViewport
var lens:Camera3D
var table:Node3D

func meshes(node):
	var result=node.find_children("*","MeshInstance3D",true,false)
	if node is MeshInstance3D:result.push_front(node)
	return result

func coverage(node,id):
	var count=0
	for part in meshes(node):
		if not part.mesh or not part.mesh.get_surface_count():continue
		var mat=part.get_active_material(0)
		if mat is ShaderMaterial and mat.shader==Age.SOURCE:
			if photos:
				var seen=part.get_instance_shader_parameter(&"field_age")
				if typeof(seen)!=TYPE_VECTOR2 or not seen.is_equal_approx(Age.state(g,id)):return -1
			count+=1
	return count

func arsenal_age():
	fresh()
	var totals=0
	for id in w.weapons:
		var n=w.value(id)
		w.set_value(id,23.)
		var count=coverage(g.drops[id],id)
		t.check(count>0,"etched separately "+id)
		totals+=count
		w.set_value(id,n)
		t.check(coverage(g.drops[id],id)==count,"original finish "+id)
	t.check(totals>=w.weapons.size(),"all physical guns reached")
	print("AGED ",totals," pieces across ",w.weapons.size()," items")
	w.set_value("sling2_hut",100.)
	w.set_value("sling2",17.)
	t.check(coverage(g.drops.sling2,"sling2")>0 and coverage(g.drops.sling2_hut,"sling2_hut")>0,"same make, independent grades")
	w.set_value("sling2",100.)
	w.set_value("sling2_hut",17.)
	t.check(coverage(g.drops.sling2,"sling2")>0 and coverage(g.drops.sling2_hut,"sling2_hut")>0,"swap without shared paint")
	for id in ["sling1","ns_gold","ns_akm","double12"]:
		give(id)
		g.active=id
		g.refresh()
		w.set_value(id,24.)
		t.check(coverage(g.hand_prop,id)>0 and coverage(g.pov_prop,id)>0,"gripped piece ages "+id)
		if id=="sling1":t.check(coverage(g.guns.views[0],id)>0,"animated reload rifle")
		w.set_value(id,100.)
		t.check(coverage(g.hand_prop,id)>0 and coverage(g.pov_prop,id)>0,"clean both hands "+id)
		g.active=""
		g.refresh()
	w.set_value("sling1",13.)
	g.slots.sling1="back2"
	g.refresh()
	t.check(coverage(kit.back[kit.BACK_ITEMS.find("sling1")],"sling1")>0,"back sling")
	w.restore({"upkeep":original})
	t.check(coverage(kit.back[kit.BACK_ITEMS.find("sling1")],"sling1")>0,"reload original grade")
	fresh()

func hand_layers(id):
	var active=g.hand_view.get_child(0).find_children("*","MeshInstance3D",true,false)[0]
	for mesh in [g.skin,active]:
		var hits=0
		for i in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(i).resource_name!="Gloves":continue
			hits+=1
			var shade=mesh.get_active_material(i)
			t.check(shade is ShaderMaterial and shade.get_shader_parameter("wrapped_palm"),"articulated view "+id)
			t.check(shade.get_shader_parameter("fray")==Age.state(g,"glove"),"same glove in both views "+id)
		t.check(hits>0,"hand portion present "+id)

func wardrobe_age():
	g.first=false
	g.slots.glove="hands"
	g.slots.cap="head"
	g.refresh()
	for id in ["cap","glove","shirt","trousers","shoes"]:
		w.damage(id,76.)
		t.check(is_equal_approx(Age.state(g,id).x,.88),"damaged fabric "+id)
		t.check(g.drops[id].get_meta(&"worn_finish",Vector2.ZERO)==Age.state(g,id),"dropped grade "+id)
	t.check(g.cap.get_meta(&"worn_finish",Vector2.ZERO)==Age.state(g,"cap"),"cap after contact")
	for m in kit.soles_on_rig.sneakers:
		var upper=m.get_node("Body")
		t.check(upper.material_overlay is ShaderMaterial and upper.material_overlay.shader==Age.DUST,"toe box dirt "+str(upper.get_active_material(0).resource_name))
	hand_layers("weathered")
	for i in g.skin.mesh.get_surface_count():
		var role=g.skin.mesh.surface_get_material(i).resource_name
		var paint=g.skin.get_active_material(i)
		if role in ["Shirt","Shorts","Gloves"]:
			t.check(paint is ShaderMaterial and paint.get_shader_parameter("fray")==Age.state(g,kit.equipped(Age.SLOTS[role])),"own panel "+role)
		if role in ["Face","Forearm","Shin"] and paint is ShaderMaterial:
			var tag=paint.get_shader_parameter("fray")
			t.check(tag==null or tag==Vector2.ZERO,"skin excluded "+role)
	for id in ["shirt","shoes","glove","cap","trousers"]:w.set_value(id,100.)
	g.refresh()
	hand_layers("renewed")
	for m in kit.soles_on_rig.sneakers:
		t.check(not m.get_node("Body").material_overlay,"clean shoe removes overlay")
	fresh()

func avatar_age():
	fresh()
	give(STITCH)
	give(BRUSH)
	give(TARGET)
	g.active=TARGET
	g.refresh()
	f.stop()
	w.damage("shirt",75.)
	w.damage(TARGET,75.)
	g.toggle_bag()
	g.ui.status()
	for stage in [2,1,0]:
		var model=g.ui.mannequin
		var suit=model.get_node(g.actor.get_path_to(g.skin))
		var prop=model.get_node(g.actor.get_path_to(g.hand_prop))
		t.check(coverage(prop,TARGET)>0 and w.grade(TARGET)==stage,"hand inspection grade "+str(stage))
		for i in suit.mesh.get_surface_count():
			if suit.mesh.surface_get_material(i).resource_name=="Shirt":
				t.check(suit.get_active_material(i).get_shader_parameter("fray")==Age.state(g,"shirt") and w.grade("shirt")==stage,"preview shirt grade "+str(stage))
		var uid=model.get_instance_id()
		g.ui.redraw_bag()
		t.check(uid==g.ui.mannequin.get_instance_id(),"stable drag within grade "+str(stage))
		if stage:
			t.check(w.service(STITCH,"shirt"),"mend without changing slot")
			t.check(uid!=g.ui.mannequin.get_instance_id(),"refresh outfit while bag is open")
			t.check(w.service(BRUSH,TARGET),"treat gun in same slot")
	g.toggle_bag()
	fresh()

func light_room():
	studio=SubViewport.new()
	studio.size=Vector2i(1160,568)
	studio.msaa_3d=Viewport.MSAA_4X
	studio.own_world_3d=true
	studio.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	lens=Camera3D.new()
	studio.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color("2c3337")
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("e2eff9")
	lens.environment.ambient_light_energy=.736
	for angle in [Vector3(-54.,37.,0.),Vector3(-23.,-146.,0.)]:
		var key=DirectionalLight3D.new()
		studio.add_child(key)
		key.rotation_degrees=angle
		key.light_color=Color("ffe6cc") if angle.y>0 else Color("c1ddfe")
		key.light_energy=1.647 if angle.y>0 else .891
	table=Node3D.new()
	studio.add_child(table)

func study(id):
	var prop=g.drops[id]
	var path_=prop.get_parent()
	var location=prop.transform
	var visible=prop.visible
	var prior=w.value(id)
	prop.reparent(table,false)
	prop.transform=Transform3D.IDENTITY
	prop.show()
	var box=g.zone.bounds(table)
	var centre=box.get_center()
	var along=box.size.z>box.size.x
	var dir=Vector3(-.28,.957,-.104) if along else Vector3(.182,.97,-.274)
	lens.size=maxf(minf(box.size.x,box.size.z)*1.38,maxf(box.size.x,box.size.z)*.535)
	lens.look_at_from_position(centre+dir*2.01,centre,Vector3.LEFT if along else Vector3.FORWARD)
	var baseline:Image
	for step in [100,58,22,0,100]:
		w.set_value(id,step)
		await process_frame;await process_frame;await RenderingServer.frame_post_draw
		var im=studio.get_texture().get_image()
		if not baseline:baseline=im
		else:
			var diff=0
			var change=.0
			for x in range(2,im.get_width(),4):
				for y in range(2,im.get_height(),4):
					var c=im.get_pixel(x,y)
					var b=baseline.get_pixel(x,y)
					var d=abs(c.r-b.r)+abs(c.g-b.g)+abs(c.b-b.b)
					change+=d
					if d>.052:diff+=1
			t.check(diff>31 if step<100 else diff<10,"visible wear, clean restoration "+id+"/"+str(step)+" pixels "+str(diff))
			print("COMPARE ",id," ",step," ",diff," sum ",snappedf(change,.1))
			if step==100:continue
		t.check(im.save_jpg(album+"/metal_"+id+"_"+str(step)+".jpg",.985)==OK,"finish photo "+id+"/"+str(step))
	prop.reparent(path_,false)
	prop.transform=location
	prop.visible=visible
	w.set_value(id,prior)

func model_photo(label,focus,off,fov):
	g.cam.fov=fov
	var basis=g.rig.global_basis.orthonormalized()
	var p=g.rig.global_position+basis*focus
	g.cam.look_at_from_position(p+basis*off,p)
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(album+"/fibre_"+label+".jpg",.985)==OK,"study "+label)

func panels():
	g.first=false;g.portrait=false
	t.head(g.START,PI-.19,-.061)
	g.anim.play("idle",0.);g.anim.seek(.08,true);g.anim.pause()
	g.slots.glove="hands";g.slots.cap="head"
	g.refresh()
	g.pawn.show()
	g.camera_tick(.055)
	g.actor.show()
	g.body_shadow.invalidate()
	g.body_shadow.sync(g)
	g.ui.hide()
	for n in [100,14]:
		for id in ["shirt","shoes","glove","cap","trousers"]:w.set_value(id,n)
		g.refresh()
		await t.wait_frames(3)
		await model_photo("cotton"+str(n),Vector3(.0,1.247,.0),Vector3(.13,.12,1.104),34.)
		await model_photo("trousers"+str(n),Vector3(.0,.627,.0),Vector3(-.31,-.01,.967),36.)
		await model_photo("shoes"+str(n),Vector3(.0,.064,.004),Vector3(.16,.244,.629),27.)
		await model_photo("cap"+str(n),Vector3(.0,1.706,-.061),Vector3(.44,.157,.427),25.)
	var outer=""
	for id in w.fabric:
		if g.WORLD[id][1]=="fold_green":
			outer=id
			break
	t.check(outer!="","coverall for wet season")
	if outer:
		g.slots.shirt="world";g.slots.trousers="world";g.slots.shoes="world"
		g.slots[outer]="top";g.slots.winter_pants="legs";g.slots.boots="feet"
		for n in [100,14]:
			for id in [outer,"winter_pants","boots"]:w.set_value(id,n)
			g.refresh()
			await t.wait_frames(3)
			await model_photo("coat"+str(n),Vector3(.0,1.21,.0),Vector3(-.364,.07,1.062),36.)
			await model_photo("denim"+str(n),Vector3(.0,.511,.0),Vector3(.29,.11,1.024),39.)
			await model_photo("boots"+str(n),Vector3(.0,.117,.0),Vector3(-.365,.14,.624),29.)
	g.ui.show()

func run():
	await start("armory","age")
	g.running_tests=true;g.field_test=false
	f=g.guns;w=g.upkeep;kit=g.kit;tools=w.kits
	await calendar(6,704.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	clean=g.slots.duplicate();keep=g.quick.duplicate()
	original=w.record();sole_copy=kit.soles.duplicate()
	arsenal_age()
	wardrobe_age()
	avatar_age()
	if photos:
		light_room()
		for id in ["ns_gold","ns_akm","sling1","pistol_duty"]:await study(id)
		studio.free()
		await panels()
	end()
