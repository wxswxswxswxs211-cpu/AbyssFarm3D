extends "res://verify_field_route.gd"
const Rail=preload("res://rail_plan.gd")
const H=Vector3(-4180.,16.,3830.)
const Q=Vector3(4350.,-15.8,1664.)
const FILE="user://line-check.json"
var ops

func advance(duration):
	for j in roundi(30.*duration):ops.tick(g,1./30.)

func stage(i,s,dir=1,v=12.):
	var r=ops.cars[i]
	r.dir=dir;r.s=s;r.v=v;r.rest=.0;r.last_block=.0;r.paused=false
	r.index=1 if (ops.stops[i][1]-s)*dir>=0. else (0 if dir<0 else 2)
	t.check(ops.valid({"relief_runs":ops.record()}),"valid departure "+str(s))
	ops.stream(g)

func views():
	if not photos:return
	for i in 170:
		g.region.tick(g,1./60.)
		if not g.region.queue:break
		await process_frame

func stopping():
	await warp(H+Vector3(-11.68,.01,-6.48))
	await views()
	var c=ops.cars[0]
	var s=ops.stops[0][1]
	stage(0,s-68.,1,11.2)
	var cab=c.cab
	t.check(cab!=null and not ops.cars[1].cab and cab.tires.size()==4,"one local car")
	var old=cab.tires[0].rotation.x
	advance(3.68)
	t.check(not is_equal_approx(cab.tires[0].rotation.x,old) and cab.run.playing,"running wheels and engine")
	t.check(cab.joint.playing and not cab.bell.playing,"joints on open stretch")
	await show_at("approach",H+Vector3(6.272,1.873,2.67),cab.p.position+U*1.61,24.)
	advance(6.)
	t.check(absf(c.s-s)<.001 and c.v==.0 and c.rest>7.,"station stop "+str(c.s-s))
	t.check(cab.fronts[0][0].visible and not cab.fronts[1][0].visible and cab.body.global_position.distance_to(cab.p.position)<.004,"active face")
	var target=H+Vector3(.0,1.33,.0)
	var origin=target+Vector3.RIGHT*11.21
	var hit=g.cast(origin,target)
	t.check(hit and hit.collider==cab.body and absf(hit.position.x-(cab.p.position.x+3.578))<.026,"same frame nose")
	await physics_frame
	hit=g.cast(origin,target)
	t.check(hit and hit.collider==cab.body,"physical nose")
	await show_at("east",H+Vector3(10.821,1.882,2.462),H+Vector3(.912,1.775,0.),48.)
	await show_at("west",H+Vector3(-7.151,1.953,-6.12),H+Vector3(1.934,1.726,.7),53.)
	await show_at("crew",H+Vector3(7.924,2.191,-2.19),H+Vector3(3.238,2.011,.147),38.)
	await calendar(25,931)
	await show_at("cold",H+Vector3(13.025,1.792,-6.19),H+Vector3(.204,1.822,2.585),44.)
	await calendar(25,1124)
	await show_at("night",H+Vector3(13.148,2.111,3.89),H+Vector3(1.302,1.791,1.93),36.)
	var old_time=c.rest
	g.play.atlas=true;advance(.5);g.play.atlas=false
	t.check(c.rest==old_time and not cab.run.playing and not cab.joint.playing,"silent atlas")
	g.frozen=true;advance(.5);g.frozen=false
	t.check(c.rest==old_time and not cab.run.playing,"silent pause")
	g.inspection=true;advance(.5);g.inspection=false
	t.check(c.rest==old_time and not cab.run.playing,"silent inventory")
	advance(old_time+4.)
	t.check(cab.run.playing and c.v>2. and c.s>s+6.,"resumes")
	await calendar(9,771);air.set_weather(g,0,true)
	g.pawn.position=H+Vector3(34.,.04,.0)
	advance(8.)
	t.check(c.paused and c.v==.0 and absf(cab.p.position.x-g.pawn.position.x-(-4.774))<.52,"track occupied "+str(g.pawn.position-cab.p.position))
	t.check(g.store_game(FILE),"save approaching a person")
	var data=FileAccess.get_file_as_string(FILE)
	var save=JSON.parse_string(data)
	var last=c.s
	var d=save.duplicate(true);d.erase("relief_runs")
	t.check(ops.valid(d),"legacy file accepted")
	for fields in [[0,-22.],[0,999999.],[1,-1.],[1,88.],[2,0.],[2,2.],[3,3.],[3,.8],[4,22.],[4,2.],[0,NAN],[1,"9"]]:
		var invalid=save.duplicate(true)
		invalid.relief_runs[0][fields[0]]=fields[1]
		t.check(not ops.valid(invalid),"invalid "+str(fields))
	g.pawn.position+=Vector3.BACK*6.
	advance(8.)
	t.check(c.s>last+20.,"track clears")
	await warp(Q+Vector3(4.,.18,-6.))
	t.check(not c.cab and ops.cars[1].cab!=null and not is_instance_valid(cab.p),"west unloaded")
	g.restore(FILE);await t.wait_frames(2)
	c=ops.cars[0]
	t.check(c.cab!=null and absf(c.s-last)<.002 and FileAccess.get_file_as_string(FILE)==data,"restore while blocked")
	advance(2.)
	t.check(c.paused and absf(c.s-last)<.008,"no creep after load")
	var prior=ops.stops[0][1]-91.
	g.pawn.position=Rail.at(prior)
	ops.restore(d,g);ops.stream(g)
	t.check(absf(ops.cars[0].s-prior)>=54. and g.pawn.position==Rail.at(prior),"no spawning over a legacy player")
	t.check(ops.cars[0].v>5. and ops.cars[1].v>5. and not d.has("relief_runs"),"old save uses fresh timetables")

func port():
	await warp(Q+Vector3(3.319,.183,-3.1))
	await views()
	if g.field_test and g.coast_test and not g.port_test:ops.preview(g,33)
	var s=ops.stops[1][1];var c=ops.cars[1]
	var before=c.s
	ops.preview(g,33)
	t.check(before==c.s,"normal game does not move the service to the viewer")
	stage(1,s+52.,-1,9.5)
	advance(10.)
	t.check(absf(c.s-s)<.002 and c.rest>6. and c.cab.fronts[1][0].visible,"southbound stop")
	t.check(c.cab.p.position.distance_to(Q+Vector3(.0,.0,-8.63))<.035,"centred on main")
	t.check(g.region.railway.terminal.coach.p!=null and g.region.railway.terminal.coach.p.to_global(g.region.railway.terminal.coach.O).distance_to(c.cab.p.position)>9.,"open coach stays on siding")
	await show_at("quay",Q+Vector3(-5.629,2.152,5.114),Q+Vector3(-3.,1.875,-7.153),49.)
	await show_at("platform",Q+Vector3(5.21,1.732,-15.918),Q+Vector3(-.68,1.735,-7.894),52.)
	await calendar(16,1077)
	advance(.75)
	await show_at("lamps",Q+Vector3(5.452,1.783,-.37),Q+Vector3(.114,1.63,-8.785),59.)
	await calendar(9,822);air.set_weather(g,0,true)

func crossings():
	var m=g.motor
	for id in Rail.crossing.size():
		var rec=Rail.crossing[id]
		var along=Vector3(rec[4].x,.0,rec[4].y)
		var a=Vector3(rec[1].x,rec[2],rec[1].y)
		var i=1 if rec[0]>12300. else 0
		var dir=-1 if id%2==0 and id<8 else 1
		var c=ops.cars[i]
		m.position=a;m.heading=atan2(-along.x,-along.z)
		m.slope=Vector2.ZERO;m.speed=.0
		await warp(a+along*17.-along.cross(U)*2.)
		m.stream(g);m.sync_body()
		if id==3:await views()
		stage(i,rec[0]-dir*76.,dir,13.)
		advance(.9)
		var cab=c.cab
		t.check(c.alarm==id and cab.bell.playing,"bell at road "+str(id))
		var pair=ops.signals[id]
		t.check(pair.size()==4 and pair[0].visible!=pair[1].visible and pair[0].visible==pair[2].visible,"alternating signal "+str(id))
		var left=pair[0].visible
		advance(.366)
		t.check(left!=pair[0].visible,"pulse "+str(id))
		advance(7.)
		var gap=(rec[0]-c.s)*dir
		t.check(gap>5.3 and gap<8.34 and c.paused and c.v==.0,"stop before wagon "+str(id)+" "+str(gap))
		if id in [0,3,5,7]:
			await show_at("road"+str(id),a+along*18.+U*1.733+along.cross(U)*2.,a.lerp(cab.p.position,.496)+U*1.541,49.)
		if id==3:
			await show_at("signal",a+along*15.+U*1.823+along.cross(U)*4.219,a+U*1.426,46.)
			await show_at("aerial",a+along*13.+U*17.-along.cross(U)*9.58,a+U*.345,54.)
		m.position=a+along*30.;m.sync_body()
		advance(8.62)
		t.check((c.s-rec[0])*dir>10. and c.v>5. and not cab.bell.playing,"clears road "+str(id))
	await warp(Vector3(-100.,95.,-4190.))
	t.check(not ops.cars[0].cab and not ops.cars[1].cab and ops.signals.is_empty(),"no distant actors or lights")

func guided_walk():
	g.field_test=true;g.coast_test=true
	g.region.stop=-1
	g.region.rural_tour(g)
	var c=ops.cars[0];var s=ops.stops[0][1]
	t.check(g.region.stop==32 and absf(s-c.s-64.)<.01,"tour 09 reaches farm train")
	advance(10.)
	t.check(c.v==.0 and c.rest>1.,"tour train stops")
	g.region.stop=31
	g.region.rural_tour(g)
	t.check(g.region.stop==33 and absf(ops.stops[1][1]-ops.cars[1].s-99.)<.01,"guided approach at terminal")
	advance(14.)
	t.check(ops.cars[1].rest>1. and ops.cars[1].v==.0,"pass through the ticket hall to meet it")
	g.field_test=false;g.coast_test=false
	await warp(Vector3(-100.,95.,-4190.))

func roundtrip():
	for i in 2:
		var c=ops.cars[i]
		stage(i,ops.stops[i][0]+29.,-1,6.)
		var previous=c.s
		var turns=0;var current=c.dir
		var worst=.0;var pauses=0
		for j in 21000:
			ops.step(g,c,i,.075)
			if c.dir!=current:turns+=1;current=c.dir
			worst=maxf(worst,absf(c.s-previous));previous=c.s
			if c.rest>12.424 and c.index!=1:pauses+=1
			if j%310==0:t.check(ops.valid({"relief_runs":ops.record()}),"leg "+str(i)+" "+str(j))
		t.check(turns>=2 and pauses>=1 and worst<1.101,"timetable "+str([i,turns,pauses,worst]))

func run():
	await start("watch","workcar")
	g.running_tests=true
	ops=g.region.railway.patrol
	await calendar(9,831);air.set_weather(g,0,true)
	await stopping()
	await port()
	await crossings()
	await guided_walk()
	roundtrip()
	end()
