extends "res://verify_fragile.gd"
# Isolated profile only. --headless -s verify_drinks.gd -- --quay
const FILE="user://drink_counter.json"
var c
var original
func hold(sec=.535):
	t.mouse_press(MOUSE_BUTTON_LEFT)
	g.play.advance(sec)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT;release.pressed=false;g.route_input(release)

func station(id):
	var p=g.drops[id].position
	var foot=p+Vector3.BACK*1.07
	foot.y=.008
	if id.contains("upper"):foot.y=3.208
	if id.contains("watch"):foot.y=2.588
	if id.contains("checkpoint"):foot=p+Vector3.FORWARD*1.04;foot.y=.008
	if id.contains("freight"):foot=p+Vector3.LEFT*1.08;foot.y=.008
	t.head(foot,0.,-.2)
	g.region.ensure(g)
	await t.wait_frames(3)
	aim(p+Vector3.UP*(g.drop_height(id)*.5))
	var bottom=g.cast(p+Vector3.UP*.04,p-Vector3.UP*.09)
	var floor_hit=g.cast(foot+Vector3.UP*.46,foot-Vector3.UP*.6)
	var wall=g.cast(foot+Vector3.UP*.28,foot+Vector3.UP*1.64)
	print("SPOT ",id," ",g.focused()," ",p," ",foot," desk ",bottom.get("position")," floor ",floor_hit.get("position")," wall ",wall.get("position"))
	t.check(id in f.items and g.drops[id].visible and g.near(id) and g.focused()==id,"visible and targeted "+id)
	t.check(not bottom.is_empty() and absf(bottom.position.y-p.y)<.05,"surface under "+id)
	t.check(not floor_hit.is_empty() and absf(floor_hit.position.y-foot.y)<.09 and wall.is_empty(),"standing approach "+id)

func harvest():
	for id in c.GLASS.keys()+c.CANS.keys():
		await station(id)
		if id=="glass_flat":await detail("pantry",g.drops[id].position+Vector3(.142,.105,.028))
		t.press_key(KEY_F)
		g.timeline(.45);g.timeline(2.)
		t.check(g.owns(id) and not g.drops[id].visible and not g.near(id),"F collects exactly this drink "+id)

func validate():
	var old=original.duplicate(true)
	old.erase("cooler")
	for id in c.CANS.keys()+c.GLASS.keys():
		old.items.erase(id);old.scene.drops.erase(id);old.loads.erase(id)
	t.check(g.street.valid(old) and g.play.load_state(old) and old.cooler.soda_flat==0 and old.loads.glass_watch,"pre-drink save migrates in memory")
	t.check(not is_same(old.cooler,c.states) and original.cooler.size()==7,"no writes to runtime state")
	for val in [-1,3,1.4,"0",true,NAN,null]:
		var probe=original.duplicate(true)
		probe.cooler.soda_watch=val
		t.check(not g.street.valid(probe),"bad soda value "+str(val))
	for key in ["erase","missing","more","duplicate","water","drop","gone"]:
		var probe=original.duplicate(true)
		match key:
			"erase":probe.erase("cooler")
			"missing":probe.cooler.erase("soda_flat")
			"more":probe.cooler.unseen=1
			"duplicate":probe.items.soda_flat="p21"
			"water":probe.loads.soda_flat=false
			"drop":probe.scene.drops.erase("glass_freight")
			"gone":probe.items.glass_flat="used";probe.scene.drops.erase("glass_flat")
		t.check(not g.street.valid(probe),"reject damaged registry "+key)
	t.check(JSON.parse_string(FileAccess.get_file_as_string(FILE))==original,"migration did not rewrite save file")

func sip():
	for id in ["soda_flat","soda_watch","soda_upper"]:
		var pine=c.CANS[id][0]==1
		g.active=id;g.refresh();g.food=31;g.hydration=22
		var slot=g.slots[id]
		t.check(g.owns(id) and g.action_hint("").contains("饮用") and is_equal_approx(g.burden.weigh(g,id),.346) and g.ui.icon_for(id)!=null,"full can in hand and inventory "+id)
		hold(.49)
		t.check(not g.lock and not g.play.holding and not c.states[id],"short press cannot consume "+id)
		hold()
		t.check(g.lock=="drink" and g.event==id and c.consumer==id,"same hold as bottle "+id)
		g.timeline(.25);t.press_key(KEY_ESCAPE)
		t.check(not g.lock and c.states[id]==0 and c.voice.stream==null,"cancel before opening "+id)
		hold();g.timeline(.41)
		t.check(c.voice.stream==c.pull and c.states[id]==1 and g.drops[id].get_meta("ring_open",false) and g.held.get_meta("ring_open",false),"ring pops once "+id)
		g.timeline(.66)
		t.check(c.voice.stream==c.swallow and g.hydration==22,"swallow cue without early reward "+id)
		t.press_key(KEY_ESCAPE)
		t.check(not g.lock and not c.voice.stream and c.states[id]==1 and g.food==31 and g.hydration==22,"interrupt retains open drink "+id)
		g.store_game(FILE)
		c.states[id]=2;g.hydration=1
		g.restore(FILE)
		t.check(g.active==id and c.states[id]==1 and g.hydration==22 and g.slots[id]==slot,"resume open can once "+id)
		hold();g.timeline(.56)
		t.check(g.lock=="drink" and not c.voice.stream,"no repeat opening sound "+id)
		g.timeline(.78);g.timeline(1.8)
		t.check(g.owns(id) and c.states[id]==2 and is_equal_approx(g.burden.weigh(g,id),.016) and g.slots[id]==slot,"empty can remains in slot "+id)
		t.check(g.food==(34 if pine else 36) and g.hydration==(48 if pine else 45) and g.goals[6],"one reward only "+id)
		hold()
		t.check(not g.lock and not g.play.holding and g.hydration==(48 if pine else 45),"empty can cannot be drunk twice "+id)
		t.press_key(KEY_G)
		t.check(g.slots[id]=="world" and g.drops[id].visible and g.drops[id].get_meta("ring_open",false) and id not in g.quick,"empty drops visibly open "+id)
		g.store_game(FILE)
		c.states[id]=0;g.restore(FILE)
		t.check(c.states[id]==2 and not c.ready(id) and g.slots[id]=="world","dropped can stays empty after restore "+id)

func level_is(model,full):
	var body=model.find_child("Body",true,false) if is_instance_valid(model) else null
	return body and body.get_instance_shader_parameter(&"water_fill")==float(full)

func refill():
	var id="glass_flat"
	g.active=id;g.refresh();g.hydration=35
	var cap=g.drops["glass_upper"]
	t.check(g.owns(id) and level_is(g.pov_prop,true) and level_is(g.hand_prop,true),"filled bottle in both views")
	hold()
	t.check(g.lock=="drink" and level_is(g.held,true) and level_is(g.view_item,true),"full before swallow")
	g.timeline(2.7)
	t.check(not g.loads[id] and g.hydration==67 and level_is(g.hand_prop,false) and level_is(g.pov_prop,false),"empty after drinking")
	t.check(level_is(g.drops[id],false) and level_is(cap,true),"shared bottle mesh, independent fill")
	g.store_game(FILE)
	g.loads[id]=true;c.pour(g,id)
	t.check(level_is(g.drops[id],true) and level_is(g.pov_prop,true),"refilled only this bottle")
	g.restore(FILE)
	t.check(level_is(g.drops[id],false) and level_is(g.pov_prop,false) and level_is(cap,true),"water level restored from inventory")

func live_fire():
	g.restore(FILE)
	var id="soda_flat"
	g.active="sling1";g.slots.sling1="back1";g.quick[0]="sling1";g.first=true
	g.refresh();g.guns.tick(.9);g.guns.ammo[0].rounds=20
	var p=g.drops[id].position
	t.head(Vector3(p.x,.008,p.z+1.5),0.,-.1)
	g.region.ensure(g)
	await t.wait_frames(4)
	trigger(p+Vector3.UP*.06)
	t.check(g.slots[id]=="used" and c.states[id]==2 and not g.drops[id].visible and s.latest=="can" and visible_pieces()>0,"single aimed can ruptures")
	t.check(g.slots.soda_flat2=="world" and g.loads.glass_flat and c.states.soda_flat2==0,"neighbours unaffected")
	for i in 5:f.tick(g,DT)
	await detail("rupture",p+Vector3.UP*.1)
	g.store_game(FILE)
	g.slots[id]="world";c.states[id]=0;g.restore(FILE)
	t.check(g.slots[id]=="used" and c.states[id]==2 and not g.drops[id].visible and visible_pieces()==0,"spent drink stays gone")
	g.guns.sound.stop()

func run():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists(FILE) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("use --quay with a fresh profile");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;f=e.fragile;s=e.noise;t.g=g;c=g.cooler
	await t.wait_frames(8)
	g.set_physics_process(false)
	t.press_key(KEY_F)
	g.running_tests=true;g.field_test=false
	e.reset()
	g.first=true;g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	g.store_game(FILE)
	original=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	validate()
	await harvest()
	sip()
	refill()
	var disk=FileAccess.open(FILE,FileAccess.WRITE)
	disk.store_string(JSON.stringify(original));disk.close()
	await live_fire()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
