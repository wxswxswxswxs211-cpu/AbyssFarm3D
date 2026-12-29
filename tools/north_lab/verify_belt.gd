extends "res://verify_airfield.gd"
const Halt=preload("res://wayside_halt.gd")
const Rail=preload("res://rail_plan.gd")
const Land=preload("res://coast_plan.gd")
const A=Halt.A

func settle_view():
	for i in 196:
		g.region.tick(g,1./60.)
		if not g.region.queue:break
		await process_frame

func album_walk():
	if not photos:return
	await settle_view()
	await show_at("halt",A+Vector3(-11.68,1.753,-6.48),A+Vector3(0.,1.583,4.37),45.)
	await show_at("track",A+Vector3(22.627,1.65,-1.713),A+Vector3(.0,2.268,2.443),34.)
	await show_at("sign",A+Vector3(12.15,1.72,2.84),A+Vector3(19.284,2.13,6.51),43.)
	await show_at("inside",A+Vector3(-2.483,1.794,4.361),A+Vector3(2.19,1.688,6.372),65.)
	await show_at("summer",A+Vector3(6.727,1.81,8.03),A+Vector3(-.131,2.076,34.),51.)
	await show_at("lane",A+Vector3(61.,1.655,57.),A+Vector3(60.,2.48,138.),31.)
	await show_at("sweep",A+Vector3(38.,26.,-59.),A+Vector3(16.,4.69,28.),44.)
	await calendar(16,955)
	await show_at("october",A+Vector3(-7.385,1.847,1.543),A+Vector3(24.566,2.911,.315),48.)
	await calendar(25,820)
	await show_at("cold",A+Vector3(-6.68,1.81,-9.48),A+Vector3(0.,1.583,4.37),53.)
	await calendar(25,1106)
	await show_at("snow",A+Vector3(-14.441,1.776,-5.322),A+Vector3(1.208,1.981,5.192),51.)
	await show_at("night",A+Vector3(8.496,1.834,2.861),A+Vector3(.133,1.842,5.467),51.)
	await calendar(10,812);air.set_weather(g,0,true)

func geometry():
	t.check(Rail.path[0].distance_to(Rail.path[-1])<.001 and Rail.path.size()==Rail.chain.size(),"closed belt")
	t.check(Rail.distance>24000. and Rail.distance<25000. and Rail.crossing.size()==9,"length and intersections")
	t.check(Rail.grade_max<.035,"track slope "+str(Rail.grade_max))
	var h=.0;var worst=.0;var bad=0;var flooded=0
	for i in ceili(Rail.distance):
		var v=Rail.at(i)
		var xz=Rail.mark(v)
		var here=Land.height(v.x,v.z)
		worst=maxf(worst,absf(here-h));h=here
		var k=Rail.locate(xz)
		if k.x>.014 or absf(Rail.delta(k.z,i))>.014 or not Land.clear_land(v.x,v.z):bad+=1
		if h<=Land.waterline(v.x,v.z):flooded+=1
	t.check(worst<.05 and flooded==0,"dry route, metre grade "+str(worst))
	t.check(bad==0,"valid corridor every metre "+str(bad))
	var chart=g.ui.atlas.coast
	chart.prepare()
	t.check(chart.track.size()==Rail.path.size() and chart.stops.size()==Land.SITES.size() and chart.bars.size()>200,"printed railway and halt")
	for row in Rail.crossing:
		var p=row[1]
		t.check(absf(Land.height(p.x,p.y)-row[2])<.012,"flat crossing "+str(p))

func seat_tests():
	for i in Halt.SEATS.size():
		var a=Halt.SEATS[i]
		t.head(a+Vector3(.0,-.445,-1.097),PI,-.792)
		t.check(g.rest_seat.target(g) and g.rest_seat.point.distance_to(a)<.043,"usable seat "+str(i))
		g.rest_seat.enter(g)
		t.check(g.rest_seat.sitting and g.rest_seat.at_halt and g.region.covered(g.pawn.position),"sit under canopy "+str(i))
		g.energy=32.;g.rest_seat.tick(g,.58)
		t.check(g.energy>32.,"restore energy "+str(i))
		g.rest_seat.leave(g)

func walk_halt():
	await physics_frame
	arrive(A+Vector3(.0,.023,-6.411))
	walk_to(A+Vector3(.0,.057,1.096),"between masts")
	walk_to(A+Vector3(.0,.133,5.311),"low platform",.145)
	t.check(g.region.covered(g.pawn.position),"under roof")
	walk_to(A+Vector3(.0,.049,16.995),"orchard gate",.145)
	t.check(not g.region.covered(g.pawn.position),"outside")
	walk_to(A+Vector3(14.,.038,27.),"curve")
	walk_to(A+Vector3(51.71,.038,48.),"lane")
	walk_to(A+Vector3(60.,.038,58.37),"turn")
	walk_to(A+Vector3(60.,.038,148.),"valley")
	t.check(g.region.valley.p!=null and g.region.railway.halt.p!=null,"farm and railway meet")

	walk_to(A+Vector3(60.,.038,58.37),"turn back from mill")
	walk_to(A+Vector3(51.71,.038,48.),"back from the gate")
	walk_to(A+Vector3(14.,.038,27.),"return to halt")
	walk_to(A+Vector3(.0,.037,18.21),"curved entry")
	walk_to(A+Vector3(.0,.133,5.454),"dry platform",.151)
	t.check(g.region.covered(g.pawn.position),"shelter refreshed on return")
	t.check(not g.region.covered(A+U*4.2+Z*5.),"canopy is not an infinite column")

func crossings():
	var m=g.motor
	for i in Rail.crossing.size():
		var record=Rail.crossing[i];var center=record[1]
		var dir=Vector3(record[4].x,.0,record[4].y)
		if i==Rail.crossing.size()-1:dir=-dir
		var at=Vector3(center.x,record[2],center.y)-dir*14.
		at.y=Land.height(at.x,at.z)+.026
		m.release(g)
		m.position=at;m.heading=atan2(-dir.x,-dir.z)
		m.opened.fill(false);m.angles.fill(.0);m.parts.fill(true)
		m.slope=Vector2.ZERO;m.steer=0.;m.distance=800.;m.fuel=9.
		m.water.restore(m,{})
		await warp(at)
		t.check(g.region.railway.strips.size()<=18 and g.region.railway.strips.size()>=8,"bounded stream "+str(i))
		if photos and i in [0,2,6,8]:
			await settle_view()
			await show_at("cross"+str(i),at+U*1.76+dir.cross(U)*1.36,at+dir*14.+U*1.651,53.)
			await show_at("road"+str(i),at+U*12.19+dir.cross(U)*18.32,at+dir*17.,51.)
		await physics_frame
		m.stream(g);m.sync_body();m.sit(g,0);m.tick(1.);m.speed=7.
		for tick in 228:
			m.drive(g,1./60.,Vector2.UP,false);m.tick(1./60.)
			if (m.position-at).dot(dir)>27.:break
		var advanced=(m.position-at).dot(dir)
		t.check(advanced>26. and m.speed>2. and absf((m.position-at).dot(dir.cross(U)))<.6,"cross by car "+str(i)+" travelled "+str(advanced)+" heading "+str(m.heading))
		m.release(g)

func run():
	await start("belt","line")
	g.running_tests=true
	await calendar(11,820);air.set_weather(g,0,true)
	await warp(A+Vector3(.0,.018,-5.9))
	var system=g.region.railway
	t.check(is_instance_valid(system.halt.p),"streamed")
	geometry()
	zoo.find_posts(g,g.pawn.position)
	t.check(zoo.poles.size()>2,"rooks can perch over tracks")
	await album_walk()
	var before=system.halt.hands[1].rotation.z
	await calendar(11,863)
	t.check(absf(before-system.halt.hands[1].rotation.z)>.11,"clock follows sun")
	g.pawn.show();g.cam.fov=74.
	await walk_halt()
	seat_tests()
	await crossings()
	await warp(Vector3(-4160.,92.,-3890.))
	t.check(not system.halt.p and system.strips.size()==0 and system.perches.size()==0,"unloaded")
	await warp(A+Vector3(2.,.14,3.))
	t.check(system.halt.p!=null and system.perches.size()>8,"restored")
	end()
