extends "res://verify_cedar.gd"
# Walk from the clinic to the old URBAN shell, bring supplies to the bus stop,
# then exercise migrations and encounters separately in an empty profile.
const SAVE="user://flat06.json"
var h
var d
var c
var before

func step(x,z):
	var p=d+Vector3(x,0.,z)-M.ORIGIN
	var ok=walk(p.x,p.z)
	t.check(ok,"walk to 06 local %s %s" % [x,z])
	return ok

func door():
	use("flat06:door",h.leaf.to_global(Vector3(1.04,1.16,0.)))
	h.tick(g,.8)
	await t.wait_frames(2)

func cupboard(i):
	var leaf=c.leaves[i]
	use("flat06:"+str(i),leaf.to_global(leaf.get_child(0).position))
	h.tick(g,.76)
	await t.wait_frames(2)

func take(id):
	var at=h.stock[id]+Vector3.UP*g.WORLD[id][3]*.5
	t.check(g.drops[id].is_visible_in_tree() and g.near(id),"visible and reachable "+id)
	use(id,at)
	t.check(g.owns(id) and not g.drops[id].visible and g.ui.icon_for(id)!=null,"collect "+id)

func provisions():
	t.check(step(-53.,16.5) and step(0.,16.5),"walk east past the direction board")
	t.check(step(0.,1.46) and g.life.nearby()<0,"approach apartment from sidewalk")
	t.check(not g.life.enclosed() and g.cast(g.eye(),d+Vector3(0.,1.48,-1.)).get("collider")==h.leaf,"door stops entry ray")
	await door()
	t.check(h.opened and h.angle>1.52,"door swings inside")
	if not h.opened:return false
	step(0.,-2.19)
	t.check(g.life.enclosed() and h.visited,"enter on foot")
	var draft=g.kit.ambient(true)
	await door()
	t.check(not h.opened and h.angle<.05 and g.kit.ambient(true)>draft+2.,"shut out cold air")
	g.kit.clock=0.;g.kit.tick(.19)
	t.check(g.region.covered(g.pawn.position) and g.kit.shelter and not g.kit.outdoors,"no snow in the hall")
	if not step(0.,-4.) or not step(-4.,-4.):return false
	take("boots_cedar")
	g.use("boots_cedar")
	t.check(g.slots.boots_cedar=="feet" and g.owns("shoes"),"swap footwear at bed")
	step(0.,-4.);step(4.,-4.)
	take("pet_cedar")
	var water=g.hydration
	g.use("pet_cedar");g.timeline(3.)
	t.check(g.hydration==water+32 and not g.loads.pet_cedar and g.owns("pet_cedar"),"drink and retain empty bottle")
	step(0.,-4.);step(0.,-9.)
	for i in 4:
		var id=c.CONTENTS[i]
		var p=c.stock(i)
		if i==2:step(0.,-9.)
		if not step(p.x,-9.13):return false
		t.check(not g.near(id) and not g.drops[id].visible and not g.move_item(id,"grip"),"cannot take through closed door "+id)
		if i==0:
			step(p.x,-10.08)
			await cupboard(i)
			t.check(c.opened[i] and c.angles[i]<1. and not g.drops[id].visible,"player stops opening door without exposing clothes")
			step(p.x,-9.13)
			h.tick(g,.76)
			await t.wait_frames(2)
		else:await cupboard(i)
		t.check(c.opened[i] and c.angles[i]>1.49,"open compartment "+str(i))
		if i%2==0:
			var neighbor=c.CONTENTS[i+1]
			t.check(not g.near(neighbor) and not g.drops[neighbor].visible,"other door still hides "+neighbor)
		take(id)
		if i==1:
			await cupboard(i)
			t.check(not c.opened[i] and c.angles[i]<.02 and g.owns(id),"close after taking backpack")
		if i<2:g.use(id)
		if i==2:
			g.use(id)
			t.check(not g.lock and not g.opened[id],"closed can requires opener")
	t.check(g.slots.cloth_cedar1=="top" and g.kit.cloths.has("cloth_cedar1") and g.owns("shirt"),"coat equipped without losing T-shirt")
	t.check(g.slots.ruck_cedar=="pack" and g.kit.allowed("pet_cedar","p41"),"wardrobe pack expands storage")
	t.check(g.kit.insulation()>before+.35,"coat and boots reduce heat loss")
	var calories=g.food
	g.use("can_cedar");g.timeline(.52);g.cancel()
	t.check(not g.opened.can_cedar and g.food==calories,"interrupt opening")
	g.use("can_cedar");g.timeline(3.)
	t.check(g.opened.can_cedar and g.owns("can_cedar"),"open with local tool")
	g.use("can_cedar");g.timeline(3.)
	t.check(g.food==calories+26 and g.slots.can_cedar=="used","eat once")
	await cupboard(3)
	step(0.,-9.)
	g.yaw=0.;g.pitch=0.;g.camera_tick(1.)
	t.check(g.move_item("opener_cedar","grip") and g.street.drop_active(),"drop tool outside closed cupboard")
	t.check(not c.opened[3] and g.near("opener_cedar") and g.drops.opener_cedar.visible,"closed cupboard does not hide dropped opener")
	t.check(g.move_item("opener_cedar","grip"),"retrieve dropped tool")
	step(0.,-2.19)
	await door()
	step(0.,3.1)
	t.check(not h.inside(g.pawn.position) and h.goals(g).slice(0,6).count(true)==6,"leave with six goals")
	step(0.,16.5)
	step(0.,34.);step(-32.,34.)
	var seat=post.BASE+post.LANE.SEAT
	go(seat+Vector3(0.,0.,-1.2))
	use("bench",seat+Vector3.UP*.15)
	t.check(g.rest_seat.sitting,"reach the bus stop without teleport")
	for i in 90:
		g.rest_seat.tick(g,DT);post.tick(g,DT)
	t.check(not h.goals(g).has(false),"all seven home goals")
	t.press_key(KEY_F)
	print("WALK ",metres," airborne ",misses," g ",g.pawn.position," health ",g.hp)
	return true

func snapshots(old):
	g.running_tests=true;g.field_test=false
	c.opened[2]=false;c.tick(g,.21)
	g.store_game(SAVE)
	var good=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var sample=good.duplicate(true)
	t.check(g.street.valid(sample) and g.play.load_state(sample),"valid home data")
	for key in ["hinge","leaf","length","mode","ghost","missing","stock","sole","wet","water"]:
		var bad=good.duplicate(true)
		match key:
			"hinge":bad.home06.door[1]=1.9
			"leaf":bad.home06.doors[1][2]=2.
			"length":bad.home06.doors[0].pop_back()
			"mode":bad.home06.doors[0][1]=1
			"ghost":bad.scene.drops.can_cedar=[1.,2.,3.]
			"missing":bad.erase("home06")
			"stock":bad.items.erase("boots_cedar")
			"sole":bad.clothes.soles.erase("boots_cedar")
			"wet":bad.clothes.wet.erase("cloth_cedar1")
			"water":bad.loads.erase("pet_cedar")
		t.check(not g.street.valid(bad),"reject corrupt 06 "+key)
	g.pawn.position=Vector3(0.,.01,5.);g.region.ensure(g)
	t.check(not h.leaf and c.leaves.is_empty(),"remove hinge bodies during unload")
	c.angles.fill(0.);h.opened=false;h.angle=0.;g.loads.pet_cedar=true
	g.restore(SAVE)
	t.check(h.leaf and h.opened and h.angle>1.5 and c.leaves.size()==4 and not c.opened[2] and absf(c.angles[2]-good.home06.doors[1][2])<.001,"restore moving cupboard and apartment door")
	t.check(g.slots.can_cedar=="used" and not g.loads.pet_cedar and g.slots.boots_cedar=="feet" and not g.drops.boots_cedar.visible,"no duplicate food, water or equipment on reload")
	old.erase("home06")
	old.opened.erase("can_cedar");old.loads.erase("pet_cedar")
	for id in h.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
		old.clothes.wet.erase(id);old.clothes.soles.erase(id)
	var legacy=JSON.stringify(old)
	var f=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(legacy);f.close()
	g.restore(SAVE)
	t.check(FileAccess.get_file_as_string(SAVE)==legacy and not h.opened and c.angles.count(0.)==4,"P3V file unchanged and drawers shut")
	for id in h.STOCK:
		t.check(g.slots[id]=="world" and g.drops[id].position.distance_to(h.stock[id])<.01 and g.drops[id].visible==(id not in c.CONTENTS),"upgrade old 06 supply "+id)
	t.check(g.loads.pet_cedar and g.kit.soles.boots_cedar==100. and not g.opened.can_cedar,"full water bottle, fresh boots and sealed can")
	var v3={"version":3,"opened":{},"loads":{}}
	t.check(h.adapt(v3) and v3.loads.pet_cedar and not v3.opened.can_cedar,"v3 can and water defaults")
	g.field_test=true;g.running_tests=false

func seasons():
	var steps=[]
	var clock=g.zone.shift
	for n in [3,10,16,24]:
		clock.set_day(n);clock.set_time(840.);clock.set_weather(g,3,true)
		g.pawn.position=d+Vector3(0.,.04,14.);g.region.ensure(g)
		g.kit.clock=0.;g.kit.tick(.2)
		t.check(g.kit.outdoors and g.kit.snowing()==(n==24),"rain or snow on approach "+str(n))
		g.yaw=0.;g.pawn.velocity=Vector3.ZERO
		for i in 120:g.travel(DT,Vector2.UP,false,false)
		var distance=14.-(g.pawn.position-d).z
		steps.append(distance)
		var air=g.kit.ambient(false)
		g.pawn.position=d+Vector3(0.,.04,-5.);g.kit.clock=0.;g.kit.tick(.2)
		t.check(g.kit.shelter and not g.kit.outdoors and g.life.enclosed(),"roof blocks precipitation "+str(n))
		print("SEASON ",n," outdoor ",air," indoor ",g.kit.ambient(true)," walk2s ",distance)
	t.check(steps[3]>1. and steps[3]<steps[1],"winter slows exposed approach")

func residents():
	var e=g.encounter
	g.pawn.position=d+Vector3(0.,.028,13.)
	g.region.ensure(g)
	await t.wait_frames(3)
	t.press_key(KEY_F6)
	t.check(e.active and e.outposts.has("cedar_home") and e.outposts.has("cedar_gate"),"two residential patrols")
	if not e.outposts.has("cedar_home") or not e.outposts.has("cedar_gate"):return
	e.breathing_room=0.
	for outside in [false,true]:
		var z=e.outposts.cedar_gate if outside else e.outposts.cedar_home
		var other=e.outposts.cedar_home if outside else e.outposts.cedar_gate
		other.position=d+Vector3(17.,.028,6.)
		h.opened=false;h.tick(g,1.)
		z.position=d+(Vector3(-7.,.028,7.) if outside else Vector3(-4.,.028,-4.))
		g.pawn.position=d+(Vector3(4.,.028,-9.) if outside else Vector3(5.,.028,9.))
		g.hp=100;e.recovery=0.
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(not pursue(z,240) and h.inside(z.position)!=h.inside(g.pawn.position),"closed 06 blocks "+str(outside))
		h.opened=true;h.tick(g,1.)
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(pursue(z,1700) and h.inside(z.position)==h.inside(g.pawn.position),"cross side room, corridor and porch "+str(outside))
		print("CHASE ",z.position-d," PLAYER ",g.pawn.position-d)
	g.pawn.position=post.DOOR+Vector3(0.,.028,7.);e.near_outposts()
	t.check(e.outposts.has("cedar_clinic") and not e.outposts.has("cedar_home") and e.mob.size()==2,"switch beats without duplicate residents")
	t.press_key(KEY_F6)
	t.check(not e.active and e.mob.is_empty(),"close drill")
	g.running_tests=true;g.field_test=false
	g.pawn.position=d+Vector3(0.,.028,9.)
	e.restore({});e.populate()
	if e.outposts.has("cedar_home") and e.outposts.has("cedar_gate"):
		e.outposts.cedar_home.hp=0;e.outposts.cedar_gate.set_cuts(5)
		g.pawn.position=post.DOOR+Vector3(0.,.028,7.);e.near_outposts()
		t.check(not e.outposts.has("cedar_home") and e.outposts.has("cedar_clinic"),"release residential patrol")
		var sample={}
		e.save_into(sample)
		t.check(e.valid(sample),"archived residents validate")
		g.pawn.position=d+Vector3(0.,.028,9.);e.near_outposts()
		t.check(e.outposts.cedar_home.hp==0 and e.outposts.cedar_gate.cuts==5,"honour deaths and injuries on return")
	else:t.check(false,"ordinary patrols in home block")
	e.restore({});g.running_tests=false;g.field_test=true

func trip():
	if not OS.get_cmdline_user_args().has("--home06") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --home06 with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;post=g.region.cedar;h=post.home;d=h.DOOR;c=h.cabinets
	t.check(g.home_test and g.field_test and g.region.stop==16 and h.leaf and c.leaves.size()==4,"clinic start, home ready")
	t.check(not h.goals(g).has(true),"empty checklist")
	t.press_key(KEY_TAB);g.ui.show_tasks(true)
	t.check(g.ui.flags[6].text.contains("公交亭"),"apartment task list")
	t.press_key(KEY_TAB)
	before=g.kit.insulation()
	g.first=true
	g.running_tests=true;g.field_test=false
	g.store_game(SAVE)
	var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	g.running_tests=false;g.field_test=true
	var complete=await provisions()
	t.check(complete,"continuous trip")
	if complete:
		snapshots(old)
		seasons()
		await residents()
		for stop in [17,18,16]:
			t.press_key(KEY_F4)
			t.check(g.region.stop==stop and h.leaf and not g.encounter.active,"F4 route stop "+str(stop))
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
