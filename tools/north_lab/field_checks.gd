extends RefCounted
const ROUTE=preload("res://field_test.gd")
const DT=1./60.
var t
var g

func run(suite):
	t=suite
	g=t.g
	g.cancel()
	# Earlier scenarios killed their character and left items on the ground.
	# Reset those overrides together with the default slot map.
	g.street.restore({})
	g.slots=g.play.defaults.items.duplicate()
	for id in g.WATER:g.loads[id]=false
	g.wild.twigs=0;g.wild.bark=0
	g.active="";g.refresh();g.guns.restore({})
	for id in g.kit.wet:g.kit.wet[id]=0.
	g.field_test=true
	ROUTE.patrol(g)
	g.zone.loft.opened=false
	g.zone.loft.door.rotation.y=0.
	g.play.exhausted=false;g.energy=100.
	gear()
	await climb_and_enter()
	await loot_and_save()

func gear():
	var loadout=g.burden
	var full=loadout.update(g)
	t.check(full>27. and full<28. and loadout.caption()=="重装","patrol kit weight %.2f kg"%full)
	g.street.stow()
	t.check(g.active=="" and is_equal_approx(full,loadout.update(g)),"hands never double count a gun")
	g.loads.flask=false
	t.check(is_equal_approx(full-loadout.update(g),1.),"drinking removes only the contents")
	g.kit.wet.shirt=100.
	t.check(loadout.update(g)>full-1.,"soaked shirt weighs more")
	g.kit.wet.shirt=0.;g.loads.flask=true
	g.guns.ammo[0].rounds-=1
	t.check(is_equal_approx(full-loadout.update(g),.012),"round spent decreases carried mass")
	g.guns.ammo[0].rounds+=1
	g.toggle_bag()
	t.check(g.ui.pack_readout.text.contains("27.") and g.ui.pack_timing.text.contains("17."),"pack displays actual mass and sprint estimate")
	g.toggle_bag()
	var top_speed=g.play.pace(true,true,DT)
	var frames=1
	while g.energy>.0001 and frames<1500:
		g.play.pace(true,true,DT)
		frames+=1
	t.check(absf(frames*DT-loadout.budget())<DT+.001 and top_speed<4.61 and top_speed>4.55,"heavy sprint matches displayed duration %.2f s"%(frames*DT))
	g.play.pace(false,false,1.)
	t.check(g.energy>5. and g.energy<7.,"heavy load slows recovery")
	var breath=g.breath
	breath.tick(1.,100.,true,1.,false)
	t.check(breath.level==0. and breath.player.stream.get_length()>1.5,"fresh start silent, breath cycle ready")
	breath.tick(1.,10.,true,1.,false)
	var peak=breath.level
	breath.tick(.5,20.,false,1.,false)
	t.check(peak>.8 and breath.level>0. and breath.level<peak,"exertion rises then fades")
	breath.tick(.1,15.,true,1.,true)
	t.check(is_zero_approx(breath.level) and not breath.player.playing,"paused exertion muted")
	g.energy=100.;g.run=false;g.play.exhausted=false
	g.street.select("sling1");g.guns.stop()

func march(seconds,dir):
	var air=0
	var metal=false
	for frame in int(seconds/DT):
		g.travel(DT,dir,false,false)
		if not g.pawn.is_on_floor():air+=1
		metal=metal or g.foot_step.on_stairs
	return air==0 and metal

func climb_and_enter():
	var office=g.zone.loft
	t.check(office.old_stairwell==8,"obsolete stairwell removed from the shop aisle")
	t.check(office.apertures==6,"shop upper door and both windows cut from original facade")
	await t.floor_start(Vector3(-1.,.01,10.48))
	var safe=march(2.23,Vector2.UP)
	var p=g.pawn.position
	t.check(safe and absf(p.y-2.58)<.03 and p.z<5.35,"real stairs to shop landing "+str(p))
	g.camera_tick(.2)
	t.check(g.focused()=="loft" and g.guns.clearance.blocked,"closed office door takes priority over weapon inspection at "+str(p))
	t.press_key(KEY_F);g.timeline(.96);g.street.tick_doors(1.)
	await t.wait_frames(2)
	t.check(office.opened and office.door.rotation.y>1.52,"interact opens hinged shop office door")
	for i in 56:g.travel(DT,Vector2.UP,false,false)
	p=g.pawn.position
	t.check(p.z<3.4 and absf(p.y-2.58)<.04 and g.inside(),"enter upstairs office without teleport "+str(p))
	g.pawn.position=Vector3(-1.,2.58,3.89)
	office.opened=false;g.street.tick_doors(1.)
	t.check(office.door.rotation.y>.4,"moving office door stops before hitting survivor")
	g.pawn.position=Vector3(-1.,2.58,1.62)
	g.street.tick_doors(1.)
	t.check(absf(office.door.rotation.y)<.001,"door closes after stepping aside")
	office.opened=true;g.street.tick_doors(1.)
	await t.wait_frames(2)
	await t.floor_start(Vector3(-1.,2.59,2.98),PI)
	safe=march(2.79,Vector2.UP)
	t.check(safe and g.pawn.position.z>9. and g.pawn.position.y<.02,"descend shop stairway "+str(g.pawn.position))

func loot_and_save():
	var loft=g.zone.loft
	g.first=true;g.active="";g.refresh()
	for id in loft.LOOT:
		var pos={"meds_loft":Vector3(1.22,2.583,2.1),"can_loft":Vector3(-.2,2.583,-2.11),"log_loft0":Vector3(2.6,2.583,-1.37),"log_loft1":Vector3(2.6,2.583,-1.37)}[id]
		g.pawn.position=pos
		var aim=g.eye().direction_to(g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
		t.head(pos,atan2(-aim.x,-aim.z),asin(aim.y))
		await t.wait_frames(2)
		var focus=g.focused()
		t.press_key(KEY_F)
		g.timeline(1.2)
		t.check(focus==id and g.owns(id) and not g.drops[id].visible,"pick up office supply "+id+" targeting "+focus)
	g.hp=70
	g.use("meds_loft");g.timeline(1.8)
	t.check(g.hp==82 and not g.owns("meds_loft"),"upstairs medicine heals exactly once")
	g.field_test=false
	t.press_key(KEY_F5)
	var file=g.path_save()
	var fresh=JSON.parse_string(FileAccess.get_file_as_string(file))
	loft.opened=false;g.slots.can_loft="world";t.press_key(KEY_F9)
	t.check(loft.opened and g.owns("can_loft") and g.slots.meds_loft=="used","F5 and F9 retain door and looted room")
	var invalid=fresh.duplicate(true)
	invalid.street.loft=[true,8.]
	t.check(not g.street.valid(invalid),"reject impossible office hinge angle")
	fresh.street.erase("loft")
	for id in loft.LOOT:
		fresh.items.erase(id);fresh.opened.erase(id);fresh.scene.drops.erase(id)
	fresh.p=[2.045,.04,9.19]
	var lip=fresh.duplicate(true)
	lip.p=[-1.,.005,8.24]
	t.check(g.street.valid(lip) and lip.p[2]>9.05,"old stair footprint gives the player a clear starting position")
	var present=fresh.duplicate(true)
	present.street.loft=[false,0.]
	present.p=[-1.,.7,8.02]
	loft.adapt_save(present)
	t.check(is_equal_approx(present.p[2],8.02),"current stair saves stay in place")
	t.write_fixture(fresh)
	var before=FileAccess.get_file_as_bytes(file)
	g.restore()
	t.check(g.slots.can_loft=="world" and not loft.opened and not g.opened.can_loft and g.drops.meds_loft.visible and g.pawn.position.is_equal_approx(g.START),"P3E compatible inventory with loft contents")
	t.check(before==FileAccess.get_file_as_bytes(file),"P3E load is read-only")
