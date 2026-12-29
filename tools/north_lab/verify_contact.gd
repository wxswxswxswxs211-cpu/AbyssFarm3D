extends "res://verify_motor.gd"
const LANE=M.ORIGIN+Vector3(539.,.028,-1.6)
var e
var proof=""
var last=Vector3.ZERO

func park(velocity,angle=0.):
	m.release(g);e.reset()
	g.pawn.position=LANE+Vector3.LEFT*3.
	m.heading=PI*.5+angle;m.position=LANE;m.slope=Vector2.ZERO;m.steer=0.
	m.opened.fill(false);m.angles.fill(0.);m.parts.fill(true)
	m.distance=4902.;m.fuel=8.;m.water.restore(m,{})
	for id in m.IDS:g.slots[id]="used"
	g.kit.previous=g.pawn.position;g.refresh();g.region.ensure(g)
	m.stream(g);m.sync_body();m.sit(g,0);m.tick(1.)
	g.zone.shift.set_time(914.);g.zone.shift.set_weather(g,0,true);g.zone.paint_sky()
	g.region.weather(g);g.camera_tick(.1)
	m.speed=velocity
	m.sound_delay=20.

func person(x,kind=0,gap=3.5,y=.004):
	var point=m.matrix()*Vector3(x,y,-gap*signf(m.speed))
	var z=e.spawn(kind,point)
	z.force_update_transform()
	return z

func frame_(accel=0.,step=DT,brake=false):
	m.drive(g,step,Vector2(0.,-accel),brake)
	m.tick(step);e.noise.tick(step)
	for z in e.mob:
		if z.state in ["down","dead"]:z.tick(step)

func snap(key,view,aim):
	if not proof or DisplayServer.get_name()=="headless":return
	var tr=g.cam.transform;var fov=g.cam.fov
	var visible=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	g.cam.fov=42.;g.cam.look_at_from_position(view,aim)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("road_"+key+".jpg"),.94)==OK,"frame "+key)
	g.cam.transform=tr;g.cam.fov=fov;g.pawn.visible=visible[1];g.ui.visible=visible[0];g.hand_view.visible=visible[2]
	await physics_frame

func straight():
	park(9.)
	var z=person(0.)
	var far=person(-1.38,0,3.6)
	e.active=true
	var witness=person(.8,0,16.)
	var old_hp=g.hp
	for i in 60:
		frame_()
		if z.state=="down":break
	t.check(z.state=="down" and z.hp>0 and z.hp<100 and z.traffic.impacts==1 and z.collision_layer==0,"body hit interrupts target and keeps the car moving")
	t.check(m.speed>7. and m.contacts.pulse>0. and g.hp==old_hp,"momentum and seat protection")
	t.check(e.noise.latest=="bump" and witness.memory>0.,"one local thump heard down the street")
	for i in 4:frame_()
	await snap("impact",LANE+Vector3(-5.28,1.08,-5.29),LANE+Vector3(-2.48,.8,0.))
	for i in 57:frame_()
	print("CENTRE relative ",m.matrix().affine_inverse()*z.position," hp ",z.hp," drift ",z.traffic.drift," state ",z.state," rolls ",z.traffic.rolls)
	t.check(z.traffic.rolls==0 and z.traffic.impacts==1 and z.traffic.drift>.21 and z.phase==1.,"clear between axles is a knockdown only")
	t.check(far.hp==100 and not far.traffic.touching,"near miss outside mirror")
	await snap("clear",LANE+Vector3(-4.74,1.5,-5.96),LANE+Vector3(-6.22,.48,0.))
	for i in 194:frame_(0.,DT,true)
	t.check(z.state=="chase" and z.memory>0. and z.collision_layer==2 and z.collision_mask==3 and not z.traffic.touching,"wounded target stands up with collision and resumes chase")
	await snap("rise",LANE+Vector3(-5.61,1.3,-5.85),LANE+Vector3(-6.22,.94,0.))

func tracks():
	for kind in 6:
		for dir in [-1.,1.]:
			park(15.*dir if dir>0. else -6.5)
			var side=1. if kind%2 else -1.
			var z=person(.81*side,kind)
			var before=m.contacts.tire_hits.duplicate()
			var expected=kind%2+(2 if dir<0. else 0)
			for i in 87:
				frame_(dir)
				if z.traffic.rolls>0:break
			print("TRACK ",kind," dir ",dir," motion ",m.position-LANE," HP ",z.hp," hits ",z.traffic.impacts," rolls ",z.traffic.rolls," wheel ",expected)
			t.check(z.traffic.impacts==1 and z.traffic.rolls==1 and m.contacts.tire_hits[expected]==before[expected]+1,"correct leading tyre "+str(expected)+" type "+str(kind))
			t.check(m.speed*dir>4.8 and z.hp<z.VITALS[kind]-35,"roll damage independent from bumper "+str(kind))
			for i in 62:frame_(dir)
			t.check(z.traffic.rolls<=2 and z.traffic.impacts==1 and (dir<0. or z.state=="dead"),"each passing axle hits at most once, fast pass lethal")

func clearance():
	for v in [6.,9.,14.,17.8]:
		park(v)
		var z=person(0.)
		var overlap=0.;var frame_index=-1;var worst=""
		for i in 38:
			frame_(v/17.8)
			if z.state!="down":continue
			var inv=m.matrix().affine_inverse()
			for bone in ["pelvis","spine_02","neck_01","head"]:
				var p=inv*z.model.joint(bone)
				if p.y>.4 and p.y<1.26 and p.z+2.275>overlap:
					overlap=p.z+2.275;frame_index=i;worst=bone
		print("PASSAGE v=",v," overlap ",overlap," ",worst," frame ",frame_index," drift ",z.traffic.drift)
		t.check(overlap<.09 and z.traffic.rolls==0,"no standing torso inside bonnet "+str(v))
	park(15.)
	var weak=person(.12);weak.hp=3
	for i in 12:frame_(.96)
	t.check(weak.hp==0 and weak.phase==1. and weak.traffic.rolls==0 and m.speed>12.,"lethal first hit follows the short fall, not an upright death")

func parked():
	park(4.8)
	var z=person(.81)
	for i in 92:
		frame_(.24)
		if z.traffic.rolls==1:break
	var hp=z.hp;m.speed=0.
	for i in 330:frame_()
	print("PARK ",z.state," hp ",hp," -> ",z.hp," ",z.traffic.rolls," hold ",z.traffic.hold," elapsed ",z.traffic.elapsed," pos ",m.matrix().affine_inverse()*z.position)
	t.check(hp>0 and hp<75 and hp==z.hp and z.traffic.rolls==1 and z.state=="down","no periodic damage or standing inside a parked car")
	var previous=z.traffic.rolls
	for i in 145:frame_(-.7)
	t.check(z.traffic.rolls==previous and z.state=="chase","back away to free the trapped actor")
	park(.72)
	var walker=person(0.,2,2.8)
	for i in 60:frame_(.04)
	t.check(walker.hp==walker.VITALS[2] and walker.state!="down" and walker.position.x<LANE.x-3.11 and m.speed>0.,"slow creep nudges instead of injuring")
	for i in 55:frame_(1.)
	t.check(walker.state=="down" and walker.traffic.impacts==1,"accelerating from a nudge can knock down once")
	park(13.)
	var above=person(0.,2,3.5,2.4)
	for i in 35:frame_()
	t.check(above.hp==above.VITALS[2] and above.traffic.impacts==0,"target one floor up cannot be run over")

func walls():
	park(17.8)
	var barrier=g.zone.collide(g.zone,LANE+Vector3(-4.,1.,0.),Vector3(.08,2.,6.))
	await t.wait_frames(3)
	var sheltered=person(0.,1,4.7)
	frame_(1.,.32)
	print("WALL travel ",m.position-LANE," impulse ",m.contacts.last_speed," normal ",m.contacts.last_normal)
	t.check(m.speed==0. and absf(m.position.x-LANE.x+1.67)<.21 and m.contacts.last_speed>15. and sheltered.hp==92,"substeps stop at thin concrete without hitting through it")
	t.check(e.noise.latest=="crash" and m.contacts.rebound>0.,"normal impulse and recoil")
	var count=e.noise.count
	for i in 76:frame_(1.)
	t.check(e.noise.count==count and m.speed==0.,"holding throttle against obstruction stays quiet")
	for i in 15:frame_(-1.)
	t.check(m.speed<-.5,"reverse away after frontal impact")
	barrier.free()
	park(10.,.22)
	var curb=g.zone.collide(g.zone,LANE+Vector3(-4.,1.,1.94),Vector3(16.,2.,.08))
	await t.wait_frames(3)
	var start=m.contacts.slides
	for i in 30:frame_(.6)
	print("GLANCE ",m.position-LANE," slides ",m.contacts.slides-start," impulse ",m.contacts.last_speed," speed ",m.speed)
	t.check(m.contacts.slides>start and m.position.x<LANE.x-3.3 and m.position.z<LANE.z+1. and m.speed>3.,"shallow angle loses speed along wall")
	curb.free()

func road_edges():
	park(-6.4)
	var parked_car=m.parked(g.zone,LANE+Vector3(5.6,0.,0.),.032,true)
	await t.wait_frames(2)
	for i in 45:frame_(-1.)
	var travel=m.position.x-LANE.x
	print("REAR parked sideways ",travel," speed ",m.speed)
	t.check(travel>1.95 and travel<2.54 and m.speed==0. and e.noise.latest=="crash","reversing estate stops short of a parked car")
	parked_car.free()
	park(12.)
	var rail=g.zone.collide(g.zone,LANE+Vector3(-4.,.56,0.),Vector3(.08,.16,6.))
	await t.wait_frames(2)
	for i in 28:frame_(.75)
	t.check(m.position.x>LANE.x-1.8 and m.speed==0.,"thin waist-high guardrail stops body")
	rail.free()
	park(.8)
	var pinned=person(0.,0,2.95)
	var barrier=g.zone.collide(g.zone,LANE+Vector3(-3.67,1.,0.),Vector3(.17,2.,6.))
	await t.wait_frames(2)
	for i in 154:frame_(.05)
	print("PINNED travel ",m.position-LANE," target ",pinned.position-LANE," hp ",pinned.hp)
	t.check(m.speed==0. and m.position.x>LANE.x-1.14 and pinned.position.x>LANE.x-3.4 and pinned.hp==100,"slow vehicle cannot push an upright actor through a wall")
	barrier.free()
	park(14.)
	var z=person(.82,2)
	z.enter("strike");z.phase=.53
	var p=e.spawn(3,m.matrix()*Vector3(-.82,.004,-3.87))
	var hp=g.hp
	for i in 66:
		m.drive(g,DT,Vector2.UP,false)
		m.tick(DT)
		for actor in [z,p]:
			if actor.state in ["down","dead"]:actor.tick(DT)
	t.check(z.hp<=0 and p.hp<=0 and m.speed>1. and z.traffic.impacts==1 and p.traffic.impacts==1 and g.hp==hp,"two contacts including a strike windup, both tracks and no corpse barrier")
	park(11.)
	var real=person(0.,0,6.5)
	real.notice(m.position)
	var first_x=real.position.x
	for i in 64:
		m.drive(g,DT,Vector2.UP,false);m.tick(DT)
		real.tick(DT)
	t.check(real.traffic.impacts==1 and real.traffic.origin.x>first_x+.16 and real.state=="down","walker actively approaches the moving car before falling")
	park(2.2)
	var brush=person(0.,0,2.95)
	for i in 19:frame_(.12)
	var hp1=brush.hp
	for i in 30:frame_(.12)
	t.check(hp1==brush.hp and hp1<100 and brush.traffic.impacts==1 and brush.state!="down","one glancing injury per slow contact")
	park(8.)
	var distant=person(.34,0,2.9)
	for i in 21:frame_(.35)
	var at=distant.model.head_point()
	var hit=e.trace(at+Vector3.UP,at-Vector3.UP)
	t.check(hit.get("target")==distant and hit.zone=="head","prone target can still be hit at its animated head")

func persist():
	park(13.)
	e.populate()
	var side=e.mob[0];var centre=e.mob[1]
	side.position=m.matrix()*Vector3(.81,.006,-3.66);side.force_update_transform()
	centre.position=m.matrix()*Vector3(0.,.006,-5.66);centre.force_update_transform()
	for i in 34:frame_(.82)
	var hp=centre.hp;var row={}
	e.save_into(row)
	t.check(side.hp==0 and hp>0 and hp<92 and e.valid(row),"resident collision results form valid resident rows")
	e.restore(JSON.parse_string(JSON.stringify(row)));e.populate()
	t.check(e.mob[0].hp==0 and not e.mob[0].visible and e.mob[1].hp==hp and e.mob[1].collision_layer==2,"save round trip keeps injuries and deaths without replaying impulses")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	await straight()
	tracks()
	clearance()
	parked()
	await walls()
	await road_edges()
	persist()
	m.release(g)
	e.reset()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
