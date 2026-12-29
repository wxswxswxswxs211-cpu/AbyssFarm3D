extends "res://verify_field_route.gd"
const SAVE="user://item_throw.json"
const FIELD=Vector3(2.,26.03,12.)
var f
var e

func key(down,echo=false):
	var event=InputEventKey.new()
	event.keycode=KEY_G;event.pressed=down;event.echo=echo
	g.route_input(event)

func barrier(at,size):
	var block=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	collision.shape=BoxShape3D.new()
	collision.shape.size=size
	block.add_child(collision)
	block.position=at
	g.add_child(block)
	return block

func ready_at(id,feet,direction=0.):
	f.cancel()
	g.pawn.position=feet
	g.pawn.velocity=Vector3.ZERO
	g.energy=94.
	g.yaw=direction;g.pawn.rotation.y=direction;g.pitch=.036
	await equip(id)
	g.quick[0]=id

func throw_one(id,hold,dt):
	var n=e.noise.count
	var node=g.drops[id].get_instance_id()
	key(true)
	f.tick(g,hold)
	key(true,true)
	t.check(f.held==id and g.owns(id) and g.active==id and f.bearing(),"hold "+id)
	key(false)
	f.tick(g,.072)
	t.check(g.owns(id) and f.strike>0.,"swing first "+id)
	f.tick(g,.087)
	t.check(g.slots[id]=="air" and not g.owns(id) and id not in g.quick and not g.active and not g.near(id),"leave grip "+id+" "+g.note)
	if not f.flights:return 0.
	var toss=f.flights[0]
	var before=toss.point
	f.tick(g,.043)
	t.check(not g.take(id) and not g.move_item(id,"p4") and e.noise.count==n,"nothing in reach or audible in flight "+id)
	t.check(toss.point.distance_to(before)>.031 and g.drops[id].visible,"physical travel "+id)
	for i in 480:
		f.tick(g,dt)
		if not f.flights:break
	t.check(not f.flights and g.drops[id].get_instance_id()==node and g.slots[id]=="world","settled once "+id)
	t.check(e.noise.count==n+1 and e.noise.centre.distance_to(f.last_hit)<.001,"one sound at impact "+id)
	var at=g.drops[id].position
	print("RANGE ",id," ",hold," ",dt," ",toss.travel()," ",at," impact ",toss.impact)
	t.check((at.distance_to(f.last_hit)<1.5 or (toss.bounce>0 and at.z>f.last_hit.z)) and at.y>25.98,"support below "+id)
	g.pawn.position=at+Vector3(.35,.02,.5)
	t.check(g.take(id),"recover "+id)
	return toss.travel()

func controls():
	await ready_at("can_a",g.START)
	var old=e.noise.count
	key(true)
	t.check(g.owns("can_a") and e.noise.count==old,"do not discard on key down")
	f.tick(g,.24);key(false)
	t.check(g.slots.can_a=="world" and not f.flights and e.noise.count==old+1 and g.take("can_a"),"tap sets down on curb")
	await ready_at("can_a",g.START)
	for cancel_key in [KEY_ESCAPE,KEY_TAB,KEY_M,KEY_Y,KEY_Z]:
		key(true);f.tick(g,.71);press(cancel_key)
		key(false);f.tick(g,.35)
		t.check(not f.held and not f.flights and g.owns("can_a"),"cancel "+str(cancel_key))
		if g.frozen:g.frozen=false
		if g.inspection:g.toggle_bag()
		if g.play.atlas:g.play.map_toggle()
		await ready_at("can_a",g.START)
	key(true);f.tick(g,.59)
	t.mouse_press(MOUSE_BUTTON_RIGHT)
	key(false);f.tick(g,.25)
	t.check(g.active=="can_a" and not f.flights and not g.play.guarding,"cancel right")
	key(true);f.tick(g,.94)
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	key(false);f.tick(g,.25)
	t.check(not f.held and not f.flights and g.owns("can_a"),"losing focus")
	await ready_at("can_a",FIELD)
	g.hp=0;key(true);g.hp=100
	t.check(not f.held,"death cannot prime")

func distance_checks():
	await ready_at("can_a",FIELD)
	var near=await throw_one("can_a",.31,.025)
	await ready_at("can_a",FIELD)
	var far=await throw_one("can_a",1.34,.016)
	await ready_at("can_a",FIELD)
	var slow=await throw_one("can_a",3.2,.241)
	await ready_at("sling1",FIELD)
	var ammo=g.guns.ammo[0].rounds
	var heavy=await throw_one("sling1",1.3,.025)
	t.check(near>1. and far>near*2. and heavy<far-.8 and heavy>1. and absf(far-slow)<.1,"charge mass and frame rate")
	t.check(g.guns.ammo[0].rounds==ammo and g.guns.equipped<0,"gun unchanged no shot")

func wall_test():
	var wall=barrier(FIELD+Vector3(0.,1.86,-3.7),Vector3(9.,4.,.065))
	await physics_frame
	await ready_at("can_a",FIELD)
	var range_=await throw_one("can_a",1.27,.32)
	t.check(range_<3.6 and range_>2.86 and g.drops.can_a.position.z>wall.position.z,"thin wall cannot tunnel even on slow frame")
	await ready_at("can_b",FIELD+Vector3.FORWARD*3.44)
	key(true);f.tick(g,1.1);key(false);f.tick(g,.17)
	t.check(g.owns("can_b") and f.flights.is_empty(),"do not spawn through wall")
	await ready_at("glass",FIELD)
	g.loads.glass=true
	var count=e.noise.count
	key(true);f.tick(g,.85);key(false);f.tick(g,.18)
	f.tick(g,.51)
	t.check(g.slots.glass=="used" and not g.loads.glass and e.fragile.last_id=="glass" and not g.drops.glass.visible,"glass breaks and spills")
	t.check(e.noise.latest=="glass" and e.noise.count==count+1 and not g.street.dropped.has("glass") and not g.placing.placed.poses.has("glass"),"one shatter at the wall")
	wall.queue_free()
	await physics_frame

func listener():
	e.reset();e.active=true
	var z=e.spawn(0,FIELD+Vector3(2.,0.,-11.))
	await ready_at("can_a",FIELD)
	var health=z.hp
	var far=await throw_one("can_a",1.3,.023)
	t.check(e.noise.recipients==1 and z.memory>0. and z.last_seen.distance_to(f.last_hit)<.19 and far>10. and z.hp==health,"investigate the landing site")
	z.enter("idle")
	z.position=FIELD+Vector3(.133,0.,-3.6);z.home=z.position
	z.last_seen=z.position
	await ready_at("can_b",FIELD)
	g.pitch=-.19
	await frame()
	var n=e.noise.count
	key(true);f.tick(g,1.2);key(false);f.tick(g,.17)
	f.tick(g,1.85)
	t.check(e.noise.count==n+1 and z.hp<health and z.hp>0. and not z.cuts,"can impact cannot be a bullet or a held axe "+str(z.hp))
	t.check(f.last_hit.distance_to(z.position)<2.25 and not f.flights and g.slots.can_b=="world","target intercepted arc")
	e.reset()
	await ready_at("motor_block",FIELD)
	key(true);f.tick(g,1.32);key(false);f.tick(g,.22)
	t.check(g.owns("motor_block") and not f.flights and g.note.contains("太重"),"no launching engine blocks")
	t.press_key(KEY_G)
	t.check(g.slots.motor_block=="world","can still set down heavy parts")

func resume():
	g.left_hand=false
	g.actor_change()
	await ready_at("pet",g.START,-PI*.5)
	g.loads.pet=true;g.pitch=-.24
	await frame()
	key(true);f.tick(g,.54);key(false);f.tick(g,.17)
	t.check(g.slots.pet=="air","save during throw")
	t.check(g.store_game(SAVE),"store at release")
	var data=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var p=g.drops.pet.position
	t.check(data.items.pet=="world" and f.flights.is_empty() and "air" not in data.items.values() and data.loads.pet and data.quick[0]=="","no temporary slots on disk")
	var bytes=FileAccess.get_file_as_bytes(SAVE)
	g.loads.pet=false
	g.drops.pet.position=Vector3.ONE
	g.restore(SAVE)
	t.check(g.loads.pet and g.drops.pet.position.distance_to(p)<.001 and g.slots.pet=="world" and FileAccess.get_file_as_bytes(SAVE)==bytes,"stored bottle restored exactly once "+g.note)
	await ready_at("can_a",g.START,-PI*.5)
	key(true);f.tick(g,.7);key(false);f.tick(g,.17)
	t.check(g.slots.can_a=="air","second flight")
	g.restore(SAVE)
	t.check(not f.flights and g.slots.can_a==data.items.can_a,"restore abandons only the later projectile")

func visual():
	await calendar(3,765)
	air.set_weather(g,0,true)
	g.zone.paint_sky()
	g.note_time=0.
	for id in ["can_a","sling1","axe"]:
		for left in [false,true]:
			g.left_hand=left;g.actor_change()
			await ready_at(id,g.START)
			var label=id+("_L" if left else "_R")
			var mod=grip(g.hand_view)
			var pos=mod.last_model.origin if id!="sling1" else g.guns.views[0].position
			key(true);f.tick(g,.93);await frame(.1)
			t.check(f.bearing() and g.active==id and (mod.last_model.origin.distance_to(pos)>.025 or (id=="sling1" and g.guns.views[0].position.distance_to(pos)>.024)),"draw back "+label)
			if photos:
				g.prompts="松开 G 投掷    ·    右键取消"
				g.ui.status();g.ui.show();g.ui.help.hide()
				await process_frame;await RenderingServer.frame_post_draw
				t.check(root.get_texture().get_image().save_jpg(album+"/wind_"+label+".jpg",.95)==OK,"photo "+label)
			key(false);f.tick(g,.12)
			await frame(.045);await picture("swing_"+label)
			f.cancel()
	await ready_at("can_a",g.START)
	key(true);f.tick(g,.86);key(false);f.tick(g,.171)
	f.tick(g,.045)
	await frame(.02)
	t.check(g.hand_view.visible and f.returning(g),"palm follows the throw")
	await picture("follow")
	f.tick(g,.36)
	await frame(.02)
	t.check(not g.hand_view.visible and not f.returning(g),"arm has settled")
	f.settle(g)
	await ready_at("can_b",g.START)
	g.first=false
	key(true);f.tick(g,1.)
	await frame()
	await picture("third")
	key(false);f.tick(g,.18);f.tick(g,.084)
	await frame(.02)
	await picture("air")
	f.settle(g)

func run():
	if FileAccess.file_exists(SAVE):quit(2);return
	await start("throw","throw")
	g.running_tests=true;g.pawn.show()
	f=g.toss;e=g.encounter
	var plane=barrier(Vector3(2.,25.88,1.),Vector3(60.,.24,70.))
	await physics_frame
	await resume()
	await controls()
	await distance_checks()
	await wall_test()
	await listener()
	plane.queue_free();await physics_frame
	await visual()
	end()
