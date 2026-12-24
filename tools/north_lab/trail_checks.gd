extends "res://housing_checks.gd"

const POST=preload("res://road_hut.gd")
var trail
var s
var k

func run(suite):
	t=suite;g=t.g
	trail=g.terrain.trail;s=g.zone.shift;k=g.kit
	g.field_test=false;g.cancel();g.play.clear();g.first=true;g.play.posture(0,true)
	g.slots=g.play.defaults.items.duplicate()
	g.active="";g.quick=["","","","",""];g.run=false
	g.street.restore({});g.guns.restore({});g.refresh()
	t.press_key(KEY_F5)
	var before=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	s.set_day(24);s.set_time(840.);s.set_weather(g,3,true)
	await braking()
	await lodge()
	await gather()
	await tracks()
	t.write_fixture(before);g.restore()

func stop_distance(slow):
	trail.clear()
	await t.floor_start(Vector3(6.5,.03,-123.))
	for i in 65:g.travel(DT,Vector2.UP,slow,false)
	var p=g.pawn.position
	g.travel(DT,Vector2.ZERO,slow,false)
	t.check(trail.prompt.begins_with("打滑"),"coasting on release has distinct feedback")
	for i in 75:g.travel(DT,Vector2.ZERO,slow,false)
	t.check(trail.marks.is_empty() and not trail.prompt and g.pawn.velocity.length()<.05,"no ghost steps or stale warning on stopped ice")
	return p.distance_to(g.pawn.position)

func braking():
	s.ice=1.
	var regular=await stop_distance(false)
	g.slots.shoes="p0";g.slots.boots="feet";g.refresh()
	var boots=await stop_distance(false)
	var cautious=await stop_distance(true)
	t.check(regular>boots and boots>cautious and cautious<.22,"full ice braking in metres: sneakers %.3f boots %.3f slow boots %.3f"%[regular,boots,cautious])
	g.slots=g.play.defaults.items.duplicate();g.refresh()
	await t.floor_start(Vector3(11.14,.008,-125.))
	for i in 6:g.travel(DT,Vector2.UP,false,false)
	t.check(trail.prompt.begins_with("厚雪"),"deep snow displays resistance "+str([g.pawn.position,g.pawn.is_on_floor(),g.foot_step.on_stairs,g.terrain.drift(g.pawn.position),s.snow_depth]))
	trail.clear()

func lodge():
	await t.floor_start(Vector3(6.5,.015,-174.45))
	k.previous=g.pawn.position;k.clock=0.;k.tick(.18)
	t.check(k.outdoors and not g.life.enclosed(),"approach in snow")
	t.check(walk(0,15.82),"walk from road to porch in winter "+str(g.pawn.position))
	k.clock=0.;k.tick(.18)
	t.check(k.shelter and k.covered_pixel(g.pawn.position) and not g.life.enclosed(),"porch stops precipitation without indoor heat")
	var prints_before=trail.marks.size()
	t.check(walk(0,18.52) and walk(2,-177.99) and g.life.enclosed(),"west entrance to worktop "+str(g.pawn.position))
	k.clock=0.;k.tick(.18)
	t.check(k.shelter and not k.outdoors and k.covered_pixel(g.pawn.position) and prints_before>1 and trail.marks.size()==prints_before,"no tracks or snow inside")
	g.wild.bark=0;g.wild.twigs=0
	pickup("log_hut")
	t.check(walk(0,19.5),"bark within reach")
	aim(POST.BARK+Vector3.UP*.08)
	t.press_key(KEY_F);g.timeline(1.21)
	t.check(g.wild.bark==1 and g.slots.bark_hut=="used" and not g.take("bark_hut"),"bark enters pouch once")
	t.check(walk(0,20.35),"stand beside tin")
	pickup("pole_hut")
	g.use("pole_hut")
	t.check(g.wild.twigs==2 and g.wild.long_wood==0,"split worktop pole")
	t.check(walk(0,20.98),"lighter within reach")
	pickup("lighter_hut")
	t.check(g.life.nearby()==10 and g.life.has_lighter(),"reach the eleventh stove using only local gear")
	var fire=g.life.stoves[10]
	g.life.fire_action("tinder");g.life.fire_action("log")
	g.use("lighter_hut")
	t.check(fire.on and fire.loaded and fire.kind and fire.f==200. and g.wild.bark==1 and not g.owns("log_hut"),"cold start with one pole, one log and a found lighter")
	k.temperature=35.4;k.wet.shoes=52.
	g.life.tick(29.);k.clock=0.;k.tick(1.)
	t.check(k.temperature>35.4 and k.wet.shoes<50. and g.life.room_heat()>16.,"dry at the glowing stove")
	t.press_key(KEY_F5)
	var saved=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	g.life.tick(220.)
	t.check(not fire.on and not fire.smoke.emitting,"cold chimney after fuel runs out")
	t.press_key(KEY_F9)
	t.check(fire.smoke.emitting,"reload restores a smoking chimney")
	t.check(fire.on and fire.f==171. and trail.marks.is_empty() and k.wet.shoes<50. and g.owns("lighter_hut") and g.slots.log_hut=="used" and g.slots.pole_hut=="used" and g.slots.bark_hut=="used","save reloads fuel and spent supplies without stale footprints")
	for key in ["log_hut","lighter_hut"]:
		var bad=saved.duplicate(true)
		bad.items.erase(key)
		t.check(not g.play.load_state(bad),"no loot duplication via missing "+key)
	var truncated=saved.duplicate(true);truncated.wild.timers.pop_back()
	t.check(not g.play.load_state(truncated),"reject truncated new harvest timers")
	t.check(walk(2,POST.DOOR.z) and walk(0,13.04) and not g.life.enclosed() and not g.life.warm(),"leave via sheltered entry "+str(g.pawn.position))

func gather():
	await t.floor_start(Vector3(13.86,.02,-173.42),PI)
	t.head(g.pawn.position,PI,-.59)
	g.wild.found[6]=0.
	t.press_key(KEY_F);g.timeline(1.21)
	t.check(g.wild.found[6]>0. and k.count("pole")==1,"regenerating roadside bush by hut")
	await t.floor_start(Vector3(16.33,.02,-170.12))
	g.slots.axe=g.bag_slot();g.active="axe";g.refresh()
	g.life.chopped[4]=0.
	t.check(g.focused()=="bark","new stump can be targeted")
	t.press_key(KEY_F);g.timeline(1.21)
	t.check(g.life.chopped[4]>0. and g.slots.log0=="world" and g.near("log0"),"cut replacement wood by road hut "+str([g.life.chopped,g.slots.log0,g.drops.log0.position,g.note]))
	t.check(g.take("log0") and g.owns("log0"),"freshly split log is reachable without circling the stump")
	t.press_key(KEY_F5)
	g.life.tick(81.);g.wild.update(81.)
	t.check(g.life.chopped[4]==0. and g.wild.found[6]==0.,"wood and shrubs regenerate")
	t.press_key(KEY_F9)
	t.check(g.life.chopped[4]>0. and g.wild.found[6]>0.,"harvest cooldowns survive load")

func tracks():
	trail.clear()
	await t.floor_start(Vector3(12.,.012,-178.),PI)
	for i in 113:g.travel(DT,Vector2.UP,true,false)
	trail.tick(g,.01)
	var rows=trail.marks
	t.check(rows.size()>=4 and rows[0][2]!=rows[1][2] and rows[0][1].y>.98,"alternating boot soles face the path")
	var pixel=Vector2i(Vector2.ONE*trail.RES*.5+(rows.back()[0]-trail.center)*trail.DENSITY) if not rows.is_empty() else Vector2i.ZERO
	t.check(bool(g.terrain.ground.get_shader_parameter("imprints")) and trail.mask.get_pixelv(pixel).r>.35,"snow texture receives tread")
	trail.tick(g,25.)
	t.check(rows.is_empty() and not g.terrain.ground.get_shader_parameter("imprints"),"falling snow covers prints")
	s.set_weather(g,0,true)
	var e=g.encounter
	e.reset()
	var infected=e.spawn(0,Vector3(12.,.014,-179.24))
	infected.leg=true;infected.notice(g.pawn.position)
	for i in 120:infected.tick(DT)
	t.check(rows.size()>=2 and rows[0][4] and rows[0][5],"wounded infected leaves an uneven trail in snow "+str(rows.size()))
	e.reset()
	for i in 99:trail.stamp(Vector2(12.,-178.+i*.05),Vector2.DOWN,1.)
	trail.tick(g,25.)
	t.check(rows.size()==trail.LIMIT,"bounded history, calm snow retains old tracks")
	s.snow_depth=0.;trail.tick(g,.1)
	t.check(rows.is_empty() and not g.terrain.ground.get_shader_parameter("imprints"),"thaw clears atlas")
