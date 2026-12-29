extends "res://verify_port_patrol.gd"
# The chase starts from a real audible point, not an assigned path.
var row
var guard

func door(i,open):
	row.opened[i]=open
	g.region.port.tick(g,.91)
	await t.wait_frames(2)
	t.check(absf(row.angles[i]-(1.54 if open else 0.))<.002,"set leaf "+str(i)+" "+str(open))

func hunt(a,b,room,label,frames=1550):
	trial(guard,a,b)
	var then=Time.get_ticks_usec()
	guard.guide(DT)
	var took=Time.get_ticks_usec()-then
	var count=guard.search_path.size()
	var got=approach(guard,frames)
	print("HUNT ",label," points ",count," initial ",took," us at ",guard.position-P.CENTRE," memory ",guard.memory," goal ",guard.last_seen-P.CENTRE)
	t.check(got and row.room(guard.position)==room,label)

func blocked(a,b,label):
	trial(guard,a,b)
	var got=approach(guard,400)
	t.check(not got and row.room(guard.position)==-1,label)

func run():
	if not OS.get_cmdline_user_args().has("--coast"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	g.pawn.position=at(94.,-11.73)
	g.region.ensure(g)
	e=g.encounter
	g.running_tests=true;g.field_test=false
	g.zone.shift.set_day(10);g.zone.shift.set_time(840.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.
	e.restore({});e.populate();e.breathing_room=0.
	await t.wait_frames(3)
	row=g.region.port.market
	guard=e.outposts.port_ambulance
	t.check(e.active and guard.hp>0,"patrol in market")
	blocked(at(81.646,-20.537),at(81.646,-21.456),"cannot strike through cafe glass")
	blocked(at(78.46,-19.753),at(78.457,-23.241),"closed cafe door")
	await door(0,true)
	hunt(at(71.382,-12.975),at(78.619,-24.731),0,"from clinic around planter")
	hunt(at(79.792,-24.203),at(84.219,-13.126),-1,"exit cafe onto street")
	hunt(at(89.411,-13.4),at(84.133,-40.626),-1,"public passage to rear yard")
	hunt(at(83.98,-13.026),at(87.14,-26.069),2,"family entry through passage")
	hunt(at(84.61,-14.111),at(86.969,-35.254),2,"both internal doorways to bedroom")
	await door(2,false)
	blocked(at(84.616,-26.396),at(86.242,-26.278),"closed flat door")
	await door(1,true)
	hunt(at(84.09,-40.266),at(78.691,-35.11),1,"studio from yard")
	hunt(at(78.679,-35.112),at(84.101,-29.266),-1,"leave studio into passage")
	await door(4,true)
	hunt(at(107.645,-38.097),at(108.371,-26.417),3,"loading bay from yard")
	await door(4,false)
	blocked(at(102.959,-20.652),at(102.979,-23.139),"both shop gates closed")
	g.pawn.position=at(102.979,-24.365)
	await door(3,true)
	hunt(at(111.379,-13.613),at(110.358,-25.582),3,"front door around reel cases")
	hunt(at(102.828,-25.538),at(99.55,-13.647),-1,"return to street")
	trial(guard,at(102.851,-13.427),at(103.752,-25.668))
	for i in 15:guard.tick(DT)
	await door(3,false)
	t.check(not approach(guard,400) and row.room(guard.position)<0,"closing door interrupts pursuit")
	await door(3,true)
	guard.investigate(g.pawn.position)
	t.check(approach(guard) and row.room(guard.position)==3,"pursuit resumes after door opens")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
