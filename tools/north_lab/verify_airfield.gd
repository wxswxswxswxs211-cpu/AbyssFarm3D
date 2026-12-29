extends "res://verify_field_route.gd"
const PORT=preload("res://airfield.gd")
const X=Vector3.RIGHT
const Z=Vector3.BACK
const B=PORT.BASE
var field_site

func photograph():
	if not photos:return
	# Let outlying terrain and tree clusters finish their asynchronous survey.
	for i in 205:
		g.region.tick(g,1./60.)
		if not g.region.queue:break
		await process_frame
	await show_at("front",B+Vector3(-12.32,2.54,41.36),B+Vector3(1.,2.25,3.6),39.)
	await show_at("arrive",B+Vector3(4.33,1.72,22.35),B+Vector3(0.,2.95,5.),50.)
	await show_at("hall",B+Vector3(1.07,1.717,6.84),B+Vector3(-11.352,1.94,-3.84),54.)
	await show_at("seats",B+Vector3(2.76,1.708,4.856),B+Vector3(11.813,1.37,-2.276),57.)
	await show_at("board",B+Vector3(-11.006,1.875,2.445),B+Vector3(-14.8,2.315,-3.8),57.)
	await show_at("ramp",B+Vector3(-41.32,1.707,-63.18),B+Vector3(-36.,2.442,-80.36),46.)
	await show_at("inside",B+Vector3(-35.684,3.55,-77.266),B+Vector3(-36.,3.021,-81.91),64.)
	await show_at("flight",B+Vector3(-15.23,1.875,-111.633),B+Vector3(-36.,3.387,-87.),36.)
	await show_at("tower",B+Vector3(22.82,1.834,24.91),B+Vector3(40.,8.35,-4.7),51.)
	await show_at("deck",B+Vector3(41.44,17.562,-2.556),B+Vector3(31.126,14.66,-19.676),57.)
	await show_at("high",B+Vector3(116.,96.,88.),B+Vector3(1.,.058,-89.),48.)
	await show_at("hangar",B+Vector3(-108.,1.828,-64.725),B+Vector3(-134.,4.62,-2.893),39.)
	await show_at("shed",B+Vector3(-120.,2.,-22.74),B+Vector3(-148.,4.53,8.576),59.)
	await warp(B+Vector3(-351.,.156,-159.))
	for i in 63:
		g.region.tick(g,.025);await process_frame
	await show_at("approach",B+Vector3(-373.,13.,-166.),B+Vector3(-61.,1.08,-131.),27.)
	await warp(B+Vector3(1.,.148,22.))

func arrive(at):
	g.yaw=0.;g.pitch=.0
	g.pawn.position=at;g.pawn.velocity=Vector3.ZERO;g.kit.previous=at
	g.cam.position=at+U*1.64
	g.region.ensure(g)
	for i in 11:g.travel(1./60.,Vector2.ZERO,false,false)
	g.jumped=false

func walk_to(dest,note,slope=.085):
	var prev=INF
	var idle=0
	var biggest=.0
	for i in 7700:
		var walk=dest-g.pawn.position
		var v=Vector2(walk.x,walk.z)
		if v.length()<=.08:break
		if v.length()<prev-.0002:idle=0
		else:idle+=1
		if idle>21:break
		prev=v.length()
		var y=g.pawn.position.y
		g.travel(1./60.,v.normalized(),false,false)
		biggest=maxf(biggest,absf(g.pawn.position.y-y))
		if i%16==0:g.region.tick(g,1./60.)
	var miss=dest.distance_to(g.pawn.position)
	t.check(miss<=.18,note+" end "+str(g.pawn.position-B)+" expected "+str(dest-B))
	t.check(biggest<slope,note+" step "+str(biggest))
	return miss<=.18

func visit():
	arrive(B+Vector3(0,.121,15.56))
	walk_to(B+Vector3(0,.1,.0),"front",.14)
	t.check(g.region.covered(g.pawn.position),"shelter in terminal")
	walk_to(B+Vector3(0,.1,-17.5),"air side",.14)
	t.check(not g.region.covered(g.pawn.position),"exposed apron")
	walk_to(B+Vector3(-36.,.046,-59.),"to aircraft",.14)
	walk_to(B+Vector3(-36.,1.939,-81.06),"board",.126)
	t.check(g.region.covered(g.pawn.position),"dry hold")
	walk_to(B+Vector3(-36.,.046,-69.8),"disembark",.132)
	walk_to(B+Vector3(-135.,.046,-58.),"hangar approach",.14)
	walk_to(B+Vector3(-135.,.046,-6.),"under trusses",.14)
	t.check(g.region.covered(g.pawn.position),"hangar is dry")
	arrive(B+Vector3(42.,.122,6.95))
	walk_to(B+Vector3(42.,.112,3.52),"cross tower threshold",.137)
	walk_to(B+Vector3(40.6,.112,3.52),"tower access",.137)
	for i in 8:
		var s=1. if i%2==0 else -1.
		var level=.1+(1+i)*1.96
		if not walk_to(B+Vector3(42.-1.39*s,level,-s*3.472),"climb "+str(i)):return
		if i<7:walk_to(B+Vector3(42.+1.39*s,level,-s*3.472),"turn "+str(i))
	walk_to(B+Vector3(40.63,15.78,3.48),"control deck")
	walk_to(B+Vector3(40.63,15.78,-2.77),"radio console")
	t.check(g.region.covered(g.pawn.position),"tower top dry")
	walk_to(B+Vector3(40.63,15.78,3.52),"return")
	walk_to(B+Vector3(43.39,15.78,3.52),"descend")
	for i in range(7,-1,-1):
		var s=1. if i%2==0 else -1.
		var level=.1+i*1.96
		if not walk_to(B+Vector3(42.-1.39*s,level,s*3.472),"descent "+str(i)):return
		if i>0:walk_to(B+Vector3(42.+1.39*s,level,s*3.472),"lower turn "+str(i))
	walk_to(B+Vector3(42.,.112,3.52),"exit landing",.137)
	walk_to(B+Vector3(42.,.043,11.),"back outside",.141)

func try_bench():
	g.pawn.show()
	var seat=g.rest_seat
	for i in field_site.seats.size():
		var point=field_site.seats[i]
		var foot=point+Vector3(0,-.48,1.033)
		t.head(foot,.0,-.789)
		t.check(seat.target(g) and seat.point.is_equal_approx(point),"aim seat "+str(i))
		seat.enter(g)
		t.check(seat.sitting and seat.at_terminal,"sit "+str(i))
		if seat.sitting:
			t.check(not is_instance_valid(g.lower_view.host) or not g.lower_view.host.visible,"no duplicate legs at first seated frame "+str(i))
			g.energy=20.
			seat.tick(g,.61)
			t.check(g.energy>20. and seat.sitting,"rest and recover "+str(i))
			if i==11:
				g.first=false
				seat.view(g);await t.wait_frames(3);await picture("rest")
				g.first=true
			seat.leave(g)

func run():
	await start("apron","air")
	g.running_tests=true
	await calendar(10,778);air.set_weather(g,0,true)
	await warp(B+Vector3(.0,.11,21.3))
	g.zone.paint_sky();g.region.tick(g,.5)
	field_site=g.region.airport
	var old=field_site.p
	t.check(old!=null and field_site.seats.size()==36,"hall and seating")
	t.check(field_site.paved(B+Vector3(-144.,0.,-177.)) and not field_site.paved(B+Vector3(-144.,0.,-207.)),"runway boundaries")
	for i in range(29,41):t.check(i in g.motor.fleet.live,"parked "+str(i))
	var pulse=field_site.flasher.rotation.y
	field_site.tick(g,.111)
	t.check(field_site.flasher.rotation.y!=pulse,"rotating beacon")
	await photograph()
	visit()
	await try_bench()
	await calendar(25,1071)
	air.snow_depth=.19
	g.zone.paint_sky();field_site.p.update_weather()
	t.check(field_site.p.caps.all(func(node):return node.visible),"winter")
	await show_at("dusk",B+Vector3(-19.,1.62,36.),B+Vector3(2.,3.88,-1.7),45.)
	await warp(g.START)
	t.check(not is_instance_valid(old) and not field_site.p and field_site.seats.is_empty() and field_site.ribbon.is_empty(),"unload")
	for i in range(29,41):t.check(not i in g.motor.fleet.live,"erase vehicle "+str(i))
	await warp(B+Vector3(-36.,.14,-60.))
	t.check(field_site.p and field_site.seats.size()==36,"no duplicate seats")
	end()
