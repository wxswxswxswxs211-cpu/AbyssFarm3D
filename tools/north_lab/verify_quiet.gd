extends "res://verify_signals.gd"
# Disposable profiles only. Items are collected from the actual desks and
# workshop. Location changes between districts are a fixture shortcut.
const FILE="user://quiet_test.json"
const K="quiet_patrol"
const M="quiet_armory"
const C="quiet_field"
const BAG="patch_case"
var f
var q
var visible_run=false
func still(label):
	if not visible_run:return
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var name=OS.get_environment("NORTH_QA_PROOF").path_join("hush_"+label+".jpg")
	t.check(root.get_texture().get_image().save_jpg(name,.95)==OK,"capture "+label)

func look(at):
	var v=g.eye().direction_to(at)
	t.head(g.pawn.position,atan2(-v.x,-v.z),asin(v.y))

func collect(id,workshop=false):
	var pt=g.drops[id].position
	var eye=Vector3(pt.x,.008 if workshop else P.CENTRE.y+.012,pt.z-.935)
	t.head(eye,PI,-.38);g.region.ensure(g)
	await t.wait_frames(3)
	look(pt+Vector3.UP*g.drop_height(id)*.5)
	if id in q.PARTS:
		t.check(g.ui.icon_for(id)!=null and g.drops[id].visible and g.zone.bounds(g.drops[id]).size.length()>.093,id+" mesh and icon")
		await still(id)
	var reach=g.near(id)
	var focus=g.focused()
	t.check(reach and focus==id and g.take(id),"reach "+id+" at "+str(pt)+" focus="+focus)
	if not g.owns(id):
		g.slots[id]=g.bag_slot();g.refresh()

func equip(gun):
	t.check(g.kit.select(gun),"equip "+gun)
	f.tick(.81);f.stop();f.view()
func spend(gun):
	var unit=f.supply.state(g,f.ammo,f.equipped)
	var n=unit.rounds
	reset()
	var id=q.mounts.get(gun,"")
	t.head(source,0.,.72);f.prepare_view(.9)
	fire()
	var count=heard().size()
	t.check(n>0 and unit.rounds==n-1 and f.live.size()==1 and s.latest=="gun" and count>0,"committed shot and nearby reaction "+gun+" "+id)
	print("REPORT ",gun," fitted=",id," reactions=",count," gain=",f.sound.volume_db," mix=",f.sound.stream.get_length())
	f.live.clear();f.tick(.46);f.view()
	return count

func on_model(ob,part):
	var n=ob.find_children("QuietPart","Node3D",true,false)
	if not part:return n.is_empty() and not ob.has_meta("quiet_piece")
	return ob.get_meta("quiet_piece","")==part and n.size()==1 and n[0].get_parent().name in ["Main","Slide"]

func save():
	g.store_game(FILE)
	return FileAccess.get_file_as_string(FILE)
func write(d):
	var file=FileAccess.open(FILE,FileAccess.WRITE)
	file.store_string(JSON.stringify(d));file.close()

func saves():
	var text=save()
	var d=JSON.parse_string(text)
	t.check(d.quiet.left[M]==35 and d.quiet.mounts.get("sling1")==M and d.items[M]=="used" and not M in d.scene.drops,"save has exactly one used and mounted item")
	var before=q.record()
	for key in ["missing","dangling","duplicate","negative","fraction","excess","missing-count","in-pack","dormant","invalid","wrong","detached","spent","fake-world"]:
		var bad=d.duplicate(true)
		match key:
			"missing":bad.erase("quiet")
			"dangling":bad.items.sling1="used"
			"duplicate":bad.quiet.mounts.pistol_duty=M
			"negative":bad.quiet.left[M]=-1
			"fraction":bad.quiet.left[M]=3.8
			"excess":bad.quiet.left[M]=38
			"missing-count":bad.quiet.left.erase(K)
			"in-pack":bad.items[M]="p21"
			"dormant":bad.items[BAG]="p19"
			"invalid":bad.quiet.mounts.sling1=["misc"]
			"wrong":bad.quiet.mounts.sling1=K
			"detached":bad.quiet.mounts.clear()
			"spent":bad.quiet.left[M]=0
			"fake-world":bad.scene.drops[M]=[0.,0.,0.]
		write(bad);g.hp=71;g.restore(FILE)
		t.check(g.hp==71 and q.record()==before,"reject malformed "+key+" before mutation")
	var old=d.duplicate(true)
	old.erase("quiet")
	for id in q.PARTS:old.items.erase(id);old.scene.drops.erase(id)
	write(old)
	var raw=FileAccess.get_file_as_string(FILE)
	g.hp=62;g.restore(FILE)
	t.check(g.hp==int(d.hp) and q.mounts.is_empty() and g.slots[M]=="world" and g.slots[C]=="used" and g.drops[K].position.distance_to(q.places[K])<.005 and raw==FileAccess.get_file_as_string(FILE),"pre-accessory save gains unclaimed stock without disk changes")
	write(d);g.hp=69;g.restore(FILE)
	t.check(g.hp==int(d.hp) and q.record()==before and on_model(g.pov_prop,M),"restore fitted model and wear")
	f.tick(1.)
	var m=g.motor
	t.head(m.position+Vector3.RIGHT*1.9,PI*.5,-.08)
	g.region.ensure(g)
	m.sync_body()
	m.sit(g,1)
	t.check(g.move_item("sling1","car16") and not g.owns("sling1") and q.mounts.get("sling1")==M,"gun and attachment in one car slot")
	var packed=save()
	q.mounts.clear();g.slots.sling1="back1";g.refresh()
	g.restore(FILE)
	t.check(g.slots.sling1=="car16" and q.record()==before and g.slots[M]=="used" and FileAccess.get_file_as_string(FILE)==packed,"cargo returns with mounted part")
	m.release(g)
	write(d);g.restore(FILE)
	g.first=true;f.tick(1.)
	t.check(g.active=="sling1" and q.record()==before and f.equipped==0,"same gun equipped again")

func fill_pack():
	var before=g.slots.duplicate()
	for id in g.slots:
		if not g.bag_slot():break
		if g.slots[id]=="world" and id not in q.PARTS:g.slots[id]=g.bag_slot()
	t.press_key(KEY_U)
	t.check(not g.bag_slot() and M in q.mounts.values() and not g.owns(M),"no empty cell, no loss")
	g.slots=before;g.refresh()
	t.press_key(KEY_U)
	t.check(g.owns(M) and not "sling1" in q.mounts and q.left[M]==35 and on_model(g.pov_prop,"") and not f.trigger_held,"U returns the same worn item")

func blocked_test():
	var n=q.left[M]
	f.stop();t.head(source,0.,0.)
	var pt=g.eye()+Vector3.FORWARD*.934
	var wall=g.zone.collide(g.zone,pt,Vector3(.69,.84,.05))
	await t.wait_frames(3)
	f.prepare_view(.81)
	var bullets=f.ammo[0].rounds
	var prev=s.count
	fire()
	t.check(f.clearance.blocked and not f.live and q.left[M]==n and f.ammo[0].rounds==bullets and s.count==prev,"longer attachment reaches wall first")
	f.stop();q.detach(g);f.prepare_view(.85)
	t.check(not f.clearance.blocked,"shorter unmodified prop clears the same wall")
	wall.free()
	await t.wait_frames(3)
	g.use(M)
	f.ammo[0].rounds=0
	f.stop();fire()
	t.check(q.left[M]==n and s.count==prev and f.live.is_empty(),"no wear on empty trigger")
	f.ammo[0].rounds=bullets
	f.reload(true);t.press_key(KEY_U)
	t.check(q.mounts.get("sling1")==M and q.left[M]==n,"cannot detach in reload animation")
	f.stop()

func same_building():
	var at=P.CENTRE+P.MAP.local_to_port(P.MAP.CLINIC,Vector3(0.,.012,-2.953))
	var contacts=[]
	for action in ["plain","damped"]:
		if action=="damped":g.use(M)
		reset()
		t.head(at,0.,.09);f.prepare_view(.9)
		var rounds=f.ammo[0].rounds
		fire()
		var ids=heard();contacts.append(ids)
		print("ROOM ",action," count=",ids.size()," heard=",ids)
		t.check("port_clinic" in ids and f.ammo[0].rounds==rounds-1 and not e.residents.port_clinic.tracking,"same interior reaction "+action)
		f.live.clear();f.tick(.45)
	t.check(contacts[1].size()<contacts[0].size(),"distant people stay put after same-room damped shot")
	t.press_key(KEY_U)
	t.head(source,0.,.7)
	reset()

func rifle():
	equip("sling1")
	var loud=spend("sling1")
	var a=f.sound.volume_db
	var mass=g.burden.update(g)
	g.quick[4]=M
	t.press_key(KEY_TAB);await process_frame
	t.drag(g.slots[M],"grip")
	var ok=q.mounts.get("sling1")==M
	t.check(ok and g.quick[4]=="" and not g.owns(M) and is_equal_approx(g.burden.update(g),mass),"drag to grip, clear shortcut and preserve total mass")
	await still("pack")
	t.press_key(KEY_TAB)
	if not ok:g.use(M)
	t.check(on_model(g.hand_prop,M) and on_model(g.pov_prop,M) and on_model(g.drops.sling1,M),"FP TP and world versions all use Main")
	g.use(C)
	t.check(g.owns(C) and q.mounts.get("sling1")==M,"occupied mount blocks replacement")
	t.head(source,0.,.01);f.view()
	await still("m4")
	f.inspect_weapon();f.tick(.44);f.view()
	await still("inspect")
	f.stop()
	var quiet=spend("sling1")
	t.check(f.sound.stream==q.reports[M] and f.sound.volume_db<a-8. and quiet<loud and q.left[M]==35 and f.attachment.visible,"shorter mix and fewer listeners with armory part")
	await blocked_test()
	saves()
	fill_pack()
	g.use(C)
	var scratch=spend("sling1")
	t.check(scratch>=quiet and scratch<loud,"field part less effective than armory")
	for i in 4:spend("sling1")
	t.check(not "sling1" in q.mounts and f.sound.stream==q.reports[C] and q.left[C]==0 and not g.owns(C) and on_model(g.hand_prop,""),"field device expires after exactly five rounds")
	t.check(spend("sling1")==loud and f.sound.stream==f.reports[0] and f.sound.volume_db==a,"next round unsuppressed without changing guns")
	var saved=save()
	q.left[C]=4;g.restore(FILE)
	t.check(q.left[C]==0 and not C in q.mounts.values() and not g.owns(C) and FileAccess.get_file_as_string(FILE)==saved,"spent field part stays spent")
	g.use(M)

func sidearm():
	equip("pistol_duty")
	f.reload(false);f.tick(2.)
	t.check(f.ammo[2].duty.rounds==15,"duty pistol uses found magazine and ammo")
	var loud=spend("pistol_duty")
	g.use(K);f.view()
	t.check(on_model(g.hand_prop,K) and on_model(g.pov_prop,K) and on_model(g.drops.sling1,M),"K9 slide uses independent part")
	t.head(source,0.,0.);g.camera_tick(.1)
	await still("pistol")
	var soft=spend("pistol_duty")
	t.check(soft<loud and q.left[K]==17 and q.left[M]==35 and f.sound.stream==q.reports[K],"pistol reaches close listeners only")
	g.slots.pistol=g.bag_slot()
	equip("pistol")
	t.check(not "pistol" in q.mounts and on_model(g.hand_prop,"") and not f.attachment.visible and not q.detach(g),"other K9 does not inherit mount or HUD")
	equip("pistol_duty")
	t.press_key(KEY_U);equip("sling1");g.use(K)
	t.check(g.owns(K) and q.mounts.get("sling1")==M and q.left[K]==17,"rejected wrong weapon keeps item")
	t.press_key(KEY_U)
	g.slots.sling2=g.bag_slot()
	equip("sling2");g.use(K);g.use(M)
	t.check(g.owns(K) and g.owns(M) and not "sling2" in q.mounts,"no unsupported shotgun installation")
	equip("sling1")
	same_building()

func burst_and_loss():
	g.use(M)
	q.left[M]=2
	t.head(source,0.,.6)
	f.stop();f.prepare_view(.8)
	var rounds=f.ammo[0].rounds
	var down=InputEventMouseButton.new()
	down.pressed=true;down.button_index=MOUSE_BUTTON_LEFT
	Input.parse_input_event(down);Input.flush_buffered_events()
	if not f.trigger_held:g.route_input(down)
	t.check(f.trigger_held and q.left[M]==1 and f.sound.stream==q.reports[M],"first shot held trigger")
	for i in 7:f.tick(DT)
	t.check(q.left[M]==0 and not "sling1" in q.mounts and f.sound.stream==q.reports[M],"last quiet round in automatic fire")
	for i in 6:f.tick(DT)
	var up=InputEventMouseButton.new()
	up.button_index=MOUSE_BUTTON_LEFT;up.pressed=false
	Input.parse_input_event(up);Input.flush_buffered_events();g.route_input(up)
	t.check(rounds-f.ammo[0].rounds==3 and f.sound.stream==f.reports[0] and not f.trigger_held,"same burst resumes full report")
	f.tick(.3);f.live.clear()
	equip("pistol_duty");g.use(K)
	t.head(source,0.,-.4)
	var dropped=g.street.drop_active()
	t.check(dropped and g.slots.pistol_duty=="world" and on_model(g.drops.pistol_duty,K) and not g.owns(K),"G drops the assembled pistol")
	t.check(g.take("pistol_duty") and q.left[K]==17 and not g.owns(K),"recover same assembly and condition")
	equip("pistol_duty")
	g.identity.locked=true
	g.identity.respawn()
	t.check(not g.active and g.slots.pistol_duty=="world" and not g.owns(K) and on_model(g.drops.pistol_duty,K) and q.left[K]==17,"death drops the fitted assembly without a second part")
	var file=g.auto_path()
	if FileAccess.file_exists(file):
		var d=JSON.parse_string(FileAccess.get_file_as_string(file))
		t.check(g.street.valid(d) and g.play.load_state(d) and d.quiet.mounts.get("pistol_duty")==K,"death save keeps gun, part, wear and world drop")
	else:t.check(false,"missing death save")
	g.identity.locked=false

func run():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists(FILE) or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	visible_run=DisplayServer.get_name()!="headless" and OS.get_environment("NORTH_QA_PROOF")!=""
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g;s=e.noise;f=g.guns;q=f.quiet
	await t.wait_frames(8)
	g.set_physics_process(false)
	g.running_tests=true;g.field_test=false;g.first=true
	g.zone.shift.set_day(10);g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.
	e.reset()
	await collect(BAG,true)
	g.use(BAG)
	t.check(g.owns(BAG) and not g.owns(C),"tool requirement prevents early crafting")
	await collect("lug_service",true)
	g.kit.select(BAG)
	t.check(g.kit.combine("lug_service",BAG) and g.owns(C) and g.owns("lug_service") and not g.owns(BAG) and g.active==C,"service bench upgrade keeps wrench")
	for id in [K,M,"sling1","pistol_duty","mag9_duty","ammo9_duty"]:await collect(id)
	t.head(source,0.,.71);g.region.ensure(g);await t.wait_frames(4)
	e.restore({});e.populate()
	for i in 30:e.near_outposts()
	await rifle()
	await sidearm()
	burst_and_loss()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
