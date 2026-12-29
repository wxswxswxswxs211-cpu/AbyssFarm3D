extends "res://verify_motor.gd"
# Disposable --motor profile. Each pickup uses normal focus, F and animation.
const PATH="user://only_garage.json"
var workshop
var start_record
var proof

func load_near(pos):
	t.head(pos,0.,-.18)
	g.region.ensure(g)
	g.motor.stream(g)
	await t.wait_frames(3)

func photo(name_,from,at,fov=49.):
	if not proof or DisplayServer.get_name()=="headless":return
	var old=g.cam.global_transform
	var zoom=g.cam.fov
	var visible=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	g.cam.fov=fov;g.cam.look_at_from_position(from,at)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("garage_"+name_+".jpg"),.96)==OK,"render "+name_)
	g.cam.fov=zoom;g.cam.global_transform=old
	g.ui.visible=visible[0];g.pawn.visible=visible[1];g.hand_view.visible=visible[2]

func collect(id,offset):
	var p=g.drops[id].position
	var foot=p+offset
	foot.y=.023 if p.x<0. else (M.ORIGIN.y+.023 if id not in m.IDS and id!="lug_11" else b.y+.021)
	if g.pawn.position.distance_squared_to(foot)>180.:await load_near(foot)
	else:t.head(foot,0.,-.23)
	if id=="unit_six":await photo("west",p+Vector3(-.7,.92,-2.56),p+Vector3(.21,.139,0.))
	if id=="unit_eight":await photo("twin",p+Vector3(1.43,1.04,2.72),p+Vector3.UP*.256)
	if id=="unit_twelve":await photo("gantry",p+Vector3(2.22,1.29,4.04),p+Vector3(1.,.344,0.))
	if id=="cell_yard":await photo("cabinet",p+Vector3(-1.88,.86,-.236),p+Vector3.UP*.04)
	var above=g.cast(p+Vector3.UP*.041,p+Vector3.UP*g.drop_height(id))
	t.check(above.is_empty(),"clear of cars and fittings "+id)
	var support=g.cast(p+Vector3.UP*.025,p-Vector3.UP*.08)
	var ground=g.cast(foot+Vector3.UP*.25,foot-Vector3.UP*.32)
	var wall=g.cast(foot+Vector3.UP*.23,foot+Vector3.UP*1.58)
	t.check(not support.is_empty() and absf(p.y-support.position.y)<.029 and not ground.is_empty() and absf(ground.position.y-foot.y)<.084 and wall.is_empty(),"stable shelf and floor "+id)
	var pt=p+Vector3.UP*g.drop_height(id)*.5
	use(id,pt)
	print("SHELF ",id," ",p," ",foot," support ",support.get("position")," floor ",ground.get("position")," clear ",wall.is_empty()," item ",g.slots.get(id)," ",g.note)
	t.check(g.owns(id) and not g.drops[id].visible and not g.near(id),"single physical supply "+id)
	t.check(g.ui.icon_for(id)!=null and g.burden.weigh(g,id)>0.,"matching inventory card and load "+id)

func supplies():
	for id in ["unit_six","cell_yard","bottle_coolant","plug_tray","unit_eight","unit_twelve","long_cradle","spare_rad","spare_wheel","lug_quay","lug_11"]:
		var offset=Vector3.BACK*1.22
		if id=="unit_six":offset=Vector3.FORWARD*1.16
		if id in ["cell_yard","bottle_coolant","plug_tray","lug_11"]:offset=Vector3.LEFT*1.08
		await collect(id,offset)
	for id in m.IDS:await collect(id,Vector3.LEFT*1.18)
	t.check(not m.body==null and g.owns("lug_11") and g.street.weapon("lug_11") and g.play.Tools.model(g,"lug_11")=="lug","reached pump with usable socket wrench")
	t.check(g.active=="" or g.owns(g.active),"valid active item")

func front():
	t.head(m.matrix()*Vector3(0,.022,-3.029),0.,-.2)

func refit(id,key,point):
	t.check(g.kit.select(id) and g.active==id,"hold "+id)
	action(key,point)
	if g.lock!="":g.timeline(2.)

func state():
	g.store_game(PATH)
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))

func valid(d):
	return g.street.valid(d) and g.play.load_state(d)

func persistence(tag):
	var d=state()
	t.check(valid(d.duplicate(true)),"valid save "+tag)
	var old_slots=g.slots.duplicate()
	m.parts.fill(false);m.garage.chosen=m.garage.KEYS.duplicate()
	g.hydration=3
	g.restore(PATH)
	t.check(g.hydration==int(d.hydration) and m.parts==d.motor.parts and workshop.chosen==d.motor.garage.assigned and workshop.aux==d.motor.garage.extra and g.slots==old_slots,"restore assignments "+tag)
	if g.hydration!=int(d.hydration):print("RESTORE ",tag," ",g.note)
	return d

func wheels():
	for i in range(2,6):
		var right=1. if i%2 else -1.
		var z=-1.39 if i<4 else 1.39
		t.head(m.matrix()*Vector3(right*2.01,.025,z),0.,-.2)
		var pt=Vector3(right*.89,.344,z)
		var part=workshop.KEYS[i]
		var key="wheel" if i==2 else "wheel"+str(i)
		if i==2:refit(part,key,pt)
		t.check(m.parts[i] and not g.owns(part) and m.shell.mounts[i].visible,"fitted "+part)
		refit("lug_11","undo"+str(i),pt)
		t.check(not m.parts[i] and g.owns(part) and g.owns("lug_11") and not m.shell.mounts[i].visible,"removed once "+part)
		persistence("off "+part)
		refit(part,key,pt)
		t.check(m.parts[i] and not g.owns(part) and m.shell.mounts[i].visible and workshop.chosen[i]==part,"back on "+part)
		if i==5:
			refit("lug_11","undo5",pt)
			refit("spare_wheel","wheel5",pt)
			t.check(workshop.chosen[i]=="spare_wheel" and g.owns(part) and not g.owns("spare_wheel"),"original and spare tracked separately")
			persistence("alternate spare")

func motors():
	front()
	action("0",Vector3(0,.87,-2.11))
	var mount=Vector3(0,.66,-1.85)
	var engine=Vector3(0,.796,-1.45)
	var wrench="lug_11"
	refit("unit_twelve","install",mount)
	t.check(not m.parts[0] and g.owns("unit_twelve") and g.note.contains("托架"),"long block denied without cradle")
	refit("motor_rad","install",mount)
	t.check(m.parts[1] and not g.owns("motor_rad"),"radiator seated first")
	for id in ["cell_yard","bottle_coolant","plug_tray"]:
		refit(id,"aux",mount)
		t.check(not g.owns(id) and workshop.aux[workshop.EXTRAS.find(id)],"optional supply attached "+id)
	for id in workshop.ENGINES:
		if id=="unit_twelve":
			refit("long_cradle","aux",mount)
			refit("unit_six","install",mount)
			t.check(not m.parts[0] and g.owns("unit_six") and workshop.aux[0],"short unit denied on long cradle")
		refit(id,"install",mount)
		g.ui.status()
		var mark=workshop.code(m)
		t.check(m.parts[0] and not g.owns(id) and workshop.chosen[0]==id and g.ui.dashboard.panel.model==mark,"motor fitted "+id)
		t.check(m.shell.mounts[0].visible and m.shell.mounts[0].get_child(0).mesh==workshop.cache[g.WORLD[id][1]],"same real mesh in bay "+id)
		await photo("bay_"+id,m.matrix()*Vector3(.742,1.68,-2.844),m.matrix()*Vector3(0,.676,-1.51),48.)
		print("FIT ",id," ",mark," ",g.note)
		persistence("engine "+id)
		if id!="unit_twelve":
			refit(wrench,"undo0",engine)
			t.check(not m.parts[0] and g.owns(id) and g.owns(wrench),"original returned "+id)
	for i in [7,8,9]:
		var id=workshop.EXTRAS[i-6]
		refit(wrench,"undo"+str(i),workshop.AUX_AT[i-6])
		t.check(not workshop.aux[i-6] and g.owns(id),"detach accessory "+id)
	refit(wrench,"undo1",Vector3(0,.755,-2.04))
	refit("spare_rad","install",mount)
	t.check(workshop.chosen[1]=="spare_rad" and g.owns("motor_rad"),"radiator alternate accepted")
	action("0",Vector3(0,1.86,-1.29))
	t.check(not m.opened[0] and m.angles[0]==0.,"close over v12")
	await photo("closed",m.matrix()*Vector3(-1.23,1.438,-3.557),m.matrix()*Vector3(.0,.776,-1.566))
	wheels()

func write_data(data):
	var file=FileAccess.open(PATH,FileAccess.WRITE)
	file.store_string(JSON.stringify(data));file.close()

func check_legacy():
	var old=start_record.duplicate(true)
	old.motor.erase("garage")
	for id in workshop.places:
		old.items.erase(id);old.scene.drops.erase(id)
	for id in m.IDS:
		old.items[id]="used";old.scene.drops.erase(id)
	old.motor.parts.fill(true);old.motor.driven=true;old.motor.inspected=true
	old.motor.metres=700.;old.motor.fuel=1.303
	var bad=old.duplicate(true);bad.motor.parts[4]=false
	t.check(not valid(bad),"pre-upgrade record cannot invent a detached wheel")
	var p=M.ORIGIN+Vector3(416.54,.02,-40.513)
	var blocked=old.duplicate(true)
	blocked.p=[p.x,p.y,p.z]
	blocked.motor.xyz=blocked.p.duplicate()
	blocked.scene.drops.motor_block=[p.x,p.y,p.z]
	blocked.items.motor_block="world"
	blocked.motor.parts[0]=false;blocked.motor.metres=0.;blocked.motor.xyz=old.motor.xyz.duplicate()
	t.check(valid(blocked) and blocked.p[2]>p.z+.8 and blocked.scene.drops.motor_block[2]>p.z+.6,"old player and loose cargo freed from new stand")
	var car=old.duplicate(true);car.motor.xyz=[p.x,p.y,p.z]
	t.check(valid(car) and car.motor.xyz[2]>p.z+5 and car.motor.metres==700.,"move overlapping old wagon without fuel charge")
	t.check(not workshop.parking_blocked(p+Vector3.RIGHT*2.06,.0) and workshop.parking_blocked(p+Vector3.RIGHT*2.06,PI*.5),"parking orientation matters")
	write_data(old)
	var bytes=FileAccess.get_file_as_bytes(PATH)
	g.restore(PATH)
	t.check(m.distance==700. and m.garage.code(m)=="I4" and not false in m.parts and g.slots.unit_eight=="world" and g.slots.rim_rear_r=="used","original car and wheels restored from old record")
	t.check(FileAccess.get_file_as_bytes(PATH)==bytes,"legacy source remains unchanged")
	write_data(start_record);g.restore(PATH)
	t.check(not m.driven and m.distance==0. and m.parts==m.START_PARTS,"back to empty test car")

func reject(data):
	for code in ["wheels","slot","empty","carrier","duplicate","deleted","extras","body","incompatible","truncated","phantom","falsified"]:
		var d=data.duplicate(true)
		var r=d.motor.garage
		match code:
			"wheels":r.assigned[4]=r.assigned[3]
			"slot":d.items[r.assigned[3]]="p39"
			"empty":d.motor.parts[2]=false
			"carrier":r.extra[0]=false;d.items.long_cradle="p40"
			"duplicate":d.scene.drops.unit_twelve=[0.,0.,0.]
			"deleted":d.items.erase("unit_six")
			"extras":r.extra[1]=0
			"body":r.assigned[0]="cell_yard"
			"incompatible":r.assigned[2]="spare_rad"
			"truncated":d.motor.erase("garage")
			"phantom":d.items.lug_quay="used"
			"falsified":r.assigned[3]=true
		t.check(not valid(d),"reject "+code)
	g.hydration=46
	var live=workshop.chosen.duplicate()
	var bad=data.duplicate(true)
	bad.motor.garage.extra[0]=false
	write_data(bad);g.restore(PATH)
	t.check(g.hydration==46 and workshop.chosen==live,"no partial restore")
	write_data(data);g.restore(PATH)

func acceleration():
	m.fuel=2.75
	var record=persistence("complete vehicle")
	reject(record)
	var previous=0.
	var previous_burn=0.
	for k in 4:
		var id=workshop.ENGINES[k]
		var d=record.duplicate(true)
		if id!="unit_twelve":
			d.motor.garage.assigned[0]=id
			d.motor.garage.extra[0]=false
			d.items.unit_twelve=d.items[id]
			d.items[id]="used"
			d.items.long_cradle="car3"
			d.motor.storage.car3="long_cradle"
		d.active=""
		write_data(d);g.restore(PATH)
		t.check(workshop.chosen[0]==id and m.ready_to_move()==false,"load selected drive unit "+id)
		m.sit(g,0);m.tick(1.)
		for tick in 60:m.drive(g,DT,Vector2.ZERO,false)
		var idle=m.rpm
		var tank=m.fuel;var start=m.distance
		for tick in 90:m.drive(g,DT,Vector2.UP,false)
		var burn=(tank-m.fuel)/(m.distance-start) if m.distance>start else 0.
		print("ROAD %s idle %.0f speed %.2f kph rpm %.0f travelled %.3f L/km %.4f"%[id,idle,m.speed*3.6,m.rpm,m.distance-start,burn*1000.])
		t.check(m.speed>previous and idle==workshop.IDLE[k] and m.gear>=1 and m.rpm>idle,"idle and throttle "+id)
		t.check(burn>previous_burn and absf(burn-workshop.BURN[k])<.0000001,"metered fuel "+id)
		previous=m.speed;previous_burn=burn
		for tick in 100:m.drive(g,DT,Vector2.ZERO,true)
		m.leave(g);g.first=true
		t.check(m.seat<0 and m.distance>5.,"leave after drive "+id)
	front()
	action("0",Vector3(0,.87,-2.11))
	refit("lug_11","undo0",Vector3(0,.796,-1.45))
	t.check(m.driven and not m.parts[0] and g.owns("unit_twelve"),"take engine from driven car")
	persistence("driven car without engine")
	refit("lug_11","undo6",workshop.AUX_AT[0])
	t.check(not workshop.aux[0] and g.owns("long_cradle"),"recover empty cradle")
	refit("unit_eight","install",Vector3(0,.66,-1.85))
	t.check(workshop.chosen[0]=="unit_eight" and g.owns("unit_twelve"),"swap to short unit without duplicates")
	persistence("swapped engine after drive")
	action("0",Vector3(0,1.86,-1.29))
	t.head(m.matrix()*Vector3(0,.024,3.02),0.,-.1)
	action("1",Vector3(0,.91,2.13))
	var weight=g.burden.update(g)
	t.check(g.move_item("unit_twelve","car1") and is_equal_approx(weight-g.burden.update(g),57.),"store old motor in rear cargo")
	persistence("stationary cargo")
	t.check(m.storage.take(g,"unit_twelve") and g.owns("unit_twelve") and not m.storage.take(g,"unit_twelve"),"one retrieval after save")
	action("1",Vector3(0,1.898,2.756))

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists(PATH) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;workshop=m.garage
	g.running_tests=true;g.field_test=false
	g.first=true;g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	proof=OS.get_environment("NORTH_QA_PROOF")
	g.store_game(PATH)
	start_record=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	check_legacy()
	await supplies()
	await motors()
	acceleration()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
