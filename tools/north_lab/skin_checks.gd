extends RefCounted

static func surface(body,label):
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(i).resource_name==label:return i
	return -1

static func extent(body,part,key):
	var i=surface(body,part)
	var src=body.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
	var target=body.mesh.surface_get_blend_shape_arrays(i)[body.find_blend_shape_by_name(key)][Mesh.ARRAY_VERTEX]
	var peak=0.
	for k in src.size():peak=maxf(peak,src[k].distance_to(target[k]))
	return peak

static func run(t):
	var g=t.g
	var who=g.identity
	var body=g.skin
	var id=who.style.id
	var label=who.display_name(id)
	var ui=g.studio()
	t.check(who.NAMES.size()==2 and who.LIMITS.id==1 and body.visible,"only two survivor bases "+label)
	t.check(body.mesh.surface_get_array_len(surface(body,"Shirt"))>574,"shirt gained front topology "+label)
	for part in ["Face","Jacket","Shorts","Shin","Forearm","Gloves","Shoes"]:
		t.check(extent(body,part,"Chest")<.00001,"chest independent of "+part+" "+label)
	t.check(extent(body,"Shirt","Chest")>.024,"anterior ribcage displacement "+label)
	t.check(extent(body,"Face","Frame")==0. and extent(body,"Face","Build")==0.,"weight and frame do not rescale skull "+label)
	for feature in ["Eyes","Ears","Jaw","Brow","Nose"]:
		t.check(extent(body,"Face",feature)>.001 and extent(body,"Shirt",feature)==0.,"independent "+feature+" "+label)
	for part in ["Shirt","Forearm","Shin","Shorts"]:
		t.check(extent(body,part,"Build")>.009 and extent(body,part,"Frame")>.0005,"regional weight and stature width "+part+" "+label)
	var lens=ui.camera.size
	var face=ui.camera.position
	var original=ui.draft.duplicate()
	for k in [0,4]:
		ui.draft.chest=k
		ui.refresh_person()
		var display=ui.display.get_node(g.actor.get_path_to(g.skin))
		var channel=display.find_blend_shape_by_name("Chest")
		t.check(display.get_blend_shape_value(channel)==0. and ui.draft.chest==2 and display.mesh==g.skin.mesh and ui.camera.size==lens and ui.camera.position==face,"fixed chest does not reframe portrait "+label+str(k))
	for k in [155,195]:
		ui.draft.merge({"height":k,"weight":4 if k==195 else 0,"tattoo":5,"skin":4,"outfit":3},true)
		ui.refresh_person()
		var sk=ui.display.get_node(g.actor.get_path_to(g.rig))
		var modifier=sk.get_node("Stature")
		sk.reset_bone_poses()
		modifier._process_modification()
		var head=sk.find_bone("head")
		var delta=sk.get_bone_global_pose(head).origin.y-sk.get_bone_global_rest(head).origin.y
		var foot=sk.find_bone("foot_r")
		var planted=sk.get_bone_global_pose(foot).origin.y-sk.get_bone_global_rest(foot).origin.y
		t.check(ui.display.scale.is_equal_approx(Vector3.ONE) and absf(delta)<.002 and absf(planted)<.002 and ui.draft.height==179 and ui.draft.weight==2,"neutral rig with old height "+str(k)+" "+label)
		sk.reset_bone_poses()
		var forearm=g.skin.get_active_material(surface(g.skin,"Forearm"))
		var shirt=g.skin.get_active_material(surface(g.skin,"Shirt"))
		t.check(forearm.get_shader_parameter("tattoo")==5 and forearm.get_shader_parameter("tone")==Color(who.SKINS[4]) and shirt.get_shader_parameter("tone")==Color.WHITE and shirt.get_shader_parameter("outfit")==3,"skin ink and shirt dye isolated "+label+str(k))
	for k in 10:
		var cut=g.looks.hair.get_child(k)
		t.check(cut.mesh.get_surface_count()>0 and cut.get_aabb().size.x>.1,"real hairstyle "+str(k)+" "+label)
	ui.draft=original
	ui.refresh_person()
	if id==0:legacy(t)

static func legacy(t):
	var who=t.g.identity
	for id in 38:
		var old=who.choose(id)
		old.id=id;old.life=14
		for key in who.NEW_FIELDS:old.erase(key)
		var copy=old.duplicate()
		var parsed=who.normalized(old)
		var female=id in [1,6,7,9,10,12] or (id>=14 and id<26)
		t.check(old==copy and who.checked({"survivor":old,"female":female}) and parsed.id==int(female) and parsed.life==14 and parsed.eyes==2 and parsed.weight==2 and not parsed.tattoo,"migrate without changing source "+str(id))
	for key in who.NEW_FIELDS+["id","hair","height","chest"]:
		var bad=who.choose(0)
		bad[key]=who.LIMITS[key]+1
		t.check(who.normalized(bad).is_empty(),"reject invalid "+key)
	var partial=who.choose(1)
	partial.erase("weight")
	t.check(who.normalized(partial).is_empty(),"partial new body cannot be mistaken for a legacy save")
	var valid=true
	for step in 80:
		var d=who.roll()
		if d.id not in [0,1] or who.normalized(d)!=d or d.height!=179 or d.weight!=2 or d.chest!=2:valid=false
	t.check(valid,"respawn only creates valid new bodies")
