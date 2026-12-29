extends "res://verify_field_route.gd"
# --lite, isolated profile only. Run with a renderer for optional material
# and pose captures. Logic below always uses the playable scene.
const STOCK=preload("res://polar_stock.gd")
const FLOW=preload("res://current_basin.gd")
const PATH="user://polar_field.json"
const STAGE="user://polar_transfer.json"
var s

func close_action():
	if g.lock!="":g.cancel(true)
	g.play.clear()

func into_pack(id):
	if not g.owns(id):
		var slot=g.bag_slot()
		t.check(slot!="" and g.slots[id]=="world","pickup ready "+id)
		g.slots[id]=slot
	g.active=id
	g.refresh()
	g.play.clear()

func down(id):
	into_pack(id)
	g.play.click(true,true)
	t.check(g.play.holding==id,"left button accepted "+id)
	g.play.advance(g.play.HOLD_TIME+.01)
	g.play.click(true,false)

func finish_one(id):
	down(id)
	t.check(g.event==id,"action begins "+id)
	g.timeline(1.34)
	close_action()

func run():
	await start("lite","field")
	s=g.supplies
	g.pawn.show()
	fp=grip(g.hand_view);field=grip(g.actor)
	if OS.get_cmdline_user_args().has("--pose"):
		await exposures()
	else:
		await sites()
		await use_cases()
	end()

func exposures():
	await calendar(73,680.)
	await warp(Vector3(.02,.03,2.11))
	g.yaw=0.
	g.pawn.rotation.y=0.
	g.pitch=-.167
	g.first=true
	g.slots.glove="world"
	for id in ["nf_dial","nf_meter","nf_filter","nf_pouch","nf_pad","nf_tabs","nf_vita","nf_iodine","nf_char_port","nf_boost_ward"]:
		await equip(id)
		if id=="nf_char_port":s.units[id]=2
		var key=s.stock[id]
		t.check(fp and field and g.active==id and g.pov_prop and g.hand_prop,"own view "+key)
		for left in [false,true]:
			if left!=g.left_hand:press(KEY_Y)
			s.tick(g,0.)
			await frame(.47)
			t.check(fp.primary_error<.018 and field.primary_error<.018,"wrist "+key+" "+str(left))
			if not left or key=="nw_compass":await picture(("mirror_" if left else "grip_")+key)
			if left:press(KEY_Y)
		g.preview(id)
		g.timeline(.68)
		s.tick(g,.01)
		await frame(.16)
		await frame(.17)
		await picture("read_"+key)
		close_action()
		g.slots[id]="world"

func sites():
	# Sample a standing position on the free arc of every shelf, not a
	# radius to its building. Closed cupboards are deliberately excluded.
	g.street.aid.opened=true;g.street.aid.tick(g,1.)
	var visited=Vector3.INF
	var bounds={}
	for id in s.stock:
		var p=g.WORLD[id][2]
		if s.stock[id] in STOCK.FLAT:t.check(g.drop_height(id)<.031,"lying flat "+id)
		# Revisiting the port after a remote checkpoint must stream it again.
		if p.distance_to(visited)>=100.:
			await warp(p)
			visited=p
		t.check(g.drops[id].position.distance_to(p)<.002 and g.slots[id]=="world","one place "+id)
		var hit=g.cast(p+U*.015,p-U*.117)
		var gap=-1. if hit.is_empty() else p.y-hit.position.y
		var contact=""
		for item in g.WORLD:
			if id==item or g.slots.get(item)!="world" or p.distance_squared_to(g.WORLD[item][2])>.16:continue
			if not bounds.has(id):bounds[id]=g.zone.bounds(g.drops[id])
			if not bounds.has(item):bounds[item]=g.zone.bounds(g.drops[item])
			var b=bounds[id]
			b.position+=p
			var other=bounds[item]
			other.position+=g.WORLD[item][2]
			if b.intersects(other):contact+=item+" "
		var near=false
		var approach=Vector3.ZERO
		for r in [.86,1.09,.66]:
			if near:break
			for j in 16:
				var q=p+Vector3.BACK.rotated(U,TAU*j/16.)*r
				var floor_hit=g.cast(q+U*.84,q-U*2.24)
				if floor_hit.is_empty() or floor_hit.position.y>p.y-.36:continue
				approach=floor_hit.position+U*.015
				g.pawn.position=approach
				if g.near(id):near=true;break
		print("SHELF ",id," GAP ",snappedf(gap,.001)," CLEAR ",contact," REACH ",near," ",p)
		t.check(near,"open reach "+id)
		t.check(not contact,"item spacing "+id)
		t.check(gap>=-.015 and gap<.085,"support "+id)
		if near:
			g.pawn.position=approach
			t.check(g.take(id) and g.owns(id),"real bag transfer "+id)
			g.slots[id]="world"
			g.active=""
			g.quick=["","","","",""]
			g.refresh()
	g.street.aid.opened=false;g.street.aid.tick(g,1.)
	t.check(not g.drops.nf_iodine.visible and not g.drops.nf_meter.visible,"shelf occlusion")
	await warp(Vector3(.03,.03,2.01))

func write_case(d):
	var f=FileAccess.open(STAGE,FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()

func readback():
	g.store_game(PATH)
	return JSON.parse_string(FileAccess.get_file_as_string(PATH))

func use_cases():
	var start_data=readback()
	t.check(start_data.polar==JSON.parse_string(JSON.stringify(s.fresh)),"sealed initial packages")
	g.yaw=-PI*.5
	finish_one("nf_dial")
	t.check(g.note.contains("东  090°") and g.owns("nf_dial"),"east heading without wear")
	g.yaw=TAU*3.+.00008
	t.check(s.heading(g)=="北  000°","multi-turn north")
	g.kit.temperature=35.6
	finish_one("nf_meter")
	t.check(g.note.contains("35.6") and g.owns("nf_meter"),"live body reading")
	down("nf_pad");g.timeline(.53);g.cancel()
	t.check(s.warmth.nf_pad==0. and s.units.nf_pad==1,"cancel before activation")
	var cold=g.kit.cooling(2,false,false)
	finish_one("nf_pad")
	t.check(s.warmth.nf_pad==STOCK.HOT and g.kit.cooling(2,false,false)>=cold,"warm when carried")
	s.tick(g,36.)
	finish_one("nf_pad")
	t.check(s.warmth.nf_pad==144.,"cannot relight")
	var at=g.slots.nf_pad
	g.active="";g.slots.nf_pad="world";s.tick(g,1.)
	t.check(s.warming==0. and s.warmth.nf_pad==143.,"no warmth after drop")
	g.slots.nf_pad=at
	g.energy=25.;g.hp=66
	finish_one("nf_boost_ward")
	t.check(g.energy==71. and g.slots.nf_boost_ward=="used" and s.pace(true)<1.,"single emergency charge")
	s.tick(g,23.)
	t.check(s.pace(false)<1. and s.pace(true)==1.,"fatigue comes later")
	finish_one("nf_iodine")
	down("nf_iodine")
	t.check(g.lock=="" and g.hp==75 and s.units.nf_iodine==3,"wound cooldown")
	finish_one("nf_vita")
	down("nf_vita")
	t.check(g.lock=="" and s.units.nf_vita==11,"no stacking supplements")
	s.tick(g,31.)
	t.check(s.pace(false)>1. and s.timers.rush==0.,"rest recovery")
	var z=-3486.91
	var stream=Vector3(FLOW.center(z)+FLOW.halfwidth(z)*.86,FLOW.level(z)-.24,z)
	await warp(stream)
	t.check(s.shore(g),"shallow river, not sea")
	g.pawn.position.y-=1.64
	t.check(not s.shore(g),"no water collecting while swimming")
	g.pawn.position=stream
	down("nf_pouch")
	g.pawn.position.x+=106.
	g.timeline(1.02);close_action()
	t.check(not g.loads.nf_pouch,"leaving the shore during the action cancels collection")
	g.pawn.position=stream
	var empty=g.burden.weigh(g,"nf_pouch")
	finish_one("nf_pouch")
	t.check(g.loads.nf_pouch and s.raw.has("nf_pouch") and is_equal_approx(g.burden.weigh(g,"nf_pouch"),empty+1.),"one litre carried raw")
	finish_one("pet")
	into_pack("nf_tabs")
	t.check(g.kit.combine("nf_pouch","nf_tabs") and s.pending=="nf_pouch","exact chosen bottle")
	g.cancel()
	t.check(s.units.nf_tabs==6 and s.raw.size()==2 and s.pending=="","cancel leaves both bottles unchanged")
	t.check(g.kit.combine("nf_tabs","pet") and s.pending=="pet","drag purification")
	g.timeline(1.);close_action()
	t.check(s.raw.size()==1 and "nf_pouch" in s.raw and g.loads.pet and s.units.nf_tabs==5,"only one bottle purified")
	g.hydration=17
	finish_one("pet")
	t.check(g.hydration==49 and not g.loads.pet,"ordinary bottle still drinks")
	finish_one("nf_pouch")
	t.check(g.hydration==70 and s.timers.ill>0. and not g.loads.nf_pouch and s.raw.is_empty(),"raw water warned and applied")
	finish_one("nf_char_port")
	t.check(s.units.nf_char_port==3 and s.timers.ill==0.,"countereffect")
	finish_one("nf_filter")
	t.check(g.loads.nf_filter and "nf_filter" not in s.raw and s.units.nf_filter==5,"one filter cycle")
	down("nf_filter");g.timeline(.98);g.cancel()
	t.check(g.loads.nf_filter,"drink interrupt")
	for k in 6:
		finish_one("nf_filter")
		t.check(not g.loads.nf_filter,"drink cycle "+str(k))
		finish_one("nf_filter")
	t.check(g.loads.nf_filter and "nf_filter" in s.raw and s.units.nf_filter==0,"worn filter becomes plain bottle")
	await warp(Vector3(0.,.03,1.82))
	var snap=readback()
	await by_wagon()
	write_case(snap)
	g.restore(STAGE)
	var before=s.warmth.nf_pad
	s.tick(g,200.)
	t.check(s.warmth.nf_pad==0. and g.owns("nf_pad") and s.units.nf_pad==0,"spent sachet retained during transfers")
	finish_one("nf_pad")
	t.check(g.slots.nf_pad=="used","spent sachet cleared once")
	g.restore(PATH)
	t.check(g.slots.nf_pad!="used" and s.warmth.nf_pad==before and s.units.nf_filter==0 and s.raw.has("nf_filter") and g.loads.nf_filter,"field states survive save reload")
	for rule in ["volume","counter","quantity","excess","foreign","missing","mixed","split","timing"]:
		var bad=snap.duplicate(true)
		match rule:
			"volume":bad.loads.nf_filter=false
			"counter":bad.polar.units.nf_iodine=4.5
			"quantity":bad.polar.units.nf_iodine=-1
			"excess":bad.polar.units.nf_tabs=7
			"foreign":bad.polar.raw.kit=true
			"missing":bad.polar.erase("warmth")
			"mixed":bad.erase("polar")
			"split":bad.scene.drops.nf_pad=[0,0,0]
			"timing":bad.polar.timers.rush=1000.
		write_case(bad);g.hp=26
		g.restore(STAGE)
		t.check(g.hp==26 and s.raw.has("nf_filter") and s.units.nf_tabs==5,"reject "+rule)
	var prior=start_data.duplicate(true)
	prior.erase("polar")
	for id in s.stock:
		prior.items.erase(id);prior.scene.drops.erase(id);prior.loads.erase(id)
	write_case(prior)
	g.restore(STAGE)
	t.check(g.hp==int(start_data.hp) and s.units.nf_filter==6 and s.raw.is_empty() and g.slots.nf_boost_ward=="world","historic save upgrades from clean defaults")
	var ret=readback()
	t.check(ret.polar==start_data.polar,"migration is stable")
func by_wagon():
	var m=g.motor
	await warp(m.position+Vector3(4.,.05,3.))
	m.stream(g)
	m.opened[1]=true;m.angles[1]=m.HATCH
	m.sync_body()
	g.pawn.position=m.body.to_global(Vector3(0.,.095,3.17))
	await t.wait_frames(2)
	var available=m.storage.access(g)
	t.check(available,"open tailgate by wagon")
	if not available:return
	var h=s.warmth.nf_pad
	t.check(g.move_item("nf_pad","car0") and g.move_item("nf_filter","car1"),"stow open packet and full bottle")
	s.tick(g,2.2)
	g.use("nf_filter")
	t.check(s.warming==0. and not g.lock and g.loads.nf_filter and is_equal_approx(s.warmth.nf_pad,h-2.2),"no warmth or drinking from trunk")
	g.store_game("user://polar_car.json")
	s.tick(g,STOCK.HOT)
	t.check(g.slots.nf_pad=="car0" and not s.units.nf_pad,"spent pack cannot detach from the car")
	g.restore("user://polar_car.json")
	t.check(g.slots.nf_pad=="car0" and g.slots.nf_filter=="car1" and s.units.nf_pad==1 and s.warmth.nf_pad>0. and "nf_filter" in s.raw,"load retains bottle, filter and heater in car")
