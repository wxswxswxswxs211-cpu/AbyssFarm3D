extends "res://verify_port.gd"
# A physical walk through the three new south-side entrances. Test fixtures
# use their own file in an empty, disposable profile. No production save APIs.
const FILE="user://civic_test.json"

func step(i,x,z):
	var dest=M.local_to_port(i,Vector3(x,0.,z))
	return walk(dest.x,dest.z)

func aim_loot(id):
	use(id,port.goods[id]+Vector3.UP*g.WORLD[id][3]*.54)
	t.check(g.owns(id) and not g.drops[id].visible,"take "+id)

func enter(i):
	var ok=step(i,0.,1.44)
	t.check(ok,"reach "+M.NAMES[i])
	if not ok:return false
	await toggle(i)
	ok=step(i,0.,-2.34)
	t.check(ok and port.angles[i]>1.5,"walk through open front door")
	if not ok:return false
	await toggle(i)
	g.kit.weather(true);g.kit.tick(.24)
	t.check(M.indoor(g.pawn.position)==i and g.life.enclosed() and not g.kit.outdoors,"interior shelter "+M.NAMES[i])
	g.kit.weather(false)
	t.check(port.angles[i]<.01,"close from inside")
	return true

func counters(i):
	for id in M.STOCK[i]:
		var pt=M.port_to_local(i,port.goods[id]-M.ORIGIN)
		var ok=step(i,0.,pt.z+1.16) and step(i,pt.x,pt.z+1.16)
		t.check(ok,"reach counter "+id)
		if not ok:return false
		aim_loot(id)
		if not step(i,0.,pt.z+1.16):return false
	return true

func depart(i):
	if not step(i,0.,-2.19):return false
	await toggle(i)
	var ok=step(i,0.,5.9)
	t.check(ok and not g.life.enclosed(),"return to pavement")
	return ok

func trial_pistol():
	var f=g.guns
	t.check(g.kit.select("pistol_duty") and f.equipped==2,"ready precinct sidearm")
	f.stop();g.camera_tick(.2)
	f.reload(false);f.tick(.8);f.stop()
	t.check(f.stock("ammo9_duty")==24 and g.owns("mag9_duty"),"cancel leaves a full box")
	f.reload(false);f.tick(2.1)
	var civilian=f.ammo[2]
	var duty=civilian.duty
	t.check(duty.mag=="mag9_duty" and duty.rounds==15 and f.stock("ammo9_duty")==9 and f.in_use("mag9_duty"),"insert duty magazine and leave 9 loose")
	t.head(g.pawn.position,0.,.06)
	f.fire();f.tick(.37)
	t.check(duty.rounds==14 and civilian.rounds==0 and not civilian.mag,"single shot on duty weapon only")
	# Exercise both physical pistols, including switching mid-reload.
	g.slots.pistol=g.bag_slot();g.slots.mag9=g.bag_slot()
	g.kit.select("pistol");f.stop();f.reload(false);f.tick(.72)
	g.kit.select("pistol_duty");f.tick(2.1)
	t.check(not civilian.mag and g.owns("mag9") and duty.rounds==14,"no transfer from interrupted swap")
	g.kit.select("pistol");f.stop();f.reload(false);f.tick(2.1)
	t.check(civilian.rounds==9 and civilian.mag=="mag9" and duty.rounds==14,"independent magazine owners")
	f.reload(true);f.tick(2.1)
	t.check(f.stock("mag9")==9 and f.stock("mag9_duty")==14 and g.owns("mag9"),"unload one leaves the other intact")
	g.kit.select("pistol_duty");f.stop()
	var bad={"guns":f.ammo.duplicate(true),"items":g.slots.duplicate()}
	bad.guns[2].mag="mag9_duty"
	t.check(not f.valid(bad),"reject double assignment of magazine")
	g.active="";g.refresh()

func garage():
	var i=M.FIRE
	t.check(step(i,0.,-8.) and step(i,7.5,-8.),"walk through side passage to vehicle bay")
	t.check(step(i,7.5,-1.32),"approach shutter from inside")
	g.zone.shift.air=-12.
	var before=g.kit.ambient(true)
	use("port:garage",port.gate.get_parent().to_global(Vector3(7.5,1.31,0.)))
	t.check(port.gate_open and port.gate_height>1. and port.gate_height<2.,"shutter travels over time")
	port.tick(g,2.6);await t.wait_frames(2)
	t.check(g.kit.ambient(true)<before-1. and port.gate_height>4.,"opening garage cools building")
	t.check(step(i,7.5,0.),"stand in open bay")
	port.gate_open=false;port.tick(g,2.5)
	t.check(port.gate_open and port.gate_height>4.,"anti-crush reopens gate")
	t.check(step(i,7.5,1.55) and step(i,4.06,1.55),"reach outside switch")
	var parent=port.gate.get_parent()
	use("port:garage",parent.to_global(port.SERVICES.SWITCH_OUT))
	port.tick(g,2.55);await t.wait_frames(2)
	t.check(not port.gate_open and port.gate_height<.01,"lower from outside")
	use("port:garage",parent.to_global(port.SERVICES.SWITCH_OUT))
	port.tick(g,2.55);await t.wait_frames(2)
	t.check(step(i,7.5,1.55) and step(i,7.5,-1.4) and step(i,4.42,-1.4),"re-enter vehicle bay")
	use("port:garage",parent.to_global(port.SERVICES.SWITCH_IN))
	port.tick(g,2.55);await t.wait_frames(2)
	t.check(not port.gate_open and port.gate_height<.01,"lower from inside")
	return step(i,7.5,-1.4) and step(i,7.5,-8.) and step(i,0.,-8.)

func flat():
	var i=M.FLAT
	var ok=step(i,0.,-3.21) and step(i,-5.66,-3.21)
	t.check(ok,"enter sitting room")
	if not ok:return false
	aim_loot("ruck_port")
	g.use("ruck_port")
	t.check(g.slots.ruck_port=="pack" and g.kit.allowed("kit_fire","p41"),"equip pack and open 18 more slots")
	ok=step(i,0.,-3.21) and step(i,0.,-7.) and step(i,-2.23,-7.) and step(i,-2.23,-12.92) and step(i,-4.57,-12.92)
	t.check(ok,"reach bedroom")
	if not ok:return false
	aim_loot("cloth_port1")
	g.use("cloth_port1")
	t.check(g.slots.cloth_port1=="top" and "cloth_port1" in g.kit.cloths,"wear coat recovered from bed")
	ok=step(i,-2.23,-12.92) and step(i,-2.23,-7.) and step(i,0.,-7.) and step(i,0.,-3.21) and step(i,3.56,-3.21) and step(i,3.56,-6.1)
	t.check(ok,"reach kitchen")
	if not ok:return false
	var cupboard=port.cabinets
	ok=step(i,2.56,-5.87)
	t.check(ok,"step back from the washer")
	if not ok:return false
	var hatch=cupboard.leaves[cupboard.WASHER]
	t.check(not g.near("cloth_wash0"),"washer conceals shirt before opening")
	use("port:washer",hatch.to_global(hatch.get_child(0).position))
	await t.wait_frames(2)
	t.check(cupboard.angles[cupboard.WASHER]>1.5,"swing washer open")
	t.check(step(i,2.57,-6.05),"reach through open drum")
	aim_loot("cloth_wash0")
	t.check(g.kit.select("cloth_wash0") and g.kit.stage("cloth_wash0")==2 and g.kit.wring() and g.kit.stage("cloth_wash0")==1,"wring damp shirt in hand")
	g.active="";g.refresh()
	t.check(step(i,2.57,-5.78),"clear hatch swing")
	use("port:washer",hatch.to_global(hatch.get_child(0).position))
	await t.wait_frames(2)
	t.check(cupboard.angles[cupboard.WASHER]<.01 and g.owns("cloth_wash0"),"close hatch without re-stocking")
	for n in 4:
		var id=cupboard.CONTENTS[n]
		var x=cupboard.middle(n)
		t.check(step(i,x,-6.1),"stand at shelf "+str(n))
		t.check(not g.near(id),"sealed shelf hides "+id)
		var leaf=cupboard.leaves[n]
		use("port:cup"+str(n),leaf.to_global(leaf.get_child(0).position))
		await t.wait_frames(2)
		t.check(cupboard.angles[n]>1.5,"open cupboard "+str(n))
		aim_loot(id)
	g.food=39
	g.use("can_res");g.timeline(2.62);g.use("can_res");g.timeline(2.72)
	t.check(g.food==65 and g.slots.can_res=="used","open and eat with kitchen supplies")
	if not step(i,3.56,-6.1) or not step(i,3.56,-3.21) or not step(i,0.,-3.21):return false
	ok=step(i,0.,-9.26) and step(i,3.5,-9.26) and step(i,5.9,-9.26)
	t.check(ok,"landing accessible past washer through vestibule")
	return ok and step(i,0.,-9.26)

func snapshots():
	g.running_tests=true;g.field_test=false
	port.gate_open=true;port.tick(g,.72)
	g.store_game(FILE)
	var d=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	t.check(d is Dictionary and d.port.garage[1]>1.,"save mid-lift")
	if not d is Dictionary:return
	port.gate_open=false;port.tick(g,2.2)
	g.restore(FILE)
	t.check(port.gate_open and port.gate_height>1. and port.gate_height<2. and port.cabinets.opened.count(true)==4,"save remembers lift and four cupboard doors")
	t.check(g.guns.ammo[2].duty.rounds==14 and g.guns.stock("mag9")==9 and g.slots.can_res=="used","retain remaining ammo and empty shelf")
	t.check(port.shrubs[1]>0. and g.wild.burning and absf(g.wild.camp.position.y-M.ORIGIN.y)<.15,"save depleted hedge and camp on port ground")
	t.check(not port.cabinets.opened[4] and g.owns("cloth_wash0") and g.kit.stage("cloth_wash0")==1,"washed shirt unique across restore")
	port.tick(g,2.3)
	t.check(port.gate_height>4.,"resume lift")
	for k in ["height","angle","partial","missing","shutter","washer","hedge"]:
		var b=d.duplicate(true)
		match k:
			"height":b.port.garage[1]=4.5
			"hedge":b.port.shrubs[1]=-1.
			"washer":b.port.cabinets[0].pop_back()
			"angle":b.port.cabinets[1][1]=2.7
			"partial":b.items.erase("axe_fire")
			"missing":b.port.erase("cabinets")
			"shutter":b.port.garage[0]=1
		t.check(not g.street.valid(b),"reject corrupt "+k)
	# Simulate P3R in a location now occupied by the police facade.
	var old=d.duplicate(true)
	old.port={"open":[true,false],"angles":[1.54,0.]}
	old.guns[2].erase("duty")
	old.opened.erase("can_res")
	for i in range(M.POLICE,M.DOORS.size()):
		for id in M.STOCK[i]:
			old.items.erase(id);old.scene.drops.erase(id)
			old.clothes.wet.erase(id);old.clothes.soles.erase(id)
	old.items.cloth1="top";old.items.boots="feet"
	old.active="";old.quick=["","","","",""];old.street.weapon=""
	var pos=M.ORIGIN+M.DOORS[M.POLICE]+Vector3(5.,.018,.046)
	old.p=[pos.x,pos.y,pos.z]
	var content=JSON.stringify(old)
	var f=FileAccess.open(FILE,FileAccess.WRITE);f.store_string(content);f.close()
	g.restore(FILE)
	t.check(port.opened==[true,false,false,false,false,false] and g.slots.axe_fire=="world" and g.slots.can_res=="world" and not g.guns.ammo[2].duty.mag,"P3R gains items without resetting clinic door")
	t.check(g.pawn.position.distance_to(pos)>.38 and g.pawn.position.distance_to(pos)<4. and FileAccess.get_file_as_string(FILE)==content,"avoid new wall, retain old bytes")
	g.field_test=true;g.running_tests=false

func firepit():
	var x=M.PLANTERS[1]
	if not walk(x,16.1) or not walk(x,18.74):return false
	var prev=g.wild.twigs
	use("port:shrub1",M.ORIGIN+Vector3(x,1.22,M.PLANTER_Z))
	var id=g.kit.first("pole")
	t.check(id!="" and port.shrubs[1]>0. and g.focused()!="port:shrub1","pick one branch and deplete hedge")
	if not id:return false
	g.use(id)
	t.check(g.wild.twigs==prev+2,"two short sticks from one branch")
	t.head(g.pawn.position,0.,-.32)
	g.toggle_bag()
	t.check(not g.ui.buttons.light.visible and not g.ui.buttons.tinder.visible and g.ui.can_stack,"no distant fuel buttons with sticks")
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT;click.pressed=true;click.double_click=true
	click.position=g.ui.badge.get_global_rect().get_center()
	g.ui._input(click)
	t.check(g.wild.near_camp() and absf(g.wild.camp.position.y-M.ORIGIN.y)<.15 and g.ui.buttons.light.visible,"place fire on port terrain and reveal fuel controls")
	g.toggle_bag()
	g.life.fire_action("light")
	t.check(g.wild.burning and g.life.warm(),"light with recovered lighter")
	if not walk(x,13.7):return false
	g.ui.redraw_bag()
	t.check(not g.wild.near_camp() and not g.ui.buttons.bark.visible and not g.ui.buttons.light.visible,"leave fire to hide fuel controls")
	return true

func route():
	t.check(g.field_test and g.region.stop==11,"start at port police")
	g.ui.redraw_bag()
	t.check(g.ui.flags[0].text.contains("K9") and g.ui.task_note.text.contains("警局") and not port.supplies(g).has(true),"port packing list starts empty")
	if not walk(-48.,7.) or not await enter(M.POLICE):return false
	if not counters(M.POLICE):return false
	trial_pistol()
	g.ui.redraw_bag()
	t.check(g.ui.task_note.text.contains("消防站"),"packing directions lead past bus stop")
	if not await depart(M.POLICE) or not walk(-84.,16.1) or not await enter(M.FIRE):return false
	if not counters(M.FIRE):return false
	g.use("boots_fire")
	t.check(g.slots.boots_fire=="feet" and g.kit.soles.boots_fire==100.,"equip fire station boots")
	g.kit.select("axe_fire")
	t.check(g.play.fire_axe() and g.play.long_item() and g.street.weapon(g.active),"fire axe uses full two-hand moves")
	g.active="";g.refresh()
	if not await garage() or not await depart(M.FIRE):return false
	if not walk(-84.,1.) or not walk(51.,1.) or not walk(51.,18.5):return false
	if not await enter(M.FLAT) or not await flat() or not await depart(M.FLAT):return false
	g.ui.redraw_bag()
	t.check(not port.supplies(g).has(false) and g.ui.task_note.text.contains("船厂"),"complete seven port errands and point to shipyard")
	if not walk(51.,1.) or not walk(M.PLANTERS[1],1.) or not firepit():return false
	print("CIVIC walk ",metres," metres")
	snapshots()
	return true

func trip():
	if not OS.get_cmdline_user_args().has("--port") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --port with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for n in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);port=g.region.port
	var passed=await route()
	t.check(passed,"walk to all three sites without teleporting")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
