extends "res://housing_checks.gd"
const BOX=preload("res://switch_post.gd")
var feed
var s

func run(suite):
	t=suite;g=t.g
	g.field_test=false;g.cancel();g.play.clear();g.first=true;g.play.posture(0,true)
	g.slots=g.play.defaults.items.duplicate()
	g.active="";g.quick=["","","","",""];g.run=false
	g.street.restore({});g.guns.restore({});g.refresh()
	t.press_key(KEY_F5)
	var before=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	feed=g.zone.beacons
	s=g.zone.shift
	s.set_day(24);s.set_time(1320.);s.set_weather(g,4,true)
	await controls()
	await homeward()
	await ambush()
	legacy()
	t.write_fixture(before);g.restore()

func controls():
	await t.floor_start(Vector3(-90.5,.015,-215.72),PI)
	aim(BOX.HANDLE)
	t.check(g.focused()=="feeder" and "合闸" in g.action_hint(g.focused()) and not feed.powered,"winter night switch reachable from road")
	t.press_key(KEY_F);g.timeline(.14);t.press_key(KEY_ESCAPE)
	t.check(not feed.powered and not g.lock,"cancel before touching switch")
	t.press_key(KEY_F)
	t.head(g.pawn.position,0.,0.);g.timeline(.85)
	t.check(not feed.powered,"turning away before the hand meets the switch aborts")
	g.first=false;aim(BOX.HANDLE)
	t.check(g.focused()=="feeder","third-person switch target")
	t.press_key(KEY_F);g.timeline(.22)
	feed.post.advance(.084)
	t.check(absf(feed.post.lever.rotation.x)<.05,"lever travels through midpoint on contact")
	feed.post.advance(.1)
	t.check(feed.post.lever.rotation.x>.94,"lever settles in powered position")
	t.check(feed.powered and feed.strength>.98 and feed.lens.emission_energy_multiplier>1. and feed.lights.all(func(l):return l.light_energy>0.),"complete circuit at night")
	g.timeline(.74)
	g.ui.atlas.queue_redraw()
	t.check(g.ui.atlas.game.zone.beacons.powered and "拉闸" in g.action_hint("feeder") and not g.ui.atlas.visible,"paper data and hint update while stationary")
	t.press_key(KEY_F5)
	g.first=true;aim(BOX.HANDLE)
	t.press_key(KEY_F);g.timeline(.93)
	t.check(not feed.powered and feed.lights.all(func(l):return l.light_energy==0.) and g.zone.streetlights[0].light_energy>0.,"disconnect does not affect the main road")
	t.press_key(KEY_F9)
	t.check(feed.powered and feed.strength>.98 and not g.first,"switch and night restored via F9")
	s.set_time(840.);s.set_weather(g,0,true)
	t.check(feed.powered and feed.strength==0.,"daylight sensor conserves power")
	s.set_weather(g,4,true)
	t.check(feed.strength>.95,"fog overrides daylight sensor")
	g.first=true
	await t.floor_start(BOX.BASE+Vector3(0,.012,1.01))
	aim(BOX.HANDLE)
	t.check(g.focused()!="feeder","cabinet back cannot be operated")
	await t.floor_start(BOX.BASE+Vector3(0,.012,-3.1))
	aim(BOX.HANDLE)
	t.check(g.focused()!="feeder","arm cannot reach from the road centre")

# Simulate inputs and braking at 60 Hz, sample the environment once a second.
func leg(axis,goal):
	var dir=signf(goal-g.pawn.position[axis])
	g.yaw=-dir*PI*.5 if axis==0 else PI if dir>0. else 0.
	var budget=ceili(absf(goal-g.pawn.position[axis])/DT)+90
	var worst=0.
	var ahead=0.
	for frame in budget:
		var coast=(goal-g.pawn.position[axis])*dir<.07
		g.travel(DT,Vector2.ZERO if coast else Vector2.UP,false,false)
		if not g.pawn.is_on_floor():return false
		if frame%60==0:
			s.tick(g,1.)
			g.kit.tick(1.)
			var pos=Vector2(g.pawn.position.x,g.pawn.position.z)
			var nearest=999.
			var forward=INF
			for mark in feed.marks:
				var dist=mark.distance_to(pos)
				nearest=minf(nearest,dist)
				if (mark[axis/2]-pos[axis/2])*dir>0.:forward=minf(forward,dist)
			if (goal-g.pawn.position[axis])*dir>6. and dir>0.:ahead=maxf(ahead,forward)
			worst=maxf(worst,nearest)
		if coast and g.pawn.velocity.length()<.05:
			print("NIGHT ",g.pawn.position," nearest ",worst,"m forward ",ahead,"m temp ",g.kit.temperature)
			return absf(goal-g.pawn.position[axis])<.86 and worst<13. and ahead<17.
	return false

func homeward():
	s.set_time(1320.);s.set_weather(g,4,true)
	s.ice=.85;g.kit.next_weather=220.;g.kit.temperature=36.8
	g.slots.merge({"cloth1":"top","shirt":"p2","boots":"feet","shoes":"p3","winter_pants":"legs","trousers":"p6","cap":"head","glove":"hands","ruck":"pack"},true)
	g.refresh()
	await t.floor_start(Vector3(-90.5,.018,-215.72))
	g.kit.previous=g.pawn.position
	t.check(leg(2,MAP.BEND.y) and leg(0,MAP.BEND.x),"on foot under pipe bridge to eastbound bend on ice")
	t.check(leg(2,MAP.HUT_TURN.y),"right turn and pass the warming lodge")
	t.check(leg(2,-9.),"road stays walkable to the shop approach without losing the marker line")
	t.check(g.hp>0 and g.kit.temperature>34. and s.fog>.95,"winter layers keep the return journey viable")

func ambush():
	var e=g.encounter
	e.restore({})
	g.first=true
	await t.floor_start(Vector3(-90.5,.018,-215.72),PI)
	e.populate()
	e.breathing_room=0.
	var z=e.worker
	g.gait.last_beat=-1
	e.tick(DT)
	t.check(z!=null and z.state=="idle" and z.memory==0.,"quiet approach under fog does not alert worker")
	feed.set_power(false,s)
	aim(BOX.HANDLE)
	var signals=e.noise.count
	t.press_key(KEY_F);g.timeline(.14);g.cancel()
	t.check(e.noise.count==signals and not feed.powered and z.memory==0.,"no switch heard when reach interrupted before contact")
	t.press_key(KEY_F);g.timeline(.11)
	e.hurt(z.position,1,0.,"测试");g.timeline(.6)
	t.check(not g.lock and not feed.powered and z.memory==0.,"damage before contact cancels the switch without attracting worker")
	t.press_key(KEY_F);g.timeline(.28);g.cancel()
	t.check(feed.powered and z.memory>0. and z.state=="chase" and not z.tracking,"one contact event persists even when interrupted afterwards")
	t.check(e.noise.latest=="breaker" and e.noise.count==signals+1 and e.noise.centre==BOX.HANDLE,"one physical switch event at handle after contact")
	var point=z.last_seen
	var hp=g.hp
	for i in 600:
		g.yaw=0. if i<135 else -PI*.5
		g.travel(DT,Vector2.UP if i<475 else Vector2.ZERO,false,false)
		e.tick(DT)
	t.check(g.hp==hp and g.pawn.position.x> -77. and z.last_seen==point and z.memory==0. and z.state=="idle","escaping across the road defeats sound pursuit without damage at "+str(g.pawn.position))
	z.damage("leg",12,true)
	var record={}
	e.save_into(record)
	t.check(e.valid(record) and record.infected.works==[z.hp,false,true] and record.infected.street.size()==3,"isolated worker wound row")
	e.restore(record)
	g.pawn.position=g.START;e.populate()
	var distant={}
	e.save_into(distant)
	t.check(not e.worker and distant.infected.works==record.infected.works,"remote injury survives resave outside boiler area")
	g.pawn.position=e.WORKER;e.near_works()
	t.check(e.worker.leg and e.worker.hp==record.infected.works[0] and e.worker.position.distance_to(g.pawn.position)>5.,"loading on worker spawn avoids overlap and restores its injury")
	e.restore(record)
	g.pawn.position=e.WORKER+Vector3.FORWARD*4.9
	e.populate()
	t.check(e.worker.position.distance_to(g.pawn.position)>5.,"loading between the two starts also leaves escape room")
	e.worker.damage("head",1,true)
	e.save_into(distant);e.restore(distant);e.populate()
	t.check(e.worker.hp==0 and not e.switch_noise() and not e.worker.visible,"power cycling does not revive a fallen worker")
	distant.infected.works=[-1,true,false]
	t.check(not e.valid(distant),"reject damaged boiler record")
	e.restore({})

func legacy():
	var source=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	source.street.guide_power="yes"
	source.p=[0.,0.,0.]
	var last=g.pawn.position
	t.write_fixture(source);g.restore()
	t.check(g.pawn.position==last and feed.powered,"reject corrupt power field before live state changes")
	source.street.erase("guide_power")
	source.p=[BOX.BASE.x,.01,BOX.BASE.z]
	source.wild.xyz=source.p.duplicate()
	source.street.dropped.opener=source.p.duplicate()
	source.items.opener="world"
	t.write_fixture(source)
	var old=FileAccess.get_file_as_bytes(g.path_save())
	g.restore()
	t.check(not feed.powered and g.pawn.position.z<BOX.HANDLE.z and absf(g.pawn.position.x-BOX.BASE.x)<.01,"legacy player safely outside the new cabinet")
	t.check(g.wild.camp.position.z<BOX.HANDLE.z and g.drops.opener.position.z<BOX.HANDLE.z,"legacy camp and tools remain reachable")
	t.check(old==FileAccess.get_file_as_bytes(g.path_save()),"old save bytes preserved")
	g.first=false
	t.head(Vector3(-90.5,.01,-215.14),PI,-.5)
	aim(g.drops.opener.position+Vector3.UP*g.WORLD.opener[3]*.5)
	t.check(g.focused()=="opener","third-person pickup under switch wins when directly targeted, got "+g.focused())
