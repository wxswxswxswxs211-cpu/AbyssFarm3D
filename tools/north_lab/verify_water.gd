extends "res://verify_motor.gd"
const PLAN=preload("res://coast_plan.gd")
const PATH="user://only_tide.json"
const SOUTH=Vector3(5770.,-15.8,1519.62)
const NORTH=Vector3(6430.,-15.8,-3269.81)
var proof=""
var origin
var shell

func photo(key,from,at,zoom=53.,rider=false):
	if not proof or DisplayServer.get_name()=="headless":return
	var tr=g.cam.transform;var fov=g.cam.fov
	var visible=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.ui.hide();g.pawn.visible=rider;g.hand_view.hide()
	g.cam.fov=zoom;g.cam.look_at_from_position(from,at)
	for frame in 5:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("tide_"+key+".jpg"),.94)==OK,"frame "+key)
	g.cam.transform=tr;g.cam.fov=fov;g.pawn.visible=visible[1];g.ui.visible=visible[0];g.hand_view.visible=visible[2]
	# move_and_slide uses the rendering delta outside a physics tick. Resume
	# the simulation at a fixed physics boundary even after GPU readback.
	await physics_frame

func begin(at,angle=-PI*.5,offset=0.):
	origin=at
	if m.seat>=0:m.release(g)
	m.position=origin+Vector3(15.,.01,offset)
	m.heading=angle;m.slope=Vector2.ZERO;m.speed=0.;m.steer=0.
	m.opened.fill(false);m.angles.fill(0.)
	m.distance=4902.;m.fuel=7.5;m.parts.fill(true)
	for id in m.IDS:g.slots[id]="used"
	m.water.restore(m,{})
	g.pawn.position=m.position+Vector3.LEFT*3.
	g.kit.previous=g.pawn.position;g.refresh();g.region.ensure(g)
	m.stream(g);m.sync_body();m.sit(g,0);m.tick(1.)
	g.zone.shift.set_time(968.);g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	g.region.weather(g);g.camera_tick(.1)
	await t.wait_frames(3)

func motion(command,stop=false,delta=DT):
	m.drive(g,delta,command,stop)
	m.tick(delta);g.region.tick(g,delta)

func shallow(sign_,angle=0.):
	await begin(SOUTH,-PI*sign_*.5+angle,-1.12 if angle<0. else 0.)
	var forward=Vector2.UP*sign_
	var dry=true;var peak=0.
	for i in 1050:
		var x=m.position.x-origin.x
		if x>46.5:break
		if x>33. and x<44.:
			dry=dry and m.water.stage()==0
		motion(forward if absf(m.speed)<2.55 else Vector2.ZERO)
		peak=maxf(peak,m.water.depth)
		if i>20 and m.speed==0.:break
	for i in 60:motion(Vector2.ZERO,true)
	peak=maxf(peak,m.water.depth)
	print("RAMP in ",sign_," yaw ",angle," at ",m.position-origin," peak ",peak," stage ",m.water.stage()," ",g.note)
	t.check(dry,"raised ramp over submerged ground stayed dry")
	t.check(m.position.x-origin.x>46.3 and m.water.depth>.07 and m.water.depth<.7 and not m.water.stopped,"wheels in water, power intact")
	if sign_==1. and not angle:
		await photo("wade",origin+Vector3(52.,.673,-4.41),m.position+Vector3.UP*.8)
	for i in 780:
		motion(-forward if absf(m.speed)<3.85 else Vector2.ZERO)
		if m.position.x-origin.x<25.:break
	for i in 55:motion(Vector2.ZERO,true)
	t.check(m.position.x-origin.x<27. and m.water.stage()==0 and m.water.dose==0. and m.ready_to_move(),"recover from shallow water")
	print("RAMP out ",m.position-origin)

func damaged():
	await begin(SOUTH)
	g.slots.petrol_11="car4"
	g.region.stations.litres.petrol_11=.738
	g.refresh()
	m.lamps=true;m.sync_body()
	var spray=g.region.tide.wheel_count
	await photo("approach",origin+Vector3(8.,3.659,-2.88),origin+Vector3(34.,.29,.819),59.)
	var warnings=[]
	var coasted=0.
	var counter=0
	for i in 780:
		motion(Vector2.UP)
		counter+=1
		if not warnings.has(m.water.stage()):warnings.append(m.water.stage())
		if m.water.stopped:
			coasted=absf(m.speed)
			break
		if i>20 and m.speed==0.:break
	print("DEPTH cut ",m.position-origin," v ",coasted," stages ",warnings," time ",counter/60.," ",g.note)
	t.check(g.region.tide.wheel_count>spray and g.region.tide.wheel_count<=spray+2,"one spray at front contact, no repeated bursts")
	t.check(m.water.stopped and not m.water.failed and warnings.has(1) and warnings.has(2),"warning before water locks engine")
	var last=m.fuel
	for i in 100:
		motion(Vector2.UP)
		if m.speed==0.:break
	t.check(m.speed==0. and last==m.fuel and m.rpm==0. and m.gear==0,"drag stops unpowered wagon without spending fuel")
	t.check(m.water.dose>0. and not m.water.failed,"partial water damage")
	print("DEPTH rest ",m.position-origin," exposure ",m.water.dose," cabin ",g.Sea.submerged(g))
	await photo("deep",m.position+Vector3(5.27,1.978,4.59),m.position+Vector3.UP*.93)
	g.store_game(PATH)
	var partial=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	t.check(partial is Dictionary and g.street.valid(partial.duplicate(true)),"readable submerged car")
	var standby=m.water.dose
	m.water.dose=0.
	g.restore(PATH)
	t.check(m.seat==0 and absf(m.water.dose-standby)<.0001 and m.water.stopped,"exposure persisted")
	for i in 280:
		motion(Vector2.UP)
		g.kit.tick(DT)
	t.check(m.water.failed and not m.lamps and not m.ready_to_move() and m.speed==0.,"long immersion is terminal")
	t.check(g.kit.wet.values().max()>55.,"water enters below the seats")
	g.ui.redraw_bag();g.ui.dashboard.dials.read(m)
	t.check(g.ui.health.text.contains("车厢进水") and g.ui.dashboard.dials.issue=="报废","flooded dashboard and thermal status")
	t.press_key(KEY_L)
	t.check(not m.lamps and m.water.instrument()=="报废","damaged electrics stay off")
	g.store_game(PATH)
	shell=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var bytes=FileAccess.get_file_as_bytes(PATH)
	t.check(shell is Dictionary and g.street.valid(shell.duplicate(true)) and shell.motor.water.wreck,"wreck readable")
	m.water.failed=false;m.water.dose=0.;m.fuel=.49
	g.restore(PATH)
	t.check(m.water.failed and m.fuel>1. and not m.ready_to_move() and bytes==FileAccess.get_file_as_bytes(PATH),"wreck still inert after restore with fuel")
	t.check(g.slots.petrol_11=="car4" and g.region.stations.litres.petrol_11==.738 and m.storage.access(g),"sealed cargo persists")
	for error in ["exposure","missing","over","mismatch","invalid","dry","lights","abyss"]:
		var bad=shell.duplicate(true)
		match error:
			"exposure":bad.motor.water.exposure="1"
			"missing":bad.motor.erase("water")
			"over":bad.motor.water.exposure=19.
			"mismatch":bad.motor.water.wreck=false
			"invalid":bad.motor.water.wreck=1
			"dry":bad.motor.xyz[0]=10.
			"lights":bad.motor.lights=true
			"abyss":bad.motor.xyz[1]=-70.
		t.check(not g.street.valid(bad),"reject bad submerged data "+error)
	var pos=m.position
	for i in 4:
		if i:
			m.release(g);m.sit(g,i);m.tick(1.)
		for j in 10:motion(Vector2.DOWN)
		t.check(m.position==pos and m.seat==i,"passenger stays in actual cabin "+str(i))
		exit_car()
		var delta=g.pawn.position.distance_to(pos)
		print("EXIT ",i," displacement ",delta," feet ",g.pawn.position-origin)
		t.check(m.seat==-1 and delta<2.6 and delta>1.4 and g.pawn.collision_layer!=0,"no shore teleport "+str(i))
		for j in 15:
			g.travel(DT,Vector2.ZERO,false,false)
			g.region.tick(g,DT)
		t.check(g.pawn.position.distance_to(pos)<3. and g.pawn.position.y>PLAN.SEA-1.49,"remain beside car "+str(i))
	# All four side doors are pinned. The rear path is separately swept.
	var walls=[]
	for sign_ in [-1.,1.]:
		var wall=g.zone.collide(g.zone,m.matrix()*Vector3(sign_*1.635,1.,0.),Vector3(3.86,3.,.25))
		wall.force_update_transform()
		walls.append(wall)
	m.sit(g,0);m.tick(1.)
	exit_car()
	var rear=m.matrix().affine_inverse()*g.pawn.position
	t.check(m.seat<0 and rear.z>2.9 and rear.z<3.15 and m.opened[1],"escape through rear if both sides pinned")
	m.tick(1.)
	for wall in walls:wall.free()
	t.check(m.storage.access(g) and g.slots.petrol_11=="car4","ready to salvage at rear hatch")
	var saved_at=g.pawn.position
	g.pawn.position=g.START;g.region.ensure(g)
	t.check(not m.body,"wreck streamed away")
	g.pawn.position=saved_at;g.region.ensure(g)
	t.check(m.body and m.water.failed and not m.ready_to_move() and g.slots.petrol_11=="car4","inert and no lost cargo on return")
	t.head(saved_at,PI*.5,-.16)
	t.press_key(KEY_TAB)
	var slot=g.bag_slot()
	t.check(g.inspection and m.storage.access(g) and g.move_item("petrol_11",slot),"take back spare jug through actual Tab after immersion")
	t.check(g.owns("petrol_11") and g.region.stations.litres.petrol_11==.738 and "car4" not in g.slots.values(),"salvaged once with exact fuel")
	t.press_key(KEY_TAB)
	for j in 1480:
		g.travel(DT,Vector2.UP,true,false)
		g.region.tick(g,DT)
		if g.pawn.position.x<origin.x+36.:break
	print("FOOT back to ",g.pawn.position-origin)
	t.check(g.pawn.position.x<origin.x+38. and g.pawn.position.y>PLAN.SEA+.9,"walk back up slip without relocation")

func crossing():
	await begin(NORTH)
	t.check(m.body and g.region.landmarks.has(17),"north slip instantiated")
	m.leave(g)
	var shore=NORTH+Vector3(56.,-3.36,-2.)
	g.pawn.position=shore;g.pawn.velocity=Vector3.ZERO;g.kit.previous=shore
	g.yaw=PI*.5;g.pitch=0.
	for j in 60:
		g.travel(DT,Vector2.ZERO,false,false);g.region.tick(g,DT)
		g.camera_tick(DT)
	t.check(g.anim.current_animation=="stride/tread" and g.pawn.position.distance_to(shore)<.38,"tread in place instead of snapping to land")
	g.first=true;g.camera_tick(DT)
	t.check(g.cam.position.y>PLAN.SEA+.16 and not g.hand_view.visible,"first-person surface and hands")
	g.first=false
	var moved=false
	for j in 820:
		g.travel(DT,Vector2.UP,false,false)
		g.region.tick(g,DT);g.camera_tick(DT)
		if j==50:
			moved=g.anim.current_animation=="stride/paddle"
			await photo("swim",g.pawn.position+Vector3(-2.6,1.899,-2.3),g.pawn.position+Vector3.UP*1.317,42.,true)
		if g.pawn.position.x<NORTH.x+44.:break
	t.check(g.region.tide.water_count>=3 and not g.region.tide.person_visible,"stroke and wade audio only near water")
	g.region.tide.stop()
	t.check(not g.region.tide.stroke.stream and not g.region.tide.wheel.stream,"stopped contact effects")
	t.check(moved and g.pawn.position.x<NORTH.x+44.1 and not g.Sea.swimming(g),"swim to wade transition")
	print("SWIM end ",g.pawn.position-NORTH," ",g.anim.current_animation)

func bridge():
	var bridge_head=Vector3(SOUTH.x,SOUTH.y,1500.)
	await begin(bridge_head)
	var clear=true
	for i in 580:
		motion(Vector2.UP if absf(m.speed)<6. else Vector2.ZERO)
		clear=clear and m.water.depth==0. and not m.water.failed
		if m.position.x>bridge_head.x+57.:break
	var p=m.position
	t.check(clear and p.x>bridge_head.x+52. and g.region.ground_at(p.x,p.z)<PLAN.SEA and p.y>PLAN.SEA+2.,"concrete jetty over deep seabed is not water")
	var legacy=m.record()
	legacy.erase("water")
	t.check(m.water.valid(legacy),"pre-water save on deck")
	var support=g.zone.collide(g.zone,m.matrix()*Vector3(-1.66,1.,0.),Vector3(2.91,2.,.385))
	support.force_update_transform()
	for i in 60:motion(Vector2.ZERO,true)
	support.position=m.matrix()*Vector3(-1.66,1.,0.);support.force_update_transform()
	m.leave(g)
	t.check(m.seat<0 and (m.matrix().affine_inverse()*g.pawn.position).x>0.,"exit on clear side of blocked driver doors")
	support.free()

func coast(z):
	var shore=PLAN.shore(z)
	var start=Vector3(shore-14.,0.,z)
	m.release(g);g.pawn.position=start
	g.region.ensure(g)
	await t.wait_frames(3)
	start.y=g.region.ground_at(start.x,start.z)+.012
	var dx=Vector3.RIGHT*1.39
	var dz=Vector3.BACK*.81
	var samples=[]
	for p in [start+dx-dz,start+dx+dz,start-dx-dz,start-dx+dz]:samples.append(g.region.ground_at(p.x,p.z))
	m.position=start;m.slope=Vector2(atan2((samples[0]+samples[1]-samples[2]-samples[3])*.5,2.78),atan2((samples[1]+samples[3]-samples[0]-samples[2])*.5,1.62))
	m.heading=-PI*.5;m.fuel=5.;m.steer=0.;m.speed=0.
	m.water.restore(m,{});m.stream(g);m.sync_body();m.sit(g,0);m.tick(1.)
	t.check(is_instance_valid(m.body),"car streamed to beach "+str(z))
	for i in 1300:
		motion(Vector2.UP if absf(m.speed)<1.7 else Vector2.ZERO)
		if m.water.depth>.31 or (m.speed==0. and i>12):break
	for i in 35:motion(Vector2.ZERO,true)
	print("BEACH ",z," ",start," end ",m.position," depth ",m.water.depth," ",g.note)
	t.check(m.water.depth>.25 and m.water.depth<.62 and not m.water.stopped,"enter natural shallows "+str(z))
	for i in 960:
		motion(Vector2.DOWN if absf(m.speed)<2.9 else Vector2.ZERO)
		if m.water.depth==0. and m.position.x<start.x+2.:break
	for i in 35:motion(Vector2.ZERO,true)
	t.check(m.water.depth==0. and m.position.x<start.x+2.5,"leave natural shallows "+str(z))
	m.leave(g)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists(PATH) or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	await shallow(1.)
	await shallow(-1.)
	await shallow(1.,-.065)
	await damaged()
	await crossing()
	await bridge()
	await coast(748.)
	await coast(-961.)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
