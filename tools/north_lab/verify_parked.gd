extends "res://verify_contact.gd"
const DRIVE_FILE="user://parked_audit.json"
var fleet
var reached=0
var from_shoulder=0
var witness={}
var capsule=CapsuleShape3D.new()

func footprint(at):
	var support=g.cast(at+Vector3.UP*.47,at-Vector3.UP*.68)
	if support.is_empty() or support.normal.y<.79:return null
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=capsule
	query.collision_mask=1
	query.exclude=[g.pawn.get_rid()]
	query.transform=Transform3D(Basis.IDENTITY,support.position+Vector3.UP*.934)
	if not g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():return null
	return support.position+Vector3.UP*.006
func relocate(pos):
	g.pawn.position=pos;g.kit.previous=pos
	g.region.ensure(g);m.stream(g);m.tick(1.)
	g.first=true;g.yaw=0.;g.pitch=0.;g.camera_tick(.1)
	await physics_frame

func look_at_(from,point):
	g.pawn.position=from
	var d=g.eye().direction_to(point)
	t.head(from,atan2(-d.x,-d.z),asin(d.y))

func line_up(car,end):
	var expected=fleet.key(car.slot,end)
	var s=fleet.SKIN.sign_at(end)
	for depth in [3.16,3.48,2.94,3.67,3.88]:
		for x in [0.,.74,-.74,1.275,-1.275]:
			var at=fleet.matrix(car)*Vector3(x,-.009,depth*s)
			at=footprint(at)
			if at==null:continue
			look_at_(at,fleet.center(car,end))
			if g.focused()==expected:
				return true
	print("UNREACHABLE ",expected," ",car.model," at ",car.node.global_position," target ",fleet.center(car,end)," got ",g.focused())
	return false

func hit(car,end):
	var name_=fleet.key(car.slot,end)
	var prior=fleet.opened(car,end)
	if not line_up(car,end):
		t.check(false,"aim "+name_)
		return
	var key_text=g.action_hint(name_)
	g.first=false;g.camera_tick(1.)
	if g.focused()==name_:from_shoulder+=1
	else:print("THIRD ",name_," prior ",prior," got ",g.focused()," yaw ",g.yaw)
	g.first=true;g.camera_tick(1.)
	var signal_count=e.noise.count
	var before=m.position
	var snapshots=m.opened.duplicate()
	t.press_key(KEY_F);g.timeline(.99)
	t.check(prior!=fleet.opened(car,end) and before==m.position and m.opened==snapshots and m.seat==-1,"own latch "+name_+" "+key_text)
	m.tick(.124)
	t.check(car.rig!=null and car.angles[end]>.06 and car.angles[end]<fleet.SKIN.PROFILE[car.model][end+1][5] and car.bays[end].visible,"hinge in motion "+name_)
	m.tick(.82)
	t.check(e.noise.count==signal_count+1 and e.noise.latest==("latch" if prior else "release") and e.noise.centre.distance_to(car.node.global_position)<2.72,"single local latch sound "+name_)
	t.check(car.angles[end]==fleet.target(car,end) and car.bays[end].visible!=prior,"finished panel "+name_)
	reached+=1

func audit_group(start,last):
	for index in range(start,last+1):
		if not fleet.live.has(index):
			t.check(false,"missing car "+str(index))
			continue
		var car=fleet.live[index]
		t.check(car.body.get_meta("surface")=="metal" and is_instance_valid(car.source),"solid, original source "+str(index))
		var wheels=[]
		for n in car.far.find_children("*","MeshInstance3D",true,false):
			if n!=car.source and n.mesh.get_aabb().size.length()>0.:wheels.append([n,n.global_transform])
		print("PARK ",index," ",car.model," ",car.node.global_position)
		hit(car,0);hit(car,1)
		if not car.rig:continue
		t.check(fleet.state.get(index)==3 and not car.source.visible and wheels.size()>=4 and wheels.all(func(pair):return pair[0].visible and pair[0].is_visible_in_tree()==car.far.visible and pair[0].global_transform.is_equal_approx(pair[1])),"both open, wheels and plates undisturbed "+str(index))
		if not witness.has(car.model):
			witness[car.model]=index
			check_pieces(car)
			await pictures(car)
		hit(car,1)
		t.check(fleet.opened(car,0) and not fleet.opened(car,1),"nose unaffected by tail "+str(index))
		hit(car,0)
		t.check(not fleet.state.has(index),"closed "+str(index))

func check_pieces(car):
	var id=car.model
	var mat=car.source.get_active_material(0)
	t.check(car.panels.size()==2 and car.bays[car.engine_end].get_child_count()>=3 and car.bays[1-car.engine_end].get_child_count()==0,"mechanical and luggage compartments "+id)
	t.check(absf(fleet.skin.src_areas[id]-fleet.skin.split_areas[id])<.0001,"surface area conserved "+id)
	var tr=car.rig.global_transform.affine_inverse()*car.source.global_transform
	var aabb=tr*car.source.get_aabb()
	var all=car.rig.get_node("Fixed").mesh.get_aabb()
	for i in 2:
		var panel=car.panels[i]
		var points=panel.mesh.surface_get_arrays(0)[0]
		var nearest=0.
		var fully=car.angles[i]
		var hinge=fleet.SKIN.hinge(id,i)
		for j in range(0,33):
			car.angles[i]=fully*j/32.
			fleet.skin.pose(car,i)
			for point in points:
				var travel=panel.transform*point-hinge
				nearest=minf(nearest,travel.z*fleet.SKIN.sign_at(i))
		print("CLEAR ",id," ",i," ",nearest)
		t.check(nearest>-.001,"motion stays outside windscreen "+id+str(i))
		var a=panel.get_aabb()
		a.position+=fleet.SKIN.hinge(id,i)
		all=all.merge(a)
		t.check(panel.material_override==mat and a.size.x>.6 and a.size.z>.24 and panel.mesh.get_faces().size()>6,"original atlas and real geometry "+id+str(i))
	t.check((aabb.size-all.size).length()<.032,"assembled dimensions "+id)
	if id=="quay_renault":
		t.check(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and is_equal_approx(mat.alpha_scissor_threshold,.5),"arch cutout retained")
	if id=="quay_porsche":t.check(car.engine_end==1,"rear motor, luggage in front")

func pictures(car):
	var tr=fleet.matrix(car)
	var id=car.model
	if DisplayServer.get_name()=="headless":return
	for k in 2:
		var s=fleet.SKIN.sign_at(k)
		await snap(id+"_open"+str(k),tr*Vector3(1.547,2.31,4.27*s),tr*Vector3(0.,1.04,1.365*s))
	if id=="quay_renault":
		for k in 2:fleet.set_panel(car,k,false)
		m.tick(1.)
		for day in [9,25]:
			var shift=g.zone.shift
			shift.set_day(day);shift.set_time(766.);shift.set_weather(g,0,true)
			shift.snow_depth=.19 if day==25 else 0.
			g.zone.paint_sky();g.region.weather(g)
			for k in 4:
				var view=[Vector3(4.12,.864,.12),Vector3(-4.12,.864,.12),Vector3(3.,1.43,-3.15),Vector3(-3.,1.43,3.15)][k]
				await snap("arch_"+str(day)+"_"+str(k),tr*view,tr*Vector3(0.,.72,0.))
		for k in 2:fleet.set_panel(car,k,true)
		m.tick(1.)

func archive():
	var coach=fleet.live[16]
	var sport=fleet.live[27]
	hit(coach,1);hit(sport,0);hit(sport,1)
	var expected=fleet.record()
	t.check(expected==[[16,2],[27,3]],"serialize only open panels")
	if line_up(coach,1):
		t.press_key(KEY_F)
		g.pawn.position.x+=7.;g.timeline(1.12);m.tick(1.)
		t.check(fleet.opened(coach,1),"walked out before reach commit")
	await relocate(M.ORIGIN+Vector3(414.,.13,1.))
	g.store_game(DRIVE_FILE)
	var bytes=FileAccess.get_file_as_bytes(DRIVE_FILE)
	var d=JSON.parse_string(bytes.get_string_from_utf8())
	t.check(d is Dictionary and g.street.valid(d.duplicate(true)),"panel data accepted")
	if not d is Dictionary:return
	for bad in [null,{},[1],[[1.]],[[1.1,2]],[[1,false]],[[16,2],[16,3]],[[1,4]],[[fleet.SITES.size(),1]],[[0,0]],[[1,1.1]],[[1,"1"]]]:
		var copy=d.duplicate(true)
		copy.motor.street_cars=bad
		t.check(not g.street.valid(copy),"reject malformed latch record "+str(bad))
	var old=d.duplicate(true)
	old.motor.erase("street_cars")
	t.check(g.street.valid(old),"earlier save allowed")
	var old_count=e.noise.count
	fleet.restore(old.motor)
	t.check(e.noise.count==old_count,"no latch on load")
	t.check(not fleet.record() and coach.angles==[0.,0.] and sport.angles==[0.,0.],"earlier save closes visible lids")
	g.restore(DRIVE_FILE)
	m.tick(.88)
	t.check(bytes==FileAccess.get_file_as_bytes(DRIVE_FILE) and fleet.record()==expected and fleet.live[27].bays[1].visible,"read-only restore")
	await relocate(Vector3(2.,.18,11.))
	t.check(not fleet.live.has(16) and fleet.record()==expected,"retain state while district unloaded")
	await relocate(M.ORIGIN+Vector3(414.,.13,1.))
	t.check(fleet.live.has(16) and fleet.live[16].bays[1].visible and not fleet.live[16].bays[0].visible and fleet.live[27].panels[0].rotation.x>1.,"same lids after district re-entry")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):
		printerr("only isolated --motor");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet
	capsule.radius=.286;capsule.height=1.795
	print("REGISTERED ",fleet.live.keys())
	g.zone.shift.set_day(9);g.zone.shift.set_time(766.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	await relocate(M.ORIGIN+Vector3(414.,.13,1.))
	await audit_group(16,28)
	await relocate(Vector3(2780.,4.17,765.))
	await audit_group(29,40)
	await relocate(Vector3(4382.,-15.68,1664.))
	await audit_group(41,46)
	await relocate(M.ORIGIN+Vector3(36.,.13,1.))
	await audit_group(9,15)
	await relocate(Vector3(0.,.12,10.))
	await audit_group(0,8)
	t.check(reached==4*fleet.SITES.size() and witness.size()==4,"each front and rear opened and closed through F")
	print("COVER ",reached," third ",from_shoulder)
	t.check(from_shoulder==reached,"both cameras select every tested panel")
	await relocate(M.ORIGIN+Vector3(414.,.13,1.))
	if fleet.live.has(16) and fleet.live.has(27):await archive()
	else:t.check(false,"return for archive")
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
