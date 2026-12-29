extends "res://verify_worn.gd"
const Street=preload("res://city_thread.gd")

func garment(part,which):
	for i in g.skin.mesh.get_surface_count():
		var mat=g.skin.get_active_material(i)
		if g.skin.mesh.surface_get_material(i).resource_name==part:
			var a=mat.get_shader_parameter("avenue") if mat is ShaderMaterial else null
			t.check(a==which,"player surface "+part+" #"+str(which)+" actual "+str(a))
			return
	t.check(false,"missing material "+part)

func run():
	await wardrobe_test("citywear",Street.LANDMARKS,18)
	end()

func wardrobe_test(flag,selection,num_icons):
	await start(flag,flag)
	e=g.encounter;loot=e.remains;closet=loot.wardrobe
	e.restore({});e.populate()
	await calendar(10,798.)
	air.set_weather(g,0,true)
	var origin=save_state()
	var original=g.identity.style.duplicate(true)
	var swatches={}
	for id in selection:
		var ix=selection[id]
		var row=closet.sets[id]
		t.check(row.avenue==ix,"consistent catalog "+id)
		var z=casualty(id,p)
		if not g.inspection or not g.ui.pockets_on:return
		for bit in [Gear.COAT,Gear.LEGS,Gear.SHOES]:
			var key=row.keys_by_bit[bit]
			var item=closet.catalog[key]
			t.check(g.ui.icon_for(key)!=null and item.avenue==ix and (bit==Gear.SHOES or item.name==Street.LOOKS[ix][int(bit==Gear.LEGS)]),"entry "+key)
			t.check(loot.take(key),"take "+key)
			var prop=g.drops[key].get_child(0)
			t.check(prop is MeshInstance3D and prop.mesh.resource_name.begins_with("folded_") and is_equal_approx(prop.mesh.get_aabb().size.y*prop.scale.y,item.height),"dropped garment "+key)
			t.check(prop.material_override.get_shader_parameter("avenue")==ix,"undamaged loose dye "+key)
			swatches[g.ui.icon_for(key)]=true
			g.use(key)
			t.check(g.kit.equipped(item.slot)==key,"equip "+key)
		var cloth=z.model.fit
		t.check(not is_instance_valid(cloth.over) or cloth.over.mesh==null,"skirt left body "+id)
		g.ui.redraw_bag()
		g.toggle_bag()
		var packed=save_state()
		t.check(load_copy(packed) and g.kit.equipped("legs")==row.keys_by_bit[Gear.LEGS] and g.kit.equipped("top")==row.keys_by_bit[Gear.COAT],"reload "+id)
		for rig_type in [1,0]:
			g.identity.use_style(original if rig_type==original.id else g.identity.choose(rig_type))
			g.actor_change()
			g.toggle_bag()
			g.ui.redraw_bag()
			garment("Shorts",ix)
			garment("Shirt",ix)
			t.check(g.legs.skirt==ix and g.kit.upper.albedo_color!=Color.WHITE,"footwear and hem "+id)
			t.check(g.kit.long_pants() and g.female==bool(rig_type),"cuff fit "+str(rig_type))
			await snap("avenue"+str(ix)+"_"+str(rig_type))
			g.toggle_bag()
		if original.id!=0:g.identity.use_style(original);g.actor_change()
		t.check(load_copy(origin) and not g.kit.equipped("legs").begins_with("wear_"),"reset "+id)
		e.populate();loot.tick(e,.31)
		t.check(g.legs.skirt==-1,"end panel clearance "+id)
	t.check(swatches.size()==num_icons,"distinct coats, lower garments and boots "+str(swatches.size()))
