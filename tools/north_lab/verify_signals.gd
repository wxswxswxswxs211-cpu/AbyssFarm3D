extends SceneTree
# Real city residents, active collisions, isolated profile. The fixture gives
# the player an M4 so the only independent variable is the emitted sound.
const P=preload("res://port_patrol.gd")
const DT=1./60.
var t=preload("res://checks.gd").new()
var g
var e
var s
var source=P.world(Vector2(95.,-11.))

func _initialize():call_deferred("run")
func reset():
	for z in e.mob:
		if z.hp<=0:continue
		z.enter("idle")
		z.position=z.home;z.velocity=Vector3.ZERO
		z.cooldown=0.
	e.breathing_room=0.

func heard():
	var names=[]
	for id in e.residents:
		var z=e.residents[id]
		if z.hp>0 and z.memory>0.:names.append(id)
	names.sort()
	return names

func arm():
	g.slots.sling1="back1";g.quick[0]="sling1"
	g.active="sling1";g.refresh();g.guns.tick(.9)
	t.head(source,0.,.71)
	g.guns.ammo[0].rounds=24

func fire():
	t.mouse_press(MOUSE_BUTTON_LEFT)
	var release=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT;release.pressed=false
	g.route_input(release)

func shots():
	arm()
	reset()
	t.check(heard().is_empty() and s.count==0,"silent street before input")
	var residents={}
	for id in e.residents:residents[id]=e.residents[id].position
	fire()
	var single=heard()
	print("REPORT reached=",single.size()," names=",single," radius=",P.GUN_RANGE*s.SHOT[0]*e.hearing())
	t.check(g.guns.ammo[0].rounds==23 and g.guns.live.size()==1 and s.latest=="gun" and s.centre==source,"actual click, live shot and common origin")
	t.check(s.recipients==single.size() and single.size()>=10 and "port_grocery" in single and "port_clinic" in single,"shot reaches indoors and numerous street residents")
	var unmoved=true
	for id in single:
		var z=e.residents[id]
		if z.tracking or z.last_seen.distance_to(source)>.01 or not id in residents or residents[id]!=z.position:unmoved=false
	t.check(unmoved,"no spawn, teleport or target lock from hearing")
	var closed=e.residents.port_clinic
	var target=closed.position
	closed.tick(DT)
	var lobby=closed.last_seen
	t.check(not closed.tracking and P.MAP.indoor(lobby)==0 and lobby.distance_to(source)>15.,"closed clinic points at reachable lobby")
	var stable=true
	for i in 7:
		for frame in 7:
			g.guns.tick(DT)
			closed.tick(DT)
		fire()
		if closed.last_seen.distance_to(lobby)>.01 or closed.route_code<0:stable=false
	var repeated=heard()
	t.check(stable and repeated==single and s.count==8 and g.guns.ammo[0].rounds==16,"eight rounds reuse the same closed-door destination")
	g.guns.stop()
	g.guns.live.clear()
	# Player goes out of sight. Until reacquired the crowd must investigate
	# the old point; no information is supplied about where the user went.
	var away=P.world(Vector2(97.,-64.))
	g.pawn.position=away
	var advanced=0
	var fixed=true
	var max_move=0.
	var nearest=INF
	var passed=false
	for i in 480:
		for id in single:
			var z=e.residents[id]
			var before=z.position
			z.tick(DT)
			max_move=maxf(max_move,before.distance_to(z.position))
			if z.tracking or z.last_seen.distance_squared_to(away)<4.:fixed=false
			if z==closed and P.MAP.indoor(z.position)!=0:passed=true
			nearest=minf(nearest,z.position.distance_to(source))
		if i%30==0:await physics_frame
	for id in single:
		if e.residents[id].position.distance_to(source)<residents[id].distance_to(source)-1.8:advanced+=1
	print("CROWD moved_closer=",advanced," of ",single.size()," closest=",nearest," max_step=",max_move," clinic=",closed.position-P.CENTRE)
	t.check(fixed and not passed and closed.position.distance_to(target)>1.3,"lost player stays unknown and no walking through door")
	t.check(advanced>=6 and nearest<6. and max_move<.21,"group approaches old source with finite steps")
	if not g.region.port.opened[0]:g.region.port.toggle(0)
	g.region.port.tick(g,.9)
	await t.wait_frames(3)
	closed.investigate(source)
	var left=false
	for i in 550:
		closed.tick(DT)
		if P.MAP.indoor(closed.position)<0:
			left=true
			break
	t.check(left and not closed.tracking,"new pulse and open door release clinic resident")
	g.region.port.toggle(0)
	g.region.port.tick(g,.9)
	await t.wait_frames(3)
	g.active="";g.refresh()
	reset()
	t.head(source,0.,.12)
	var counts=[]
	for scale in [.22,.55,1.,1.36]:
		reset();e.alert(scale);counts.append(heard().size())
	t.check(counts[0]>0 and counts[0]<counts[1] and counts[1]<counts[2] and counts[2]<=counts[3],"sound radii have spatial consequences "+str(counts))
	reset();g.zone.shift.set_time(60.)
	e.alert(1.)
	var late=heard().size()
	print("HEARD scales=",counts," night=",late)
	t.check(late>=counts[2],"night hearing in real district")
	g.zone.shift.set_time(780.)
	reset()

func vehicle():
	var m=g.motor
	m.position=source;m.heading=PI*.5;m.slope=Vector2.ZERO
	m.parts.fill(true);m.fuel=4.;m.sync_body()
	for row in [1,2,3]:
		m.sit(g,row)
		var prev=s.count
		t.press_key(KEY_J)
		t.check(m.seat==row and s.count==prev,"passenger ignores horn "+str(row))
		m.release(g)
	m.sit(g,0)
	reset()
	var prev=s.count
	t.press_key(KEY_J)
	var n=heard()
	print("HORN audible=",n.size()," origin=",s.centre-P.CENTRE)
	t.check(m.seat==0 and s.count==prev+1 and s.latest=="horn" and s.centre.distance_to(source)>1.8 and n.size()>9,"driver horn from grille")
	for i in 18:t.press_key(KEY_J)
	t.check(s.count==prev+1 and heard()==n,"rapid presses do not stack")
	s.tick(.6)
	t.press_key(KEY_ESCAPE)
	t.press_key(KEY_J)
	t.check(g.frozen and s.count==prev+1 and s.voices.all(func(v):return v.stream==null),"pause stops the actual mixer voices")
	t.press_key(KEY_ESCAPE)
	t.press_key(KEY_J)
	t.check(s.count==prev+2 and not g.frozen,"new horn after cooldown and resume")
	m.release(g)
	# Real collision on the empty test lane, well away from resident capsules.
	var lane=P.world(Vector2(539.,-1.6))
	g.pawn.position=lane
	g.region.ensure(g)
	m.position=lane;m.heading=PI*.5;m.sync_body();m.sit(g,0)
	var wall=g.zone.collide(g.zone,lane+Vector3(-4.,1.,0.),Vector3(.17,2.,6.))
	await t.wait_frames(3)
	var witness=e.spawn(0,lane+Vector3(18.,.02,.6))
	m.speed=9.;m.sound_delay=5.
	for i in 52:
		m.drive(g,DT,Vector2.UP,false)
		if m.speed==0.:break
	t.check(m.speed==0. and s.latest=="crash" and witness.memory>0. and witness.last_seen.distance_to(s.centre)<1.1,"hard collision emits a localized bang")
	var crash=s.count
	s.tick(1.2)
	for i in 20:m.drive(g,DT,Vector2.UP,false)
	t.check(m.speed==0. and s.count==crash,"nudging against wall cannot repeat hard impact")
	m.release(g)
	wall.free()
	e.reset()
	t.check(s.count==0 and s.voices.all(func(v):return not v.playing and v.stream==null),"no previous sound or target in restored scene")

func run():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("use --coast with a fresh profile");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g;s=e.noise
	await t.wait_frames(8)
	g.set_physics_process(false)
	g.running_tests=true;g.field_test=false;g.first=true
	g.zone.shift.set_day(10);g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.
	t.head(source,0.,.71)
	g.region.ensure(g)
	await t.wait_frames(3)
	e.restore({});e.populate()
	for i in 30:e.near_outposts()
	t.check(s.samples.size()==12 and s.samples.has_all(["bump","release","latch","jar","tool","tin","fabric"]) and s.voices.size()==8,"twelve mono samples and a finite pool")
	t.check("port_clinic" in e.residents and "port_grocery" in e.residents,"real port district residents")
	await shots()
	await vehicle()
	t.check(not FileAccess.file_exists("user://tishina_auto.json"),"no profile writes")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
