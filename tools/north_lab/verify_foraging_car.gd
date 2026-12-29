extends "res://verify_foraging.gd"
# Exercise normal character creation, street traversal, a real shop
# pickup, an opening hatch, storage, a manual save and a return trip.
var proof=""
func capture(label):
	if not proof or DisplayServer.get_name()=="headless":return
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var file=proof.path_join("street_"+label+".jpg")
	t.check(root.get_texture().get_image().save_jpg(file,.956)==OK,"street photo "+label)
	await physics_frame
func run():
	proof=OS.get_environment("NORTH_QA_PROOF")
	if not g.first:tap(KEY_V)
	await physics_frame
	g.region.ensure(g)
	t.check(g.first and g.encounter.active,"first person and live enemies")
	await move(2.045,5.58)
	await interact("door",g.zone.FRONT)
	await move(2.045,1.14)
	await take("can_a")
	t.check(g.owns("can_a") and not failed,"meat tin taken from checkout")
	if failed:return
	await move(2.045,5.73)
	await move(-9.73,5.73)
	var fleet=g.motor.fleet
	var car=fleet.live[0]
	var spot=fleet.matrix(car)*Vector3(0.,0.,3.29)
	await move(spot.x,spot.z)
	if failed:
		t.check(false,"walk to parked car")
		return
	await face(fleet.center(car,1))
	await capture("closed")
	t.check(not g.motor.storage.access(g) and g.focused()==fleet.key(0,1),"closed hatch in ordinary game")
	await interact(fleet.key(0,1),fleet.center(car,1))
	for i in 50:await physics_frame
	await face(fleet.matrix(car)*Vector3(0.,.858,2.044))
	t.check(g.motor.storage.hold(g)==0 and fleet.opened(car,1),"local compartment in ordinary game")
	await capture("opened")
	tap(KEY_TAB);await physics_frame
	t.check(g.inspection and g.ui.storage_on and g.ui.storage_site==0,"Tab default at tailgate")
	var original=g.slots.can_a
	t.drag(original,"car4")
	t.check(g.slots.can_a=="boot0_4" and g.ui.uid("car4")=="can_a" and not g.drops.can_a.visible,"real tin moves to fifth slot")
	await capture("stored")
	tap(KEY_TAB);await physics_frame
	await interact(fleet.key(0,1),fleet.center(car,1))
	for i in 46:await physics_frame
	t.check(not fleet.opened(car,1) and not g.motor.storage.access(g),"closed after placing")
	tap(KEY_F5)
	await physics_frame
	var path=g.path_save()
	t.check(FileAccess.file_exists(path),"ordinary F5 archive")
	if not FileAccess.file_exists(path):return
	var original_file=FileAccess.get_file_as_bytes(path)
	await interact(fleet.key(0,1),fleet.center(car,1))
	for i in 48:await physics_frame
	tap(KEY_TAB);await physics_frame
	t.drag("car4",original)
	tap(KEY_TAB);await physics_frame
	t.check(g.owns("can_a") and g.slots.can_a==original,"retrieve before load")
	tap(KEY_F9)
	for i in 12:await physics_frame
	t.check(g.slots.can_a=="boot0_4" and not fleet.opened(car,1) and not g.owns("can_a"),"restore earlier state with F9")
	t.check(original_file==FileAccess.get_file_as_bytes(path),"manual file unchanged")
	await interact(fleet.key(0,1),fleet.center(car,1))
	for i in 48:await physics_frame
	tap(KEY_TAB);await physics_frame
	t.drag("car4",original)
	tap(KEY_TAB);await physics_frame
	t.check(g.owns("can_a") and not g.slots.find_key("boot0_4") and not g.drops.can_a.visible and not failed,"one physical tin after second recovery")
	print("ORDINARY WALK hp=",g.hp," site=",car.slot," reached=",g.pawn.position," infected seen=",seen.keys())
