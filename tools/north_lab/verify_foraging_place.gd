extends "res://verify_foraging_car.gd"

func click(code):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=root.get_visible_rect().size*.5
		event.button_index=code
		event.pressed=down
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func run():
	proof=OS.get_environment("NORTH_QA_PROOF")
	if not g.first:tap(KEY_V)
	await physics_frame
	g.region.ensure(g)
	await move(2.045,5.58)
	await interact("door",g.zone.FRONT)
	await move(2.045,1.14)
	await take("can_a")
	if failed:
		t.check(false,"ordinary pickup");return
	tap(KEY_1)
	await wait_for_hands()
	t.check(g.active=="can_a" and g.encounter.active,"held tin in ordinary game")
	var initial=g.slots.can_a
	await face(Vector3(1.74,.84,-.144))
	tap(KEY_P)
	await physics_frame
	click(MOUSE_BUTTON_WHEEL_UP)
	var angle=g.placing.angle
	t.check(g.placing.item=="can_a" and not g.placing.reason and g.slots.can_a==initial,"hold while previewing in normal game")
	await capture("setting")
	click(MOUSE_BUTTON_LEFT)
	await wait_for_hands()
	t.check(g.slots.can_a=="world" and g.near("can_a") and not g.placing.item and not "can_a" in g.quick and not g.opened.can_a,"no consumption during left click")
	tap(KEY_F5)
	for i in 3:await physics_frame
	var path=g.path_save()
	t.check(FileAccess.file_exists(path),"regular F5 file")
	if not FileAccess.file_exists(path):return
	var saved=FileAccess.get_file_as_bytes(path)
	var saved_transform=g.drops.can_a.transform
	await interact("can_a",g.placing.placed.center(g,"can_a"))
	t.check(g.owns("can_a") and not g.placing.placed.poses.has("can_a"),"retrieve normally")
	tap(KEY_F9)
	for i in 8:await physics_frame
	t.check(saved==FileAccess.get_file_as_bytes(path) and g.drops.can_a.transform.is_equal_approx(saved_transform) and g.slots.can_a=="world" and g.near("can_a"),"F9 restored the rotated original")
	await interact("can_a",g.placing.placed.center(g,"can_a"))
	t.check(g.owns("can_a") and not g.drops.can_a.visible and not failed,"once after reloading")
	print("PLACE ROUTE hp=",g.hp," yaw=",angle)
