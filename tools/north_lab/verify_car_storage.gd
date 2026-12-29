extends "res://verify_freight.gd"
# --headless -s verify_car_storage.gd -- --quay in an empty test profile.
# The preview starts at the wheel. Add one full bottle to the regular kit
# so that drinking and the weight of the water are both observable.
var bottle_slot:String
var log_slot:String
var full_weight:float
var stored_weight:float

func car_grid():
	if not g.inspection or not g.ui.cells.has("car0") or not g.ui.cells.car0.is_visible_in_tree():return false
	for i in 18:
		var key="car"+str(i)
		var cell=g.ui.cells.get(key)
		if not cell or not cell.is_visible_in_tree() or g.ui.at(cell.get_global_rect().get_center())!=key:return false
	return not g.ui.cells.has("car18")

func stowed(label:String):
	t.check(g.slots.log0=="car0" and g.slots.pet=="car17" and not g.owns("pet") and not g.owns("log0"),label+" original cells")
	t.check(not g.drops.pet.visible and not g.drops.log0.visible and not g.street.dropped.has("pet") and not g.street.dropped.has("log0"),label+" no world copies")
	t.check(g.loads.pet and is_equal_approx(g.burden.update(g),stored_weight),label+" cargo excluded from pack weight")

func valid_storage(row):
	return g.street.valid(row) and g.play.load_state(row)

func save_checks_car():
	var data=snapshot()
	t.check(valid_storage(data.duplicate(true)),"valid parked driver and inventory")
	t.check(data.items.pet=="car17" and data.items.log0=="car0" and data.motor.get("storage")=={"car0":"log0","car17":"pet"},"saved cell index matches item locations")
	if not data.motor.get("storage") is Dictionary:return
	for code in ["absent","missing","duplicate","repeated","invented","outside","wrong","quick","active"]:
		var bad=data.duplicate(true)
		match code:
			"absent":bad.motor.erase("storage")
			"missing":bad.motor.storage.erase("car17")
			"duplicate":bad.items.pet="car0";bad.motor.storage.erase("car17")
			"repeated":bad.motor.storage.car1="pet"
			"invented":bad.motor.storage.car4="unknown_part"
			"outside":
				bad.items.pet="car18"
				bad.motor.storage.erase("car17");bad.motor.storage.car18="pet"
			"wrong":bad.motor.storage.car0="log1"
			"quick":bad.quick[0]="pet"
			"active":bad.active="log0"
		t.check(not valid_storage(bad),"reject "+code+" storage record")

func pack_at_hatch():
	exit_car();g.first=true
	t.check(m.seat<0 and wagon_walk(-1.84,3.18) and wagon_walk(0.,3.18),"walk around wagon to rear")
	bottle_slot=g.bag_slot();log_slot=g.slots.log0
	g.slots.pet=bottle_slot;g.loads.pet=true;g.refresh()
	full_weight=g.burden.update(g)
	stored_weight=full_weight-g.burden.weigh(g,"pet")-g.burden.weigh(g,"log0")
	var old=snapshot()
	old.motor.erase("storage")
	t.check(valid_storage(old),"pre-storage save with empty vehicle")
	t.press_key(KEY_TAB)
	t.check(g.inspection and not m.storage.access(g) and not g.ui.cells.car0.is_visible_in_tree(),"no grid outside closed hatch")
	t.drag(bottle_slot,"q0");t.drag(log_slot,"q1");t.drag(g.slots.log1,"q2")
	t.press_key(KEY_TAB);t.press_key(KEY_1)
	t.check(g.active=="pet" and g.quick.slice(0,3)==["pet","log0","log1"],"bottle in hand and three working shortcuts")
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_TAB)
	t.check(m.opened[1] and m.storage.access(g) and car_grid(),"open hatch and Tab expose 18 distinct cells")
	if not car_grid():return false
	var coat=g.ui.uid("top")
	t.drag("top","car4")
	t.check(g.ui.uid("top")==coat and not g.ui.uid("car4") and g.ui.uid(bottle_slot)=="pet","cannot stow worn clothing with occupied pockets")
	t.drag(bottle_slot,"car0")
	t.check(g.ui.uid("car0")=="pet" and not g.ui.uid(bottle_slot) and not g.active and not g.quick[0] and not g.owns("pet"),"storing held bottle clears hand and shortcut")
	t.check(is_equal_approx(full_weight-g.burden.update(g),g.burden.weigh(g,"pet")),"water and bottle leave the carried load")
	t.drag("car0","car17")
	t.check(not g.ui.uid("car0") and g.ui.uid("car17")=="pet","drag between first and last cell")
	t.drag("car17",bottle_slot)
	t.check(g.owns("pet") and g.slots.pet==bottle_slot and is_equal_approx(g.burden.update(g),full_weight),"drag bottle back into bag")
	t.drag(bottle_slot,"car17");t.drag(log_slot,"car0")
	t.check(not g.quick[1] and g.quick[2]=="log1","clear only shortcuts to stored items")
	t.drag("car0","car17")
	t.check(g.slots.log0=="car17" and g.slots.pet=="car0","swap occupied cells without loss")
	t.drag("car0","car17")
	t.check(not g.move_item("log1","car0") and not g.move_item("log1","car18"),"no overwrite by backpack item or nineteenth slot")
	t.check(not g.move_item("pet","q3") and not g.move_item("pet","grip") and not g.active and not g.quick[3],"stored items cannot equip directly")
	stowed("loaded at rear")
	t.press_key(KEY_TAB)
	action("1",Vector3(0,1.898,2.756))
	t.check(not m.opened[1] and not m.storage.access(g),"close hatch")
	t.press_key(KEY_TAB)
	t.check(g.inspection and not g.ui.cells.car0.is_visible_in_tree(),"hide storage on next Tab")
	m.storage.take(g,"pet")
	t.check(not g.move_item("log0",log_slot) and not g.move_item("log1","car1"),"locked hatch rejects both transfer directions")
	t.press_key(KEY_TAB)
	g.use("pet")
	t.check(not g.lock and g.loads.pet and not g.active,"no drinking from a closed trunk")
	stowed("locked hatch")
	return true

func double_click_cell(slot):
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT;mouse.double_click=true;mouse.pressed=true
	mouse.position=g.ui.cells[slot].get_global_rect().get_center()
	g.ui._input(mouse)
	mouse.pressed=false;g.ui._input(mouse)

func seated_bottle():
	double_click_cell("car17")
	t.check(g.owns("pet") and not g.ui.uid("car17") and g.loads.pet and not g.lock,"double-click to retrieve without drinking")
	double_click_cell(g.slots.pet)
	t.check(g.inspection and not g.lock and g.loads.pet and not g.active,"passenger cannot drink from inventory")
	t.drag(g.slots.pet,"car17")
	stowed("passenger repacked")

func board_all_seats():
	# Walk around the rear bumper between the two sides. Leave the driver
	# for last so that the road test starts after real door and seat inputs.
	for i in [1,3,2,0]:
		var side=1. if i%2 else -1.
		var z=-.367 if i<2 else .741
		if i==1:t.check(wagon_walk(1.84,3.18),"round rear to passenger side")
		if i==2:t.check(wagon_walk(1.84,3.18) and wagon_walk(-1.84,3.18),"round rear to driver side")
		t.check(wagon_walk(1.84*side,z),"approach door "+str(i))
		action(str(i+2),Vector3(side*.915,.88,z))
		action("seat"+str(i),Vector3(side*.69,.796,z))
		t.check(m.seat==i,"enter seat "+str(i))
		if m.seat!=i:return false
		t.press_key(KEY_3)
		t.check(not g.active and g.quick[2]=="log1","no hotbar selection in seat "+str(i))
		t.press_key(KEY_TAB)
		t.check(m.storage.access(g) and car_grid() and g.ui.uid("car17")=="pet","parked seat sees inventory "+str(i))
		if not car_grid():return false
		if i==1:seated_bottle()
		t.press_key(KEY_3);t.press_key(KEY_F)
		t.check(g.inspection and m.seat==i and not g.active,"close inventory before leaving seat "+str(i))
		t.press_key(KEY_TAB)
		if i!=0:
			exit_car();g.first=true
			t.check(m.seat<0 and not g.inspection,"exit after Tab "+str(i))
			stowed("disembark "+str(i))
	return m.ready_to_move()

func pause_in_motion():
	var position=m.position
	var speed=m.speed
	var minute=g.zone.shift.minute
	var fuel=m.fuel
	t.press_key(KEY_TAB)
	t.check(speed>1. and car_grid() and m.storage.access(g),"driver opens storage in motion")
	if not g.inspection:return
	for i in 6:g._physics_process(DT)
	t.check(m.position==position and m.speed==speed and m.fuel==fuel and g.zone.shift.minute==minute,"Tab freezes vehicle, fuel and world clock")
	stowed("paused mid-drive")
	t.press_key(KEY_TAB)
	g._physics_process(DT)
	t.check(not g.inspection and m.position!=position and m.fuel<fuel and g.zone.shift.minute>minute,"Tab resumes coasting and world clock")

func transport():
	var start=m.distance
	for i in 780:
		m.drive(g,DT,Vector2.UP,false)
		if i%24==0:g.region.tick(g,.4)
		if i==60:pause_in_motion()
		if m.position.x-M.ORIGIN.x<453. or m.speed<.001:break
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	t.check(m.distance-start>120. and m.speed==0. and m.storage.access(g),"stop near the workshop")
	stowed("parked after drive")
	save_checks_car()
	var parked=m.position
	t.press_key(KEY_TAB)
	t.drag("car0","car8");m.storage.take(g,"pet")
	t.check(g.slots.log0=="car8" and g.owns("pet"),"change both cells after saving")
	t.press_key(KEY_TAB);t.press_key(KEY_F)
	load_file()
	t.check(m.seat==0 and m.position.distance_to(parked)<.01 and not g.inspection,"reload parked driver")
	stowed("reloaded driver")
	exit_car();g.first=true
	t.check(m.seat<0,"step out before streaming away")
	visit_at(-2400.,0.);m.stream(g)
	t.check(not port.road and not m.body and not m.storage.access(g),"vehicle and port unloaded")
	stowed("remote district")
	g.pawn.position=m.matrix()*Vector3(0,.018,3.18);g.kit.previous=g.pawn.position
	g.region.ensure(g);m.stream(g);m.sync_body()
	t.check(port.road and m.body and not m.storage.access(g),"parked vehicle returns locked")
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_TAB)
	t.check(car_grid() and g.ui.uid("car0")=="log0" and g.ui.uid("car17")=="pet","same two cells after streaming back")
	t.drag("car0",log_slot);t.drag("car17",bottle_slot)
	t.check(g.slots.log0==log_slot and g.slots.pet==bottle_slot and is_equal_approx(g.burden.update(g),full_weight),"recover both items and exact carried weight")
	t.press_key(KEY_TAB)
	var before=g.hydration
	g.use("pet");g.timeline(3.)
	t.check(not g.loads.pet and g.hydration>before and g.owns("pet"),"can drink the recovered bottle on foot")

func fill_car():
	# A clean checkpoint with all four doors closed and the hatch up.
	var ids=["log0","log1","paper","pet","boots","cap","glove","shirt","trousers","shoes","can_a","opener","axe","knife","sling1","torch",M.DISPATCH,"petrol_11"]
	g.region.stations.litres.petrol_11=1
	for id in ids:
		if not g.owns(id):
			g.slots[id]=g.bag_slot()
			g.street.dropped.erase(id)
	g.refresh()
	t.press_key(KEY_TAB)
	for i in ids.size():
		var id=ids[i]
		t.drag(g.slots[id],"car"+str(i))
		t.check(g.slots[id]=="car"+str(i) and not g.owns(id) and not g.drops[id].visible,"stow "+id)
	t.check(car_grid() and g.ui.storage_count.text.contains("18 / 18"),"full capacity displayed")
	t.drag("car1","car17")
	t.check(g.slots.log1=="car17" and g.slots.petrol_11=="car1" and g.region.stations.litres.petrol_11==1,"swap while full retains petrol")
	t.check(not g.move_item("cloth1","car0") and not g.move_item("cloth1","car18"),"full storage cannot overwrite or overflow")
	t.press_key(KEY_TAB)
	var data=snapshot()
	t.check(valid_storage(data.duplicate(true)) and data.motor.storage.size()==18,"save all eighteen including case and rifle")
	m.storage.take(g,"log0")
	load_file()
	t.check(m.storage.record(g.slots)==data.motor.storage and not g.owns("sling1") and not g.owns(M.DISPATCH),"exact placement restored")
	# No room to take the log. Failure must leave its exact cell untouched.
	var before=g.slots.duplicate()
	for id in g.WORLD:
		if g.slots[id]!="world":continue
		var free=g.bag_slot()
		if not free:break
		g.slots[id]=free
	g.refresh()
	t.press_key(KEY_TAB)
	double_click_cell("car0")
	t.check(not g.bag_slot() and g.slots.log0=="car0" and g.ui.uid("car0")=="log0","full pockets keep item safely in vehicle")
	t.press_key(KEY_TAB)
	g.slots=before;g.refresh()
	t.check(m.storage.take(g,M.DISPATCH) and g.owns(M.DISPATCH),"retrieve quest case")
	t.check(m.storage.take(g,"sling1") and g.owns("sling1"),"retrieve rifle")
	g.identity.locked=true
	g.identity.respawn()
	t.check(g.slots.shirt=="car7" and g.slots.shoes=="car9" and not g.owns("pet") and g.slots.pet=="car3","respawn cannot recall items in wagon")
	t.check(m.storage.record(g.slots).size()==16 and not g.drops.log0.visible,"stored items excluded from death drops")
	g.identity.locked=false

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE) or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --quay in an empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight
	t.check(m.seat==0 and m.ready_to_move(),"start in repaired wagon")
	if pack_at_hatch() and board_all_seats():transport();fill_car()
	else:t.check(false,"storage or seat transition prevented road test")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
