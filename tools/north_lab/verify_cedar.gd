extends "res://verify_motor.gd"
# Disposable profile. Travel from pump 8 using the same collision and driving
# paths as the preview. Only the save fixtures and encounter trials teleport.
const FILE="user://cedar_trip.json"
var post

func go(point:Vector3):
	var delta=point-M.ORIGIN
	t.check(walk(delta.x,delta.z),"walk to "+str(point-post.DOOR))

func pickup(id):
	var p=post.STOCK[id][1]
	t.check(g.drops[id].is_visible_in_tree() and g.drops[id].position.distance_to(p)<.01,"on shelf "+id)
	use(id,p+Vector3.UP*g.drop_height(id)*.5)
	t.check(g.owns(id) and not g.drops[id].visible and g.ui.icon_for(id)!=null,"pick up "+id)

func collect():
	approach(18.15,12.26)
	pickup("log_cedar")
	approach(19.05,12.26)
	pickup("pole_cedar")
	g.use("pole_cedar")
	t.check(g.slots.pole_cedar=="used" and g.wild.twigs==2,"two twigs")
	approach(19.86,12.26)
	pickup("lighter_cedar")
	t.check(g.life.has_lighter() and post.goals(g).slice(0,3)==[true,true,true],"station supplies complete")

func deliver():
	approach(14.26,12.32);approach(14.26,10.367)
	action("2",Vector3(-.915,.88,-.367))
	action("seat0",Vector3(-.69,.796,-.367))
	t.check(m.seat==0,"enter station wagon")
	if m.seat!=0:return false
	for i in 300:
		m.drive(g,DT,Vector2.UP,false)
		if m.position.z-b.z>=20.:break
	for i in 230:
		m.drive(g,DT,Vector2(-1.,-.35),false)
		if absf(wrapf(m.heading+PI*.5,-PI,PI))<.08:break
	print("TURN ",m.position," ",m.heading," ",m.speed)
	for i in 2300:
		var error=m.heading-atan2(-9.,-(-2260.-m.position.z))
		var wheel=atan(2.*2.78*sin(error)/9.)
		var turn=clampf(wheel/lerpf(.54,.235,absf(m.speed)/18.),-1.,1.)
		m.drive(g,DT,Vector2(turn,-1.),false)
		if i%18==0:g.region.tick(g,.3)
		if m.position.x>=4112.:break
	for i in 180:m.drive(g,DT,Vector2.ZERO,true)
	print("PARK ",m.position," ",m.fuel," ",m.speed)
	t.check(m.position.distance_to(post.DOOR+Vector3(0,0,22))<10. and m.fuel>0. and m.fuel<2. and absf(m.speed)<.1,"brake by the clinic on ice")
	exit_car()
	t.check(m.seat==-1 and g.pawn.collision_layer!=0,"leave at clinic")
	return m.seat<0 and g.pawn.position.distance_to(post.DOOR)<40.

func swing():
	use("cedar",post.leaf.to_global(Vector3(1.04,1.16,0.)))
	post.tick(g,1.)
	await t.wait_frames(2)

func warm_room():
	var d=post.DOOR
	go(d+Vector3(0,0,4.))
	go(d+Vector3(0,0,1.46))
	t.check(not g.life.enclosed() and not post.opened,"cold porch")
	await swing()
	t.check(post.opened and post.angle>1.52,"open clinic")
	if not post.opened:return
	go(d+Vector3(0,0,-2.22))
	t.check(g.life.enclosed() and post.visited,"enter through the doorway")
	var draft=g.kit.ambient(true)
	await swing()
	t.check(not post.opened and post.angle<.02 and g.kit.ambient(true)>draft+2.,"cut the draft")
	go(d+Vector3(-1.74,0,-4.85));pickup("gauze_cedar")
	go(d+Vector3(-1.74,0,-7.85));pickup("kit_cedar")
	go(d+Vector3(0,0,-9.6));pickup("meds_cedar")
	go(d+Vector3(0,0,-6.))
	go(d+Vector3(3.27,0,-6.))
	t.check(g.life.nearby()==12 and g.life.stoves.size()==12,"independent thirteenth hearth")
	g.life.fire_action("light")
	t.check(not post.stove.on,"no fire without tinder")
	for key in ["tinder","log","light"]:g.life.fire_action(key)
	t.check(post.stove.on and post.stove.f==200. and g.wild.twigs==0 and g.slots.log_cedar=="used","light using station supplies")
	for i in 32:
		g.life.tick(.25);g.kit.tick(.25);post.tick(g,.25)
	print("HEAT ",post.state()," TEMP ",g.kit.temperature," GOALS ",post.goals(g))
	t.check(post.stove.f==192. and g.life.room_heat()>4. and g.life.warm(),"stove heats the room")
	t.check(g.kit.temperature>=36.5 and not post.goals(g).has(false),"all seven tasks done")
	t.press_key(KEY_TAB)
	t.check(g.inspection and g.ui.tips.text.contains("192"),"fuel panel shows the thirteenth fire")
	t.press_key(KEY_TAB)
	g.hp=30
	for row in [["gauze_cedar",45],["kit_cedar",80],["meds_cedar",92]]:
		g.use(row[0]);g.timeline(4.)
		t.check(g.hp==row[1] and g.slots[row[0]]=="used","treatment "+row[0])
		g.use(row[0]);g.timeline(4.)
		t.check(g.hp==row[1],"no duplicate charge "+row[0])

func save_checks():
	g.running_tests=true;g.field_test=false
	g.store_game(FILE)
	var d=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	t.check(d is Dictionary and d.has("cedar"),"clinic state saved")
	if not d is Dictionary:return
	var sample=d.duplicate(true)
	t.check(g.street.valid(sample) and g.play.load_state(sample),"valid cedar record")
	var at=g.pawn.position
	post.heat=0.;post.opened=true;post.stove.on=false
	g.pawn.position=Vector3(0.,0.,5.)
	g.region.ensure(g)
	t.check(not post.root and not post.stove.has("p"),"unload before restoring at hearth")
	g.restore(FILE)
	t.check(g.pawn.position.distance_to(at)<.03 and post.leaf and not post.opened,"restore inside clinic")
	t.check(post.stove.on and post.stove.f==192. and post.heat>.28 and post.stove.has("light") and post.stove.light.visible,"restore flame, fuel, light and residual heat")
	for key in ["heat","door","open","fire","fuel","ghost","partial","missing"]:
		var bad=d.duplicate(true)
		match key:
			"heat":bad.cedar.heat=-2.
			"door":bad.cedar.angle=2.
			"open":bad.cedar.open=1
			"fire":bad.cedar.fire.pop_back()
			"fuel":bad.cedar.fire[0]=0.
			"ghost":bad.scene.drops.log_cedar=[0,1,2]
			"partial":bad.items.erase("log_cedar")
			"missing":bad.erase("cedar")
		t.check(not g.street.valid(bad),"reject corrupt "+key)
	var old=d.duplicate(true)
	old.erase("cedar")
	old.erase("home06")
	old.opened.erase("can_cedar");old.loads.erase("pet_cedar")
	for id in g.region.cedar.home.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
		old.clothes.wet.erase(id);old.clothes.soles.erase(id)
	for id in post.STOCK:
		old.items.erase(id);old.scene.drops.erase(id)
	old.active="";old.quick.fill("")
	var legacy=JSON.stringify(old)
	var f=FileAccess.open(FILE,FileAccess.WRITE);f.store_string(legacy);f.close()
	var parsed=JSON.parse_string(legacy)
	t.check(g.street.valid(parsed) and g.play.load_state(parsed),"pre-clinic inventory migrates")
	g.restore(FILE)
	t.check(not post.stove.on and post.heat==0. and not g.life.enclosed() and g.pawn.position.distance_to(at)>5.,"relocate legacy player outside new stove")
	for id in post.STOCK:
		t.check(g.slots[id]=="world" and g.drops[id].position.distance_to(post.STOCK[id][1])<.01,"restore legacy supply "+id)
	t.check(FileAccess.get_file_as_string(FILE)==legacy,"preserve legacy file")
	var boarded=JSON.parse_string(legacy)
	var before=post.HEARTH
	boarded.motor.xyz=[before.x,before.y,before.z]
	boarded.motor.slope=[0.,0.];boarded.motor.yaw=0.
	boarded.motor.seat=0;boarded.motor.metres=6000.
	var driver=before+m.SEATS[0]
	boarded.p=[driver.x,driver.y,driver.z]
	t.check(g.street.valid(boarded),"old occupied car can be read")
	var moved=Vector3(boarded.motor.xyz[0],boarded.motor.xyz[1],boarded.motor.xyz[2])
	var occupant=Vector3(boarded.p[0],boarded.p[1],boarded.p[2])
	t.check(not post.inside(moved) and moved.distance_to(before)>3. and (moved+m.SEATS[0]).distance_to(occupant)<.01,"move old driver and car together")
	t.check(m.adapt(boarded),"relocated vehicle validates on next save")
	g.field_test=true;g.running_tests=false

func districts():
	t.press_key(KEY_F4)
	t.check(g.region.stop==16 and post.leaf and not post.opened,"survey at clinic")
	post.stove.merge({"f":4.,"on":true,"kind":true,"loaded":true},true)
	post.heat=.5
	g.life.sync_stove(post.stove)
	post.opened=true;post.tick(g,1.)
	t.press_key(KEY_F4)
	t.check(g.region.stop==2 and not post.root and not post.stove.has("light"),"offload physical stove")
	g.life.tick(2.)
	t.check(post.stove.on and post.stove.f==2. and post.heat>.5,"burn when unloaded")
	g.life.tick(4.)
	t.check(not post.stove.on and post.stove.f==0. and post.heat>.5,"natural burnout far away")
	t.press_key(KEY_F4)
	t.check(post.root and not post.leaf and g.life.nearby()==-1,"begin gradual load out of reach")
	post.stream(g,Vector2.ZERO)
	t.check(not post.root and not post.builder,"release during construction")
	t.press_key(KEY_F4)
	t.check(post.root and post.leaf and post.leaf.rotation.y>1.5 and not post.stove.light.visible,"immediate collision and retained door on arrival")
	post.opened=false;post.tick(g,1.)
	await t.wait_frames(3)

func pursue(z,limit):
	var before=g.encounter.incoming
	for i in limit:
		z.tick(DT)
		if g.encounter.incoming>before:return true
	return false

func patrol():
	var e=g.encounter
	t.press_key(KEY_F6)
	t.check(e.active and e.outposts.has("cedar_clinic") and e.outposts.has("cedar_road"),"indoor and roadside patrols")
	if not e.outposts.has("cedar_clinic") or not e.outposts.has("cedar_road"):return
	e.breathing_room=0.
	for outside in [false,true]:
		var z=e.outposts.cedar_road if outside else e.outposts.cedar_clinic
		var other=e.outposts.cedar_clinic if outside else e.outposts.cedar_road
		other.position=post.DOOR+Vector3(17.,.028,6.)
		post.opened=false;post.tick(g,1.)
		z.position=post.DOOR+(Vector3(-7.,.028,7.) if outside else Vector3(0.,.028,-5.83))
		g.pawn.position=post.DOOR+(Vector3(3.,.028,-5.) if outside else Vector3(5.,.028,9.))
		g.hp=100;e.recovery=0.
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(not pursue(z,240) and post.inside(z.position)!=post.inside(g.pawn.position),"closed door blocks pursuit "+str(outside))
		post.opened=true;post.tick(g,1.)
		await t.wait_frames(3)
		z.investigate(g.pawn.position)
		t.check(pursue(z,1700) and post.inside(z.position)==post.inside(g.pawn.position),"follow across porch "+str(outside))
		print("CHASE ",z.position-post.DOOR," PLAYER ",g.pawn.position-post.DOOR)
	t.press_key(KEY_F6)
	t.check(not e.active and e.mob.is_empty(),"end clinic trial")

func bench(clinic):
	var place=post.DOOR+post.CLINIC.SEAT if clinic else post.BASE+post.LANE.SEAT
	if clinic:
		go(post.DOOR+Vector3(2.61,0.,-9.29))
		go(post.DOOR+Vector3(5.375,0.,-9.83))
	else:
		g.pawn.position=place+Vector3(0.,-.501,-1.18)
		g.region.ensure(g)
		await t.wait_frames(3)
	g.first=true;g.energy=28.
	use("bench",place+Vector3.UP*.15)
	t.check(g.rest_seat.sitting and g.play.stance==1,"sit on bench "+str(clinic))
	if not g.rest_seat.sitting:return
	g.kit.clock=0.;g.kit.tick(.2)
	t.check(g.kit.shelter and g.region.covered(g.pawn.position) and not g.kit.outdoors,"roof blocks snowfall "+str(clinic))
	t.check(g.life.enclosed()==clinic,"only the clinic insulates the bench")
	for i in 90:g.rest_seat.tick(g,DT)
	g.camera_tick(.1)
	t.check(g.energy>40. and not g.hand_view.visible and g.cam.position.distance_to(place)<1.,"recover with lowered eye and no stray arms")
	t.press_key(KEY_V);g.camera_tick(.1)
	t.check(not g.first and g.actor.visible and g.cam.position.distance_to(place)>1.,"third person on bench")
	if clinic:
		exit_car()
	else:
		g.hp-=1;g.rest_seat.tick(g,.1)
	t.check(not g.rest_seat.sitting and not g.rest_seat.pose.seated and g.actor.position.is_zero_approx() and g.play.stance==0,"leave using F or incoming damage")
	t.check(g.life.nearby()<0,"no stove controls from bench")
	g.first=true

func trip():
	if not OS.get_cmdline_user_args().has("--cedar") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --cedar with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	post=g.region.cedar;port=g.region.port;m=g.motor;b=post.PUMP
	for i in 20:g.region.tick(g,DT)
	t.check(g.cedar_test and g.field_test and g.region.stop==15 and post.leaf!=null and m.body!=null,"stream from pump 8")
	t.check(not post.goals(g).has(true) and g.kit.temperature<36.,"start cold")
	g.first=true
	t.press_key(KEY_TAB);g.ui.show_tasks(true)
	t.check(g.ui.flags[6].text.contains("回温"),"clinic objectives")
	t.press_key(KEY_TAB)
	collect()
	if deliver():
		await t.wait_frames(3)
		g.first=true
		await warm_room()
		await bench(true)
		go(post.DOOR+Vector3(2.61,0.,-9.29))
		go(post.DOOR+Vector3(3.27,0.,-6.))
		save_checks()
	await districts()
	await patrol()
	await bench(false)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
