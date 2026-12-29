extends SceneTree
# One continuous walk in a disposable --port profile, followed by save migration.
const M=preload("res://port_layout.gd")
const B=preload("res://port_blocks.gd")
const DT=1./60.
var t=preload("res://checks.gd").new()
var g
var port
var metres=0.
var misses=0

func _initialize():call_deferred("trip")

func walk(x,z):
	var dst=M.ORIGIN+Vector3(x,0,z)
	var limit=ceili(dst.distance_to(g.pawn.position)*54.)+110
	for i in limit:
		var diff=(dst-g.pawn.position).slide(Vector3.UP)
		if diff.length()<.068:
			g.pawn.velocity=Vector3.ZERO
			return true
		var a=g.pawn.position
		g.yaw=atan2(-diff.x,-diff.z)
		g.travel(DT,Vector2.UP,false,false)
		if i%16==0:g.region.tick(g,DT*16.)
		if not g.pawn.is_on_floor():misses+=1
		metres+=a.distance_to(g.pawn.position)
	print("BLOCKED ",g.pawn.position-M.ORIGIN," walking to ",dst-M.ORIGIN)
	for j in g.pawn.get_slide_collision_count():
		var c=g.pawn.get_slide_collision(j)
		print("CONTACT ",c.get_collider().get_path()," ",c.get_collider().global_position," ",c.get_normal()," ",g.pawn.velocity)
	return false

func use(id,point):
	var dir=g.eye().direction_to(point)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	var got=g.focused()
	t.check(got==id,"aim at "+id+" found "+got)
	if got!=id:return
	t.press_key(KEY_F);g.timeline(1.25);port.tick(g,.94)

func toggle(i):
	use("port:"+str(i),port.leaves[i].to_global(Vector3(1.04,1.16,0.)))
	await t.wait_frames(2)

func visit(i):
	var x=M.DOORS[i].x
	var ok=walk(x,-13.) and walk(x,-19.45)
	t.check(ok,"approach doorway "+str(i))
	if not ok:return false
	g.yaw=0.
	for n in 60:g.travel(DT,Vector2.UP,false,false)
	t.check(g.pawn.position.z>M.ORIGIN.z-21.,"closed door stops player")
	walk(x,-19.45)
	await toggle(i)
	t.check(port.angles[i]>1.53,"open leaf")
	if port.angles[i]<1.53:return false
	t.check(walk(x,-21.),"stand in doorway")
	port.toggle(i);port.tick(g,.89)
	t.check(port.angles[i]>.1,"no closing through player")
	port.toggle(i);port.tick(g,.89)
	await t.wait_frames(2)
	t.check(walk(x,-23.03),"enter "+M.NAMES[i])
	g.zone.shift.air=-14.
	var chilly=g.kit.ambient(true)
	await toggle(i)
	t.check(port.angles[i]<.01 and g.kit.ambient(true)>chilly+1.,"less heat loss when closed")
	g.kit.weather(true);g.kit.tick(.24)
	t.check(g.life.enclosed() and g.region.covered(g.pawn.position) and not g.kit.outdoors,"dry in rain")
	g.kit.weather(false)
	for id in M.STOCK[i]:
		var p=port.goods[id]-M.ORIGIN
		ok=walk(x,p.z+1.16) and walk(p.x,p.z+1.16)
		t.check(ok,"approach "+id)
		if not ok:return false
		use(id,port.goods[id]+Vector3.UP*g.WORLD[id][3]*.5)
		t.check(g.owns(id) and not g.drops[id].visible,"pick up "+id)
		if not walk(x,p.z+1.16):return false
	if i==0:
		g.hp=25
		for id in M.STOCK[0]:g.use(id);g.timeline(2.7)
		t.check(g.hp==87,"all three medical items work")
	else:
		g.food=36;g.hydration=40
		g.use("can_port");g.timeline(2.7)
		t.check(g.opened.can_port and g.owns("can_port"),"open local tin")
		g.use("can_port");g.timeline(2.7)
		g.use("pet_port");g.timeline(2.7)
		t.check(g.food==62 and not g.owns("can_port") and g.hydration==72 and not g.loads.pet_port and g.owns("pet_port"),"eat, drink and keep the empty bottle")
	if not walk(x,-22.57):return false
	await toggle(i)
	t.check(port.opened[i] and port.angles[i]<1.53,"swing paused by player inside")
	if not walk(x,-23.24):return false
	port.tick(g,.95)
	await t.wait_frames(2)
	t.check(port.angles[i]>1.53,"door resumes when player steps back")
	ok=walk(x,-13.)
	t.check(ok and not g.life.enclosed(),"exit "+M.NAMES[i])
	return ok

func records():
	g.running_tests=true;g.field_test=false
	var filename="user://port_round.json"
	g.store_game(filename)
	var d=JSON.parse_string(FileAccess.get_file_as_string(filename))
	t.check(d is Dictionary and d.has("port"),"write both doors")
	if not d is Dictionary:return
	port.toggle(0);port.tick(g,.94)
	g.loads.pet_port=true
	g.restore(filename)
	t.check(not g.loads.pet_port and g.opened.can_port and g.slots.can_port=="used" and port.opened.slice(0,2)==[true,true] and port.angles[0]>1.53,"restore doors, consumed food and water")
	for k in ["port","angles","can","partial"]:
		var bad=d.duplicate(true)
		match k:
			"port":bad.erase("port")
			"angles":bad.port.angles[0]=4.
			"can":bad.opened.erase("can_port")
			"partial":bad.items.erase("meds_port")
		t.check(not g.street.valid(bad),"reject incomplete save "+k)
	d.erase("port");d.opened.erase("can_res");d.opened.erase("can_port");d.loads.erase("pet_port")
	for id in port.goods:
		d.items.erase(id);d.scene.drops.erase(id)
	d.quick=["","","","",""];d.active=""
	var centre=B.footprints()[0].get_center()
	var at=M.ORIGIN+Vector3(centre.x,.02,centre.y)
	d.p=[at.x,at.y,at.z]
	var text=JSON.stringify(d)
	var file=FileAccess.open(filename,FileAccess.WRITE)
	file.store_string(text);file.close()
	g.restore(filename)
	var p=g.pawn.position
	var outside=true
	for rect in B.footprints():
		if rect.grow(.31).has_point(Vector2(p.x,p.z)-M.CENTER):outside=false
	print("MIGRATION ",at," -> ",p," outside ",outside," retry ",port.safe_point(g,at,.34))
	t.check(outside and p.distance_to(at)<32. and p.distance_to(at)>1.,"move previous save out of apartment")
	t.check(g.loads.pet_port and not g.opened.can_port and g.slots.can_port=="world" and not port.opened[1],"previous save receives stock once")
	t.check(g.drops.petrol_11.position.is_equal_approx(g.region.stations.defaults.petrol_11),"leave existing station fixtures intact")
	t.check(text==FileAccess.get_file_as_string(filename),"do not rewrite old profile")
	# Loading far from the site must not strand dropped items in a new building.
	d.p=[g.START.x,g.START.y,g.START.z]
	d.scene.drops.petrol_10=[at.x,at.y,at.z]
	file=FileAccess.open(filename,FileAccess.WRITE)
	file.store_string(JSON.stringify(d));file.close()
	g.restore(filename)
	var offset=g.drops.petrol_10.position.distance_to(at)
	print("DISTANT ITEM ",g.drops.petrol_10.position," player ",g.pawn.position)
	t.check(offset>1. and offset<32. and not port.root and not port.road and g.pawn.position.distance_to(g.START)<.1,"resolve distant drops without leaving the city loaded")
	g.running_tests=false;g.field_test=true

func waterfront():
	var ok=walk(123.,0.) and walk(620.,0.)
	t.check(ok,"follow main avenue to station eleven")
	if not ok:return
	var pump=g.region.stations
	var id="petrol_11"
	var pt=pump.defaults[id]-Vector3(.087,.213,5.448)
	ok=walk(620.,-21.6)
	t.check(ok and g.region.covered(g.pawn.position),"walk into station forecourt")
	if not ok:return
	use(id,g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
	use("pump:11",pt+pump.TARGET)
	t.check(pump.litres[id]==1,"fill one litre at the pump")
	ok=walk(620.,0.) and walk(1120.,0.) and walk(1174.,0.)
	print("DISTANCE ",metres," m, floor misses ",misses," arrival ",g.pawn.position)
	t.check(ok and metres>1100. and misses==0 and g.pawn.is_on_floor(),"walk on to the south quay")
	t.check(not port.root and port.road and g.region.landmarks.has(16),"city unloads before jetty")
	t.press_key(KEY_F4)
	t.check(port.root and port.angles[0]>1.53 and g.slots.can_port=="used","restream without replenishing")
	records()

func trip():
	if not OS.get_cmdline_user_args().has("--port") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://automated_auto.json"):
		push_error("Use -- --port with empty profile");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port
	for i in 3:t.press_key(KEY_F4)
	t.check(g.field_test and not g.encounter.active and g.region.stop==8,"quiet clinic start")
	var flats=port.root.get_node("PortApartments")
	if FileAccess.file_exists("res://art/port_urban.glb"):
		t.check(flats.facade and flats.find_children("URBAN_*","MultiMeshInstance3D",true,false).size()==8,"all eight supplied apartment types")
	t.press_key(KEY_M);t.check(g.play.atlas,"paper map available");t.press_key(KEY_M)
	t.press_key(KEY_F6)
	t.check(g.encounter.active and g.encounter.outposts.has("port_clinic"),"opt into patrols")
	t.press_key(KEY_F4)
	t.check(g.region.stop==9 and not g.encounter.active and g.encounter.mob.is_empty(),"reset patrols when changing stops")
	for stop in [10,1,11,12,13,8]:
		t.press_key(KEY_F4)
		t.check(g.region.stop==stop,"trial stop "+str(stop))
	await t.wait_frames(3)
	var ok=walk(58.,-13.)
	for i in 2:
		if ok:ok=await visit(i)
	t.check(ok,"full urban route")
	if ok:waterfront()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
