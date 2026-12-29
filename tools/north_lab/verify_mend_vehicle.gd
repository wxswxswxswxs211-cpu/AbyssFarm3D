extends "res://verify_car_storage.gd"
# Test a real open hatch and passenger storage, including a terminal
# receiver and a partial kit. No changes to the normal player's slot.
const WORN="ns_gold"
const RUIN="ns_silver"
const NEEDLE="mend_desk"

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE) or FileAccess.file_exists("user://automated_auto.json"):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight
	t.check(m.seat==0 and m.ready_to_move(),"wagon ready")
	exit_car();g.first=true
	t.check(m.seat<0 and wagon_walk(-1.84,3.18) and wagon_walk(0.,3.18),"stand by wagon")
	var w=g.upkeep
	for id in [WORN,RUIN,NEEDLE]:
		g.slots[id]=g.bag_slot()
		g.street.dropped.erase(id)
	g.refresh()
	w.damage(WORN,52.25)
	w.damage(RUIN,120.)
	w.damage("trousers",48.)
	t.check(w.service(NEEDLE,"trousers") and w.kits.charges[NEEDLE]==3,"one stitch at the wagon")
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_TAB)
	t.check(m.opened[1] and m.storage.access(g) and car_grid(),"physical hatch")
	var box=[WORN,RUIN,NEEDLE]
	for i in 3:
		var id=box[i]
		var key="car"+str(i)
		t.drag(g.slots[id],key)
		t.check(g.ui.uid(key)==id and not g.owns(id) and not g.drops[id].visible,"stow "+id)
	t.check(not w.service(NEEDLE,"shirt") and w.kits.charges[NEEDLE]==3,"no use from a bin")
	t.press_key(KEY_TAB)
	var row=snapshot()
	t.check(valid_storage(row),"combined inventory and vehicle valid")
	g.hp=13.
	w.kits.charges[NEEDLE]=1;w.set_value(RUIN,90.);w.set_value(WORN,0.)
	load_file()
	t.check(g.hp!=13. and w.value(WORN)==47.75 and w.dead(RUIN) and w.kits.charges[NEEDLE]==3,"no free repair, no refill")
	for i in 3:
		t.check(g.slots[box[i]]=="car"+str(i) and not g.drops[box[i]].visible,"no duplicate after reload "+box[i])
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_TAB)
	t.check(m.storage.access(g) and car_grid(),"reopen stored grid")
	t.check(not g.move_item(RUIN,"grip") and not g.move_item(RUIN,"q1"),"no equip from car")
	for i in 3:
		double_click_cell("car"+str(i))
		t.check(g.owns(box[i]),"return "+box[i])
	t.press_key(KEY_TAB)
	t.check(w.value(WORN)==47.75 and w.dead(RUIN) and w.kits.charges[NEEDLE]==3 and not g.kit.select(RUIN),"condition sticks to physical item")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
