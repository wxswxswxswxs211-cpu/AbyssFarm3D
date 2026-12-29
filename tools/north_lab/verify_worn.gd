extends "res://verify_remains.gd"
const Gear=preload("res://issued_kit.gd")
const ID="camp_radio"
var closet

func casualty(id,at):
	var z=e.residents.get(id)
	if z==null:
		z=e.spawn(loot.places[id],at);e.outposts[id]=z
		e.register(z,id)
	z.position=at
	z.rotation.y=.0
	z.model.approach(2.)
	if id==ID:z.damage("torso",28,true,0,false,Vector3.INF,"side")
	z.damage("leg",600,true)
	z.tick(1.51)
	face(id)
	g.toggle_bag()
	t.check(g.inspection and g.ui.pockets_on and loot.selected==id,"review clothes "+id)
	return z

func worn(bit):
	return closet.sets[ID].keys_by_bit[bit]

func save_state():
	t.check(g.store_game(FILE),"record wardrobe")
	return JSON.parse_string(FileAccess.get_file_as_string(FILE))

func run():
	await start("worn","worn")
	e=g.encounter;loot=e.remains;closet=loot.wardrobe
	e.restore({});e.populate()
	await calendar(10,798.)
	air.set_weather(g,0,true)
	var baseline=g.WORLD.size()
	var earlier=save_state()
	t.check(closet.issued.is_empty() and not earlier.infected.has("stripped"),"sparse older save")
	var missing={}
	var total=0
	for id in closet.sets:
		var row=closet.sets[id]
		var slots={}
		for token in row.keys_by_bit.values():
			var info=closet.catalog[token]
			if info.slot in slots or token in g.slots or not g.ui.icon_for(token):missing[info.name]=true
			slots[info.slot]=true
		t.check(slots.size()<=6 and slots.size()>=3,"distinct slots "+id)
		total+=slots.size()
	print("CATALOG ",closet.sets.size()," / ",total," missing ",missing)
	t.check(total==closet.catalog.size() and missing.is_empty(),"every item has a thumbnail")
	var z=casualty(ID,p)
	if not g.inspection or not g.ui.pockets_on:end();return
	var keys=closet.remaining(ID)
	var vest=worn(Gear.PLATE)
	var helm=worn(Gear.HEAD)
	var shirt=worn(Gear.COAT)
	var trouser=worn(Gear.LEGS)
	var shoes=worn(Gear.SHOES)
	var mitt=worn(Gear.HANDS)
	var model=z.model
	var fit=model.fit
	t.check(g.ui.uid("wear0")==vest and g.ui.uid("wear1")==helm and keys.size()==6,"soldier has full suit")
	t.check(closet.condition(closet.catalog[vest])==82 and "82%" in g.ui.item_hint(vest),"previous battle damage")
	await snap("full")
	var before=g.pawn.position
	g.pawn.position+=Vector3.RIGHT*4.
	t.check(not loot.take(vest,"vest") and not g.slots.has(vest),"reject moved player")
	g.pawn.position=before
	t.check(not loot.take(vest,"head") and not loot.take(vest,"q1") and not loot.take(vest,"grip") and not loot.take(shirt,"top"),"reject shortcut, hand and occupied slot")
	var reserve=[]
	for group in 3:
		for free in g.kit.bins(group):
			if free not in g.slots.values():
				var filler="bulk_test_"+free
				reserve.append(filler);g.slots[filler]=free
	t.check(not g.bag_slot() and not loot.take(vest) and not vest in g.drops and closet.remaining(ID)==keys,"full pockets reject claim without instantiation")
	for filler in reserve:g.slots.erase(filler)
	g.ui.place_item(vest,"vest")
	t.check(g.kit.equipped("vest")==vest and g.rig.has_node("Salvage_vest") and not fit.gear.has_equipment(Gear.PLATE),"transfer plate to player")
	t.check(not loot.take(vest) and g.burden.weigh(g,vest)>6.0,"one weighted item")
	click("wear0")
	t.check(g.owns(helm) and not fit.gear.has_equipment(Gear.HEAD) and fit.frames[2].visible,"helmet off by double click")
	g.use(helm)
	t.check(g.kit.equipped("head")==helm and g.rig.has_node("Salvage_head") and not g.cap.visible and not g.looks.hair.visible,"helmet on by double click")
	for token in [shirt,trouser,mitt,shoes]:
		t.check(loot.take(token),"take "+token)
		g.use(token)
		t.check(g.kit.equipped(closet.catalog[token].slot)==token,"equip "+token)
	t.check(fit.sections[0]=="summer" and fit.gear.taken==123 and closet.remaining(ID).is_empty(),"appearance change without clone")
	t.check(g.kit.long_pants() and g.kit.coat_worn() and g.kit.soles[shoes]==100.,"sleeves wetness and soles")
	g.ui.redraw_bag()
	t.check(not g.ui.cells.wear0.visible and g.ui.worn_count.text=="已取空","clothing empty")
	t.check(g.kit.protective_hands(mitt) and g.kit.hand_dye(mitt)=="443e2c","issued gloves use dark hide")
	var arms=g.guns.arms_palette
	t.check(arms.sleeves.size()==2 and arms.materials.size()==2,"paired first-person and field arm materials ready")
	for sleeve in arms.sleeves:
		t.check(sleeve.get_shader_parameter("duty")==8 and sleeve.get_shader_parameter("limb_kind")==2,"woodland pattern carried through both cuffs")
	for mat in arms.materials:
		t.check(mat.get_shader_parameter("limb_kind")==3 and mat.get_shader_parameter("wrapped_palm") and mat.get_shader_parameter("base").is_equal_approx(Color("443e2c")),"recovered hide on both articulated hands")
	for tier in [2,1,0]:
		fit.show_level(tier)
		var foot=fit.gear.socks
		t.check(foot!=null and foot.mesh.resource_name.ends_with("sock"+str(tier)) and foot.skin==fit.book.skin and foot.material_override==fit.materials[0],"sock tier "+str(tier))
		var colors=foot.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var both=0
		for c in colors:both|=roundi(c.b*16.)
		t.check(both==12 and foot.mesh.get_aabb().size.y>.139,"cuffs and left/right removal tag "+str(tier))
	await snap("worn")
	g.toggle_bag()
	await show_at("underlayer",p+Vector3(1.1,1.39,-.55),model.joint("spine_02"),54.)
	var old_hp=g.hp
	e.recovery=0.;e.breathing_room=.0
	e.hurt(g.pawn.position+Vector3.BACK,20,10.,"抓伤","torso")
	t.check(g.hp<old_hp and g.hp>old_hp-20 and loot.protection.wear[ID][0]<82,"worn vest reduces claw")
	var carry=loot.protection.wear[ID].duplicate()
	e.recovery=.0
	e.hurt(g.pawn.position+Vector3.BACK,10,10.,"咬踝","leg")
	t.check(loot.protection.wear[ID]==carry,"no armor on ankle")
	e.recovery=.0
	e.hurt(g.pawn.position+Vector3.BACK,16,10.,"下砸","head")
	t.check(loot.protection.wear[ID][1]<100 and loot.protection.wear[ID][0]==carry[0],"independent helmet wear")
	var factory=g.outfitter
	var guard_slot=factory.condition.duplicate()
	t.check(factory.profile(g,vest)=="ng_plate" and factory.profile(g,helm)=="ng_mich" and factory.profile(g,mitt)=="","compatible profiles, with gloves excluded")
	t.check(g.kit.wet.has(vest) and "前后" in g.ui.item_hint(vest),"vest wetness and armour hint")
	var head_left=factory.strength(g,helm)
	t.check(factory.defend(g,"face",14)==[14,""] and factory.strength(g,helm)==head_left,"open face on recovered helmet")
	t.check(guard_slot==factory.condition and not factory.condition.has(vest),"factory stock and recovered ledger isolated")
	g.kit.soles[shoes]=47.;g.kit.wet[shirt]=39.;g.kit.wet[vest]=43.
	var care=g.upkeep
	for id in [shirt,trouser,mitt,shoes]:
		t.check(care.tracked(id) and care.fabric[id]==closet.catalog[id].slot,"cloth durability follows "+id)
	t.check(not care.tracked(vest) and not care.tracked(helm),"salvaged armor has only one ledger")
	var wear=care.value(shirt)
	care.damage(shirt,wear-23.5)
	t.check(care.grade(shirt)==care.SERIOUS and "严重损坏" in g.ui.item_hint(shirt),"issued shirt in condition strip")
	var data=save_state()
	t.check(e.valid(data) and g.street.valid(data) and g.play.load_state(data),"valid player kit")
	t.check(load_copy(earlier) and g.WORLD.size()==baseline and not g.slots.has(helm) and not g.kit.home.has(shoes),"load pre-transfer save")
	t.check(not care.tracked(shirt) and not care.tracked(shoes) and not care.health.has(shirt),"release wear on earlier save")
	var forged=data.duplicate(true)
	forged.upkeep.points.erase(shirt)
	t.check(not g.play.load_state(forged) and not care.tracked(shirt),"no missing transferred health")
	forged=data.duplicate(true)
	forged.upkeep.points[vest]=35.
	t.check(not g.play.load_state(forged),"no duplicate plate durability")
	forged=data.duplicate(true)
	forged.upkeep.points[trouser]=0.
	t.check(not g.play.load_state(forged),"cannot load ruined trousers in use")
	var previous=data.duplicate(true)
	previous.erase("upkeep")
	for id in care.kits.items:
		previous.items.erase(id)
		previous.scene.drops.erase(id)
	t.check(load_copy(previous) and care.value(shirt)==100. and care.value(shoes)==47.,"old transferred kit and soles migrate")
	if not load_copy(data):
		t.check(false,"reload collected suit");end();return
	e.populate();loot.tick(e,.32)
	t.check(g.WORLD.size()==baseline+6 and g.kit.equipped("vest")==vest and g.kit.soles[shoes]==47. and g.kit.wet[shirt]==39. and g.kit.wet[vest]==43.,"rebuild physical gear only once")
	t.check(care.value(shirt)==23.5 and care.value(shoes)==47.,"incoming wear precisely restored")
	var spool="mend_desk"
	var place=g.bag_slot()
	t.check(place!="","free slot for repair")
	if place:
		g.slots[spool]=place
		g.refresh()
		var charges=care.kits.charges[spool]
		t.check(care.service(spool,shirt) and care.value(shirt)==60. and care.kits.charges[spool]==charges-1,"repair issued fabric")
		t.check(not care.service(spool,helm) and care.kits.charges[spool]==charges-1,"no stitching a collected helmet")
		care.damage(shirt,99.)
		t.check(care.dead(shirt) and not g.kit.equipped("top") and not g.fits(shirt,"top"),"broken issued coat cannot remain on body")
		t.check(load_copy(data),"rewind isolated shirt check")
		e.populate();loot.tick(e,.32)
	t.check(loot.protection.wear[ID][0]==carry[0] and g.rig.has_node("Salvage_head"),"condition on reload")
	t.check(loot.subject(ID)!=null and loot.subject(ID).fit.gear.taken==123 and closet.remaining(ID).is_empty(),"stripped after re-entry")
	g.pawn.position+=Vector3.RIGHT*62.;loot.tick(e,.33)
	g.pawn.position=before;loot.tick(e,.33)
	t.check(loot.subject(ID)!=null and not loot.subject(ID).fit.gear.has_equipment(Gear.HEAD),"no replacement after streaming")
	for issue in ["missing","ghost","wet","wrong","invalid","no_body","alias","slot","discard","missing_foot","missing_arm"]:
		var bad=data.duplicate(true)
		match issue:
			"missing":bad.items.erase(helm)
			"ghost":bad.infected.stripped.erase(ID)
			"wet":bad.clothes.wet.erase(shirt)
			"wrong":bad.infected.stripped[ID]=127
			"invalid":bad.infected.stripped[ID]=5.9
			"no_body":bad.infected.fallen.erase(ID)
			"alias":bad.clothes.soles[helm]=10.
			"slot":bad.items[helm]="face"
			"discard":bad.items[vest]="used"
			"missing_arm","missing_foot":
				if "cuts" not in bad.infected:bad.infected.cuts={}
				bad.infected.cuts[ID]=4 if issue=="missing_foot" else 2
		t.check(not load_copy(bad) and g.WORLD.size()==baseline+6 and g.owns(vest),"reject before mutation "+issue)
	var car=data.duplicate(true)
	car.items[helm]="car0";car.motor.storage.car0=helm
	t.check(load_copy(car) and g.slots[helm]=="car0" and not g.rig.has_node("Salvage_head"),"car and helmet remain one object")
	var placed=data.duplicate(true)
	placed.items[helm]="world";placed.scene.drops[helm]=[p.x,p.y,p.z]
	placed.street.placed={helm:[.2,.0,.0]}
	t.check(load_copy(placed) and g.drops[helm].visible and g.drops[helm].position.distance_to(p)<.002,"placed object survives")
	var prop=g.drops[helm]
	var origin=prop.position
	prop.position=Vector3(0.,20.,2.822)
	var top=prop.position+Vector3.UP*.43
	var bottom=prop.position-Vector3.UP*.25
	var touch=factory.first(g,top,bottom)
	t.check(not touch.is_empty() and touch.item==helm,"ray tests placed, previously worn helmet")
	if not touch.is_empty():
		t.check(factory.first(g,top,bottom,{helm:true}).is_empty(),"do not collide twice with dropped shell")
		factory.hit(g,{"damage":28,"bodies":1},touch,"side")
		t.check(factory.strength(g,helm)<head_left and guard_slot==factory.condition,"loose bullet only scuffs recovered shell")
	prop.position=origin
	var change=data.duplicate(true)
	change.items[vest]="world"
	change.scene.drops[vest]=[p.x,p.y,p.z]
	change.items.ng_patrol="vest";change.scene.drops.erase("ng_patrol")
	t.check(load_copy(change) and factory.vest(g)=="ng_patrol" and not g.rig.has_node("Salvage_vest"),"native plate replaces former recovered vest")
	var hp_armor=factory.strength(g,vest)
	t.check(factory.defend(g,"chest",20)[0]<20 and factory.strength(g,vest)==hp_armor and factory.condition.ng_patrol<100.,"only equipped layer absorbs blow")
	var lower=data.duplicate(true)
	lower.infected.protection[ID][0]=12
	t.check(load_copy(lower) and is_equal_approx(g.drops[vest].get_child(0).material_override.get_shader_parameter("integrity"),.12),"restore changed damage on existing prop")
	var broken=data.duplicate(true)
	broken.infected.protection[ID][0]=0
	t.check(load_copy(broken) and factory.defend(g,"chest",20)==[20,""] and "已损坏" in g.label(vest),"ruined plate is wearable without absorption")
	t.check(load_copy(data),"restore worn")
	e.populate();loot.tick(e,.31)
	var original=g.identity.style.duplicate(true)
	for female_ in [not g.female,g.female]:
		# Visit the other rig, then restore the real appearance record.
		g.identity.use_style(original if int(female_)==original.id else g.identity.choose(int(female_)))
		g.actor_change()
		var layer=g.rig.get_node_or_null("Salvage_vest")
		t.check(layer and layer.skin==g.skin.skin and layer.mesh.resource_name.begins_with("issued_f" if female_ else "issued_m"),"player binding "+str(female_))
		g.toggle_bag();g.ui.redraw_bag()
		await snap("rig_"+str(female_))
		g.toggle_bag()
	t.check(g.identity.checked(data) and g.female==data.female,"return to original player after binding checks")
	g.pawn.position=before
	var other=casualty("watch_queue",p+Vector3.RIGHT*4.)
	var bag=closet.sets.watch_queue.keys_by_bit[Gear.PACK]
	t.check(loot.take(bag,"pack") and g.kit.bins(2).size()==18 and g.rig.has_node("Salvage_pack") and not g.kit.back[0].visible and not other.model.fit.gear.has_equipment(Gear.PACK),"tourist pack storage")
	await snap("pack")
	g.toggle_bag()
	var cook=casualty("dock_hall",p+Vector3.LEFT*4.)
	var apron=closet.sets.dock_hall.keys_by_bit[Gear.COAT]
	var hat=closet.sets.dock_hall.keys_by_bit[Gear.HEAD]
	t.check(loot.take(apron) and loot.take(hat),"chef pair")
	g.use(apron);g.use(hat)
	t.check(g.rig.has_node("Salvage_top") and g.rig.has_node("Salvage_head") and not cook.model.fit.gear.layers[Gear.COAT].visible,"chef apron and cap")
	await snap("chef")
	g.toggle_bag()
	t.check(load_copy(save_state()) and g.kit.equipped("top")==apron and g.kit.equipped("pack")==bag,"mixed garments persist")
	end()
