extends "res://verify_curfew.gd"
const Bridge=preload("res://fever_bridge.gd")

func run():
	await start("underpass","underpass")
	e=g.encounter;loot=e.remains;closet=loot.wardrobe
	e.restore({});e.populate()
	await calendar(10,754.)
	air.set_weather(g,0,true)
	migration(3,"bridge_mall")
	var origin=save_state()
	var roster=S.CITY.duplicate()
	roster.merge(S.West.build())
	for id in Bridge.SITES:
		var z=await walk_track(id,roster[id])
		if not z:continue
		t.check(z.combat.bridging() and z.kind==5 and loot.title(id).ends_with("仰行者"),"identity "+id)
		t.check(z.model.head_point().y<z.position.y+.87,"body remains low "+id)
		if id in ["bridge_mall","west_bridge_hill"]:
			z.rotation.y=.0;z.model.approach(3.)
			z.model.fit.show_level(0)
			z.model.blend=1.
			z.model.pose("chase",.45,3.7,.06)
			await show_at(id,z.position+Vector3(-2.36,.713,-1.356),z.position+Vector3.UP*.405,30.4)
		z.damage("leg",3,true,8)
		t.check(z.cuts==8 and z.low,"disable left heel "+id)
	t.check(load_copy(origin),"restore start of inspection")
	e.populate()
	var id="bridge_mall"
	casualty(id,p)
	if not g.inspection or not g.ui.pockets_on:end();return
	var key=closet.sets[id].keys_by_bit[Gear.COAT]
	t.check(loot.take(key),"recover coat")
	g.toggle_bag()
	var head=loot.subject(id).head_point()
	var data=save_state()
	t.check(load_copy(data) and g.slots[key]!="used","recovered coat saved")
	e.populate();loot.tick(e,.31)
	t.check(loot.marks.has(id) and (int(closet.stripped.get(id,0))&Gear.COAT)!=0,"no duplicate coat")
	var body=loot.subject(id)
	t.check(body and body.combat and body.combat.bridging() and head.distance_to(body.head_point())<.034,"body stays on back across load")
	end()
