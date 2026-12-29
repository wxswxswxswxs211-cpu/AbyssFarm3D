extends SceneTree
# Under --coast the tour is quiet. A single standard walker allows independent
# hearing/vision measurements with real collision, input and animation.
const M=preload("res://port_layout.gd")
const P=M.ORIGIN+Vector3(536.,.018,-2.)
const DT=1./60.
var t=preload("res://checks.gd").new()
var g
var e
var z
var foot
func _initialize():call_deferred("run")

func ground(at):
	g.pawn.position=at
	g.kit.previous=at
	g.pawn.velocity=Vector3.DOWN
	g.pawn.move_and_slide()
	g.pawn.velocity=Vector3.ZERO

func reset(at,angle):
	z.enter("idle");z.rotation.y=angle
	z.position=at;z.velocity=Vector3.ZERO
	z.cooldown=0.;z.path_age=0.;z.last_seen=at
	e.breathing_room=0.;e.foot_event=foot.events

func vision():
	ground(P+Vector3.RIGHT*4.)
	for degrees in [-180.,-90.,-80.2,-79.8,-50.,0.,50.,79.8,80.2,90.,180.]:
		reset(P,-PI*.5+deg_to_rad(degrees))
		z.tick(DT)
		t.check(z.tracking==(absf(degrees)<80.),"cone "+str(degrees))
	var radii=[]
	for time in [840.,0.]:
		g.zone.shift.set_time(time)
		ground(P+Vector3.RIGHT*6.)
		reset(P,-PI*.5)
		z.tick(DT)
		radii.append([z.visual_range(),e.foot_radius()])
		t.check(z.tracking==(time>0.),"day/night contrast "+str(time))
	print("SIGHT day and night [sight, hearing] ",radii)
	t.check(radii[0][0]>radii[1][0] and radii[0][1]<radii[1][1],"brightness changes sight and hearing in opposite directions")
	g.zone.shift.set_time(840.)
	for posture in 3:
		g.play.posture(posture,true)
		ground(P+Vector3.RIGHT*2.2)
		reset(P,-PI*.5)
		z.tick(DT)
		t.check(z.tracking,"short unobstructed view posture "+str(posture))
		reset(P,PI*.5)
		z.tick(DT)
		t.check(not z.tracking and z.memory==0.,"still at back posture "+str(posture))
	g.play.posture(0,true)

func vocal(ground_key,clip,load_ratio=0.,powder=0.):
	foot.contact(ground_key,"stride/"+clip,0,load_ratio,powder)
	e.listen_for_steps()

func surfaces():
	var values={}
	var sound_order=true
	for k in ["Grass","Dirt","Concrete","Stone","Wood","Stairs","Gravel","Metal"]:
		var radii=[]
		var last=0.
		for clip in ["crawl","crouch","walk","jog","sprint"]:
			var reach=foot.REACH["stride/"+clip]*foot.GROUND[k]
			ground(P+Vector3.RIGHT*(reach+.044))
			reset(P,PI*.5)
			vocal(k,clip)
			var silent=z.state=="idle" and z.memory==0.
			ground(P+Vector3.RIGHT*(reach-.044))
			vocal(k,clip)
			t.check(silent and z.memory>0. and not z.tracking and z.last_seen==g.pawn.position,k+" radius "+clip)
			if reach<=last:sound_order=false
			last=reach;radii.append(reach)
		values[k]=radii
	print("HEARING dry light, prone to sprint ",values)
	t.check(sound_order and values.Grass[4]<values.Concrete[4] and values.Concrete[4]<values.Gravel[4] and values.Gravel[4]<values.Metal[4],"ordered gait and floor contrast")
	ground(P+Vector3.RIGHT*7.)
	reset(P,PI*.5)
	vocal("Concrete","sprint",0.,.25)
	t.check(z.memory==0.,"snow muffles a light sprint")
	vocal("Concrete","sprint",1.,.25)
	t.check(z.memory>0.,"same snow and heavy pack")
	reset(P,PI*.5)
	ground(P+Vector3.RIGHT*5.8)
	vocal("Concrete","jog")
	t.check(z.memory==0.,"daylight walk outside five metres")
	g.zone.shift.set_time(60.)
	vocal("Concrete","jog")
	t.check(z.memory>0. and not z.tracking,"night walk at the same point")
	g.zone.shift.set_time(840.)
	ground(P+Vector3.RIGHT*8.)
	reset(P,PI*.5)
	vocal("Concrete","land")
	t.check(z.memory>0. and not z.tracking,"hard landing with no gait beat")
	var mark=z.last_seen
	ground(P+Vector3.RIGHT*4.5)
	g.gait.last_beat=1
	e.listen_for_steps()
	t.check(z.last_seen==mark,"between contacts only the old mark is known")
	reset(P,PI*.5)
	g.gait.last_beat=0
	e.listen_for_steps()
	t.check(z.memory==0.,"changing an animation beat by itself is silent")
	g.jumped=true
	vocal("Concrete","sprint")
	g.jumped=false
	e.listen_for_steps()
	t.check(z.memory==0.,"air event cannot leak after landing")
	g.motor.seat=2
	vocal("Metal","sprint")
	g.motor.seat=-1
	e.listen_for_steps()
	t.check(z.memory==0.,"seated event cannot be replayed on exit")
	g.burden.factor=0.
func step(mode,moving=true):
	g.travel(DT,Vector2.UP if moving else Vector2.ZERO,mode=="walk",mode=="sprint")
	g.anim.advance(DT)
	e.listen_for_steps()

func walk_up(mode):
	g.play.posture(2 if mode=="crawl" else 1 if mode=="crouch" else 0,true)
	g.energy=100.;g.play.exhausted=false
	g.play.guarding=mode=="guard"
	var start=14.24 if mode in ["sprint","jog"] else 5.1
	g.yaw=PI*.5
	ground(P+Vector3.RIGHT*start)
	for i in 24:step(mode,false)
	reset(P,PI*.5)
	var contacts=0
	var registered=0
	var found=0.
	var turned=0.
	var first_sight=0.
	var limit=0.
	var ground_key=""
	var stamp=foot.events
	for i in 780:
		step(mode)
		if stamp!=foot.events:
			contacts+=1
			stamp=foot.events
			if e.foot_event==stamp:registered+=1
		if z.memory>0.:
			found=z.position.distance_to(g.pawn.position)
			limit=e.foot_radius()
			ground_key=foot.last_ground
			break
		z.tick(DT)
	for i in 130:
		step(mode,false)
		z.tick(DT)
		if turned==0. and absf(wrapf(z.rotation.y-PI*.5,-PI,PI))>.02:turned=z.position.distance_to(g.pawn.position)
		if z.tracking:
			first_sight=z.position.distance_to(g.pawn.position)
			break
	print("APPROACH ",mode," surface=",ground_key," contacts=",contacts," radius=",limit," heard=",found," turned=",turned," seen=",first_sight)
	t.check(contacts>=2 and registered==contacts and found>0. and found<=limit+.025,"physical step reaches back "+mode)
	t.check(ground_key=="Concrete" and turned>0. and first_sight>0. and first_sight<=z.visual_range()*1.14+.02,"turn before reacquiring "+mode)
	var count=foot.events
	for i in 32:step(mode,false)
	t.check(count==foot.events,"no repeated contact after stopping "+mode)
	g.play.guarding=false
	return found

func gait():
	var measured=[]
	for mode in ["sprint","jog","walk","crouch","crawl"]:
		measured.append(walk_up(mode))
	t.check(measured[0]>measured[1] and measured[1]>measured[2] and measured[2]>measured[3] and measured[3]>measured[4],"actual first contact order from behind")
	walk_up("guard")
	g.play.posture(0,true)
	reset(P,PI*.5)
	ground(P+Vector3.RIGHT*2.45)
	g.gait.next_contact=0.
	g.play.guarding=false
	step("jog")
	var old=foot.events
	for i in 5:step("sprint" if i%2==0 else "jog")
	t.check(foot.events==old and e.foot_event==old,"rapid gait switching is rate limited for both listeners")
	reset(P,PI*.5)
	var wall=g.zone.collide(g.zone,P+Vector3(1.,1.,0.),Vector3(.14,2.,3.))
	ground(P+Vector3.RIGHT*6.4)
	await t.wait_frames(2)
	vocal("Concrete","jog",1.)
	z.rotation.y=-PI*.5
	z.tick(DT)
	t.check(not z.tracking and z.memory==0.,"solid wall interrupts distant steps and sight")
	ground(P+Vector3.RIGHT*1.91)
	vocal("Concrete","jog",1.)
	var point=z.last_seen
	ground(P+Vector3.RIGHT*4.6+Vector3.BACK*.41)
	z.tick(DT)
	t.check(not z.tracking and z.memory>0. and z.last_seen==point and point!=g.pawn.position,"muffled close footstep is only a position")
	wall.free()

func field():
	# Probe real collider tags and a real jump. The synthetic matrix above
	# exercises the individual thresholds independently of surface discovery.
	g.play.posture(0,true);g.play.guarding=false
	g.yaw=PI*.5;g.jumped=false;g.lock=""
	var start=P+Vector3.RIGHT*5.6
	var deck=g.zone.collide(g.zone,start+Vector3.DOWN*.026,Vector3(4.,.18,3.))
	await t.wait_frames(2)
	for surface in ["metal","steel","wood","plank","concrete","tile","asphalt","stone","brick"]:
		var expect="Metal" if surface in ["metal","steel"] else "Wood" if surface in ["wood","plank"] else "Stone" if surface in ["stone","brick"] else "Concrete"
		deck.set_meta("surface",surface)
		ground(start+Vector3.UP*.066)
		for i in 26:step("jog",false)
		reset(P,PI*.5)
		var before=foot.events
		for i in 9:
			step("jog")
			if foot.events>before:break
		t.check(foot.events==before+1 and foot.last_ground==expect and is_equal_approx(foot.last_factor,foot.GROUND[expect]),"floor collider "+surface+" = "+expect)
		t.check((z.memory>0.)==(expect=="Metal"),"floor sound at 5.6 metres "+surface)
	deck.free()
	await t.wait_frames(2)
	reset(P,PI*.5)
	ground(P+Vector3.RIGHT*8.3)
	for i in 20:step("jog",false)
	var counter=foot.events
	var height=0.
	g.play.jump_or_climb()
	for i in 160:
		step("jog",false)
		if g.jumped:height=maxf(height,g.pawn.position.y-P.y)
		elif height>0.:break
	print("LEAP height=",height," noise=",foot.last_motion," events=",foot.events-counter)
	t.check(height>.65 and not g.jumped and g.pawn.is_on_floor() and foot.events==counter+1 and foot.last_motion=="stride/land","one audible landing, no airborne beats")
	t.check(z.memory>0. and not z.tracking and z.last_seen==g.pawn.position,"real landing alerts walker at 8.3m")
	var wall=g.zone.collide(g.zone,P+Vector3(2.2,1.,0.),Vector3(.24,2.1,5.))
	await t.wait_frames(3)
	ground(P+Vector3.RIGHT*4.8)
	reset(P,PI*.5)
	g.play.guarding=true
	for i in 210:step("guard")
	var stalled=foot.events
	var last=g.pawn.position
	for i in 135:step("guard")
	t.check(stalled>counter+1 and g.pawn.position.distance_to(last)<.03 and foot.events==stalled,"shuffling against a wall stops making noise")
	g.play.guarding=false;wall.free()
	await t.wait_frames(2)
	# A quiet player who leaves the area isn't followed through the fog.
	ground(P+Vector3.RIGHT*4.5)
	reset(P,PI*.5)
	vocal("Concrete","jog")
	var mark=z.last_seen
	ground(P+Vector3.BACK*17.3)
	var fixed=true
	for i in 450:
		z.tick(DT)
		if z.last_seen!=mark or z.tracking:fixed=false
		if z.state=="idle":break
	t.check(fixed and z.position.distance_to(mark)<1. and z.state=="idle" and z.memory==0.,"walks to the footprint and stops after losing contact")

func door():
	# The clinic leaf is a real door, not a test wall.
	var door_at=M.ORIGIN+M.DOORS[M.CLINIC]
	g.pawn.position=door_at+Vector3.BACK*2.
	g.region.ensure(g)
	await t.wait_frames(3)
	g.play.posture(0,true)
	g.play.guarding=false;g.play.slow=false;g.run=false
	ground(door_at+Vector3.BACK*2.+Vector3.UP*.014)
	var at=door_at+Vector3.FORWARD*2.1+Vector3.UP*.014
	for open in [false,true,false]:
		if g.region.port.opened[M.CLINIC]!=open:g.region.port.toggle(M.CLINIC)
		g.region.port.tick(g,.9)
		await t.wait_frames(3)
		reset(at,PI)
		z.tick(DT)
		t.check(z.tracking==open,"clinic door visual state "+str(open)+" angle "+str(g.region.port.angles[M.CLINIC]))

func run():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE AND --coast REQUIRED");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g
	await t.wait_frames(8)
	g.set_physics_process(false)
	g.first=true;g.active="";g.lock="";g.jumped=false
	g.zone.shift.set_day(10);g.zone.shift.set_time(840.)
	g.zone.shift.set_weather(g,0,true)
	g.zone.shift.ice=0.;g.zone.shift.snow_depth=0.
	g.pawn.position=P+Vector3.RIGHT*10.
	g.region.ensure(g)
	await t.wait_frames(4)
	foot=g.zone.steps
	e.reset();e.active=true
	z=e.spawn(0,P)
	t.check(e.mob.size()==1 and not e.practice and g.portrait_stage==null,"isolated walker")
	vision()
	surfaces()
	await gait()
	await field()
	await door()
	t.check(not FileAccess.file_exists("user://tishina_auto.json"),"no changes to survival profile")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
