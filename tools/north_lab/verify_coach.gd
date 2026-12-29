extends "res://verify_fleet.gd"
const FILE="user://door_audit.json"
var gates
var seen_count=0

func photograph(slot,index,mat):
	if DisplayServer.get_name()=="headless":return
	var loc=Vector3(-4.339,1.81,1.835)
	var aim=Vector3(-.294,.745,.082)
	if slot==27:loc=Vector3(2.568,1.72,2.026);aim.x=.496
	if slot==19:loc=Vector3(-3.685,1.374,1.588)
	await snap("latch_%d_%d"%[slot,index],mat*loc,mat*aim)

func doors_of(slot):
	var car=fleet.live[slot]
	var count=Sites.seats(slot)
	var tr=fleet.matrix(car)
	var tag=" "+car.model+" "+str(slot)
	for i in count:
		if not target_service(car,"door"+str(i)):t.check(false,"find handle"+tag+str(i));return
		var before=g.encounter.noise.count
		t.press_key(KEY_F);g.timeline(.84);m.tick(.112)
		if not car.has("leaves"):t.check(false,"cut door"+tag);return
		var leaf=car.leaves[i]
		var a=leaf.rotation.y
		t.check(leaf.visible and car.seating.visible and absf(a)>.18 and absf(a)<.82 and signf(a)==(-1. if i%2==0 else 1.),"outward partial angle"+tag+str(i))
		m.tick(.8)
		t.check(is_equal_approx(absf(leaf.rotation.y),gates.LIMIT) and gates.has(slot,i) and m.seat<0 and g.encounter.noise.count==before+1,"open and latch"+tag+str(i))
		t.check(leaf.material_override==car.source.get_active_material(0) and leaf.get_node("Hem").mesh.get_faces().size()>=60 and leaf.get_aabb().size.y>.586,"original paint and pressed edge"+tag)
		t.check(target_service(car,"seat"+str(i)) and g.action_hint(g.focused()).contains("坐进"),"seat access"+tag+str(i))
		if i==0 or i==count-1:await photograph(slot,i,tr)
		seen_count+=1
	var area=gates.builder.areas[car.model]
	t.check(absf(area.x-area.y)<.00035 and area.x>8.8,"exact shell surface"+tag)
	t.check(car.leaves.size()==count and gates.state[slot]==(1<<count)-1,"all passenger doors"+tag)
	for i in count:
		if not target_service(car,"door"+str(i)):t.check(false,"reach raised door"+tag+str(i));return
		press()
		t.check(not gates.has(slot,i) and gates.angle(car,i)==0.,"close from handle"+tag+str(i))
	t.check(not car.seating.visible and not gates.state.has(slot) and car.rig.get_node("Fixed").mesh==car.unbroken,"single original skin at rest"+tag)

func saved_doors():
	var car=fleet.live[17]
	if not target_service(car,"door2"):t.check(false,"save rear door");return
	press()
	t.check(gates.record()==[[17,4]],"independent rear left")
	g.store_game(FILE)
	var bytes=FileAccess.get_file_as_bytes(FILE)
	var d=JSON.parse_string(bytes.get_string_from_utf8())
	t.check(d is Dictionary and g.street.valid(d.duplicate(true)),"archive with one door")
	if not d is Dictionary:return
	for invalid in [null,13,{},[[]],[[17,4],[17,8]],[[19,4]],[[17,16]],[[17,1.5]],[[18,0]],[[-1,1]],[[171,2]],[[17,false]]]:
		var copy=d.duplicate(true)
		copy.motor.side_doors=invalid
		t.check(not g.street.valid(copy),"invalid doors "+str(invalid))
	var older=d.duplicate(true)
	older.motor.erase("side_doors")
	t.check(g.street.valid(older),"old closed side doors")
	await relocate(Vector3.ZERO)
	t.check(not fleet.live.has(17) and gates.record()==[[17,4]],"unload open car")
	await relocate(Sites.START[17][2]+Vector3(0.,.2,4.))
	car=fleet.live[17]
	t.check(gates.angle(car,2)==gates.LIMIT and car.seating.visible,"restored after streaming")
	fleet.restore(older.motor)
	t.check(not gates.state and gates.angle(car,2)==0. and not car.seating.visible,"legacy closed car")
	g.restore(FILE)
	t.check(bytes==FileAccess.get_file_as_bytes(FILE) and gates.angle(fleet.live[17],2)==gates.LIMIT,"restore open door without rewriting")
	if not target_service(fleet.live[17],"seat2"):t.check(false,"enter rear");return
	t.press_key(KEY_F);g.timeline(.91);m.tick(.096)
	t.check(m.seat==2 and m.site==17 and gates.angle(fleet.live[17],2)>0. and not m.can_roll(),"door follows transfer")
	m.tick(1.)
	t.check(gates.has(17,2) and not gates.moving,"rear pose retains aperture")
	t.press_key(KEY_E);m.tick(.55)
	t.check(not gates.state and not gates.moving and gates.angle(fleet.live[17],2)==0.,"rear door closes from inside")
	m.leave(g)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;gates=fleet.doors
	capsule.radius=.286;capsule.height=1.795
	g.zone.shift.set_day(9);g.zone.shift.set_time(911.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	await relocate(M.ORIGIN+Vector3(464.,.13,.4))
	for slot in [16,17,19,27]:await doors_of(slot)
	t.check(seen_count==12 and gates.builder.library.size()==4,"four cached silhouettes, twelve independent leaves")
	await saved_doors()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
