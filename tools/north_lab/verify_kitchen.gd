extends "res://verify_homestead.gd"
const PAN=preload("res://kitchen_stock.gd")
const FILE="user://after_service.json"
const OLDER="user://before_service.json"
# Approach from the aisle, rather than standing on the worktop.
func approach(id,offset,base_y):
	var at_point=g.drops[id].position
	var spot=Vector3(at_point.x+offset.x,base_y+.037,at_point.z+offset.y)
	await at(spot)
	var dest=at_point+Vector3.UP*g.drop_height(id)*.51
	var before=g.identity.style.height
	g.first=true
	t.check(g.drops[id].is_visible_in_tree() and g.ui.icon_for(id)!=null,"visible stock "+id)
	for h in [155,195]:
		g.identity.style.height=h
		aim(dest)
		var ok=g.near(id) and g.focused()==id
		t.check(ok,"reach %d cm "%h+id)
		if not ok:print("MISS ",id," at ",g.eye()," -> ",dest," got ",g.focused()," cast ",g.cast(g.eye(),dest))
	g.identity.style.height=before
	aim(dest);g.prompts=g.action_hint(g.focused())
	await photo(id)
	t.press_key(KEY_F)
	advance_lock()
	t.check(g.owns(id) and not g.drops[id].visible,"take with F "+id)
	if not g.owns(id):return
	collected.append(id)
	if g.WORLD[id][1] in TOOLS.TOOLS:
		equip(id)
		t.check(g.street.weapon(id) and g.play.melee_damage()>20 and g.burden.weigh(g,id)>0.,"actual blade "+id)
		g.active="";g.refresh()

func older_save():
	t.check(g.store_game(FILE),"ordinary save")
	var d=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var prior=d.duplicate(true)
	prior.erase("pantry")
	for id in PAN.POINTS:
		prior.items.erase(id);prior.scene.drops.erase(id);prior.opened.erase(id)
	var f=FileAccess.open(OLDER,FileAccess.WRITE)
	f.store_string(JSON.stringify(prior));f.close()
	var source=FileAccess.get_file_as_bytes(OLDER)
	g.restore(OLDER)
	t.check(g.note.begins_with("已恢") and source==FileAccess.get_file_as_bytes(OLDER),"read-only import")
	for id in PAN.POINTS:
		t.check(g.slots[id]=="world" and g.drops[id].position.distance_to(PAN.POINTS[id][1])<.002,"old stock "+id)
	t.check(g.street.valid(prior) and g.street.valid(prior) and prior.items.size()==d.items.size(),"idempotent read")
	for fault in ["missing","invalid","partial","type","drop","duplicate","water","lid","moved"]:
		var bad=d.duplicate(true)
		match fault:
			"missing":bad.items.erase("cleaver_mess")
			"invalid":bad.pantry=2
			"partial":bad.erase("pantry")
			"type":bad.pantry=true
			"drop":bad.scene.drops.erase("paring_court")
			"duplicate":bad.items.cleaver_flat="p2"
			"water":bad.loads.paring_tea=true
			"lid":bad.opened.erase("can_b_family")
			"moved":bad.scene.drops.paring_studio=[INF,1.,3.]
		t.check(not g.street.valid(bad),"reject "+fault)

func run():
	g.set_physics_process(false)
	photos=album!="" and DisplayServer.get_name()!="headless"
	older_save()
	var shift=g.zone.shift
	shift.set_day(10);shift.set_time(742.);shift.set_weather(g,0,true);g.zone.paint_sky()
	await collect("ruck",Vector2(.334,.174))
	t.check(g.move_item("ruck","pack"),"wear pack")
	for id in PAN.POINTS:
		var offset=Vector2(.0,.812)
		var base_y=PAN.PORT.y
		match id:
			"paring_tea":offset=Vector2(.06,.915)
			"opener_tea":offset=Vector2(.034,.89)
			"can_c_table":offset=Vector2(-.714,-.283)
			"paring_studio":offset=Vector2(-.078,-.837)
			"paring_court","opener_court":offset=Vector2(.99,.076)
			"can_c_court":offset=Vector2(.937,.115)
			"cleaver_flat":base_y=PAN.BLOCK.y
			"paring_cedar":base_y=PAN.CEDAR.y
		await approach(id,offset,base_y)
	t.check(PAN.POINTS.keys().all(func(id):return id in collected),"all stations have usable supplies")
	if t.errors:return
	equip("can_c_table")
	click(MOUSE_BUTTON_LEFT,true);g.play.advance(.54);click(MOUSE_BUTTON_LEFT,false)
	t.check(g.lock=="open_can","cafe opener fits table tin")
	if g.lock:g.timeline(4.)
	t.check(g.opened.can_c_table and not g.opened.can_b_mess,"lids independent")
	g.food=20
	click(MOUSE_BUTTON_LEFT,true);g.play.advance(.29);click(MOUSE_BUTTON_LEFT,false)
	t.check(not g.lock and g.food==20,"short press leaves food intact")
	click(MOUSE_BUTTON_LEFT,true);g.play.advance(.56);click(MOUSE_BUTTON_LEFT,false)
	t.check(g.lock=="eat","long press starts eating")
	if g.lock:g.timeline(4.)
	t.check(g.food>20 and g.slots.can_c_table=="used","hold to eat")
	await at(g.START);g.active="";g.refresh()
	t.check(g.store_game(FILE),"write pantry")
	g.slots.paring_tea="world";g.drops.paring_tea.show()
	g.restore(FILE)
	await at(PAN.CAFE+Vector3(-6.6,.04,-6.))
	t.check(g.note.begins_with("已恢") and g.slots.can_c_table=="used","consumption persists")
	t.check(PAN.POINTS.keys().all(func(id):return g.slots[id]!="world" and not g.drops[id].visible),"no duplication on return")
