extends "res://verify_curfew.gd"
const Anvil=preload("res://fever_anvil.gd")

func run():
	await start("foundry","foundry")
	e=g.encounter;loot=e.remains;closet=loot.wardrobe
	e.restore({});e.populate()
	await calendar(10,754.)
	air.set_weather(g,0,true)
	migration(5,"anvil_apron")
	var origin=save_state()
	var roster=S.CITY.duplicate()
	roster.merge(S.DEPOT);roster.merge(S.West.build())
	for id in Anvil.POSTS:
		var z=await walk_track(id,roster[id])
		if not z:continue
		z.model.approach(2.)
		t.check(z.combat.anvil() and z.model.fit.suit=="anvil" and loot.title(id).ends_with("巨臂者"),"identity "+id)
		t.check(z.kind==2 and z.pace_limit()<1. and z.pace_limit()<z.SPEED[2],"deliberate step "+id)
		print("POST ",id," ",z.position," gear ",z.model.occupation)
		z.model.fit.show_level(0)
		z.rotation.y=.0
		z.model.pose("idle",.0,.0,.4)
		if id in ["anvil_apron","anvil_works","west_anvil_yard"]:
			await show_at(id,z.position+Vector3(-1.578,1.289,-3.57),z.position+U*.956,34.4)
		z.damage("arm",12,false,2)
		t.check(z.cuts==2 and z.attack=="横挠","loss of left "+id)
	t.check(load_copy(origin),"return to original roster")
	e.populate()
	for id in ["anvil_works","west_anvil_ward"]:
		casualty(id,p)
		if not g.inspection or not g.ui.pockets_on:end();return
		var key=closet.sets[id].keys_by_bit[Gear.COAT]
		t.check(loot.take(key),"take outer jacket "+id)
		g.toggle_bag()
		var body=loot.subject(id)
		t.check(body.fit.sections[0]=="anvil_under","preserve muscle under garment "+id)
		var data=save_state()
		t.check(load_copy(data) and g.slots[key]!="used","own the recovered coat "+id)
		e.populate();loot.tick(e,.31)
		body=loot.subject(id)
		t.check(body and body.fit.sections[0]=="anvil_under" and body.combat.anvil() and (int(closet.stripped.get(id,0))&Gear.COAT)!=0,"corpse after load "+id)
		t.check(load_copy(origin),"reset after "+id)
		e.populate()
	end()
