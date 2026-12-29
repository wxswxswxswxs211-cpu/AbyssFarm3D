extends "res://verify_shutters.gd"
# --headless -s verify_freight_hits.gd -- --quay in a fresh test profile.
# Restore the same sealed box for each destructive trial. Only the initial
# loadout and player position are fixtures. All attacks use the input router.
const TEST_SAVE="user://automated_auto.json"
const Knife=preload("res://knife_form.gd")
const Axe=preload("res://axe_form.gd")
var crate
var target:Vector3

func face_box(distance:float):
	var p=crate.at+Vector3.BACK*distance
	g.pawn.velocity=Vector3.ZERO
	g.pawn.position=p;g.kit.previous=p
	g.region.ensure(g)
	var dir=g.eye().direction_to(target)
	t.head(p,atan2(-dir.x,-dir.z),asin(dir.y))

func left_click():
	t.mouse_press(MOUSE_BUTTON_LEFT)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT
	release.pressed=false
	g.route_input(release)

func blow(expected:int,label:String):
	var action="swing" if g.play.long_item() else "punch"
	var contact=Axe.CONTACT*g.anim.get_animation(action).length if action=="swing" else Knife.CONTACT
	var before=crate.hp
	left_click()
	g.timeline(contact-.01)
	t.check(g.lock==action and not g.play.struck and crate.hp==before,label+" windup")
	g.timeline(.012)
	t.check(g.play.struck and crate.hp==expected,label+" contact HP "+str(crate.hp))
	g.timeline(.06);g.timeline(1.5)
	t.check(not g.lock and crate.hp==expected,label+" single contact")

func stock(opened:bool):
	for id in crate.STOCK:
		t.check(g.slots.get(id)=="world" and g.street.dropped.has(id)==opened,"drop record "+id+" open="+str(opened))
		var item=g.drops[id]
		t.check(item.is_visible_in_tree()==opened and (item.position.distance_to(crate.at)<2. if opened else not g.near(id)),"physical stock "+id)

func fresh_box():
	g.running_tests=true;g.field_test=false
	g.restore(TEST_SAVE)
	g.running_tests=false;g.field_test=true
	await t.wait_frames(2)
	t.check(not g.active and crate.hp==4 and g.cast(g.eye(),target).get("collider")==crate.body,"reload intact freestanding crate")
	stock(false)

func hand_trial():
	face_box(3.2)
	blow(4,"out of reach")
	face_box(1.22)
	var ray=g.cast(g.eye(),target)
	t.check(ray.get("collider")==crate.body,"aim reaches the box")
	if not ray:return
	# Put the top edge halfway between the eye ray and the weapon ray.
	var chest=g.pawn.position.lerp(g.eye(),.77)
	var mid=g.eye().lerp(chest,.5).lerp(ray.position,.5)
	var wall=g.zone.collide(g.zone,mid-Vector3.UP*.5,Vector3(1.6,1.,.024))
	await t.wait_frames(2)
	t.check(g.cast(g.eye(),target).get("collider")==crate.body and g.cast(chest,ray.position).get("collider")==wall,"low barrier blocks only the hand")
	blow(4,"no punch over low barrier")
	wall.free()
	await t.wait_frames(2)
	blow(3,"bare fist")
	t.press_key(KEY_4)
	t.check(g.active=="knife","select utility knife")
	blow(1,"knife")
	stock(false)
	t.press_key(KEY_4)
	t.check(not g.active,"return to fists")
	blow(0,"finishing punch")
	await t.wait_frames(2)
	t.check(g.cast(g.eye(),target).is_empty(),"broken box no longer obstructs a ray")
	stock(true)

func axe_trial():
	await fresh_box()
	t.press_key(KEY_3)
	t.check(g.active=="axe","select fire axe")
	var wall=g.zone.collide(g.zone,crate.at+Vector3(0.,1.,.91),Vector3(2.,2.,.06))
	await t.wait_frames(2)
	t.check(g.cast(g.eye(),target).get("collider")==wall,"solid wall first")
	blow(4,"wall stops axe")
	wall.free()
	await t.wait_frames(2)
	t.press_key(KEY_F6)
	var e=g.encounter
	var guard=e.outposts.get("quay_watch")
	t.check(e.active and guard!=null,"enable front patrol")
	if not guard:return
	e.breathing_room=0.
	guard.enter("idle")
	# No simulation ticks, movement or gunfire can alert this guard.
	blow(0,"one axe swing")
	t.check(guard.memory>0. and (guard.last_seen-crate.at).slide(Vector3.UP).length()<.05,"patrol investigates the break at the box")
	t.press_key(KEY_F6)
	stock(true)

func rifle_shot(expected:int,label:String):
	face_box(4.3)
	var rounds=g.guns.ammo[0].rounds
	left_click()
	t.check(g.guns.live.size()==1 and g.guns.ammo[0].rounds==rounds-1 and crate.hp==4,label+" shot in flight")
	for i in 6:g.guns.flight(DT)
	t.check(g.guns.live.is_empty() and crate.hp==expected,label+" impact HP "+str(crate.hp))
	g.guns.tick(.5)

func gun_trial():
	await fresh_box()
	t.press_key(KEY_1)
	g.guns.tick(.7)
	t.check(g.active=="sling1" and not g.guns.mode,"draw loaded M4")
	var wall=g.zone.collide(g.zone,crate.at+Vector3(0.,1.,1.8),Vector3(2.,2.,.1))
	await t.wait_frames(2)
	rifle_shot(4,"wall stops bullet")
	var mark=g.guns.impacts.latest
	t.check(is_instance_valid(mark) and mark.get_parent()==wall,"shot struck cover")
	stock(false)
	g.guns.impacts.clear();wall.free()
	await t.wait_frames(2)
	rifle_shot(0,"one rifle round")
	stock(true)
	g.guns.sound.stop()
	t.press_key(KEY_1)
	face_box(.81)
	for id in crate.STOCK:
		use(id,g.drops[id].position+Vector3.UP*g.drop_height(id)*.5)
		t.check(g.owns(id) and not g.drops[id].visible and not g.street.dropped.has(id),"pick up loose "+id)
	blow(0,"punch empty space")
	for id in crate.STOCK:t.check(g.owns(id) and not g.street.dropped.has(id),"no duplicate "+id)

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(TEST_SAVE):
		push_error("Use -- --quay with a fresh test profile")
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters
	exit_car()
	g.first=true
	crate=port.freight
	target=crate.at+Vector3.UP*crate.SIZE.y*.5
	face_box(1.22)
	g.slots.sling1="back1"
	for id in ["axe","knife"]:g.slots[id]=g.bag_slot()
	g.quick=["sling1","","axe","knife",""]
	g.refresh()
	await t.wait_frames(2)
	t.check(m.seat<0 and not g.active and crate.hp==4 and is_instance_valid(crate.body),"on foot facing sealed crate")
	stock(false)
	g.running_tests=true;g.field_test=false
	g.store_game(TEST_SAVE)
	g.running_tests=false;g.field_test=true
	t.check(FileAccess.file_exists(TEST_SAVE),"isolated fixture saved")
	await hand_trial()
	await axe_trial()
	await gun_trial()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
