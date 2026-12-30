extends "res://housing_checks.gd"

const STAIR=preload("res://landing.gd")

func run(suite):
	t=suite
	g=t.g
	g.cancel();g.play.clear();g.play.posture(0,true)
	g.slots=g.play.defaults.items.duplicate()
	g.quick=["","","","",""];g.active="";g.first=true;g.field_test=false
	g.street.restore({});g.guns.restore({});g.refresh()
	g.zone.daylight(false);g.kit.weather(false)
	t.press_key(KEY_F5)
	var before=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	var old=before.duplicate(true)
	# This historical fixture predates lootable clothes and their stock rows.
	old.erase("pockets")
	if old.has("infected"):old.infected.erase("fallen")
	for id in g.encounter.remains.reserved:
		old.items.erase(id);old.opened.erase(id)
		old.scene.drops.erase(id);old.clothes.wet.erase(id)
	# P3K predates the service yard. Its inventory predates these seven IDs.
	old.erase("market")
	for id in g.region.port.market.goods:
		old.items.erase(id);old.scene.drops.erase(id)
		old.opened.erase(id);old.loads.erase(id)
	old.erase("forecourts")
	for id in g.region.stations.store.stock:
		old.items.erase(id);old.scene.drops.erase(id)
		old.opened.erase(id);old.loads.erase(id)
	old.erase("service")
	old.erase("fuel")
	old.erase("motor")
	old.erase("cedar")
	old.erase("home06")
	old.erase("dock")
	old.erase("arcade")
	for id in g.region.port.arcade.goods:
		old.items.erase(id);old.scene.drops.erase(id)
		old.clothes.wet.erase(id);old.clothes.soles.erase(id)
	old.erase("freight");old.opened.erase("can_freight")
	for id in g.region.port.freight.STOCK:old.items.erase(id)
	old.erase("quay");old.loads.erase("pet_quay")
	for id in g.region.port.QUAY.Shop.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	old.opened.erase("can_dock");old.loads.erase("pet_dock")
	for id in g.region.port.dock.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	old.opened.erase("can_cedar");old.loads.erase("pet_cedar")
	for id in g.region.cedar.home.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
		old.clothes.wet.erase(id);old.clothes.soles.erase(id)
	for id in g.region.cedar.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	for id in g.motor.IDS:
		old.items.erase(id);old.scene.drops.erase(id)
	old.erase("port");old.opened.erase("can_res");old.opened.erase("can_port");old.loads.erase("pet_port")
	for id in g.region.port.goods:
		old.items.erase(id);old.scene.drops.erase(id)
	for id in g.region.stations.litres:
		old.items.erase(id);old.scene.drops.erase(id)
	old.opened.erase("can_service")
	for id in g.street.MAINTENANCE.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	t.check(old.items.size()==before.items.size()-g.encounter.remains.reserved.size()-7-g.region.port.market.goods.size()-g.region.stations.store.stock.size()-g.region.stations.litres.size()-g.region.port.goods.size()-g.motor.IDS.size()-g.region.cedar.STOCK.size()-g.region.cedar.home.STOCK.size()-g.region.port.dock.STOCK.size()-g.region.port.QUAY.Shop.STOCK.size()-g.region.port.freight.STOCK.size()-g.region.port.arcade.goods.size(),"remove pockets, service, vehicle, cedar, dock, freight, arcade and workshop stock before reconstructing P3K")
	# No herd ledgers or extra meat slots existed in the ten-stove build.
	old.erase("herds")
	for n in range(6,preload("res://herd_range.gd").CUTS):
		old.items.erase("meat"+str(n));old.scene.drops.erase("meat"+str(n))
	# Strip exactly the P3O additions before reconstructing P3K below.
	# A partially stripped modern save must still be refused.
	for id in g.motor.garage.places:
		old.items.erase(id);old.scene.drops.erase(id)
	# This synthetic P3K save must predate the kitchen counters too.
	old.erase("wayside")
	for batch in preload("res://wayside.gd").POSTS:
		for id in batch:
			old.items.erase(id);old.scene.drops.erase(id);old.opened.erase(id);old.loads.erase(id)
			old.wild.ages.erase(id);old.wild.clocks.erase(id)
	old.erase("pantry")
	for id in preload("res://kitchen_stock.gd").POINTS:
		old.items.erase(id);old.scene.drops.erase(id);old.opened.erase(id)
	# A genuine ten-stove save predates the 27 instrument/aid items.
	# Do not loosen the 126-item discriminator in the production loader.
	old.erase("roadwear")
	for id in g.riding.stock:
		old.items.erase(id);old.scene.drops.erase(id);old.clothes.wet.erase(id)
	old.erase("guard")
	for id in g.outfitter.stock:
		old.items.erase(id);old.scene.drops.erase(id);old.clothes.wet.erase(id)
	old.erase("upkeep")
	for id in g.upkeep.kits.items:
		old.items.erase(id);old.scene.drops.erase(id)
	old.erase("polar")
	for id in g.supplies.stock:
		old.items.erase(id);old.scene.drops.erase(id);old.loads.erase(id)
	old.erase("cooler")
	for id in g.cooler.GLASS.keys()+g.cooler.CANS.keys():
		old.items.erase(id);old.scene.drops.erase(id);old.loads.erase(id)
	# This fixture predates both the precision mounts and the field armories.
	for id in g.guns.rack.spots:
		old.items.erase(id);old.scene.drops.erase(id)
	if old.guns.size()>2:old.guns[2].erase("rack")
	old.erase("fireline")
	if old.guns.size()>2:old.guns[2].erase("precision")
	for id in g.guns.Line.LENGTH:
		old.items.erase(id);old.scene.drops.erase(id)
	old.erase("quiet")
	for id in g.guns.quiet.PARTS:
		old.items.erase(id);old.scene.drops.erase(id)
	old.erase("stockroom")
	t.check(not g.street.valid(old.duplicate(true)),"modern boiler stock without timers is corrupt")
	old.street.erase("boiler")
	old.scene.fires.pop_back()
	old.scene.warmth.pop_back()
	for id in g.stockroom.nodes:
		old.items.erase(id);old.scene.drops.erase(id)
	old.scene.timers.resize(4)
	old.wild.timers.resize(6)
	old.scene.fires.pop_back()
	old.scene.warmth.pop_back()
	for id in GOODS.HEARTH:
		old.items.erase(id);old.scene.drops.erase(id)
	old.scene.fires[9]=[62.,true,true,true]
	old.scene.warmth[9]=.75
	old.p=[GOODS.HUT.STOVE.x,.004,GOODS.HUT.STOVE.z]
	old.scene.drops.cloth7=old.p.duplicate()
	t.write_fixture(old)
	var bytes=FileAccess.get_file_as_bytes(g.path_save())
	g.restore()
	var safe=GOODS.HUT.DOOR+Vector3(-1.55,.008,0)
	t.check(g.pawn.position.is_equal_approx(safe) and g.drops.cloth7.position.x<GOODS.HUT.PORCH.position.x and not g.life.enclosed(),"P3K survivor and old drop clear the new hut and porch")
	t.check(g.life.stoves[9].on and g.life.stoves[9].f==62. and g.life.residual[9]==.75 and not g.life.stoves[10].on and g.life.residual[10]==0.,"ten P3K fires and their warmth stay in order, new hut cold")
	t.check(not g.life.stoves[11].on and g.life.residual[11]==0. and not g.street.boiler.open,"legacy boiler starts cold and closed")
	var stocked=true
	for id in GOODS.HEARTH:
		stocked=stocked and g.slots[id]=="world" and g.drops[id].position.is_equal_approx(GOODS.HEARTH[id][1])
	t.check(stocked and bytes==FileAccess.get_file_as_bytes(g.path_save()),"P3K migration places all four hut supplies without rewriting the original")
	var early=old.duplicate(true)
	early.items.erase("winter_pants")
	t.check(early.items.size()==126,"historical P3K item count before migration")
	t.check(not g.street.valid(early.duplicate(true)),"one missing trouser ID is not a historical build")
	early.scene.drops.erase("winter_pants");early.clothes.wet.erase("winter_pants")
	t.check(g.street.valid(early) and g.play.load_state(early) and early.items.winter_pants=="world" and early.clothes.wet.winter_pants==0.,"early P3K build without thermal trousers")
	var bad_heat=old.duplicate(true)
	bad_heat.scene.warmth.pop_back()
	t.check(not g.play.load_state(bad_heat),"reject truncated P3K residual heat before padding")
	old.erase("climate")
	old.street.erase("upper")
	old.scene.fires.pop_back()
	old.scene.erase("warmth")
	for id in GOODS.SEWING:
		old.items.erase(id);old.scene.drops.erase(id);old.clothes.wet.erase(id)
	old.scene.fires[0]=[51.,true,true,true]
	var at=FLAT.ENTRY+Vector3(-1.,.003,-6.1)
	old.p=[at.x,at.y,at.z]
	old.scene.drops.cloth7=old.p.duplicate()
	t.write_fixture(old)
	bytes=FileAccess.get_file_as_bytes(g.path_save())
	g.restore()
	t.check(g.pawn.position.x>FLAT.ENTRY.x and g.drops.cloth7.position.x>FLAT.ENTRY.x and g.life.stoves[0].on and not g.life.stoves[9].on and g.life.stoves[0].f==51. and bytes==FileAccess.get_file_as_bytes(g.path_save()),"P3J arrival and old drop clear the stair, nine stoves upgraded read-only")
	t.check(g.life.stoves[10].f==0. and g.life.residual[9]==0. and g.life.residual[10]==0.,"both added stoves start cold on P3J")
	t.write_fixture(before);g.restore()
	await t.floor_start(FLAT.ENTRY+Vector3(0,.005,-2.9))
	var ok=place(STAIR.X,-4.3) and place(STAIR.X,-7.5)
	t.check(ok and g.pawn.position.y>1.4 and g.pawn.position.y<2.2,"continuous climb to middle tread "+str(g.pawn.position))
	t.press_key(KEY_F5)
	var mid=g.pawn.position
	g.pawn.position=g.START
	t.press_key(KEY_F9)
	t.check(g.pawn.position.distance_to(mid)<.02,"new saves can resume on mid stair")
	await t.wait_frames(2)
	ok=place(STAIR.X,-10.92) and place(.91,-10.92) and place(.91,-8.9)
	t.check(ok and absf(g.pawn.position.y-3.2)<.03 and g.life.enclosed(),"arrive at east apartment on foot "+str(g.pawn.position))
	aim(FLAT.ENTRY+STAIR.GATE+Vector3.UP*1.29)
	t.check(g.focused()=="home:11","second floor door prompt "+g.focused())
	t.press_key(KEY_F);g.timeline(1.);g.street.tick_doors(.95)
	await t.wait_frames(2)
	t.check(g.street.upper.open and g.street.upper.body.rotation.y< -1.5 and not g.street.flat.open,"east door opens independently")
	t.check(place(3.86,-9.95),"enter the apartment "+str(g.pawn.position))
	pickup("gauze_upper")
	t.check(place(3.86,-8.9) and place(9.35,-10.),"reach bedside table "+str(g.pawn.position))
	pickup("meds_upper")
	t.check(place(9.75,-9.26),"reach the foot of the bed")
	pickup("winter_pants")
	var thin=g.kit.insulation()
	t.check(g.move_item("winter_pants","legs") and g.owns("trousers") and g.kit.insulation()>thin+.2,"swap shorts for insulated trousers without losing pocket items")
	g.hp=46;g.use("meds_upper");g.timeline(1.86);g.use("gauze_upper")
	t.check(g.hp==73 and not g.owns("gauze_upper") and not g.owns("meds_upper"),"upstairs dressing and pills have independent uses")
	t.check(place(9.35,-8.9) and place(5.65,-3.85) and place(6.86,-3.85),"walk between table and bolts of cloth "+str(g.pawn.position))
	pickup("scissors_upper")
	t.check(place(4.15,-2.38),"walk to blue shirt "+str(g.pawn.position))
	pickup("cloth8")
	g.use("scissors_upper")
	t.check(g.inspection and g.active=="scissors_upper" and not g.owns("scissors"),"sewing shears open grooming without shop scissors")
	if g.inspection:g.toggle_bag()
	g.kit.select("cloth8")
	t.check(g.kit.recipe("cloth8","scissors_upper")=="cut" and g.kit.cut("cloth8","mitt") and g.owns("scissors_upper") and g.owns("mitt0"),"local shears turn the loose shirt into mittens")
	t.check(place(4.48,-3.77) and g.life.nearby()==9,"stove in sewing room "+str(g.pawn.position))
	g.wild.twigs=3;g.wild.bark=2
	for cmd in ["tinder","bark","light"]:g.life.fire_action(cmd)
	t.check(g.life.warm() and g.life.stoves[9].on,"upper stove accepts kindling, bark and improvised spark")
	t.press_key(KEY_F5)
	var record=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	g.street.restore({});g.pawn.position=g.START
	t.press_key(KEY_F9)
	t.check(g.street.upper.open and g.life.warm() and g.owns("mitt0") and g.owns("scissors_upper") and g.slots.cloth8=="used","return to lit sewing room without duplicated finds")
	t.check(g.slots.winter_pants=="legs" and g.owns("trousers"),"warm trousers and stored shorts survive reload")
	for key in ["upper","wet","fires","hut","warmth"]:
		var bad=record.duplicate(true)
		bad.hp=1
		if key=="upper":bad.street.upper=[1,6.]
		if key=="wet":bad.clothes.wet.cloth8=-1.
		if key=="fires":bad.scene.fires.pop_back();bad.scene.warmth.pop_back()
		if key=="hut":bad.items.erase("lighter_hut")
		if key=="warmth":bad.scene.warmth.pop_back()
		t.write_fixture(bad);g.restore()
		t.check(g.hp==73 and g.life.warm() and g.note=="审核存档不完整","bad upper "+key+" rejected without mutation")
	ok=place(5.65,-8.9) and place(.95,-10.91) and place(STAIR.X,-10.91) and place(STAIR.X,-4.3)
	t.check(ok and g.pawn.position.y<.04,"return down all 16 steps without falling or warping "+str(g.pawn.position))
	t.write_fixture(before);g.restore()
