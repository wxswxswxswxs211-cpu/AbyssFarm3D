extends SceneTree
var g
var t=preload("res://checks.gd").new()
func _initialize():call_deferred("start")
func start():
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE ONLY");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(3)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"ordinary new game without character selection")
	await t.wait_frames(4)
	t.check(g.identity.locked and g.active=="" and g.pawn.position.distance_to(g.START)<.1,"empty-handed on shop street")
	await run()
	g.set_physics_process(false)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()

const FIRE=["sling1","sling2","pistol","double12"]
const SUPPLY=["mag9","ammo9","buck12","slug12","bird12"]
const HAND=["utility","tool_fire_axe","cleaver","paring","tool_baseball_bat","lug","folding","hunter"]
# Track usefulness and access. Movement watchdogs only catch a stuck bot.
var armed=false
var ready=false
var frames=[]
var then=0
var region=""
var seen={}
var peak=0
var chasing=0
var failed=false
var carried=[]
var ranged=""
func sample():
	var us=Time.get_ticks_usec()
	if then>0:frames.append(float(us-then)*.001)
	then=us
func threat():
	var active=0
	var visible=0
	for id in g.encounter.residents:
		var z=g.encounter.residents[id]
		if z.hp<=0 or z.position.distance_to(g.pawn.position)>32.:continue
		if z.tracking or z.memory>0. or z.state not in ["idle","walk"]:active+=1
		var head=z.position+Vector3.UP*z.voice.position.y
		if g.cam.is_position_in_frustum(head) and g.cast(g.cam.position,head).is_empty():
			seen[id]=true;visible+=1
	peak=maxi(peak,visible)
	chasing=maxi(chasing,active)
func key(code,pressed):
	var e=InputEventKey.new()
	e.keycode=code;e.pressed=pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func tap(code):
	key(code,true);key(code,false)
func wait_for_hands():
	for i in 300:
		await physics_frame
		if not g.lock and not g.guns.mode:return
	print("BUSY ",g.lock,g.guns.mode)
	failed=true
func move(x,z):
	if failed:return
	var dest=Vector3(x,0,z)
	key(KEY_W,true)
	for n in 380:
		var dir=(dest-g.pawn.position).slide(Vector3.UP)
		if dir.length()<.09:break
		g.yaw=atan2(-dir.x,-dir.z);g.pitch=-.133
		await physics_frame
		if n%6==0:threat()
		if n==379:
			print("BLOCKED ",g.pawn.position," to ",dest," hp ",g.hp," standing ",g.pawn.is_on_floor())
			failed=true
	key(KEY_W,false)
	await physics_frame
func face(pt):
	var v=g.eye().direction_to(pt)
	g.yaw=atan2(-v.x,-v.z)
	g.pitch=asin(v.y)
	for n in 3:await physics_frame
func interact(k,pt):
	await face(pt)
	print("AIM ",k," at ",g.pawn.position," got ",g.focused())
	if g.focused()!=k:
		failed=true;return
	tap(KEY_F)
	await wait_for_hands()
func take(id):
	if failed:return
	var model=g.WORLD[id][1]
	await interact(id,g.drops[id].position+Vector3.UP*g.drop_height(id)*.5)
	if not g.owns(id):
		print("CANNOT COLLECT ",id," at ",g.pawn.position," ",g.note)
		failed=true;return
	carried.append(id)
	if model in HAND and not armed:
		g.kit.select(id)
		if g.active==id:armed=true
	if model in FIRE and not ranged:ranged=id
	if ranged and not ready:
		if g.active!=ranged:
			g.kit.select(ranged)
			await wait_for_hands()
		var guns=g.guns
		var i=guns.equipped
		var a=guns.supply.state(g,guns.ammo,i)
		if a.rounds==0 and not guns.supply.check(g,guns.ammo,i,false):
			tap(KEY_R)
			await wait_for_hands()
		if a.rounds>0:
			ready=true
			armed=true
	print("COLLECT ",id," armed=",armed," gun_ready=",ready)
func scan():
	if failed:return
	var ids=[]
	for id in g.WORLD:
		if g.WORLD[id][1] in FIRE+SUPPLY+HAND and g.near(id) and g.drops[id].visible:ids.append(id)
	for id in ids:await take(id)
func home(idx):
	var node=g.street.doors[idx].body.get_parent()
	var x=node.global_position.x
	var z=node.global_position.z
	var sign_z=1 if idx<4 else -1
	var road=6.14 if idx<4 else 19.86
	if idx==2:
		await move(6.51,7.98)
		await move(6.51,2.89)
		await move(x,2.89)
	elif idx<4:
		await move(2.045,road)
		await move(x,road)
		await move(x,z+5.*sign_z)
	else:
		await move(1.01,14.7)
		await move(1.01,road)
		await move(x,road)
		await move(x,z+5.*sign_z)
	if failed:return
	await interact("home:"+str(idx),Vector3(x,1.15,z+3.5*sign_z))
	await move(x,z+2.1*sign_z)
	await scan()
	await move(x-1.63*sign_z,z+1.12*sign_z)
	await scan()
	if idx==6 or idx==1:
		await move(x,z+1.37*sign_z)
		await move(x,z-1.8*sign_z)
		await move(x+1.06*sign_z,z-1.87*sign_z)
		await scan()
func shop():
	await move(2.045,5.59)
	await interact("door",g.zone.FRONT)
	await move(2.045,1.19)
	await move(-.41,.45)
	await scan()
	await move(-.69,2.01)
	await scan()
	await move(-1.27,1.65)
	await scan()
func run():
	for n in 6:await process_frame
	if not g.first:tap(KEY_V)
	await physics_frame
	t.check(g.first and g.encounter.active,"first-person, normal threats")
	process_frame.connect(sample)
	var routes=["shop","east","south","west","orchard"]
	var idx=[-1,2,6,1,7]
	for i in routes.size():
		if not g.flags.has("--walk-"+routes[i]):continue
		region=routes[i]
		if idx[i]<0:await shop()
		else:await home(idx[i])
	process_frame.disconnect(sample)
	await physics_frame
	t.check(region!="" and not failed and g.hp>0,"walk and collect "+region)
	frames.sort()
	print("SUMMARY ",region," hp=%d seen=%d together=%d chase=%d"%( [g.hp,seen.size(),peak,chasing])," items ",carried," ids ",seen.keys())
	if frames:print("FRAMES ",region," n=%d p50=%.2f p95=%.2f p99=%.2f worst=%.2f"%[frames.size(),frames[frames.size()/2],frames[int(frames.size()*.95)],frames[int(frames.size()*.99)],frames.back()])

	if not g.WORLD.has("pistol_home"):return # compare against archived versions
	var expected={"shop":["knife","axe"],"east":["pistol","mag9","ammo9_home"],"west":["cleaver_home"],"south":["double12","buck12"],"orchard":["bat_home"]}
	t.check(armed and expected.has(region) and expected[region].all(func(id):return id in carried and (g.owns(id) or g.guns.in_use(id))),"route yields usable weapon "+region)
	if region in ["east","south"]:
		var f=g.guns
		if f.equipped<0:
			t.check(false,"no equipped firearm");return
		var a=f.supply.state(g,f.ammo,f.equipped)
		var n=a.rounds
		g.yaw=PI if region=="east" else 0.
		g.pitch=-.015
		for i in 30:await physics_frame
		for down in [true,false]:
			var event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
			Input.parse_input_event(event);Input.flush_buffered_events()
		await physics_frame
		t.check(ready and n>0 and a.rounds==n-1,"live trigger after collecting matching ammunition "+region+" "+g.note)
