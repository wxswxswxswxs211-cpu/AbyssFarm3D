extends "res://verify_tide.gd"
const HISTORY="user://white_break_qa.json"
var blast
var watch=Vector3(.0,1.86,303.)
var aim=Vector3(18.,42.,-30.)

func inspect_file():
	t.check(g.store_game(HISTORY)==true,"incident save")
	return JSON.parse_string(FileAccess.get_file_as_string(HISTORY))

func before():
	await relocate(O+Vector3(.0,-2.1,615.))
	sky(13.23)
	t.check(plant.root and blast.age==-1. and not blast.cloud,"visible plant before event radius")
	var d=inspect_file()
	t.check(d.unit_three=={"age":-1.,"heard":false} and g.street.valid(d),"pre-incident record")
	for broken in [null,7,{},[1,false],{"age":false,"heard":false},{"age":.11,"heard":1},{"age":-2.,"heard":false},{"age":-.01,"heard":false},{"age":-1.,"heard":true},{"age":8.,"heard":false},{"age":15.,"heard":true},{"age":NAN,"heard":true}]:
		var bad=d.duplicate(true);bad.unit_three=broken
		t.check(not g.street.valid(bad),"reject "+str(broken))
	d.erase("unit_three")
	t.check(g.street.valid(d),"earlier save accepted")
	blast.restore(g,d,plant)
	t.check(blast.age==-1. and not blast.heard,"early save in outer area")
	await shot("undisturbed",watch,aim)

func burst():
	await relocate(O+Vector3(.0,-.638,303.))
	var hp=g.hp
	var noises=e.noise.count
	g.region.tick(g,.103)
	t.check(blast.cloud!=null and not blast.heard and blast.age>0.,"light first")
	if not blast.cloud:return
	t.check(blast.paths.size()==34 and blast.chips.multimesh.instance_count==34 and blast.cloud.mesh.get_faces().size()==1116,"single cloud and physical debris batch")
	await shot("flash",watch,aim)
	var cold=inspect_file()
	var early=blast.age
	g.restore(HISTORY)
	t.check(absf(early-blast.age)<.0001 and not blast.heard and blast.cloud!=null,"restore before arrival")
	t.check(g.zone.env.fog_depth_end>440.,"restore the coastal view immediately")
	var distance=g.pawn.position.distance_to(blast.cloud.global_position)
	var delay=distance/332.
	blast.tick(g,plant,delay-blast.age-.043)
	t.check(not blast.heard and not blast.report.playing,"pressure still in flight")
	await shot("fracture",watch,aim)
	blast.tick(g,plant,.047)
	t.check(blast.heard and blast.arrivals==1 and blast.report.playing and blast.report.stream.get_length()>8.95 and not blast.report.stream.loop,"single delayed collapse")
	t.check(e.noise.count==noises+1 and e.noise.latest=="rupture" and e.noise.centre.distance_to(blast.cloud.global_position)<.01,"one hearing event at reactor")
	t.check(g.region.fauna.calls.hush>5.,"local birds flush on arrival")
	t.check(g.hp==hp and blast.report.bus=="NorthAir","no remote damage and ambience settings")
	print("RANGE ",distance," ACTUAL ",blast.age," DELAY ",delay)
	blast.pause(true)
	t.check(blast.report.stream_paused or (blast.pending and not blast.report.playing),"pause before mix")
	await t.wait_frames(3)
	blast.pause(true)
	t.check(blast.pending and not blast.report.playing,"remain silent across mixer updates")
	blast.tick(g,plant,.21)
	await t.wait_frames(3)
	t.check(blast.report.has_stream_playback() and not blast.report.stream_paused,"resume by region tick")
	blast.pause(true)
	t.check(blast.report.stream_paused,"pause active stream")
	blast.pause(false)
	await shot("jets",Vector3(-176.,16.,179.),Vector3(24.,44.,-36.))
	blast.tick(g,plant,.91)
	await shot("cloud",watch,aim)
	await shot("yard_cloud",Vector3(-101.,9.1,151.),Vector3(52.,37.,-12.))
	var warm=inspect_file()
	g.restore(HISTORY)
	t.check(blast.heard and is_equal_approx(blast.age,warm.unit_three.age) and not blast.report.playing,"mid-event load preserves plume without retrigger")
	blast.tick(g,plant,2.1)
	await shot("loft",Vector3(-257.,42.,266.),Vector3(18.,58.,-22.))
	blast.tick(g,plant,4.45)
	await shot("disperse",watch,aim)
	t.check(not blast.chips.visible and not blast.lamp.visible and blast.arrivals==1,"debris lands before the cloud dissipates")
	var old=weakref(blast.cloud)
	blast.tick(g,plant,6.2)
	t.check(not old.get_ref() and not blast.report and not blast.paths and blast.age==blast.SPAN,"release transient geometry and sound")
	await shot("embers",watch,aim)
	var settled=inspect_file()
	await relocate(g.START)
	t.check(not plant.root and blast.heard,"unload retains incident")
	g.restore(HISTORY)
	g.region.tick(g,.24)
	t.check(plant.root and not blast.cloud and blast.heard and blast.fires==1 and blast.arrivals==1,"revisit cannot replay")
	settled.erase("unit_three")
	await relocate(O+Vector3(47.,.05,29.))
	blast.restore(g,settled,plant)
	t.check(blast.heard and blast.age==blast.SPAN,"earlier save near base has already survived initial pressure")

func examine():
	blast=plant.incident
	await before()
	await burst()
