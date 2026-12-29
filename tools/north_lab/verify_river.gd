extends "res://verify_field_route.gd"
const P=preload("res://coast_plan.gd")
const B=P.FLOW
const W=preload("res://motor_water.gd")
var water
var world
func point(x,z):
	return Vector3(x,world.ground_at(x,z)+.035,z)

func ready_at(p,d=11,time=684.,sky=0):
	await warp(point(p.x,p.y))
	g.pawn.position=point(p.x,p.y)
	g.cam.position=g.pawn.position+U*1.65
	air.set_weather(g,sky,true)
	await calendar(d,time)
	for i in (81 if photos else 8):
		world.tick(g,.041)
		air.tick(g,.027)
		if photos:await process_frame
	g.zone.paint_sky()
	world.weather(g)
	world.tick(g,1./60.)
	print("HORIZON ",g.zone.env.fog_depth_end," computed ",air.fog," shade ",air.daylight)
	await t.wait_frames(2)

func land():
	var last=1000.
	var falling=0
	var bad_edges=0
	var crossing=0
	var much=0
	for i in range(int(B.SOURCE),int(B.MOUTH)+1):
		var z=float(i)
		var x=B.center(z)
		var w=P.waterline(x,z)
		if w>last+.005:falling+=1
		last=w
		for line in P.roads():
			for j in range(1,line.size()):
				var pos=Vector2(x,z)
				if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,line[j-1],line[j]))<B.halfwidth(z)+119.:
					crossing+=1
		if B.margin(x,z)<-5. and absf(z-B.LIP)>11. and P.height(x,z)>w-.3:much+=1
		for side in [-1.,1.]:
			var edge=x+(B.halfwidth(z)+14.)*side
			if P.height(edge,z)<w:bad_edges+=1
	t.check(not falling,"downhill entire course "+str(falling))
	t.check(not crossing,"no road intersection "+str(crossing))
	t.check(not much,"continuous bed "+str(much))
	t.check(not bad_edges,"banks enclose river "+str(bad_edges))
	t.check(B.water(B.AXIS,B.LIP)-B.water(B.AXIS,B.TOE)==100.,"plunge from 274 m to 174 m")
	t.check(P.waterline(.0,.0)==B.NONE and P.waterline(7515.,.0)==P.SEA,"separate ocean and basin")

func show_falls():
	await ready_at(B.VIEW)
	var root=water.ROOT
	t.check(water.root!=null and water.faces>=2800 and water.curtain.mesh and water.spray.mesh,"articulated spill")
	t.check(water.river.size()>=8 and water.surface_tris>12000 and not world.ocean.visible,"streamed inland surfaces")
	t.check(water.down.playing and water.down.stream.loop and not water.down.bus.is_empty(),"roar near face")
	print("OUTLOOK ",g.pawn.position," river ",water.river.size()," faces ",water.surface_tris)
	var target=root+Vector3(0.,41.,12.)
	t.check(not g.cast(g.pawn.position+U*1.65,target),"plunge view not behind a rock")
	await show_at("bank",g.pawn.position+U*1.65,target,72.)
	await show_at("pool",root+Vector3(2.,2.8,113.),target,62.)
	await show_at("wide",root+Vector3(9.,31.,107.),target+U*2.,58.)
	await show_at("over",root+Vector3(67.,129.,172.),root+Vector3(-12.,31.,0.),62.)
	await show_at("rock",root+Vector3(-34.,15.,72.),root+Vector3(0.,19.,20.),54.)
	var prior=water.seconds
	for k in 10:water.tick(g,.057)
	t.check(water.seconds>prior+.54,"flow advances")
	await show_at("wide2",root+Vector3(9.,31.,107.),target+U*2.,58.)
	await ready_at(B.VIEW,24,945.,1)
	await show_at("frost",root+Vector3(9.,31.,107.),target+U*2.,58.)
	await ready_at(Vector2(-2928.,-4100.),9,655.,1)
	await show_at("crest",root+Vector3(6.3,102.,-14.),root+Vector3(9.,79.,68.),62.)
	await show_at("tarn",root+Vector3(-4.,147.,13.),root+Vector3(-34.,114.,-241.),57.)

func course():
	for z in [-3730.,-3570.,-3410.,-3080.,-2900.]:
		var x=B.center(z)
		var y=B.level(z)
		await ready_at(Vector2(x+B.halfwidth(z)+8.,z),16,796.)
		print("REACH ",z," x ",x," y ",y," bank ",g.pawn.position)
		t.check(absf(y-P.waterline(x,z))<.01 and water.brook.playing,"close water "+str(z))
		var target=Vector3(B.center(z-99.),B.level(z-99.)+14.,z-99.)
		await show_at("bend"+str(int(-z)),g.pawn.position+U*1.63,target,68.)
		await show_at("air"+str(int(-z)),Vector3(x-12.,y+66.,z+26.),target,68.)
		t.check(world.ground_at(x,z)<y-1.17 and P.clear_land(x,z),"treeless deep channel "+str(z))
		g.pawn.position=Vector3(x,y-1.09,z);g.pawn.velocity=Vector3.ZERO
		t.check(g.Sea.swimming(g),"swim "+str(z))
		var old=g.pawn.position
		for i in 42:g.Sea.transit(g,1./60.,Vector2.ZERO)
		t.check(absf(g.Sea.depth(g)-1.09*g.identity.factor())<.088,"floating at local line "+str(z))
		t.check(g.pawn.position.z>old.z,"drifts downstream "+str(z))
		g.cam.position=g.pawn.position
		g.Sea.camera(g)
		t.check(g.cam.position.y>y+.13 and not g.hand_view.visible,"surface camera "+str(z))
		if z> -3330.:
			t.check(not water.down.playing,"no continuous far fall sound "+str(z))

func swim_across():
	var z=-2900.
	var x=B.center(z)
	var width=B.halfwidth(z)
	var east=point(x+width+6.,z)
	await warp(east)
	var waded=false
	var stroked=false
	var emerged=false
	g.energy=100.
	g.yaw=0.;g.pitch=0.;g.pawn.velocity=Vector3.ZERO
	for step in 5360:
		var dt=1./60.
		g.travel(dt,Vector2.LEFT,false,false)
		g.Sea.wet(g,dt)
		if step%90==0:world.tick(g,dt)
		var deep=g.Sea.depth(g)
		if not stroked and deep>.17 and deep<.68:waded=true
		if g.Sea.swimming(g):stroked=true
		if stroked and deep<=.0 and g.pawn.position.x<x-width+1.:
			emerged=true;break
	print("TRAVERSE ",east," to ",g.pawn.position," margin=",B.margin(g.pawn.position.x,g.pawn.position.z))
	t.check(waded,"east gravel to shallows on foot")
	t.check(stroked,"walking transitions to swimming")
	t.check(emerged,"reach opposite dry bank without teleport")
	t.check(g.kit.temperature<36.9,"contact chills in fresh water")

func revisit():
	var filename="user://new_reach.json"
	var z=-3912.
	var x=B.center(z)
	var here=Vector3(x,B.level(z)-1.09*g.identity.factor(),z)
	await warp(here)
	g.pawn.velocity=Vector3.ZERO
	t.check(g.store_game(filename)==true,"save current water")
	var d=JSON.parse_string(FileAccess.get_file_as_string(filename))
	g.pawn.position=g.START
	g.restore(filename)
	t.check(g.pawn.position.distance_to(here)<.03 and g.Sea.swimming(g),"current save at exact swimming spot")
	d.river_valley="unrecognised"
	var broken=FileAccess.open("user://bad_reach.json",FileAccess.WRITE)
	broken.store_string(JSON.stringify(d));broken.close()
	g.pawn.position=g.START
	g.restore("user://bad_reach.json")
	t.check(g.pawn.position==g.START,"reject false terrain version before moving")
	d.erase("river_valley")
	d.p=[x,254.,z]
	var car=g.motor
	var old="user://old_reach.json"
	for seated in [false,true]:
		if seated:
			d.motor.xyz=[x,254.,z]
			d.motor.yaw=0.
			d.motor.driven=true
			d.motor.metres=15600.
			d.motor.seat=0
			d.active=""
			d.stance=0
			var seat=Vector3(x,254.,z)+car.SEATS[0]
			d.p=[seat.x,seat.y,seat.z]
		var f=FileAccess.open(old,FileAccess.WRITE)
		var bytes=JSON.stringify(d)
		f.store_string(bytes);f.close()
		g.pawn.position=g.START
		g.restore(old)
		await t.wait_frames(2)
		if seated:
			var chair=car.matrix()*car.seating()
			t.check(car.seat==0 and chair.distance_to(g.pawn.position)<.062,"driver restored at seat before the distant coach streams")
		var q=car.position if seated else g.pawn.position
		print("REBASE ",seated," to ",q," ground ",world.ground_at(q.x,q.z))
		t.check(q.distance_to(here)<255. and B.margin(q.x,q.z)>=4. and absf(q.y-world.ground_at(q.x,q.z))<.1,"solid old landing "+str(seated))
		t.check(FileAccess.get_file_as_string(old)==bytes,"unmodified original "+str(seated))
		if seated:
			t.check(car.seat==0 and g.pawn.position.distance_to(car.matrix()*car.SEATS[0])<.04 and car.water.depth<=.0,"driver arrives with vehicle")
			t.check(g.store_game(filename)==true,"can resave driver")
			g.restore(filename)
			t.check(car.position.distance_to(q)<.05 and car.seat==0,"reloaded driver stays put")
	car.release(g)
	car.position=here
	car.slope=Vector2.ZERO
	for i in 52:car.water.tick(g,.1)
	t.check(car.water.failed and W.valid(car.record()),"drowned vehicle valid in elevated lake")
	var dry=car.record()
	dry.xyz=[-500.,76.,-1800.]
	t.check(not W.valid(dry),"dry inland wreck rejected")

func run():
	await start("river","river")
	world=g.region
	water=world.falls
	t.check(not water.root,"no town waterfall")
	land()
	await show_falls()
	await course()
	await swim_across()
	await revisit()
	await warp(g.START)
	t.check(not water.root and not is_instance_valid(water.down) and not is_instance_valid(water.brook),"release at home")
	end()
