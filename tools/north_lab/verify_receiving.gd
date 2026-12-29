extends "res://verify_floorplan.gd"
# Godot --headless -s verify_receiving.gd -- --quay. Disposable profile.
const SHOP=preload("res://quay_arcade.gd")
const P=SHOP.ENTRY
var shop
var case_box

func aisle(route,label):
	return along(P,route,label)

func latch(rear,half=false):
	var door=shop.rear_door if rear else shop.door
	var key=shop.KEYS[5] if rear else shop.KEYS[0]
	var was=shop.receiving if rear else shop.opened
	use(key,door.to_global(Vector3(1.437,1.142,0.)))
	shop.tick(g,.29 if half else .93)
	await t.wait_frames(2)
	var state=shop.receiving if rear else shop.opened
	t.check(state!=was and absf(door.rotation.y-(.29*2.54 if half else 0. if was else shop.OPEN))<.003,"swing "+key)

func wear(id):
	focus_both(id)
	use(id,shop.goods[id]+Vector3.UP*g.WORLD[id][3]*.55)
	var slot=shop.equipment[id]
	t.check(g.owns(id) and not g.drops[id].visible and g.ui.icon_for(id)!=null,"pick up "+id)
	t.check(g.move_item(id,slot) and g.slots[id]==slot,"equip in "+slot)
	g.active="";g.refresh()

func valid_receipt(row):
	return g.street.valid(row) and g.play.load_state(row)

func old_file():
	var data=snapshot()
	t.check(g.street.valid(data.duplicate(true)),"new stock valid with initial save")
	for fault in ["orphan","missing","kind","nan","bounds","wet","soles","duplicate","position","truncate"]:
		var bad=data.duplicate(true)
		match fault:
			"orphan":bad.arcade.resize(6)
			"missing":bad.items.erase("trousers_stock")
			"kind":bad.arcade[6]=1
			"nan":bad.arcade[7]=NAN
			"bounds":bad.arcade[7]=1.741
			"wet":bad.clothes.wet.erase("trousers_stock")
			"soles":bad.clothes.soles.erase("boots_stock")
			"duplicate":bad.items.boots_stock="used"
			"position":bad.scene.drops.cloth_stock1[1]=INF
			"truncate":bad.arcade.pop_back()
		t.check(not valid_receipt(bad),"reject malformed receiving data "+fault)
	for id in shop.BACK_STOCK:
		data.items.erase(id);data.scene.drops.erase(id)
		data.clothes.wet.erase(id);data.clothes.soles.erase(id)
	data.arcade.resize(6)
	data.arcade[2][1]=true
	data.arcade[3][1]=.44
	var drawer=shop.ENTRY+shop.AT[1]-shop.TILL.basis.z*.44
	data.scene.drops[shop.STOCK[1]]=[drawer.x,drawer.y,drawer.z]
	data.items.cloth_west1="used"
	data.scene.drops.erase("cloth_west1")
	t.check(valid_receipt(data.duplicate(true)),"prior store has no back entrance or stock")
	var text=JSON.stringify(data)
	var f=FileAccess.open(FILE,FileAccess.WRITE)
	f.store_string(text);f.close()
	load_snapshot()
	t.check(FileAccess.get_file_as_string(FILE)==text,"preserve the old file")
	t.check(not shop.receiving and shop.rear_angle==0. and shop.pulled[1] and absf(shop.travel[1]-.44)<.001,"upgrade does not reset front drawers")
	t.check(shop.in_tray(g,1) and shop.hidden(g,shop.STOCK[1]),"drawer contents follow the half-open archive")
	t.check(not shop.rails.cloth_west1.visible and g.slots.cloth_west1=="used","do not duplicate a removed garment")
	for id in shop.BACK_STOCK:
		t.check(g.slots[id]=="world" and g.kit.wet[id]==0. and g.drops[id].position.distance_to(shop.goods[id])<.005,"stock added only once "+id)
	t.check(absf(g.burden.weigh(g,"trousers_stock")-.31)<.001,"folded trousers match original mass")
	var loaded=g.burden.weigh(g,"pet_tea")
	g.loads.pet_tea=false
	t.check(absf(loaded-g.burden.weigh(g,"pet_tea")-.65)<.001,"cafe water has weight")
	g.loads.pet_tea=true
	for id in g.WATER:
		var was=g.loads.get(id,false)
		g.loads[id]=true
		var full=g.burden.weigh(g,id)
		g.loads[id]=false
		t.check(absf(full-g.burden.weigh(g,id)-(.5 if g.WORLD[id][1]=="glass" else 1. if id=="flask" else .65))<.001,"water mass "+id)
		g.loads[id]=was
	t.check(g.kit.soles.boots_stock==100.,"unused boots on migration")
	shop.pulled[1]=false;shop.tick(g,1.)

func floor_route():
	await latch(false)
	if shop.angle<1.:return false
	aisle([[0.,2.282],[1.63,3.173],[1.593,6.953],[3.061,7.442],[3.051,9.597]],"front door past sorting island into open fitting bay")
	t.check(g.life.enclosed(),"indoors in fitting bay")
	aisle([[3.051,7.522],[1.251,7.515],[.96,9.419],[.91,11.776],[.91,12.528]],"fitting rooms to stockroom")
	t.check(g.life.enclosed() and g.region.covered(g.pawn.position),"shelter extends into stockroom")
	t.check(shop.protection()<.4,"open street door lets wind in")
	aisle([[-2.73,12.493]],"walk up to packing table")
	wear("cloth_stock1")
	aisle([[-4.16,12.503]],"walk left to folded trousers")
	wear("trousers_stock")
	aisle([[-6.158,12.452],[-6.156,15.059],[-1.,15.046],[.86,14.73],[2.221,13.61],[4.764,12.963]],"go around table to shoe racks")
	wear("boots_stock")
	aisle([[2.392,13.475],[.91,14.894]],"return to receiving door")
	t.check(not g.cast(g.eye(),shop.RECEIVING+Vector3(.12,1.,.51)).is_empty(),"closed receipt door blocks ray")
	await latch(true,true)
	var d=snapshot()
	t.check(g.street.valid(d.duplicate(true)) and d.arcade[6] and d.arcade[7]>.3 and d.arcade[7]<1.2,"part swing saved")
	shop.tick(g,1.)
	load_snapshot()
	t.check(absf(shop.rear_angle-d.arcade[7])<.002 and absf(shop.rear_door.rotation.y-d.arcade[7])<.002,"restored part swing")
	shop.tick(g,1.)
	if shop.rear_angle<1.:return false
	aisle([[.963,16.822]],"stand in rear threshold")
	shop.operate(g,shop.KEYS[5]);shop.tick(g,1.)
	t.check(not shop.receiving and shop.rear_angle>.1,"door stops before trapping player")
	shop.operate(g,shop.KEYS[5]);shop.tick(g,1.)
	aisle([[.91,17.822]],"exit to receiving awning")
	t.check(not g.life.enclosed() and g.region.covered(g.pawn.position),"rear canopy shelters from rain only")
	aisle([[.91,19.519]],"step outside")
	t.check(not g.region.covered(g.pawn.position),"outdoor unloading lane")
	aisle([[.857,17.446]],"approach handle from outside")
	await latch(true)
	t.check(not shop.receiving and shop.rear_angle<.05,"closed for crate pickup")
	aisle([[.91,19.519]],"walk back for crate")
	t.check(misses<8,"no floor gaps")
	return true

func unload():
	# Place the existing quest crate outside for this leg. Grab it through
	# the real input path, then prove it can clear the full delivery route.
	case_box.at=P+Vector3(.95,.034,18.45)
	case_box.sync(g)
	await t.wait_frames(2)
	var dir=g.eye().direction_to(case_box.at+Vector3.UP*.31)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	t.check(case_box.aimed(g),"take delivery outside")
	t.press_key(KEY_G);case_box.tick(g,.15)
	t.check(case_box.carrying,"lift delivery crate")
	if not case_box.carrying:return
	aisle([[1.206,18.788]],"to closed delivery gate carrying box")
	await latch(true)
	t.check(case_box.carrying and shop.receiving and not g.active,"operate delivery gate while carrying")
	if not shop.receiving:return
	for p in [[1.14,17.642],[1.131,15.861],[1.128,13.251],[.957,11.658],[.929,9.468],[1.305,7.261],[1.791,5.042],[1.989,3.801]]:
		t.check(aisle([p],"walk with crate") and case_box.carrying,"retain cargo at "+str(p))
		case_box.tick(g,.05)
	t.head(g.pawn.position,0.,-.41)
	t.press_key(KEY_G)
	t.check(not case_box.carrying and not case_box.loaded and case_box.at.distance_to(P+Vector3(1.989,.036,2.857))<.15,"set crate down on sales floor")
	var condition=case_box.hp
	var at=case_box.at
	g.kit.wet.cloth_stock1=52.;g.kit.soles.boots_stock=83.
	t.check(g.street.valid(snapshot()),"final outfit and delivery serializable")
	load_snapshot()
	t.check(case_box.at.distance_to(at)<.003 and case_box.hp==condition,"crate location and durability restored")
	t.check(g.kit.wet.cloth_stock1==52. and g.kit.soles.boots_stock==83.,"reload wet clothes and worn boots")
	t.check(g.slots.trousers_stock=="legs" and g.slots.boots_stock=="feet" and g.slots.cloth_stock1=="top","wear upgraded outfit after reload")
	await set_at(g.START)
	t.check(not shop.rear_door,"unloaded shop frees moving entrance")
	await set_at(P+Vector3(.917,.031,19.118))
	t.check(is_instance_valid(shop.rear_door) and absf(shop.rear_door.rotation.y-shop.OPEN)<.01,"return to open receiving bay")
	for id in shop.BACK_STOCK:
		t.check(g.owns(id) and not g.drops[id].visible,"no duplicate after streaming "+id)
	aisle([[1.063,17.566],[1.086,15.403],[1.625,15.323]],"step inside off door arc")
	await latch(true)
	t.check(not shop.receiving and shop.opened,"close only rear door")
	aisle([[.918,12.68],[.922,9.91],[1.498,7.388],[1.658,5.05],[1.379,4.121],[.465,3.04],[.322,1.973],[.11,.539]],"return to street door")
	await latch(false)
	t.check(shop.protection()>.99,"both entrances insulate when closed")

func carry_permissions():
	await set_at(P+Vector3(.124,.032,-1.887))
	case_box.lift(g)
	await latch(false)
	t.check(case_box.carrying and shop.opened,"carry through front door")
	var row=port.market
	for idx in [0,1,3,4]:
		var stance=row.HOUSE if idx<3 else row.OUTLET
		var pt=M.ORIGIN+stance+row.FACES[idx]+Vector3.BACK.rotated(Vector3.UP,row.YAW[idx])*(1.31 if idx==1 else 1.81)
		await set_at(pt+Vector3.UP*.039)
		var handle=row.doors[idx].to_global(Vector3(.923,1.155,0.))
		var dir=g.eye().direction_to(handle)
		t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
		if idx==1:
			t.check(not g.focused(),"carrying does not grant access to flat controls")
			continue
		var key=row.KEYS[idx]
		var prompt=case_box.hint(g,key)
		t.check(key==g.focused() and "放下木箱" in prompt and row.NAMES[idx] in prompt,"gate operation and carry hint "+key)
		use(key,handle)
		t.check(row.opened[idx] and row.angles[idx]>1.5 and case_box.carrying,"carry while opening "+key)

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists(FILE):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 11:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	shop=port.arcade;case_box=port.freight
	m.release(g);g.active="";g.refresh()
	g.zone.shift.set_day(10);g.zone.shift.set_weather(g,1,true);g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.
	await set_at(P+Vector3(.154,.047,-1.971))
	retail={"stock":shop.goods}
	old_file()
	await t.wait_frames(2)
	if await floor_route():await unload()
	print("CIRCUIT ",metres," m, missed ground ",misses)
	await carry_permissions()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
