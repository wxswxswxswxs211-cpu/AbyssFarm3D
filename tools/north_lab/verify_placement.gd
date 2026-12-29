extends "res://verify_trunks.gd"
const HOUSE_FILE="user://place_check.json"
const CHECKOUT=Vector3(1.788,.84,-.167)
const GROUND=Vector3(1.072,.003,1.856)
const STAND=Vector3(1.82,.004,1.25)
var setdown

func focus_place(where,target):
	look_at_(where,target)
	setdown.update(g)
	g.ui.status()
	print("AIM ",target," ",setdown.reason," at ",setdown.space.hit_point," box ",setdown.space.box)

func begin_place(id,where,target):
	if not hand(id) or not g.kit.select(id):
		t.check(false,"prepare "+id)
		return
	if g.guns.mode=="draw":g.guns.tick(.71)
	look_at_(where,target)
	t.press_key(KEY_P)
	focus_place(where,target)
	t.check(setdown.item==id and g.active==id and g.owns(id),"P starts "+id)

func confirm_here(id):
	var expected=setdown.space.pivot
	var n=e.noise.count
	var landing=setdown.space.hit_point
	t.mouse_press(MOUSE_BUTTON_LEFT)
	g.camera_tick(.2)
	g.ui.status()
	t.check(e.noise.count==n+1 and e.noise.centre.distance_to(landing)<.001 and e.noise.latest==e.noise.item_sound(g,id),"single contact at actual support "+id)
	t.check(not setdown.item and not g.owns(id) and id in setdown.placed.poses and g.drops[id].visible and g.drops[id].position.is_equal_approx(expected),"place original "+id)
	t.check(not g.active and not id in g.quick and not g.play.holding and not g.play.guarding and not g.lock,"clear links and no attack "+id)

func photo(label):
	if not proof or DisplayServer.get_name()=="headless":return
	g.ui.status()
	for i in 7:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("place_"+label+".jpg"),.967)==OK,"photo "+label)
	await physics_frame

func round_trip():
	var contact_count=e.noise.count
	g.loads.pet=true
	begin_place("pet",STAND,CHECKOUT)
	var original=g.slots.pet
	var before=setdown.angle
	for i in 3:t.mouse_press(MOUSE_BUTTON_WHEEL_UP)
	t.check(setdown.angle==posmod(before+45,360) and g.active=="pet","turn three detents")
	t.mouse_press(MOUSE_BUTTON_RIGHT)
	t.check(not setdown.item and not g.play.guarding and g.slots.pet==original and g.loads.pet,"cancel glassware without drinking")
	t.press_key(KEY_P);t.press_key(KEY_ESCAPE)
	t.check(not setdown.item and not g.frozen and g.active=="pet","Esc cancels first")
	t.press_key(KEY_P);t.press_key(KEY_TAB)
	t.check(not setdown.item and g.inspection and g.slots.pet==original,"Tab cancels and starts inventory")
	t.press_key(KEY_TAB)
	t.press_key(KEY_P)
	var occupied=g.drops.can_a.position
	focus_place(STAND,Vector3(occupied.x,.84,occupied.z))
	t.check(setdown.reason.contains("已有物品"),"avoid can on desk")
	t.mouse_press(MOUSE_BUTTON_LEFT)
	t.check(g.active=="pet" and g.slots.pet==original and g.loads.pet and setdown.item=="pet","invalid click does not drink or drop")
	await photo("busy")
	focus_place(STAND,Vector3(.931,.84,-.25))
	t.check(setdown.reason.contains("已有物品"),"avoid visual-only coffee mug")
	focus_place(STAND,Vector3(1.76,.84,.216))
	t.check(setdown.reason.contains("悬空"),"unsupported edge")
	focus_place(STAND,CHECKOUT)
	t.check(not setdown.reason,"supported checkout")
	t.mouse_press(MOUSE_BUTTON_WHEEL_DOWN)
	await photo("tin")
	g.quick[0]="pet"
	t.check(e.noise.count==contact_count,"no contact sound before successful commit")
	confirm_here("pet")
	var tap_radius=e.noise.contact_range
	t.check(e.noise.latest=="tin" and tap_radius>1. and tap_radius<3.8,"controlled set-down is quiet")
	t.check(g.near("pet") and g.focused()=="pet" and g.loads.pet,"reachable full bottle")
	await photo("done")
	g.store_game(HOUSE_FILE)
	var bytes=FileAccess.get_file_as_bytes(HOUSE_FILE)
	var data=JSON.parse_string(bytes.get_string_from_utf8())
	var placed=g.drops.pet.transform
	t.check(data.street.placed.has("pet") and g.street.valid(data.duplicate(true)),"valid placement row")
	t.check(g.take("pet") and not "pet" in setdown.placed.poses and g.drops.pet.basis.is_equal_approx(Basis.IDENTITY),"remove placement on pickup")
	g.restore(HOUSE_FILE)
	t.check(bytes==FileAccess.get_file_as_bytes(HOUSE_FILE) and g.drops.pet.transform.is_equal_approx(placed) and g.slots.pet=="world" and g.loads.pet,"read only restore at desk")
	t.check(e.noise.count==0,"loading a placed item does not issue a new contact")
	t.check(g.take("pet") and g.loads.pet,"recover full bottle after load")
	g.kit.select("pet")
	t.press_key(KEY_G)
	t.check(e.noise.latest=="tin" and e.noise.contact_range>tap_radius*2. and g.take("pet"),"same bottle dropped loudly")
	print("BOTTLE normal=",e.noise.contact_range," careful=",tap_radius)
	for row in [true,1,{},[0.,0.],[0.,0.,""],[0.,.38,.3],[TAU,0,0],[0,NAN,0],[INF,0.,1.]]:
		var invalid=data.duplicate(true)
		invalid.street.placed.pet=row
		t.check(not g.street.valid(invalid),"reject invalid normal or heading "+str(row))
	var unknown=data.duplicate(true)
	unknown.street.placed.nope=[0.,0.,0.]
	t.check(not g.street.valid(unknown),"no invented item")
	unknown=data.duplicate(true)
	unknown.street.placed["boots"]=[0.,0.,0.]
	unknown.items.boots="p7"
	t.check(not g.street.valid(unknown),"no simultaneous pocket and placement")
	var legacy=data.duplicate(true)
	legacy.street.erase("placed")
	t.check(g.street.valid(legacy) and g.play.load_state(legacy),"older v4 with no placements")

func ground_check():
	var at=Vector3(1.11,.005,1.025)
	g.first=true
	begin_place("axe",at,GROUND)
	t.check(not setdown.reason and setdown.space.box.size.y<.05 and setdown.space.box.size.x>.68,"axe rests on broad face")
	t.mouse_press(MOUSE_BUTTON_WHEEL_UP)
	t.mouse_press(MOUSE_BUTTON_WHEEL_UP)
	await photo("axe")
	confirm_here("axe")
	var ref=g.drops.axe.transform
	t.check(g.near("axe") and g.focused()=="axe","look at centre instead of pivot")
	g.store_game(HOUSE_FILE)
	var data=JSON.parse_string(FileAccess.get_file_as_string(HOUSE_FILE))
	t.check(g.street.valid(data.duplicate(true)) and data.street.placed.has("axe"),"stored tool")
	t.press_key(KEY_F);g.timeline(1.08)
	t.check(g.owns("axe") and not g.drops.axe.visible,"take flat axe by F")
	g.restore(HOUSE_FILE)
	t.check(g.drops.axe.transform.is_equal_approx(ref) and g.near("axe"),"restored flat axe")
	t.check(g.take("axe"),"recover axe")
	begin_place("sling1",at,GROUND)
	var ammo=g.guns.ammo.duplicate(true)
	for i in 24:t.mouse_press(MOUSE_BUTTON_WHEEL_DOWN)
	t.check(not setdown.reason and g.guns.ammo==ammo and not g.guns.mode,"wheel does not switch or reload gun")
	t.press_key(KEY_R);t.press_key(KEY_G);t.press_key(KEY_U);t.press_key(KEY_SPACE)
	t.check(setdown.item=="sling1" and not g.guns.mode and not g.jumped,"holds reload, jump and quick drop")
	await photo("rifle")
	confirm_here("sling1")
	t.check(g.guns.ammo==ammo and g.near("sling1") and g.take("sling1"),"no shot emitted by placement")
	begin_place("pet",at,GROUND)
	var where=g.slots.pet
	g.hp-=2
	setdown.update(g)
	t.check(not setdown.item and g.slots.pet==where and g.loads.pet,"injury cancels with no lost contents")
	g.hp+=2
	t.press_key(KEY_G)
	t.check(not g.active and g.slots.pet=="world" and not g.placing.placed.poses.has("pet") and g.take("pet"),"G remains immediate and independent")

func safety():
	g.first=true
	g.zone.angle=1.69;g.zone.hinge.rotation.y=1.69;g.zone.door_goal=true
	g.zone.hinge.force_update_transform()
	await physics_frame
	var at=Vector3(2.33,.005,2.61)
	begin_place("pet",at,Vector3(2.08,0.,3.45))
	t.check(setdown.reason.contains("开门"),"future swing of open door")
	await photo("door")
	focus_place(Vector3(2.08,.005,4.965),Vector3(2.06,0.,4.))
	t.check(setdown.reason.contains("开门"),"threshold")
	focus_place(Vector3(3.56,.005,3.34),Vector3(3.56,.6,4.14))
	t.check(setdown.reason.contains("太陡"),"cannot set on wall")
	focus_place(at,Vector3(1.91,0.,.24))
	t.check(setdown.reason!="","beyond arm's reach")
	t.press_key(KEY_P)
	g.zone.angle=0.;g.zone.hinge.rotation.y=0.;g.zone.door_goal=false
	g.zone.hinge.force_update_transform()
	await physics_frame
	var outside=Vector3(2.045,.012,4.62)
	g.pawn.position=outside
	# A third-person camera past the closed door would otherwise see a
	# valid surface through it. The body ray has to reject this side.
	t.press_key(KEY_P)
	t.aim(Vector3(2.045,1.45,3.5),Vector3(2.045,.002,3.8))
	setdown.update(g)
	t.check(setdown.reason.contains("被挡住"),"cannot place through closed door from camera side")
	t.press_key(KEY_ESCAPE)
	g.pawn.position=STAND
	g.first=false
	begin_place("pet",STAND,CHECKOUT)
	t.check(not setdown.reason,"third-person counter placement")
	await photo("shoulder")
	t.press_key(KEY_P)
	g.first=true
	# A late obstacle appears between the last preview and the click.
	begin_place("pet",STAND,CHECKOUT)
	var block=g.zone.collide(g.zone,CHECKOUT+Vector3.UP*.245,Vector3(.17,.09,.16))
	block.force_update_transform()
	await physics_frame
	t.mouse_press(MOUSE_BUTTON_LEFT)
	t.check(setdown.item=="pet" and g.owns("pet") and setdown.reason,"late obstruction re-tested")
	block.free()
	t.press_key(KEY_P)

func slope():
	# Controlled ramp over a flat floor, then a steeper version.
	var at=Vector3(1.21,.004,1.206)
	var point=Vector3(1.21,.171,2.229)
	var ramp=g.zone.collide(g.zone,point-Vector3.UP*.05,Vector3(1.88,.10,.773))
	ramp.rotation.z=deg_to_rad(8.5);ramp.force_update_transform()
	await physics_frame
	begin_place("glass",at,point)
	t.check(not setdown.reason and setdown.space.guide.basis.y.dot(ramp.basis.y)>.9999,"mild slope supports glass")
	confirm_here("glass")
	var axis=g.drops.glass.basis.y.normalized()
	t.check(axis.dot(ramp.basis.y)>.9999 and g.near("glass"),"bottle aligned to normal")
	g.store_game(HOUSE_FILE)
	t.check(g.take("glass"),"recover tilted bottle")
	g.restore(HOUSE_FILE)
	t.check(g.drops.glass.basis.y.normalized().dot(axis)>.9999 and g.take("glass"),"restore tilt")
	ramp.rotation.z=deg_to_rad(19.);ramp.force_update_transform()
	await physics_frame
	begin_place("glass",at,point)
	t.check(setdown.reason.contains("陡"),"steep slope rejected")
	t.press_key(KEY_P)
	ramp.free()
	await physics_frame
	t.check(g.active=="glass" and not g.placing.item,"keep bottle after unsafe slope")

func sizes():
	var types=[]
	t.check(e.noise.item_sound(g,"glass")=="jar" and e.noise.item_sound(g,"can_a")=="tin" and e.noise.item_sound(g,"axe")=="tool" and e.noise.item_sound(g,"shirt")=="fabric","contact material family")
	var anchored=0
	var pad=Vector3(1.05,0.,1.9)
	var at=Vector3(1.05,.004,.94)
	look_at_(at,pad)
	g.pawn.force_update_transform()
	await physics_frame
	for id in g.drops:
		var old=g.drops[id].transform
		var box=setdown.Poses.local_box(g,id)
		if box.size.y>.001 and box.size.x>.001 and box.size.z>.001 and box.size.is_finite() and box.size.length()<2.5:anchored+=1
		else:print("ODD BOUNDS ",id," ",box)
		var kind=g.WORLD[id][1]
		if kind in types and id!="pole_cedar":continue
		types.append(kind)
		setdown.space.prepare(g,id)
		var error=setdown.space.probe(g,id,0.)
		if error:print("FLAT ",id," ",error," ",box,g.get_world_3d().direct_space_state.intersect_shape(setdown.space.clip,2))
		setdown.placed.attach(g,id,0.,Vector3.UP)
		g.drops[id].position=setdown.space.pivot
		var world=g.drops[id].transform*setdown.Poses.raw(g,g.drops[id])
		var center=setdown.placed.center(g,id)
		t.check(error=="" and center.distance_to(world.get_center())<.001 and absf(world.position.y-setdown.space.guide.origin.y)<.001,"floor supports "+id)
		setdown.placed.reset(g,id)
		g.drops[id].position=old.origin
		t.check(old.is_equal_approx(g.drops[id].transform),"restore previous basis "+id)
	t.check(anchored==g.drops.size(),"all "+str(anchored)+" have finite geometry")
	print("ANCHORS ",anchored," TYPES ",types.size())

func vehicles():
	await relocate(b+Vector3(1.,.034,3.))
	for index in 4:
		m.sit(g,index)
		t.press_key(KEY_P)
		t.check(not setdown.pending() and g.note.contains("Tab"),"redirect seat "+str(index)+" to storage")
		m.release(g)
	await relocate(STAND)
	var car=fleet.live[0]
	var tr=fleet.matrix(car)
	begin_place("pet",tr*Vector3(1.255,.091,0.),tr*Vector3(.635,1.,0.))
	t.check(setdown.reason!="","no loose item on car")
	t.press_key(KEY_P)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists(HOUSE_FILE):
		quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;store=m.storage;bag=g.ui;setdown=g.placing
	capsule.radius=.286;capsule.height=1.795
	await relocate(STAND)
	await round_trip()
	await ground_check()
	await safety()
	await slope()
	await sizes()
	await vehicles()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
