extends "res://verify_hand_room.gd"
const Glass=preload("res://range_mirror.gd")
const Route=preload("res://demo_routes.gd")
var room
var racks
var f
var album_mode=false

func key(code,down=true):
	var e=InputEventKey.new()
	e.pressed=down;e.keycode=code
	g.route_input(e)

func mouse(code,down,at=Vector2.ZERO):
	var e=InputEventMouseButton.new()
	e.button_index=code;e.pressed=down;e.position=at
	g.route_input(e)

func enter_room():
	change_scene_to_file("res://range_room.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(11)
	g.set_physics_process(false)
	room=g.gallery
	racks=room.racks
	f=g.guns
	t.check(room.ready and g.field_test and not g.season_test and g.portrait_stage==null,"isolated range started")
	t.check(g.pawn.is_on_floor() and not g.zone.is_visible_in_tree(),"physical floor above a hidden street")
	t.check(g.get_viewport().get_camera_3d()==g.cam and room.mirror.eye.get_world_3d()==g.cam.get_world_3d(),"one world, two observers")

func check_mirror():
	# The reflected eye sees the same rectangle in all postures. Reflected
	# X is inverted once in the panel material, never on the skeleton.
	var m=room.mirror
	var half=Vector3(Glass.WIDTH*.5,Glass.HEIGHT*.5,0)
	var size=Vector2(m.window.size)
	for first in [false,true]:
		for stance in 3:
			g.first=first
			g.play.posture(stance,true)
			room.pose_at(g,-1)
			g.pawn.position.x+=1.31*(-1 if stance==1 else 1)
			g.camera_tick(.5)
			var offset=m.eye.global_position-g.cam.global_position
			t.check(offset.is_equal_approx(Vector3.BACK*2.*(m.centre.z-g.cam.global_position.z)) and m.panel.visible,"reflected camera "+str([first,stance]))
			t.check(m.eye.unproject_position(m.centre+Vector3(-half.x,half.y,0)).length()<.1 and m.eye.unproject_position(m.centre+Vector3(half.x,-half.y,0)).distance_to(size)<.1,"aperture at noncentral eye "+str([first,stance]))
			t.check(g.actor.visible and (not (g.cam.cull_mask&Glass.BODY) if first else bool(g.cam.cull_mask&Glass.BODY)),"one visible body per camera")
	g.play.posture(0,true)
	room.pose_at(g,-1)
	var appearance=g.identity.style.duplicate()
	for event in [KEY_Y,KEY_F2,KEY_F3]:
		f.stop();key(event)
		g.camera_tick(.13)
		for node in [g.actor,g.hand_prop]:
			var units=node.find_children("*","GeometryInstance3D",true,false)
			t.check(units and units.all(func(unit):return unit.layers==Glass.BODY),"all carried details on reflected layer "+str(event))
		t.check(g.hand_view.find_children("*","GeometryInstance3D",true,false).all(func(unit):return not unit.layers&m.eye.cull_mask),"no second arms in glass")
	t.check(not (m.panel.layers&m.eye.cull_mask) and g.left_hand and appearance==g.identity.style and g.mask.visible,"persistent appearance, grip and gear swap without recursive panel")
	key(KEY_T)
	t.check(room.closeup.enabled and g.get_viewport().get_camera_3d()==room.closeup.eye,"live close-up")
	var before_zoom=room.closeup.radius
	mouse(MOUSE_BUTTON_WHEEL_UP,true)
	t.check(room.closeup.radius<before_zoom,"observer zoom")
	key(KEY_T)
	t.check(not room.closeup.enabled and g.get_viewport().get_camera_3d()==g.cam,"return to playing camera")
	key(KEY_F3);key(KEY_F3);key(KEY_F2);f.stop();key(KEY_Y)
	var n=room.current
	for j in 2:
		for sex in 2:
			var swap=InputEventKey.new()
			swap.keycode=KEY_F2;swap.pressed=true;swap.shift_pressed=true
			var initial=g.identity.style.duplicate()
			g.route_input(swap)
			t.check(initial==g.identity.style and g.portrait_stage==null,"no range identity hotkey "+str([j,sex]))
			var lineage=(1-sex) if j==0 else sex
			room.origin_by_body[sex]=lineage
			room.survivor(g,sex)
			t.check(int(g.female)==sex and g.identity.portrait_key()==lineage and g.identity.style.hair==g.identity.signature_hair(sex,lineage),"mirror fixture "+str([j,sex]))
			t.check(room.current==n and g.looks.face_mat.get_shader_parameter("east")==bool(lineage) and g.cap.visible,"live equipment on alternate head "+str([j,sex]))
		room.survivor(g,0)
		t.check(g.identity.portrait_key()==1-j and not g.female,"mirror keeps both rig sockets "+str(j))
	f.stop()

func check_guns():
	var all=f.GUNS+f.Line.RIG.keys()+f.Book.GUNS.keys()
	t.check(all.size()==85 and racks.index.size()==all.size() and all.all(func(id):return id in racks.index),"one position for each model")
	for i in racks.key.size():
		var id=racks.key[i]
		var wall=racks.walls[racks.place[i]]
		var point=racks.hung[i].get_parent().global_position
		var from=wall.to_global(Vector3(0,.02,2.54))
		g.pawn.position=from
		g.cam.look_at_from_position(g.eye(),point)
		t.check(racks.aimed(g)==i and racks.hung[i].is_visible_in_tree() and racks.plate_width[i]<1.478 and racks.plate_height[i]<1.04,"rack access "+id)
		key(KEY_F)
		t.check(g.active==id and f.weapon_id==id and g.owns(id),"picked "+id)
		if g.active!=id:room.equip(g,i)
		room.pose_at(g,0)
		var state=f.supply.state(g,f.ammo,f.equipped)
		var total=state.rounds
		t.check(total>0,"issued "+id)
		key(KEY_R);f.tick(.64);key(KEY_R,false)
		t.check(f.mode=="unload","unload begins "+id)
		f.tick(7.)
		t.check(not state.rounds,"unloaded "+id)
		key(KEY_R);key(KEY_R,false)
		t.check(f.mode=="reload","reload begins "+id)
		f.tick(7.)
		t.check(state.rounds>0,"loaded "+id)
		key(KEY_I);g.camera_tick(.1)
		t.check(f.mode=="inspect","inspect "+id)
		f.tick(3.);g.camera_tick(.2)
		var rounds=state.rounds
		var tally=room.hall.tallies[0].size()
		room.hall.last_hit=-1
		mouse(MOUSE_BUTTON_LEFT,true);mouse(MOUSE_BUTTON_LEFT,false)
		t.check(state.rounds==rounds-1 and f.mode=="fire","actual shot "+id)
		for j in 18:f.tick(.025)
		t.check(room.hall.last_hit==0 and room.hall.tallies[0].size()>=tally,"target hit "+id)
		f.live.clear()
		if i%8==7:await process_frame

func check_desk():
	room.equip(g,0)
	key(KEY_TAB)
	t.check(g.frozen and room.panel.page=="list","index opens without inventory")
	key(KEY_RIGHT);key(KEY_ENTER)
	t.check(not g.frozen and room.current==17,"keyboard confirmed highlighted gun")
	key(KEY_TAB)
	mouse(MOUSE_BUTTON_LEFT,true,room.panel.box(84).get_center())
	mouse(MOUSE_BUTTON_LEFT,false,room.panel.box(84).get_center())
	t.check(not g.frozen and room.current==84 and f.mode=="draw","mouse picks last entry without firing it")
	mouse(MOUSE_BUTTON_WHEEL_DOWN,true)
	t.check(room.current==0,"wheel wraps catalogue")
	key(KEY_ESCAPE)
	t.check(g.frozen and room.panel.page=="help","instructions")
	key(KEY_ESCAPE);key(KEY_4)
	f.stop();key(KEY_I)
	f.tick(.22)
	var prev=f.remaining
	key(KEY_P);room.step(g,.1)
	t.check(is_equal_approx(prev,f.remaining) and g.anim.speed_scale==0.,"freeze on a pose")
	key(KEY_P);key(KEY_F4);room.step(g,.1)
	t.check(is_equal_approx(prev-f.remaining,.04),"slower action")
	key(KEY_F4);key(KEY_F4)
	f.stop()
	for n in 3:
		key(KEY_BACKSPACE)
		key(KEY_1+n)
		t.check(not f.impacts.count and room.hall.last_hit==-1 and not room.mirror.panel.visible,"change target "+str(n))
		g.camera_tick(1.)
		t.check(f.acoustics.sample(g).place in ["room","hall"],"indoor response")
		mouse(MOUSE_BUTTON_LEFT,true);mouse(MOUSE_BUTTON_LEFT,false)
		for j in 23:f.tick(.023)
		t.check(room.hall.last_hit==n and f.impacts.count and room.hall.tallies[n].size()==1,"one entry for front impact "+str(n))
	key(KEY_BACKSPACE)
	room.equip(g,racks.index.sling1)
	for i in 5:
		f.stop()
		f.ammo[0].rounds=0
		key(KEY_R);key(KEY_R,false)
		f.tick(5.)
		room.step(g,.016)
		t.check(f.ammo[0].rounds==30,"training magazine cycle "+str(i))
	room.equip(g,racks.index.ns_pump)
	f.stop()
	key(KEY_B);key(KEY_R);key(KEY_R,false);f.tick(6.)
	t.check(f.ammo[2].rack.ns_pump.kind=="slug12","same live shell controls")
	key(KEY_4)
	for code in [KEY_F5,KEY_F9,KEY_G,KEY_M]:key(code)
	g.store_game("user://range_only.json")
	t.check(not FileAccess.file_exists(Route.AUTO) and not FileAccess.file_exists(g.path_save()) and not FileAccess.file_exists("user://range_only.json") and not g.play.atlas and not g.toss.bearing(),"practice never enters survival actions")

func snap(id):
	g.camera_tick(.088)
	room.closeup.update(g)
	room.panel.queue_redraw()
	await t.snap("gallery_"+id)

func album_work():
	g.note_time=0.;room.panel.clear_view=true
	await snap("mirror")
	key(KEY_V)
	await snap("full")
	key(KEY_V)
	key(KEY_T)
	room.closeup.yaw=-1.12
	for id in ["ns_gold","sling1","ns_akm","barrett"]:
		room.equip(g,racks.index[id]);f.stop()
		room.closeup.radius=2.18 if id=="barrett" else 1.71
		await snap(id)
		key(KEY_R)
		for part in 36:f.tick(1./60.)
		key(KEY_R,false)
		f.tick(f.duration*(.446-f.progress()))
		await snap(id+"_mag")
		f.tick(8.);key(KEY_R);key(KEY_R,false)
		f.tick(.483*f.duration)
		await snap(id+"_load")
		if id=="sling1":room.survivor(g,1)
		if id=="ns_akm":key(KEY_F3)
	key(KEY_T);room.survivor(g,0);key(KEY_F3);key(KEY_F3)
	room.equip(g,racks.index.ns_akm);f.stop()
	key(KEY_4)
	for code in [KEY_C,KEY_X,KEY_X]:
		key(code)
		for frame in 28:
			g.travel(.021,Vector2.ZERO,false,false)
			g.anim.advance(.021)
			g.camera_tick(.021)
		await snap("height"+str(g.play.stance))
	key(KEY_2)
	g.pawn.position.z+=6.14
	await snap("hall")
	key(KEY_2)
	room.panel.clear_view=false
	mouse(MOUSE_BUTTON_LEFT,true);mouse(MOUSE_BUTTON_LEFT,false)
	for i in 8:
		f.tick(.041)
		g.camera_tick(.041)
	await snap("shot")
	key(KEY_TAB);await snap("index")
	key(KEY_TAB);key(KEY_BACKSPACE)
	key(KEY_ESCAPE);await snap("keys")
	key(KEY_ESCAPE)
	var stand=racks.walls[5]
	g.pawn.position=stand.to_global(Vector3(.34,.015,2.91))
	g.yaw=PI*.5;g.pitch=-.093
	g.pawn.rotation.y=g.yaw
	g.camera_tick(.43)
	room.focus=racks.aimed(g)
	await snap("wall")

func run():
	if not OS.get_cmdline_user_args().has("--range-room") or not album or FileAccess.file_exists(Route.AUTO) or FileAccess.file_exists("user://street_01.json"):quit(2);return
	await enter_room()
	album_mode=DisplayServer.get_name()!="headless"
	if album_mode:await album_work()
	check_mirror()
	if not album_mode:await check_guns()
	check_desk()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
