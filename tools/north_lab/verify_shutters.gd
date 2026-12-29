extends "res://verify_quay.gd"
# Run only in a disposable --quay profile. The same front and rear doors
# are used for steering, patrols, shelter and loading an earlier save.
var gates

func location(x,z):
	return M.ORIGIN+Vector3(x,.016,z)

func visit_at(x,z):
	g.pawn.position=location(x,z)
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=g.pawn.position
	g.region.ensure(g)

func set_doors(mask:int):
	for i in 3:gates.raised[i]=bool(mask & (1<<i))
	gates.tick(g,3.2)

func buttons():
	t.check(gates.panels.size()==3 and gates.passages()==7,"all P3Y entrances still open by default")
	for i in 3:
		var door=M.ORIGIN+gates.GAPS[i]
		for side in [1.,-1.]:
			var control=M.ORIGIN+gates.control(i,side)
			g.pawn.position=control+Vector3(0.,-1.264,side*1.5)
			g.kit.previous=g.pawn.position
			var key=gates.FACE+str(i)
			t.check(port.hint(key).contains("降下" if side==1. else "升起"),"moving hint "+str(i))
			use(key,control)
			t.check(gates.raised[i]==(side<0.),"real switch "+str(i)+" "+str(side))
			t.check(gates.motors[i].stream==gates.rolling and gates.rolling!=null and gates.catches[i].stream!=null,"local motor and latch "+str(i))
			g.region.tick(g,.64)
			t.check(gates.lift[i]>.1 and gates.lift[i]<gates.RISE-.1,"partial lift "+str(i))
			var face=gates.faces[i]
			var size=face.scale*face.mesh.get_aabb().size
			t.check(size.is_equal_approx(gates.blockers[i].size) and is_equal_approx(size.y+gates.lift[i],gates.TOP),"mesh follows collision "+str(i))
			t.check(gates.motors[i].scale.is_equal_approx(Vector3.ONE),"motor isolated from curtain scale "+str(i))
			g.region.tick(g,3.)
			gates.tick(g,DT)
			t.check(not gates.motors[i].playing,"motor stops at limit "+str(i))
			var a=door+Vector3(0.,1.13,1.4)
			var hit=g.cast(a,a-Vector3.BACK*2.8)
			t.check((not hit.is_empty() and hit.collider==gates.panels[i]) if side>0. else hit.is_empty(),"corrugated collision "+str(i))
			t.check(gates.passages()==(7-(1<<i) if side>0. else 7),"isolated passage "+str(i))
			if side>0.:
				t.check(is_equal_approx(face.scale.x,gates.WIDTH) and is_equal_approx(face.scale.y,gates.TOP),"closed shutter covers aperture "+str(i))
				g.pawn.position=door+Vector3(0.,.028,1.31)
				g.yaw=0.;g.pawn.velocity=Vector3.ZERO
				for n in 65:g.travel(DT,Vector2.UP,false,false)
				t.check(g.pawn.position.z>door.z+.22,"closed sill stops walking "+str(i))
	visit_at(433.5,-30.25)
	set_doors(5)
	use(gates.FACE+"1",gates.DOOR+Vector3.UP*1.39)
	gates.tick(g,3.)
	t.check(gates.passages()==7,"can also raise by aiming at closed panel")
	visit_at(433.5,-31.59)
	set_doors(5)
	t.check(gates.raised[1] and gates.lift[1]==gates.RISE,"player underneath reverses shutter")
	visit_at(434.,-26.)
	gates.raised[1]=false;gates.tick(g,.88)
	m.position=location(431.5,-31.64);m.heading=PI*.5;m.sync_body()
	gates.tick(g,.37)
	t.check(gates.raised[1] and gates.lift[1]>3.,"crosswise bumper reverses shutter")
	set_doors(7)
	m.position=location(433.5,-22.);m.heading=0.;m.speed=0.;m.steer=0.;m.sync_body()
	m.opened.fill(false);m.tick(1.);m.sit(g,0)
	set_doors(5)
	var moving=false
	for n in 210:
		m.drive(g,DT,Vector2.UP,false)
		if m.speed>.6:moving=true
		if moving and m.speed==0.:break
	t.check(moving and m.speed==0. and m.position.z>gates.DOOR.z+2.2,"closed roller stops engine and body")
	set_doors(7)
	for n in 220:
		m.drive(g,DT,Vector2.UP,false)
		if m.position.z<gates.DOOR.z-5.:break
	t.check(m.position.z<gates.DOOR.z-5.,"reopen and drive inside")
	for n in 85:m.drive(g,DT,Vector2.ZERO,true)
	exit_car()
	t.check(m.seat<0,"leave moving lane safely")
	m.position=location(572.,2.23);m.heading=PI*.5;m.sync_body()

func climate():
	var shift=g.zone.shift
	var steps=[]
	for day in [3,10,17,24]:
		shift.set_day(day);shift.set_time(830.);shift.set_weather(g,3,true)
		visit_at(422.,-19.)
		g.kit.clock=0.;g.kit.tick(.28)
		t.check(g.kit.outdoors and g.kit.snowing()==(day==24),"exposed truck apron "+str(day))
		g.yaw=-PI*.5
		var p=g.pawn.position
		for i in 120:g.travel(DT,Vector2.UP,false,false)
		steps.append(g.pawn.position.x-p.x)
		visit_at(433.5,-41.)
		set_doors(7)
		g.kit.clock=0.;g.kit.tick(.28)
		t.check(g.life.enclosed() and not g.kit.outdoors and g.region.covered(g.pawn.position),"roof even with open doors "+str(day))
		var air=g.region.local_air(g)
		var draft=g.kit.ambient(true)
		set_doors(2)
		var partial=g.kit.ambient(true)
		set_doors(0)
		var closed=g.kit.ambient(true)
		print("SHUTTER season ",day," outside ",air," draft ",draft," one opening ",partial," closed ",closed," walk ",steps.back())
		t.check(absf(draft-air)<absf(partial-air) and absf(partial-air)<absf(closed-air),"closing openings progressively buffers outside air "+str(day))
		if day==24:t.check(closed<10.,"winter workshop still needs warm layers")
	t.check(steps[3]>1. and steps[3]<steps[1],"winter approach slower than summer")
	shift.set_day(16);shift.set_weather(g,1,true)

func saved_state():
	visit_at(425.,-43.)
	set_doors(2)
	gates.raised[2]=true;gates.tick(g,.71)
	var original=gates.record()
	var sample=snapshot()
	t.check(g.street.valid(sample.duplicate(true)),"valid moving gate record")
	for malformed in [false,[],[[false,.25]],[[1,1.],[true,4.],[true,0.]],[[true,-.5],[true,.2],[true,0.]],[[true,9.],[false,.1],[false,.1]],[[true,NAN],[false,0.],[false,0.]]]:
		var bad=sample.duplicate(true)
		bad.port.shutters=malformed
		t.check(not g.street.valid(bad),"reject invalid rows "+str(malformed))
	set_doors(7)
	g.running_tests=true;g.field_test=false
	g.restore(SAVE)
	t.check(not gates.raised[0] and gates.raised[1] and gates.raised[2] and is_equal_approx(gates.lift[2],original[2][1]),"resume mid-travel from disk")
	gates.tick(g,3.)
	t.check(gates.passages()==6,"resume correct travel direction")
	port.stream(g,Vector2.ZERO)
	t.check(gates.panels.is_empty(),"release door handles on unload")
	port.stream(g,M.CENTER+Vector2(430.,-20.))
	t.check(gates.panels.size()==3 and gates.passages()==6 and gates.lift[0]==0.,"doors retained on reload")
	sample.port.erase("shutters")
	var bytes=JSON.stringify(sample)
	var f=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(bytes);f.close()
	g.restore(SAVE)
	t.check(gates.passages()==7 and FileAccess.get_file_as_string(SAVE)==bytes,"P3Y comes back open without rewriting file")
	g.running_tests=false;g.field_test=true

func patrol():
	var e=g.encounter
	visit_at(432.,-20.)
	await t.wait_frames(3)
	t.press_key(KEY_F6)
	var active=e.active and e.outposts.has_all(e.QUAY.BEATS.keys())
	t.check(active,"F6 loads repair bay, approach and rear guards")
	if not active:return
	e.breathing_room=0.
	# The rear beat sleeps beyond 36 m. Step to the front sill so the
	# original spawn positions of all three are inside the update radius.
	visit_at(433.5,-30.)
	for id in e.QUAY.BEATS:
		var z=e.outposts[id]
		for j in 12:z.tick(DT)
		t.check(z.is_on_floor() and absf(z.position.y-M.ORIGIN.y)<.05,"grounded "+id)
	visit_at(432.,-20.)
	var guard=e.outposts.quay_watch
	var worker=e.outposts.quay_mechanic
	var rear=e.outposts.quay_loading
	set_doors(7)
	guard.position=location(433.5,-31.68)
	set_doors(5)
	t.check(gates.raised[1],"living patrol under sill reverses motor")
	guard.position=location(433.5,-23.)
	for z in [guard,worker,rear]:z.enter("idle")
	gates.operate(g,1)
	t.check(guard.memory>0. and worker.memory>0. and rear.memory==0.,"switch alerts near patrol, not distant guard")
	worker.position=location(401.,-51.)
	rear.position=location(399.,-62.)
	visit_at(433.5,-42.)
	set_doors(0)
	guard.position=location(433.5,-24.)
	guard.enter("idle");guard.investigate(g.pawn.position)
	var hits=e.incoming
	for i in 300:guard.tick(DT)
	t.check(guard.position.z>gates.DOOR.z and e.incoming==hits,"sealed door protects player")
	for pass_no in [1,0,2]:
		set_doors(3 if pass_no==0 else 1<<pass_no)
		guard.position=location(433.5,-24.)
		guard.velocity=Vector3.ZERO;guard.enter("idle")
		guard.investigate(g.pawn.position)
		e.recovery=0.;g.hp=100
		hits=e.incoming
		var crossed=-1
		for j in 3800:
			# With both entrances available, close the direct route while
			# the runner is already moving. It must replan for the repair bay.
			if pass_no==0 and j==18:gates.raised[1]=false
			gates.tick(g,DT)
			guard.tick(DT)
			if crossed<0 and guard.inside_bay(guard.position):
				var diff=guard.position-M.ORIGIN
				crossed=2 if diff.z< -56. else 0 if diff.x<428. else 1
			if e.incoming>hits:break
		print("DETOUR requested ",pass_no," crossed ",crossed," position ",guard.position-M.ORIGIN," state ",guard.state)
		t.check(crossed==pass_no and e.incoming>hits,"chase through open route "+str(pass_no))
	t.press_key(KEY_F6)
	t.check(not e.active and e.mob.is_empty(),"clear practice actors")
	g.field_test=false;g.running_tests=true
	m.position=location(427.5,-22.66);m.sync_body()
	e.restore({});e.populate()
	t.check(not e.outposts.has("quay_watch") and e.outposts.has("quay_mechanic"),"parked wagon delays only the occupied spawn")
	m.position=location(572.,2.23);m.sync_body()
	e.near_outposts()
	if e.outposts.has("quay_watch") and e.outposts.has("quay_mechanic"):
		e.outposts.quay_watch.enter("dead");e.outposts.quay_mechanic.set_cuts(5)
		visit_at(891.,-12.);e.near_outposts()
		t.check(not e.outposts.has("quay_watch") and e.outposts.has("dock_hall"),"continue to canteen")
		var data={}
		e.save_into(data)
		t.check(e.valid(data),"patrol save carries workshop casualties")
		e.restore(data);visit_at(433.,-22.);e.populate()
		t.check(e.outposts.quay_watch.hp==0 and e.outposts.quay_mechanic.cuts==5,"return to same casualties")
	else:t.check(false,"survival workshop guards")

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters
	exit_car()
	g.first=true
	await t.wait_frames(2)
	buttons()
	climate()
	saved_state()
	await patrol()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
