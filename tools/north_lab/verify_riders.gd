extends "res://verify_polar_trip.gd"
# Separate, disposable profile. Visit both retail locations, fit the hero,
# exercise today's inventory and read older snapshots from a local file.
func run():
	await start("lite","road")
	s=g.riding
	await calendar(152,925.)
	if OS.get_cmdline_user_args().has("--clothes"):
		await try_on()
		await shops()
	elif OS.get_cmdline_user_args().has("--carry"):
		await handling()
	elif OS.get_cmdline_user_args().has("--weathered"):
		await weathered()
	else:
		await sites()
		await inventory()
	end()

func inventory():
	var first=readback()
	t.check(s.stock.size()==11 and s.KEY.size()==8 and first.roadwear==1,"stable article and placement IDs")
	var warm=g.kit.insulation()
	for id in s.stock:
		var row=s.spec(id)
		var c=g.drops[id].get_child(0).get_node("Body")
		var tri=c.mesh.surface_get_array_index_len(0)/3
		var steps=c.mesh.get_meta("lod_triangles")[0]
		print("FABRIC ",s.stock[id]," ",tri," -> ",steps," droph ",g.drop_height(id))
		t.check(c.material_override.get_shader_parameter("catalogue")==9+s.kind(id) and steps.size()>=1,"individual fold and LOD "+id)
		t.check(g.ui.icon_for(id).get_width()==72,"photo card "+id)
		t.check(g.kit.allowed(id,row[3]) and not g.kit.allowed(id,"vest") and not g.kit.allowed(id,"head"),"slot "+id)
		t.check((id in g.kit.cloths)==(s.kind(id) in [3,7]),"textile suitability "+id)
		var mass=g.burden.weigh(g,id)
		g.kit.wet[id]=65.
		s.sync(g)
		t.check(c.material_override.get_shader_parameter("wet_stage")==2,"individual surface moisture "+id)
		for other in s.stock:
			if other==id or s.stock[other]!=s.stock[id]:continue
			var peer=g.drops[other].get_child(0).get_node("Body")
			t.check(peer.material_override.get_shader_parameter("wet_stage")==0,"separate surfaces "+other)
		t.check(absf(mass-row[2])<.001 and g.burden.weigh(g,id)>mass,"water weight "+id)
		g.kit.wet[id]=0.
		s.sync(g)
		t.check(c.material_override.get_shader_parameter("wet_stage")==0,"dried surface "+id)
		t.check(g.drops[id].has_node("HemContact") and (g.drops[id].basis.z.z<.0)==id.ends_with("_dealer"),"counter facing "+id)
		into_pack(id)
		g.use(id)
		t.check(g.slots[id]==row[3] and g.active!=id,"wear through use "+id)
		t.check(g.kit.coat_worn() and g.actor.scale==Vector3.ONE,"long sleeve, neutral build "+id)
		if row[3]=="legs":t.check(g.kit.long_pants(),"long lower "+id)
		if row[3]=="hands":t.check(g.kit.protective_hands(id) and g.kit.hand_dye(id)==row[5],"padded palms "+id)
		for i in g.skin.mesh.get_surface_count():
			var part=g.skin.mesh.surface_get_material(i).resource_name
			if part!={"top":"Shirt","legs":"Shorts","hands":"Gloves"}[row[3]]:continue
			var mat=g.skin.get_active_material(i)
			if part=="Gloves":t.check(mat.get_shader_parameter("road_mitts"),"wrist binding "+id)
			else:t.check(mat.get_shader_parameter("road_cut")==s.kind(id),"on-body binding "+id)
		t.check(g.kit.insulation()>warm,"wearable insulation "+id)
	var sewing="mend_arcade"
	into_pack(sewing)
	g.active=""
	var jacket="nr_blouson_dealer"
	var condition=g.kit.insulation()
	g.upkeep.damage(jacket,58.)
	t.check(g.upkeep.grade(jacket)>0 and g.kit.insulation()<condition,"wear changes insulation")
	t.check(g.upkeep.service(sewing,jacket) and g.upkeep.kits.charges[sewing]==3,"mending uses needle case")
	g.upkeep.damage("nr_leathers_dealer",18.)
	g.kit.wet.nr_trail_dealer=59.
	var saved=readback()
	g.kit.wet.nr_trail_dealer=0.
	g.hp=32
	g.restore(PATH)
	t.check(g.hp!=32 and g.kit.wet.nr_trail_dealer==59. and g.kit.equipped("hands")=="nr_gloves_dealer","glove and wet knee restored")
	t.check(g.upkeep.health.nr_leathers_dealer==82. and g.upkeep.kits.charges[sewing]==3,"mending and garment wear persist")
	t.check(g.slots==saved.items and g.kit.equipped("top")=="nr_blouson_dealer","all placed and owned states round trip")
	for mode in ["duplicate","absent","bad_wet","no_wet","mixed","version"]:
		var bad=saved.duplicate(true)
		match mode:
			"duplicate":bad.scene.drops.nr_gloves_dealer=[.0,.0,.0]
			"absent":bad.items.erase("nr_gloves_dealer")
			"bad_wet":bad.clothes.wet.nr_black_55=-1.
			"no_wet":bad.clothes.wet.erase("nr_run_55")
			"mixed":bad.erase("roadwear")
			"version":bad.roadwear=2
		write_case(bad)
		g.hp=26
		g.restore(STAGE)
		t.check(g.hp==26 and g.kit.wet.nr_trail_dealer==59. and g.slots==saved.items,"atomic rejection "+mode)
	first.erase("roadwear")
	for id in s.stock:
		first.items.erase(id);first.scene.drops.erase(id);first.clothes.wet.erase(id);first.upkeep.points.erase(id)
	var leak=first.duplicate(true)
	leak.upkeep.points.nr_black_55=32.
	write_case(leak)
	g.restore(STAGE)
	t.check(g.hp==26 and g.slots==saved.items,"refuse mixed old and new wear points")
	write_case(first)
	g.restore(STAGE)
	t.check(g.hp!=26 and g.kit.equipped("top")=="shirt","old field snapshot")
	for id in s.stock:t.check(g.slots[id]=="world" and g.kit.wet[id]==0. and g.upkeep.health[id]==100. and g.drops[id].position.distance_to(s.SITES[id][1])<.002,"migrate exactly once "+id)
	var old=readback()
	g.restore(PATH)
	t.check(old.items==g.slots and old.roadwear==1,"save upgraded stock again")

func shops():
	g.pawn.hide()
	var store=s.BOUTIQUE
	await warp(store+Vector3(.07,.02,3.))
	await show_at("table",store+Vector3(-.793,1.631,3.307),store+Vector3(.33,.76,4.96),47.)
	var shop=s.TRADE
	await warp(shop+Vector3(8.824,.03,5.36))
	await show_at("dealer",shop+Vector3(7.92,1.582,4.335),shop+Vector3(8.791,1.026,7.19),51.)
	await show_at("dealer_near",shop+Vector3(9.41,1.677,6.361),shop+Vector3(9.204,.904,7.156),50.)

func handling():
	await warp(Vector3(.02,.03,2.11))
	fp=grip(g.hand_view);field=grip(g.actor)
	g.pawn.show()
	g.yaw=.0;g.pawn.rotation.y=.0;g.pitch=-.191
	g.first=true
	for key in s.KEY+["sewing_case","cleaning_case"]:
		var box=key.ends_with("_case")
		var id="mend_desk" if key=="sewing_case" else "clean_patrol" if box else s.stock.find_key(key)
		await equip(id)
		t.check(fp and field and g.active==id and g.pov_prop and g.hand_prop,"carry "+key)
		if not box:
			g.kit.wet[id]=85.
			s.sync(g)
			for obj in [g.pov_prop,g.hand_prop]:
				t.check(not obj.has_node("HemContact") and obj.get_child(0).get_node("Body").material_override.get_shader_parameter("wet_stage")==3,"wet hands "+key)
			g.kit.wet[id]=0.
			s.sync(g)
		for left in [false,true]:
			if left!=g.left_hand:press(KEY_Y)
			await frame(.47)
			var bounds=(g.cam.global_transform.affine_inverse()*g.pov_prop.global_transform)*g.pov_prop.get_meta("hand_box")
			t.check(bounds.end.z<-.05 and fp.primary_error<.018 and field.primary_error<.018,"eye and wrist "+key+" "+str(left))
			if not box:t.check(fp.support_error<.018 and field.support_error<.018,"cradle "+key+" "+str(left))
			else:t.check(not fp.cargo.pair and not field.cargo.pair,"case pinched at rim "+key+" "+str(left))
			if not left:await picture("hold_"+key)
			if left:press(KEY_Y)
		g.preview(id)
		g.timeline(.68)
		await frame(.16)
		await frame(.17)
		await picture("read_"+key)
		close_action()
		g.slots[id]="world"

func try_on():
	await warp(Vector3(6.5,.04,-42.))
	var direct=air.sun_dir.slide(U).normalized()
	var turn=Vector3.FORWARD.signed_angle_to(direct,U)-.25
	g.first=false
	g.yaw=turn;g.pawn.rotation.y=turn
	g.ui.hide();g.pawn.show()
	var initial=g.slots.duplicate()
	g.identity.casting.seed=9735241
	for i in 4:
		var style=g.identity.choose(i%2,int(i/2))
		style.id=i%2
		style.hair=[4,3,0,8][i]
		style.beard=0
		g.identity.fitted=true
		g.identity.use_style(style)
		g.slots=initial.duplicate()
		g.slots.merge({"shirt":"p0","trousers":"p2","glove":"world","cap":"world","ruck":"world"},true)
		var order=[0,1,2,3][i]
		var coat=s.stock.find_key(s.KEY[order])
		var pant=s.stock.find_key(s.KEY[[5,4,6,6][i]])
		g.slots[coat]="top"
		g.slots[pant]="legs"
		if i<2:g.slots.nr_gloves_dealer="hands"
		g.actor_change()
		g.first=false
		g.actor.show()
		g.hand_view.hide()
		g.anim.play("idle",0.);g.anim.seek(.28,true);g.anim.pause()
		g.looks.fix_lids(.0)
		g.body_shadow.sync(g)
		await t.wait_frames(3)
		for morph in ["Chest","Build","Frame"]:
			t.check(g.skin.get_blend_shape_value(g.skin.find_blend_shape_by_name(morph))==0.,"locked body "+morph+str(i))
		t.check(g.actor.scale==Vector3.ONE and g.kit.equipped("top")==coat and g.kit.equipped("legs")==pant,"fitted complete suit "+str(i))
		await detail("stand"+str(i),turn,Vector3(.41,.031,-2.762),.903)
		await detail("front"+str(i),turn,Vector3(.275,.028,-1.276),1.341)
		await detail("back"+str(i),turn,Vector3(-.885,.19,1.416),1.237)
		if i<2:
			g.slots.ng_plate_hangar="vest";g.slots.ng_cross_apron="head";g.slots.ruck="pack"
			g.refresh()
			t.check(g.skin.get_node("ProtectiveVest").visible and g.looks.head.has_node("ProtectiveHeadgear"),"independent helmet and armour "+str(i))
			await detail("armour"+str(i),turn,Vector3(.961,.122,-1.536),1.333)
			var gun="sling1"
			g.active=gun;g.slots[gun]="p1";g.refresh()
			g.guns.tick(.91)
			g.first=true;g.yaw=turn;g.pitch=-.133
			for n in 5:
				g.guns.tick(.11);g.pose(.11)
				await frame(.11)
			var palette=g.guns.arms_palette
			t.check(palette.materials.size()==2 and palette.sleeves.size()==2,"both arm and glove views "+str(i))
			for mat in palette.materials:
				t.check(mat.get_shader_parameter("road_mitts") and mat.get_shader_parameter("limb_kind")==3,"matching gauntlet material "+str(i))
			for mat in palette.sleeves:
				t.check(mat.get_shader_parameter("road_cut")==i+1,"matching sleeve material "+str(i))
			await picture("aim"+str(i))
			g.first=false;g.active="";g.slots[gun]=initial[gun]
			g.refresh()
		g.ui.hide()

func detail(id,turn,offset,h):
	if not photos:return
	var bone=g.rig.find_bone("spine_03")
	var aim=g.rig.global_transform*(g.rig.get_bone_global_pose(bone)*g.rig.get_bone_global_rest(bone).affine_inverse()*Vector3(.0,h,-.037))
	g.cam.fov=40.
	g.cam.near=.016
	g.cam.look_at_from_position(aim+offset.rotated(U,turn),aim)
	await t.wait_frames(3)
	await picture(id)

func check_finish(prop,id,damp):
	var part=prop.get_child(0).get_node("Body")
	var expected=g.FinishAge.state(g,id)
	t.check(prop.get_meta(&"worn_finish",Vector2.ZERO)==expected,"object "+id)
	t.check(part.material_override.get_shader_parameter("wet_stage")==damp,"wet stage "+id)
	if photos:
		var seen=part.get_instance_shader_parameter(&"field_age")
		t.check((seen==null and expected==Vector2.ZERO) or (seen is Vector2 and seen.is_equal_approx(expected)),"renderer marks "+id)

func weathered():
	var shop=s.TRADE
	var origin=g.WORLD.nr_black_dealer[2]
	await warp(shop+Vector3(8.824,.03,5.36))
	var view=origin+Vector3(.076,.517,-.364)
	var target=origin+Vector3(.0,.073,.0)
	await show_at("leather_new",view,target,41.)
	var keep=g.slots.duplicate()
	for id in s.stock:
		g.slots=keep.duplicate()
		g.active=""
		g.kit.wet[id]=85.
		g.upkeep.set_value(id,20.)
		g.refresh()
		check_finish(g.drops[id],id,3)
		for other in s.stock:
			if id!=other and s.stock[id]==s.stock[other]:check_finish(g.drops[other],other,0)
		if id=="nr_black_dealer":
			await show_at("leather_used",view,target,41.)
		into_pack(id)
		check_finish(g.pov_prop,id,3)
		check_finish(g.hand_prop,id,3)
		g.use(id)
		var slot=s.spec(id)[3]
		var parts={"top":["Shirt","Forearm"],"legs":["Shorts"],"hands":["Gloves"]}[slot]
		var reached=0
		for i in g.skin.mesh.get_surface_count():
			var name_=g.skin.mesh.surface_get_material(i).resource_name
			if name_ not in parts:continue
			var shader=g.skin.get_active_material(i)
			t.check(shader.get_shader_parameter("fray")==g.FinishAge.state(g,id),"worn finish "+id+"/"+name_)
			reached+=1
		t.check(reached==parts.size() and g.kit.equipped(slot)==id,"all matching panels "+id)
		g.upkeep.set_value(id,100.)
		g.kit.wet[id]=.0
		s.sync(g)
		check_finish(g.drops[id],id,0)
