extends "res://verify_motor.gd"
const PATH="user://only_meter.json"
const NECK=Vector3(-.945,.792,1.574)
var station
var e

func pour(pump:bool,half=false,cancelled=false):
	var point=b+station.TARGET if pump else m.matrix()*NECK
	var pos=b+Vector3(1.04,.016,5.64) if pump else m.matrix()*Vector3(-1.98,.02,1.57)
	t.head(pos,0.,-.19)
	var dir=g.eye().direction_to(point)
	t.head(pos,atan2(-dir.x,-dir.z),asin(dir.y))
	var id="pump:11" if pump else "motor:fuel"
	t.check(g.focused()==id,"contact "+id+" found "+g.focused())
	var event=InputEventKey.new()
	event.keycode=KEY_F;event.pressed=true;event.ctrl_pressed=half
	g.route_input(event)
	t.check(g.lock=="reach" and station.portion==half,"F reach with correct measure")
	g.timeline(.18)
	if cancelled:g.cancel()
	g.timeline(1.25)
	t.check(not station.portion and not station.vessel and not g.lock,"reset without queued pours")

func litres():
	return station.litres.petrol_11+station.litres.petrol_12+station.reserves["11"]+m.fuel

func close_to(x,y):
	return absf(x-y)<1.e-7

func vessels():
	t.head(b+Vector3(1.04,.016,5.64),0.,-.19)
	use("petrol_11",station.defaults.petrol_11+Vector3.UP*.123)
	t.check(g.owns("petrol_11") and g.kit.select("petrol_11"),"small jug in hand")
	var start=litres()
	var before=g.burden.update(g)
	pour(true,true,true)
	t.check(station.litres.petrol_11==0. and litres()==start,"cancel metered pump before contact")
	pour(true,true)
	t.check(station.litres.petrol_11==.5 and litres()==start and g.label("petrol_11").contains("0.5 L"),"half litre displayed and conserved")
	t.check(is_equal_approx(g.burden.mass-before,.3725),"water and fuel use independent densities")
	pour(true)
	t.check(station.litres.petrol_11==1 and litres()==start,"top off 1L")
	pour(false,true,true)
	t.check(m.fuel==0. and litres()==start,"cancelled partial pour into motor")
	pour(false,true)
	t.check(m.fuel==.5 and station.litres.petrol_11==.5 and litres()==start,"partial tank from 1L")
	pour(false)
	t.check(m.fuel==1. and station.litres.petrol_11==0. and litres()==start,"drain remaining half")
	g.slots.petrol_12=g.bag_slot();g.refresh()
	t.check(g.owns("petrol_12") and g.kit.select("petrol_12"),"2L vessel from second depot")
	pour(true)
	t.check(station.litres.petrol_12==2 and litres()==start,"another depot jug can take two litres")
	g.kit.select("petrol_11")
	pour(false)
	t.check(station.litres.petrol_12==2 and m.fuel==1.,"never drain reserve when empty jug held")
	g.kit.select("petrol_12")
	pour(false,true)
	t.check(station.litres.petrol_12==1.5 and litres()==start,"2L partial tank")
	m.fuel=11.859625
	start=litres()
	pour(false)
	t.check(m.fuel==12. and close_to(station.litres.petrol_12,1.359625) and close_to(litres(),start),"retain arbitrary near-full tank excess")
	pour(false)
	t.check(close_to(litres(),start) and m.fuel==12. and g.note.contains("满"),"full interlock without spills")
	pour(true,true)
	t.check(close_to(litres(),start) and close_to(station.litres.petrol_12,1.859625),"metered top-up")
	pour(true)
	t.check(close_to(litres(),start) and station.litres.petrol_12==2.,"preserve remaining station stock")
	m.fuel=9.68
	pour(false,true)
	var live=litres()
	var data=station.record()
	g.store_game(PATH)
	var d=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	t.check(d is Dictionary and d.fuel.get("meter")==2 and g.street.valid(d.duplicate(true)),"fractional save marked and validated")
	var bytes=FileAccess.get_file_as_bytes(PATH)
	station.litres.petrol_12=0.;station.reserves["11"]=0.;m.fuel=0.
	g.restore(PATH)
	t.check(close_to(live,litres()) and bytes==FileAccess.get_file_as_bytes(PATH) and close_to(m.fuel,10.18),"save round trip unchanged file")
	t.check(close_to(station.reserves["11"],data.reserves["11"]) and close_to(station.litres.petrol_12,1.5),"station residual and jug retained")
	print("METER persisted: ",m.fuel," / 12 L, 2L jug ",station.litres.petrol_12,", pump ",station.reserves["11"])
	for amount in [null,"0.25",-1.,2.0001,true,INF,NAN]:
		var bad=d.duplicate(true)
		bad.fuel.litres.petrol_12=amount
		t.check(not station.valid(bad),"reject malformed fraction "+str(amount))
	for marker in [0,1,3,2.5,"2",null,true,{},[]]:
		var bad=d.duplicate(true)
		bad.fuel.meter=marker
		t.check(not station.valid(bad),"reject unknown metering version "+str(marker))
	d.fuel.erase("meter")
	t.check(not station.valid(d),"old saves still reject fractions")
	station.reserves["11"]=.078125
	start=litres()
	pour(true)
	t.check(close_to(litres(),start) and close_to(station.litres.petrol_12,1.578125) and station.reserves["11"]==0.,"obtain final fraction of a litre")
	pour(true,true)
	t.check(close_to(litres(),start) and g.note.contains("空"),"empty pump stable")
	var good=true
	for i in 2000:
		var stock=fmod(1.271*i,2.)
		var room=fmod(3.422*i,12.)
		var q=station.measure(stock,room,i%2==0)
		good=good and q>=0. and q<=room and q<=stock and (i%2!=0 or q<=.5) and close_to((stock-q)+(12.-room+q),stock+12.-room)
	t.check(good,"2000 independent metering boundaries")
	# A dropped container, sealed bin or different held jug cannot replace the
	# measured one between aiming and the contact frame.
	var pos=m.matrix()*Vector3(-1.98,.02,1.57)
	t.head(pos,0.,0.)
	var dir=g.eye().direction_to(m.matrix()*NECK)
	t.head(pos,atan2(-dir.x,-dir.z),asin(dir.y))
	var fuel=m.fuel
	for case_ in ["away","swap","sealed"]:
		g.active="petrol_12"
		var old=g.slots.petrol_12
		g.interact(true)
		t.check(g.event=="motor:fuel" and station.vessel=="petrol_12","start test "+case_)
		match case_:
			"away":t.head(b,0.,-.13)
			"swap":g.active="petrol_11"
			"sealed":g.slots.petrol_12="car0"
		g.timeline(1.)
		t.check(fuel==m.fuel and close_to(litres(),start),"no remote transfer "+case_)
		g.slots.petrol_12=old
		t.head(pos,atan2(-dir.x,-dir.z),asin(dir.y))
	g.active=""

func shield():
	var actor=e.spawn(0,b+Vector3(14.,.04,8.))
	for i in 4:
		var hp=g.hp
		var side=1. if i%2 else -1.
		var out=m.matrix()*Vector3(1.573*side,.02,m.SEATS[i].z)
		var entry=m.matrix()*Vector3(1.103*side,.02,m.SEATS[i].z)
		t.head(entry,0.,-.05)
		actor.position=out;actor.rotation.y=atan2(out.x-entry.x,out.z-entry.z)
		e.recovery=0.;e.breathing_room=0.
		actor.enter("strike");actor.phase=.58
		m.sit(g,i);m.tick(1.)
		actor.tick(.06)
		t.check(actor.phase>.6 and m.seat==i and g.hp==hp,"strike lands after boarding seat "+str(i))
		e.hurt(actor.position,8,20.,"接触")
		t.check(g.hp==hp and e.recovery==0.,"direct bypass blocked in seat "+str(i))
		m.leave(g)
		t.check(m.seat<0,"can exit "+str(i))
		actor.position=g.pawn.position+Vector3.FORWARD*.73
		actor.rotation.y=PI
		actor.enter("strike");actor.phase=.58
		actor.tick(.06)
		t.check(g.hp<hp and e.recovery>0.,"outside attack live again "+str(i))
		g.hp=hp
	actor.enter("dead")

func coasting():
	m.parts.fill(true)
	for id in m.IDS:g.slots[id]="used"
	g.refresh()
	var stops=[]
	var start=m.position
	for braking in [false,true]:
		m.position=start;m.sync_body()
		m.fuel=.7
		m.sit(g,0);m.tick(1.)
		for k in 64:m.drive(g,DT,Vector2.UP,false)
		var previous=m.speed
		var begin=m.distance
		t.check(previous>4.,"approach at speed")
		m.fuel=.000031
		m.drive(g,DT,Vector2.UP,false)
		t.check(m.fuel==0. and m.speed>3. and m.rpm==0. and m.gear==0,"engine cuts, chassis rolls")
		m.leave(g)
		t.check(m.seat==0,"no jumping from a moving unpowered car")
		var decreasing=true
		for j in 300:
			var pre=m.speed
			m.drive(g,DT,Vector2.UP,braking)
			decreasing=decreasing and m.speed<=pre and m.speed>=0. and m.fuel==0. and m.rpm==0.
		stops.append(m.distance-begin)
		t.check(decreasing and m.speed==0. and stops.back()>.2,"unpowered car reaches rest brake="+str(braking))
		var final=m.position
		m.drive(g,.12,Vector2.DOWN,false)
		t.check(final==m.position and m.speed==0.,"empty interlock reverse")
		m.leave(g)
		t.check(m.seat==-1,"exit when static")
	print("COAST distances m ",stops)
	t.check(stops[0]>stops[1]*2.,"brakes reduce stopping distance")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists(PATH) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	g.first=true;g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	station=g.region.stations
	vessels()
	shield()
	coasting()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
