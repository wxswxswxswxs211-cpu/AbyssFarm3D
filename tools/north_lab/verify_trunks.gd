extends "res://verify_parked.gd"
const BOXES="user://street_boot_checks.json"
var store
var bag
var visual_count=0
func double(slot):
	var event_=InputEventMouseButton.new()
	event_.button_index=MOUSE_BUTTON_LEFT;event_.double_click=true;event_.pressed=true
	event_.position=bag.cells[slot].get_global_rect().get_center()
	bag._input(event_)

func sample_ui(label):
	if not proof or DisplayServer.get_name()=="headless":return
	for n in 7:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("trunk_"+label+".jpg"),.965)==OK,"frame "+label)
	await physics_frame

func stand(site):
	var car=fleet.live[site]
	return line_up(car,1-car.engine_end)

func open_(site):
	var car=fleet.live[site]
	if not fleet.opened(car,1-car.engine_end):hit(car,1-car.engine_end)
	elif not stand(site):t.check(false,"stand at "+str(site))
	var slot=store.hold(g)
	t.check(slot==site,"access by physical lid %s -> %s"%[site,slot])

func inventory(site):
	t.press_key(KEY_TAB)
	t.check(g.inspection and bag.storage_site==site and bag.storage_on and bag.storage_panel.visible,"inventory "+str(site))
	var n=store.capacity(site)
	var cnt=0
	for i in 18:
		var cell=bag.cells["car"+str(i)]
		if cell.is_visible_in_tree():cnt+=1
	t.check(n==cnt and bag.storage_footer.position.y>=bag.cells["car"+str(n-1)].position.y+77,"exact capacity "+str(site))
	if site>=0:
		t.check(bag.storage_title.text.contains("%02d"%(site+1)),"local registration "+str(site))
		for i in range(n,18):
			t.check(bag.uid("car"+str(i))=="","unused slots never alias "+str(i))

func hand(id):
	if not g.owns(id):
		var key_=g.bag_slot()
		if not key_:return false
		g.slots[id]=key_
		g.street.dropped.erase(id);g.refresh()
	return g.owns(id)

func access_sweep():
	var seen=0
	for i in [16,17,19,27]:
		var car=fleet.live[i]
		stand(i)
		t.check(not store.access(g),"closed lid "+str(i))
		hit(car,car.engine_end)
		t.check(not store.access(g),"no storage on motor side "+str(i))
		hit(car,car.engine_end)
		var end=1-car.engine_end
		if not line_up(car,end):t.check(false,"can reach "+str(i));continue
		t.press_key(KEY_F);g.timeline(.918);m.tick(.1)
		t.check(not store.access(g),"no access inside moving panel "+str(i))
		m.tick(.96)
		t.check(store.hold(g)==i,"can reach opened compartment "+str(i))
		var n=store.capacity(i)
		inventory(i)
		if i==17:await sample_ui("wagon")
		t.press_key(KEY_TAB)
		look_at_(fleet.matrix(car)*Vector3(2.,.002,0.),fleet.center(car,end))
		t.check(not store.access(g),"cannot reach from wrong side "+str(i))
		t.check(not g.move_item("pet",store.cell(i,0)),"reject remote stash "+str(i))
		if line_up(car,end):seen+=1
		t.press_key(KEY_F);g.timeline(.918)
		t.check(not store.access(g),"close disables storage before animation "+str(i))
		m.tick(1.)
		t.check(n in [6,12,18] and n==store.capacity(i),"capacity check "+str(i))
	t.check(seen==4,"all bodies and both engine layouts")

func put_away(site,id,cell):
	open_(site)
	inventory(site)
	var source=g.slots[id]
	t.drag(source,"car"+str(cell))
	t.check(not g.owns(id) and bag.uid("car"+str(cell))==id and g.slots[id]==store.cell(site,cell) and not g.drops[id].visible,"stow "+id)
	t.press_key(KEY_TAB)

func between_cars():
	# Position the mobile wagon rear-to-rear with a parked sedan. Both
	# hatches are inside the same reach volume at this point.
	var car=fleet.live[16]
	open_(16)
	var tr=fleet.matrix(car)
	var state=[m.position,m.heading,m.opened[1],m.angles[1]]
	var p=tr.origin+tr.basis.z.normalized()*3.246
	m.position=tr.origin+tr.basis.z.normalized()*6.492
	m.heading=atan2(-tr.basis.z.x,-tr.basis.z.z)
	m.opened[1]=true;m.angles[1]=m.HATCH
	m.sync_body()
	await physics_frame
	var snap=footprint(p)
	t.check(snap!=null,"walkable gap between two open hatches")
	if snap!=null:p=snap
	var town=tr*Vector3(0.,.81,2.015)
	var mobile=m.body.to_global(Vector3(0.,.87,2.05))
	look_at_(p,town)
	t.check(g.eye().distance_squared_to(town)<5.54 and g.eye().distance_squared_to(mobile)<5.54 and g.cast(g.eye(),mobile,[m.body]).is_empty() and g.cast(g.eye(),town,[car.body]).is_empty(),"two unblocked lids simultaneously reachable")
	t.check(store.hold(g)==16 and hand("pet"),"near tie looks toward street car")
	inventory(16)
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
	var source=g.slots.pet
	mouse.position=bag.cells[source].get_global_rect().get_center()
	bag._input(mouse)
	t.check(bag.dragging=="pet","drag began at first compartment")
	look_at_(p,mobile)
	bag.redraw_bag()
	t.check(store.hold(g)==store.WAGON,"same feet look toward wagon")
	mouse.position=bag.cells.car1.get_global_rect().get_center();mouse.pressed=false
	bag._input(mouse)
	t.check(g.slots.pet==source and not bag.dragging,"even an intervening UI redraw cannot redirect a drag to the other vehicle")
	t.drag(source,"car1")
	t.check(g.slots.pet=="car1","second independent gesture uses wagon")
	t.press_key(KEY_TAB)
	look_at_(p,town)
	t.check(store.hold(g)==16 and not store.take(g,"pet"),"two lids still open, cannot pull from wrong side")
	look_at_(p,mobile)
	t.check(store.take(g,"pet") and g.owns("pet"),"recovery at correct lid")
	m.position=state[0];m.heading=state[1];m.opened[1]=state[2];m.angles[1]=state[3]
	m.sync_body()
	await physics_frame
	hit(car,1)

func isolation():
	t.check(hand("pet") and hand("log0") and hand("paper") and hand("unit_twelve"),"prepare four owned items")
	g.loads.pet=true;g.refresh()
	var before=g.burden.update(g)
	t.press_key(KEY_TAB)
	t.drag(g.slots.pet,"q1")
	t.press_key(KEY_TAB);t.press_key(KEY_2);g.timeline(1.)
	t.check(g.active=="pet" and g.quick[1]=="pet","held drink before transfer")
	put_away(21,"pet",0)
	t.check(not g.active and not g.quick[1] and before>g.burden.update(g),"remove shortcuts and carried mass")
	put_away(22,"log0",0)
	t.check(not store.take(g,"pet") and not store.move(g,"pet",store.cell(22,2)),"cannot take or swap with neighbour")
	t.check(not store.move(g,"log0","car0") and not store.move(g,"paper",store.cell(21,2)),"mobile and neighbouring locations inaccessible")
	stand(21);inventory(21)
	t.check(bag.uid("car0")=="pet" and not bag.uid("car1"),"first compartment still has water")
	t.drag("car0","q0");t.drag("car0","grip")
	t.check(not "pet" in g.quick and not g.active and g.slots.pet==store.cell(21,0),"no indirect alias")
	t.drag(g.slots.paper,"car11");t.drag("car0","car11")
	t.check(g.slots.pet==store.cell(21,11) and g.slots.paper==store.cell(21,0) and g.slots.log0==store.cell(22,0),"swap within one vehicle")
	t.drag(g.slots.unit_twelve,"car7")
	t.check(g.slots.unit_twelve==store.cell(21,7),"engine leaves pockets")
	await sample_ui("sedan")
	t.press_key(KEY_TAB)
	m.ride.weigh(g,m)
	var mass=m.ride.load_kg
	var correct=g.slots.unit_twelve
	g.slots.unit_twelve="car3"
	m.ride.weigh(g,m)
	t.check(m.ride.load_kg>mass+35.,"only on-board cargo adds mass to the moving car")
	g.slots.unit_twelve=correct
	m.ride.weigh(g,m)
	t.check(is_equal_approx(mass,m.ride.load_kg),"street cargo does not change mobile handling")
	hit(fleet.live[21],1)
	t.check(not store.take(g,"unit_twelve"),"nothing through closed lid")
	stand(22)
	inventory(22)
	t.check(bag.uid("car0")=="log0" and not bag.uid("car7") and not bag.uid("car11"),"second vehicle unaffected")
	t.press_key(KEY_TAB)
	print("MANIFEST ",store.record(g.slots))

func save_vehicles():
	var manifest=store.record(g.slots)
	g.store_game(BOXES)
	if not FileAccess.file_exists(BOXES):
		t.check(false,"archive file missing");return
	var bytes=FileAccess.get_file_as_bytes(BOXES)
	var d=JSON.parse_string(bytes.get_string_from_utf8())
	t.check(g.street.valid(d.duplicate(true)) and g.play.load_state(d.duplicate(true)) and d.motor.storage==manifest,"storage manifest and items valid")
	# The airport and the station were appended after the old upper bound.
	for slot in [29,fleet.SITES.size()-1]:
		var expanded=d.duplicate(true)
		var location=store.cell(slot,0)
		expanded.motor.storage.erase(expanded.items.pet)
		expanded.motor.storage[location]="pet";expanded.items.pet=location
		t.check(location!="" and g.street.valid(expanded),"expanded street fleet accepts "+location)
	for key_ in ["boot21_12","boot22_18","boot27_6","boot21_01","boot21_-1","boot-1_0","boot3__0","boot029_0","boot%d_0"%fleet.SITES.size(),"boot21_7","car18","car-1","boot21_+1","boot21_1_","bootX_0"]:
		var bad=d.duplicate(true)
		bad.motor.storage.erase(bad.items.pet)
		bad.motor.storage[key_]="pet";bad.items.pet=key_
		t.check(not g.street.valid(bad),"reject noncanonical cell or collision "+key_)
	for bad_key in ["active","shortcut","missing","wrong","second","hidden","invented"]:
		var bad=d.duplicate(true)
		match bad_key:
			"active":bad.active="pet"
			"shortcut":bad.quick[0]="pet"
			"missing":bad.motor.storage.erase(bad.items.pet)
			"wrong":bad.motor.storage[bad.items.pet]="paper"
			"second":bad.motor.storage["boot22_3"]="pet"
			"hidden":bad.scene.drops["pet"]=[0,0,0]
			"invented":bad.motor.storage["boot21_5"]="air"
		t.check(not g.street.valid(bad),"reject cross-location save "+bad_key)
	await relocate(Vector3(0.,.18,10.))
	t.check(not fleet.live.has(21) and not store.access(g) and not store.take(g,"pet"),"cannot access unloaded road")
	g.restore(BOXES)
	await physics_frame
	m.tick(1.)
	t.check(fleet.live.has(21) and bytes==FileAccess.get_file_as_bytes(BOXES) and store.record(g.slots)==manifest and g.loads.pet,"return from old town, all stowed state survives")
	if not fleet.live.has(21):return
	t.check(not fleet.opened(fleet.live[21],1) and fleet.opened(fleet.live[22],1),"distinct hinges restored")
	open_(21)
	inventory(21)
	double("car11")
	t.check(g.owns("pet") and g.loads.pet and bag.uid("car11")=="" and not g.drops.pet.visible,"double-click original drink")
	t.press_key(KEY_TAB)

func small():
	var ids=["pet","can_a","boots","cap","knife","axe",M.DISPATCH]
	for name_ in ids:t.check(hand(name_),"bring "+name_)
	open_(27);inventory(27)
	for i in 6:t.drag(g.slots[ids[i]],"car"+str(i))
	var full=g.slots.duplicate()
	t.drag(g.slots[M.DISPATCH],"car2")
	t.check(full==g.slots and bag.storage_count.text.contains("6 / 6"),"full compartment never overwrites")
	t.check(not g.move_item(M.DISPATCH,"boot27_6"),"no hidden seventh item")
	await sample_ui("coupe")
	var id=ids[2]
	t.drag("car2",g.bag_slot())
	t.drag(g.slots[M.DISPATCH],"car2")
	t.check(g.owns(id) and g.slots[M.DISPATCH]==store.cell(27,2),"task crate retained")
	t.press_key(KEY_TAB)
	g.store_game(BOXES)
	var content=JSON.parse_string(FileAccess.get_file_as_string(BOXES))
	t.check(g.street.valid(content) and content.port.dispatch==store.cell(27,2),"quest code follows its assigned car")
	var before=g.slots.duplicate()
	for name_ in g.WORLD:
		if g.slots[name_]!="world":continue
		var free=g.bag_slot()
		if not free:break
		g.slots[name_]=free
	g.refresh()
	inventory(27);double("car0")
	t.check(not g.bag_slot() and g.slots.pet==store.cell(27,0),"full pack protects street items")
	t.press_key(KEY_TAB)
	g.slots=before;g.refresh()
	var old=fleet.live[27]
	hit(old,0)
	t.check(not store.access(g),"front luggage closes")
	t.check(not e.noise.count or e.noise.latest=="latch","last movement audibly closed")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;store=m.storage;bag=g.ui
	capsule.radius=.286;capsule.height=1.795
	await relocate(M.ORIGIN+Vector3(540.,.13,1.))
	await access_sweep()
	await between_cars()
	await isolation()
	await save_vehicles()
	await small()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
