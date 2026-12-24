extends RefCounted

const STAND=Vector3(-6.5,.004,111.35)
const PT=Vector3(-4.7,.004,111.15)
const CHART=preload("res://south_chart.gd")
const SIGN=preload("res://return_trail.gd")
const STEP=1./60.
var g
var t
var box

func run(suite):
	t=suite;g=t.g;box=g.street.locker
	g.cancel();g.play.clear();g.field_test=false;g.first=true
	g.play.posture(0,true)
	g.active=""
	g.slots=g.play.defaults.items.duplicate()
	g.quick=["","","","",""]
	g.street.restore({})
	g.guns.restore({})
	g.refresh()
	await walk_in()
	await search()
	await remember()
	await weather()
	await return_path()

func sight(at):
	var dir=g.eye().direction_to(at)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	# In shoulder view the crosshair is offset from the player's eye.
	if not g.first:
		for i in 9:
			dir=g.cam.position.direction_to(at)
			t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))

func move_to(coord,axis,heading):
	g.yaw=heading
	var delta=signf(coord-g.pawn.position[axis])
	# Allow the complete 137 m leg even at walking speed.
	var frames=ceili(absf(coord-g.pawn.position[axis])/(g.play.WALK_SPEED*STEP))+60
	for n in frames:
		if (coord-g.pawn.position[axis])*delta<=.025:return true
		var from=g.pawn.position[axis]
		g.travel(STEP,Vector2.UP,false,false)
		if absf(g.pawn.position[axis]-from)<.0001:return false
	return false

func walk_in():
	await t.floor_start(Vector3(6.5,.004,114.815),PI*.5)
	var enter=move_to(-6.5,0,PI*.5) and move_to(111.35,2,0.)
	t.check(enter and g.life.enclosed(),"enter warehouse from road via pallet gap "+str(g.pawn.position))
	t.check(CHART.STORE.has_point(Vector2(g.pawn.position.x,g.pawn.position.z)) and not g.cast(g.eye(),g.eye()+Vector3.UP*9).is_empty(),"warehouse footprint has a roof")
	g.pawn.position=Vector3(-6.5,.004,108.36)
	sight(box.BAY)
	t.check(not box.targeted(g) and not g.near("kit_yard"),"cannot operate through rear wall")
	g.pawn.position=STAND
	sight(box.BAY)
	var closed=true
	for id in box.HIDDEN:
		closed=closed and not g.near(id) and not g.drops[id].visible and not g.take(id)
	t.check(closed and not g.ui.uid("near0") and g.focused()=="locker","closed shutter hides contents from inventory and pickup")
	t.press_key(KEY_F);g.timeline(.11);t.press_key(KEY_ESCAPE);g.street.tick_doors(.9)
	t.check(not box.opened and not g.lock,"cancel before hand reaches handle")
	t.press_key(KEY_F);g.pawn.position.z+=4.;g.timeline(1.)
	t.check(not box.opened,"walking away before contact cancels opening")

func search():
	g.pawn.position=STAND
	sight(box.BAY)
	g.encounter.populate()
	t.press_key(KEY_F);g.timeline(.32);g.street.tick_doors(.3)
	t.check(box.opened and not g.drops.kit_yard.visible and not g.near("can_yard"),"partly open is not lootable")
	t.check(g.encounter.yard and g.encounter.yard.memory>0 and not g.encounter.yard.search_path.is_empty(),"F opening wakes yard runner")
	g.encounter.restore({})
	g.timeline(.95);g.street.tick_doors(.6)
	await t.wait_frames(2)
	t.check(box.fraction==1. and g.ui.uid("near0") in box.HIDDEN,"open shelf is visible in vicinity")
	for first in [true,false]:
		g.first=first
		g.pawn.position=Vector3(-6.5,.003,111.65)
		var aimed=true
		for id in box.HIDDEN:
			sight(g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
			aimed=aimed and g.focused()==id
		t.check(aimed,"individual supplies under camera crosshair first="+str(first))
		sight(box.shutter.position+Vector3(.516,-.04,.165))
		var handle=g.focused()
		t.press_key(KEY_F);g.timeline(1.);g.street.tick_doors(.92)
		t.check(handle=="locker" and not box.opened and not g.owns("kit_yard"),"close stocked cabinet without taking items first="+str(first))
		sight(box.BAY)
		t.press_key(KEY_F);g.timeline(1.);g.street.tick_doors(.92)
		await t.wait_frames(2)
	g.first=true
	g.pawn.position=STAND
	for id in box.HIDDEN:
		sight(g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
		var target=g.focused()
		t.press_key(KEY_F);g.timeline(1.1)
		t.check(target==id and g.owns(id) and not g.drops[id].visible,"shelf pickup "+id+" aimed at "+target)
	g.use("can_yard")
	t.check(not g.lock and not g.opened.can_yard,"sealed ration needs a tool")
	g.pawn.position=PT
	sight(g.drops.opener_yard.position+Vector3.UP*.03)
	t.press_key(KEY_F);g.timeline(1.23)
	t.check(g.owns("opener_yard") and not g.owns("opener"),"spare opener on desk can be reached")
	g.use("can_yard");g.timeline(3.3)
	t.check(g.opened.can_yard and g.owns("can_yard"),"field opener unseals ration")
	g.food=55
	g.use("can_yard");g.timeline(3.4)
	t.check(g.food==81 and g.slots.can_yard=="used","ration eaten once")
	g.hp=50
	g.use("kit_yard");g.timeline(1.94)
	t.check(g.hp==85 and g.slots.kit_yard=="used","warehouse first aid restores 35 health")
	g.pawn.position=STAND
	sight(box.BAY)
	t.press_key(KEY_F);g.timeline(1.);g.street.tick_doors(.95)
	t.check(not box.opened and box.fraction==0.,"empty cupboard slides shut")
	t.head(Vector3(-6.48,.01,112.4),PI,-.23)
	g.street.select("gauze_yard");t.press_key(KEY_G)
	g.refresh()
	t.check("gauze_yard" in g.street.dropped and g.near("gauze_yard") and g.drops.gauze_yard.visible,"re-dropped supplies independent of shutter")

func remember():
	t.press_key(KEY_F5)
	var fresh=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	var where=g.drops.gauze_yard.position
	g.drops.gauze_yard.position=Vector3.ZERO
	g.slots.can_yard="world"
	t.press_key(KEY_F9)
	t.check(g.slots.can_yard=="used" and g.owns("opener_yard") and not box.opened and g.drops.gauze_yard.visible and g.drops.gauze_yard.position.is_equal_approx(where),"closed locker and dropped bandage survive load")
	var old=fresh.duplicate(true)
	old.street.erase("locker")
	old.opened.erase("can_yard")
	for id in box.STOCK:
		old.items.erase(id);old.street.dropped.erase(id)
	t.write_fixture(old)
	var bytes=FileAccess.get_file_as_bytes(g.path_save())
	t.press_key(KEY_F9)
	var intact=bytes==FileAccess.get_file_as_bytes(g.path_save())
	for id in box.STOCK:
		intact=intact and g.slots[id]=="world" and g.drops[id].position.is_equal_approx(box.STOCK[id][1]) and g.drops[id].visible==(id=="opener_yard")
	t.check(intact and not g.opened.can_yard,"P3H locker migration resets shelves without writing the old file")
	g.pawn.position=STAND;sight(box.BAY)
	t.press_key(KEY_F);g.timeline(1.);g.street.tick_doors(.86)
	t.press_key(KEY_F5);box.restore({});t.press_key(KEY_F9)
	t.check(box.opened and g.drops.kit_yard.visible and g.near("kit_yard"),"open bay survives F5/F9")
	fresh.street.locker="false";fresh.hp=1
	t.write_fixture(fresh)
	t.press_key(KEY_F9)
	t.check(g.note=="审核存档不完整" and box.opened and g.hp!=1,"invalid shutter flag rejected before applying state")
	t.press_key(KEY_F5)

func weather():
	var kit=g.kit
	g.zone.daylight(false);kit.weather(true)
	g.pawn.position=Vector3(-21.,.004,88.)
	kit.tick(.23)
	t.check(kit.rain.emitting and not kit.flakes.emitting,"daytime rain on the west trail")
	t.check(kit.flakes.mesh.material.render_priority>g.zone.post.material_override.render_priority and kit.rain.mesh.material.render_priority>g.zone.post.material_override.render_priority,"rain and snow drawn after full-screen filter")
	g.zone.daylight(true);kit.tick(.23)
	t.check(kit.flakes.emitting and not kit.rain.emitting and kit.outdoors,"cold evening snow replaces rain")
	t.press_key(KEY_F5);kit.weather(false);g.zone.daylight(false);t.press_key(KEY_F9);kit.tick(.23)
	t.check(kit.snowing() and kit.flakes.emitting and not kit.rain.visible,"evening snow survives reload")
	g.pawn.position=STAND
	var level=kit.wet.shirt
	kit.tick(.3)
	t.check(kit.shelter and not kit.outdoors and kit.covered_pixel(g.pawn.position) and kit.wet.shirt<=level,"dry under the warehouse roof")

func return_path():
	await t.floor_start(Vector3(CHART.TURN.x,.004,CHART.TURN.y),PI*.5)
	var along=move_to(CHART.WEST_S.x,0,PI*.5)
	t.check(along and absf(g.pawn.position.z-149.5)<.2,"westbound apron clear of signposts")
	var north=move_to(CHART.WEST_N.y,2,0.)
	t.check(north and absf(g.pawn.position.x+21.)<.23,"continuous northbound path at x=-21 "+str(g.pawn.position))
	t.check(move_to(0.,0,-PI*.5) and absf(g.pawn.position.z-12.15)<.26,"east turn reaches shop frontage "+str(g.pawn.position))
	var sightlines=true
	for pair in [[Vector3(5.,1.62,152.),SIGN.ENTRY],[Vector3(-14.,1.62,149.5),SIGN.BEND],[Vector3(-21.,1.62,95.),SIGN.FOREST],[Vector3(-21.,1.62,36.),SIGN.CABINS],[Vector3(-21.,1.62,16.),SIGN.SHOP]]:
		var target=pair[1]+Vector3.UP*2.08
		sightlines=sightlines and g.cast(pair[0],target.move_toward(pair[0],.23)).is_empty()
	t.check(sightlines,"all five reflective signs have a clear approach")
	g.kit.weather(false);g.kit.tick(.25);g.zone.daylight(false)
