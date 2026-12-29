extends "res://verify_airfield.gd"
const R=preload("res://station_house.gd")
const C=preload("res://passenger_car.gd")
const A=R.A
const FILE="user://rail_square.json"
var stop

func views():
	if not photos:return
	for i in 195:
		g.region.tick(g,1./60.)
		if not g.region.queue:break
		await process_frame
	for row in [
		["yard",Vector3(48.213,2.23,-12.536),Vector3(24.,2.526,-.976),44.],
		["hall",Vector3(28.12,1.714,-.41),Vector3(17.,2.357,.52),67.],
		["stalls",Vector3(18.316,1.938,-.249),Vector3(16.843,1.974,-11.747),56.],
		["walk",Vector3(14.12,1.668,-5.514),Vector3(20.52,1.85,4.66),57.],
		["supplies",Vector3(16.16,1.723,-9.17),Vector3(17.272,1.229,-11.682),55.],
		["grille",Vector3(18.114,1.852,7.487),Vector3(17.676,1.821,11.721),56.],
		["platform",Vector3(6.49,1.786,-13.831),Vector3(6.68,2.067,1.),58.],
		["car",Vector3(7.827,1.79,-2.189),Vector3(-9.77,1.866,.0),42.],
		["doors",Vector3(-2.621,1.783,-13.343),Vector3(-9.145,1.851,-7.921),58.],
		["inside",Vector3(-9.575,2.889,-9.21),Vector3(-9.636,2.284,3.),66.],
		["seats",Vector3(-9.314,2.72,-4.106),Vector3(-10.601,2.054,1.407),56.],
		["train",Vector3(-2.68,1.62,34.81),Vector3(-9.24,2.05,20.33),39.],
		["engine",Vector3(-14.986,1.745,30.478),Vector3(-9.615,2.257,24.947),47.],
		["sky",Vector3(69.31,36.,44.),Vector3(10.,1.766,.0),48.],
		["street",Vector3(59.337,2.037,-86.521),Vector3(33.467,3.428,-4.16),32.],
		["town",Vector3(39.713,1.971,-7.364),Vector3(266.,5.437,-155.),39.]
	]:
		await show_at(row[0],A+row[1],A+row[2],row[3])
	await calendar(24,1085)
	await show_at("frost",A+Vector3(47.12,1.86,.447),A+Vector3(24.,2.909,.663),55.)
	await show_at("night",A+Vector3(-3.742,1.783,-20.318),A+Vector3(4.311,2.662,4.96),51.)
	await show_at("lit",A+Vector3(17.368,1.813,1.855),A+Vector3(16.184,1.764,-9.712),60.)
	await show_at("moon",A+Vector3(-9.74,2.82,6.988),A+Vector3(-9.633,2.285,3.17),68.)
	await calendar(10,832);air.set_weather(g,0,true)

func traverse():
	await physics_frame
	arrive(A+Vector3(45.26,.042,-7.174))
	walk_to(A+Vector3(40.,.01,.0),"square",.141)
	walk_to(A+Vector3(27.122,.14,.0),"entrance",.15)
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"portico")
	walk_to(A+Vector3(17.,.15,.0),"concourse",.123)
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"hall")
	walk_to(A+Vector3(17.,.154,-10.453),"buffet")
	walk_to(A+Vector3(17.,.154,10.382),"ticket window")
	walk_to(A+Vector3(17.,.154,.0),"door line")
	walk_to(A+Vector3(6.,.12,.0),"rail shelter")
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"open platform")
	walk_to(A+Vector3(-3.741,.136,.0),"cross track",.15)
	t.check(not g.region.covered(g.pawn.position),"open sky between platforms")
	walk_to(A+Vector3(-3.741,.136,-C.BOARDING),"front stairs")
	walk_to(A+C.O+Vector3(.0,C.DECK+.018,-C.BOARDING),"step into train",.213)
	t.check(g.region.covered(g.pawn.position) and g.life.enclosed(),"shelter on board")
	walk_to(A+C.O+Vector3(.0,C.DECK+.018,C.BOARDING),"through carriage")
	walk_to(A+Vector3(-3.741,.136,C.BOARDING),"down at rear",.213)
	walk_to(A+Vector3(-3.741,.136,.0),"back through crossing")
	walk_to(A+Vector3(30.641,.13,.0),"back past clock",.15)

func seats_test():
	t.check(stop.seats.size()==32,"seat count")
	for i in stop.seats.size():
		var pair=stop.seats[i]
		var d=pair[1]
		var a=pair[0]
		t.head(a+Vector3(.0,-.443,d*.925),.0 if d>0 else PI,-.762)
		var near=g.rest_seat.target(g)
		t.check(near and g.rest_seat.point.distance_to(a)<.045,"target "+str(i)+" at "+str(g.pawn.position-A))
		if near:g.rest_seat.enter(g)
		t.check(g.rest_seat.sitting and g.rest_seat.at_depot and g.region.covered(g.pawn.position),"sit "+str(i))
		if not g.rest_seat.sitting:continue
		g.energy=14.;g.rest_seat.tick(g,.635)
		t.check(g.energy>14. and g.rest_seat.sitting,"regain "+str(i))
		g.rest_seat.leave(g)

	# There are seats on either side of the same leg room. Turning around
	# without moving the feet must select the opposite cushion.
	for row in [20,21,22,26,27,28]:
		var point=stop.seats[row][0]+Vector3(.0,-.443,1.166)
		for sign_ in [-1.,1.]:
			t.head(point,.0 if sign_<0 else PI,-.741)
			var want=stop.seats[row if sign_<0 else row+3][0]
			t.check(g.rest_seat.target(g) and g.rest_seat.point.distance_to(want)<.044,"face pair "+str(row)+" "+str(sign_))

func goods():
	var list=R.STOCK.duplicate()
	list.merge(C.STOCK)
	for key in list:
		var at=list[key][1]
		var ground=g.cast(at+U*.038,at-U*.064)
		t.check(ground and absf(at.y-ground.position.y)<.014,"supported "+key)
		var side=1. if at.z<A.z else -1.
		var feet=at+Z*side*1.071
		feet.y=A.y+.145
		if key in C.STOCK:feet=A+C.O+Vector3(.0,C.DECK+.021,-side*8.663)
		t.head(feet,.0,.0)
		var dir=g.eye().direction_to(at+U*g.drop_height(key)*.43)
		t.head(feet,atan2(-dir.x,-dir.z),asin(dir.y))
		t.check(g.focused()==key and g.near(key),"reachable "+key+" got "+str(g.focused()))
		if g.focused()==key:
			g.prompts=g.action_hint(key);t.press_key(KEY_F);g.timeline(1.228)
		t.check(g.owns(key),"hold "+key)
	var prev=A+C.O+Vector3(.0,C.DECK+.012,.0)
	t.head(prev,.0,.0)
	t.check(g.store_game(FILE),"save in coach")
	var data=FileAccess.get_file_as_string(FILE)
	var old=JSON.parse_string(data)
	old.wayside=3
	for batch in preload("res://wayside.gd").POSTS.slice(3):
		for key in batch:
			old.items.erase(key);old.scene.drops.erase(key)
			old.opened.erase(key);old.loads.erase(key)
			old.wild.ages.erase(key);old.wild.clocks.erase(key)
	old.active="";old.quick=["","","","",""]
	t.check(g.street.valid(old) and g.street.valid(old),"before platform and carriage")
	for key in list:t.check(old.items[key]=="world","defaults "+key)
	await warp(g.START)
	t.check(not stop.p and not stop.coach.p and not stop.seats,"leave")
	g.restore(FILE)
	t.check(g.pawn.position.distance_to(prev)<.013 and stop.p!=null and g.life.enclosed() and g.region.covered(g.pawn.position),"restore inside train "+str(g.pawn.position-prev))
	t.check(FileAccess.get_file_as_string(FILE)==data,"read-only save")
	for key in list:t.check(g.owns(key) and not g.drops[key].visible,"no duplicate "+key)


func drive_square():
	# Follow the junction rather than teleporting between road ends.
	await physics_frame
	var m=g.motor
	m.release(g)
	m.opened.fill(false);m.angles.fill(.0);m.parts.fill(true)
	m.steer=.0;m.distance=1599.;m.fuel=8.
	m.position=Vector3(4410.,A.y+.018,1507.)
	m.heading=PI;m.slope=Vector2.ZERO;m.water.restore(m,{})
	g.pawn.position=m.position;g.region.ensure(g)
	m.stream(g);m.sync_body();m.sit(g,0);m.tick(1.);m.speed=6.
	var worst=.0
	var rough=0
	for i in 1376:
		m.drive(g,1./60.,Vector2.UP,false);m.tick(1./60.)
		if i%16==0:g.region.tick(g,.166)
		if m.ride.surface==m.ride.GRAVEL:rough+=1
		worst=maxf(worst,absf(m.position.y-A.y))
		if m.position.z>=1664.:break
	t.check(m.position.z>=1664. and m.speed>4. and rough==0 and worst<.08,"access road "+str(m.position)+" gravel "+str(rough)+" rise "+str(worst))
	var chart=g.ui.atlas.coast;chart.prepare()
	chart.destination=38
	chart.directions(Vector2(4650.,1500.))
	t.check(chart.trip.size()>=4 and chart.trip_length>410. and chart.trip_length<480.,"route from harbour across square "+str(chart.trip_length))
	m.release(g)

func run():
	await start("depot","wharf")
	g.running_tests=true
	await calendar(10,840);air.set_weather(g,0,true)
	await warp(A+Vector3(31.56,.16,-1.331))
	stop=g.region.railway.terminal
	t.check(stop.p!=null and stop.coach.p!=null,"open")
	for i in range(41,47):t.check(i in g.motor.fleet.live,"street lid "+str(i))
	t.check(stop.paved(A+Vector3(60.,0.,-78.)) and not stop.paved(A+Vector3(55.,0.,26.)),"spine")
	await views()
	await traverse()
	seats_test()
	await goods()
	await drive_square()
	end()
