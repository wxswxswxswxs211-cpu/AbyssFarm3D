extends RefCounted
const MAP=preload("res://housing_chart.gd")
const WORKS=preload("res://north_works.gd")
const FLAT=preload("res://housing_block.gd")
const GOODS=preload("res://housing_goods.gd")
const DT=1./60.
var g
var t

func run(suite):
	t=suite
	g=t.g
	g.cancel();g.play.clear();g.first=true;g.field_test=false;g.play.posture(0,true)
	g.slots=g.play.defaults.items.duplicate()
	g.active="";g.quick=["","","","",""]
	g.street.restore({});g.guns.restore({})
	g.zone.daylight(false);g.kit.weather(true);g.refresh()
	t.press_key(KEY_F5)
	var before=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	var prior=before.duplicate(true)
	prior.street.erase("flat")
	prior.loads.erase("pet_flat")
	for id in GOODS.STOCK:
		prior.items.erase(id);prior.opened.erase(id);prior.scene.drops.erase(id)
		prior.clothes.wet.erase(id);prior.clothes.soles.erase(id)
	await approach()
	await explore()
	check_save(prior)
	# Don't leave a custom inventory or a legacy fixture for the combat suite.
	t.write_fixture(before);g.restore()

# Walk the surveyed legs in both directions without warping to waypoints.
func walk(axis:int,goal:float):
	var diff=goal-g.pawn.position[axis]
	var sign_=signf(diff)
	var base=g.pawn.position[2-axis]
	g.yaw=-sign_*PI*.5 if axis==0 else PI if sign_>0. else 0.
	var budget=ceili(absf(diff)/(g.play.WALK_SPEED*DT))+48
	for i in budget:
		if (goal-g.pawn.position[axis])*sign_<=.025:return true
		var last=g.pawn.position[axis]
		g.travel(DT,Vector2.UP,false,false)
		if not g.pawn.is_on_floor() or absf(g.pawn.position[axis]-last)<.0001 or absf(g.pawn.position[2-axis]-base)>.17:return false
	return false

func place(x,z):
	var dst=FLAT.ENTRY+Vector3(x,0,z)
	return walk(0,dst.x) and walk(2,dst.z)

func aim(at):
	var dir=g.eye().direction_to(at)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	if not g.first:
		for i in 9:
			dir=g.cam.position.direction_to(at)
			t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))

func pickup(id):
	var p=g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5
	g.first=false
	aim(p)
	t.check(g.focused()==id,"shoulder-view target "+id+" got "+g.focused())
	g.first=true
	aim(p)
	var focus=g.focused()
	t.press_key(KEY_F);g.timeline(1.21)
	t.check(focus==id and g.owns(id) and not g.drops[id].visible,"F retrieves "+id+" near "+str(g.pawn.position)+" got "+focus)

func approach():
	var paper=preload("res://north_index.gd").new()
	t.check(paper.distances[paper.site(13)]==420. and MAP.distance_along(5)==420 and MAP.DOOR==Vector2(FLAT.ENTRY.x,FLAT.ENTRY.z),"regional index and route share 420 m to residential junction")
	# A partial roadside build can leave the carriageway walkable even if
	# lamp configuration fails and skips the vehicles and barricades.
	var lights=g.zone.streetlights.filter(func(l):return l.position.z < -10. and l.distance_fade_enabled and l.position.y>5.)
	t.check(lights.size()>=15 and lights.all(func(l):return is_zero_approx(l.light_energy)),"both stretches of north road have daylight-controlled lamps")
	g.zone.daylight(true)
	t.check(not lights.is_empty() and lights.all(func(l):return l.light_energy>0. and l.distance_fade_length>0.),"north road lamps light up after dark")
	g.zone.daylight(false)
	var cars=g.zone.get_children().filter(func(n):return n.get_meta("street_asset","")=="car" and n.position.z < -50.)
	t.check(cars.size()>=6,"both forest and estate cars spawn after road lights")
	await t.floor_start(Vector3(MAP.START.x,.004,MAP.START.y))
	var outbound=walk(2,MAP.BEND.y)
	t.check(outbound,"north across shop fence and forest without a jump "+str(g.pawn.position))
	var west=walk(0,MAP.END.x)
	t.check(west and g.pawn.position.distance_to(Vector3(MAP.END.x,0.,MAP.END.y))<.18,"west under heating main to house 14 "+str(g.pawn.position))
	var back=walk(0,MAP.BEND.x) and walk(2,MAP.START.y)
	t.check(back and g.pawn.position.distance_to(Vector3(MAP.START.x,0.,MAP.START.y))<.2,"unbroken return to station street "+str(g.pawn.position))
	for pair in [[g.eye(),Vector3(6.5,3.36,-6.785)],[Vector3(6.5,1.58,-200.),Vector3(6.5,2.27,MAP.BEND.y-4.7)],[Vector3(-12.,1.56,MAP.BEND.y),Vector3(11.5,2.27,MAP.BEND.y)]]:
		t.check(g.cast(pair[0],pair[1]).is_empty(),"direction board unobstructed from "+str(pair[0]))
	t.check(g.cast(Vector3(-96.,.05,MAP.BEND.y),Vector3(-96.,4.51,MAP.BEND.y)).is_empty(),"marked 4.5 m crossing clearance")
	for pair in [[Vector3(-181.,1.,-244.),Vector3.FORWARD],[Vector3(-206.,1.,-220.),Vector3.LEFT],[Vector3(32.,1.,-80.),Vector3.RIGHT],[Vector3(-79.,1.,-196.),Vector3.BACK]]:
		var hit=g.cast(pair[0],pair[0]+pair[1]*4.)
		t.check(not hit.is_empty() and hit.collider.get_meta("surface","")=="boundary","outside perimeter at "+str(pair[0]))
	await t.floor_start(Vector3(6.5,.004,MAP.SHELTER.y))
	g.kit.tick(.25)
	t.check(g.kit.outdoors and not g.life.enclosed(),"rain on approach to bus stop")
	var halt=walk(0,12.69)
	g.kit.tick(.22)
	t.check(halt and WORKS.indoor(g.pawn.position) and g.kit.shelter and not g.kit.outdoors,"bus canopy keeps rain out")
	pickup("kit_halt")
	g.hp=48;g.use("kit_halt");g.timeline(1.85)
	t.check(g.hp==83 and g.slots.kit_halt=="used","first aid kit from bus bench is consumable")
	t.press_key(KEY_M)
	t.check(not g.play.atlas,"northern route cannot reveal paper before possession")
	g.slots.paper="p8";g.refresh();t.press_key(KEY_M)
	var atlas=g.ui.atlas
	var spot=g.pawn.position
	t.check(atlas.visible and atlas.northbound and atlas.nearest()==1,"paper follows player on the northern line")
	t.press_key(KEY_END)
	t.check(not atlas.northbound and atlas.browse==0,"End previews southern stops")
	t.press_key(KEY_END);t.press_key(KEY_LEFT)
	t.check(atlas.browse==5 and atlas.northbound and g.pawn.position==spot,"residential preview without moving pawn")
	t.press_key(KEY_HOME);t.press_key(KEY_PAGEDOWN)
	t.check(atlas.browse<0 and atlas.region_page,"Home and PgDn switch from current position to region")
	t.press_key(KEY_M)

func explore():
	await t.floor_start(FLAT.ENTRY+Vector3(0,.004,1.46))
	var entry=g.street.flat
	var a=g.eye()
	var b=a+Vector3.FORWARD*2.71
	g.camera_tick(1.)
	t.check(g.focused()=="home:10" and g.cast(a,b).get("collider")==entry.body,"closed house entrance is a solid target")
	t.press_key(KEY_F);g.timeline(.93);g.street.tick_doors(.9)
	await t.wait_frames(2)
	t.check(entry.open and g.cast(a,b).is_empty(),"F opens the door inward")
	var reached=place(0,-.63)
	entry.open=false;g.street.tick_doors(1.)
	t.check(reached and entry.body.rotation.y>.2,"housing door waits for player to clear swing")
	reached=place(0,-3.1)
	g.street.tick_doors(.93)
	t.check(reached and is_zero_approx(entry.body.rotation.y) and g.life.enclosed(),"enter lobby and let the door swing shut")
	g.kit.tick(.28)
	t.check(g.kit.shelter and not g.kit.outdoors and g.kit.covered_pixel(g.pawn.position),"dry lobby")
	for side in [-1.,1.]:
		for end in [0.,-12.]:
			var dir=Vector3.BACK if end==0. else Vector3.FORWARD
			var at=FLAT.ENTRY+Vector3(6.84*side,1.54,end)
			var gap=at-Vector3.RIGHT*.44
			t.check(g.cast(gap-dir*.68,gap+dir*.58).is_empty(),"open shot through broken pane at "+str(gap))
			for block in [at+Vector3.RIGHT*.44,at-Vector3.RIGHT*1.56*side]:
				t.check(not g.cast(block-dir*.68,block+dir*.58).is_empty(),"glass and wall still block shots at "+str(block))
	t.check(place(0,-5.71),"canvas pack by the moving boxes")
	pickup("ruck_flat")
	g.use("ruck_flat")
	t.check(g.slots.ruck_flat=="pack" and g.kit.bins(2).size()==18 and g.kit.back[0].visible,"independent pack has 18 usable slots and a visible mesh")
	t.check(place(0,-3.1) and place(-7.9,-4.),"reach kitchen counter "+str(g.pawn.position))
	pickup("can_flat")
	t.check(place(-7.68,-2.97),"approach the dining table from the aisle")
	pickup("pet_flat")
	t.check(place(-5.65,-8.8) and g.life.enclosed() and place(-5.65,-3.1),"walk through laundry entrance and back "+str(g.pawn.position))
	t.check(place(6.93,-3.1),"accessible living room table "+str(g.pawn.position))
	pickup("opener_flat")
	g.food=35
	g.use("can_flat");g.timeline(3.)
	t.check(g.opened.can_flat and g.owns("opener_flat") and not g.owns("opener") and not g.owns("opener_yard"),"flat opener opens a tin without any older opener")
	g.use("can_flat");g.timeline(3.)
	t.check(g.slots.can_flat=="used" and g.food>35,"eat the kitchen ration")
	t.check(place(5.65,-8.8) and place(6.65,-8.8),"walk from living room to bed "+str(g.pawn.position))
	pickup("boots_flat")
	g.use("boots_flat");g.kit.wear(400.)
	t.check(g.slots.boots_flat=="feet" and is_equal_approx(g.kit.soles.boots_flat,99.) and g.kit.soles.boots==100.,"independent sole wear")
	t.check(place(4.18,-9.83),"reach bedroom dresser")
	pickup("cloth7")
	g.use("cloth7")
	t.check(g.kit.equipped("top")=="cloth7" and g.kit.cloths.has("cloth7"),"wearable coat also available to cloth recipes")
	t.check(place(5.65,-3.1) and place(0,-1.31),"back from the bedroom "+str(g.pawn.position))
	aim(FLAT.ENTRY+Vector3.UP*1.2)
	t.press_key(KEY_F);g.timeline(.93);g.street.tick_doors(.9)
	t.check(entry.open and entry.body.rotation.y<1.51,"opening from inside stops at the player")
	# Step back instead of clipping through the panel as it swings toward us.
	var clear=place(0,-2.21)
	g.street.tick_doors(.9)
	await t.wait_frames(2)
	t.check(clear and entry.body.rotation.y>1.51 and place(0,6.) and not g.life.enclosed(),"F opens from inside and player can exit "+str(g.pawn.position))
	await pump()

func pump():
	var yard=g.zone.pumps[1]
	var shop=g.zone.pumps[0]
	var approach=walk(2,yard.spot.z+.77) and walk(0,yard.spot.x)
	aim(yard.point+Vector3.UP)
	g.hydration=31
	g.use("pet_flat")
	t.check(approach and g.focused()=="well" and g.chosen=="pet_flat","walk from road to yard pump, select kitchen bottle "+str(g.pawn.position))
	t.press_key(KEY_F);g.timeline(1.34);g.camera_tick(.02)
	t.check(g.lock=="fill" and g.zone.water==yard.stream and yard.stream.visible and not shop.stream.visible and g.pawn.position.distance_to(yard.spot)<.02,"correct stream and kneeling position at second pump")
	t.press_key(KEY_ESCAPE)
	t.check(not g.loads.pet_flat and not yard.stream.visible and is_zero_approx(yard.lever.rotation.x),"abort leaves bottle empty and lever at rest")
	aim(yard.point+Vector3.UP)
	t.press_key(KEY_F);g.timeline(3.57)
	t.check(g.loads.pet_flat and not yard.stream.visible and not g.refill(),"fill only the empty bottle")
	g.use("pet_flat");g.timeline(2.35)
	t.check(not g.loads.pet_flat and g.hydration==63 and g.owns("pet_flat"),"drink, keep and refill the same bottle")
	g.refill();g.timeline(3.57)
	t.check(g.loads.pet_flat and not shop.stream.visible and is_zero_approx(shop.lever.rotation.x),"second refill does not operate the distant pump")

func check_save(prior):
	t.press_key(KEY_F5)
	var path=g.path_save()
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	g.street.restore({});g.pawn.position=g.START
	t.press_key(KEY_F9)
	t.check(g.street.flat.open and g.street.flat.body.rotation.y>1.5 and g.pawn.position.distance_to(g.zone.pumps[1].spot)<.15 and g.loads.pet_flat,"housing door, filled bottle and pump position restored")
	t.check(g.kit.equipped("pack")=="ruck_flat" and g.kit.equipped("top")=="cloth7" and g.kit.equipped("feet")=="boots_flat" and g.slots.can_flat=="used","worn clothing, bag and consumed tin persist")
	for key in ["flat","boots","wet"]:
		var bad=data.duplicate(true)
		if key=="flat":bad.street.flat=[false,8.]
		if key=="boots":bad.clothes.soles.boots_flat=-1.
		if key=="wet":bad.clothes.wet.cloth7="100"
		bad.hp=1;t.write_fixture(bad)
		t.press_key(KEY_F9)
		t.check(g.hp!=1 and g.street.flat.open and g.note=="审核存档不完整","reject corrupted "+key+" state without partial load")
	t.write_fixture(prior)
	var bytes=FileAccess.get_file_as_bytes(path)
	g.restore()
	var ok=g.kit.soles.boots_flat==100. and g.kit.wet.cloth7==0. and not g.street.flat.open and not g.opened.can_flat
	for id in GOODS.STOCK:
		ok=ok and g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.is_equal_approx(GOODS.STOCK[id][1])
	t.check(ok and not g.loads.pet_flat and bytes==FileAccess.get_file_as_bytes(path),"P3I read-only upgrade places seven missing supplies at their original locations")
