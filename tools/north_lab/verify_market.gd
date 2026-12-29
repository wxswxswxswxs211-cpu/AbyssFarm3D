extends "res://verify_floorplan.gd"
# Godot -s verify_market.gd -- --ward. Use a disposable profile.
const ROW=preload("res://market_row.gd")
const A=M.ORIGIN+ROW.HOUSE
const S=M.ORIGIN+ROW.OUTLET
var row

func leaf(i):
	var prior=row.opened[i]
	var point=row.doors[i].to_global(Vector3(.926 if i in [1,2] else 1.04,1.147,0.))
	use(ROW.KEYS[i],point)
	await t.wait_frames(2)
	t.check(prior!=row.opened[i] and absf(row.angles[i]-(0. if prior else 1.54))<.01,"swing "+ROW.NAMES[i])

func collect(id):
	focus_both(id)
	use(id,row.goods[id]+Vector3.UP*g.WORLD[id][3]*.54)
	t.check(g.owns(id) and not g.drops[id].visible,"in inventory "+id)
	g.active="";g.refresh()

func sit(i):
	var spot=ROW.SEATS[i]+Vector3.UP*.15
	var dir=g.eye().direction_to(spot)
	t.head(g.pawn.position,atan2(-dir.x,-dir.z),asin(dir.y))
	var key=g.focused()
	t.check(key=="bench","bench %d got %s"%[i,key])
	if key!="bench":return
	g.energy=47.
	t.press_key(KEY_F)
	t.check(g.rest_seat.sitting and g.rest_seat.point.is_equal_approx(ROW.SEATS[i]),"sit "+str(i))
	g.rest_seat.tick(g,.66)
	t.check(g.energy>50.,"recover seated "+str(i))
	t.press_key(KEY_F)
	t.check(not g.rest_seat.sitting and g.play.stance==0,"leave "+str(i))

func shelter():
	g.region.shelter(g,M.CENTER+Vector2(39.,-13.))
	var bounds=g.region.coast_bounds
	t.check(bounds.size()>12,"dense street exceeds former capacity")
	print("ROOFS ",bounds.size())
	for r in ROW.SHELTER:
		var pt=M.ORIGIN+Vector3(r.get_center().x,0.,r.get_center().y)
		t.check(g.region.covered(pt),"covered "+str(pt))
	for a in [g.kit.rain,g.kit.flakes]:
		var count=a.mesh.material.get_shader_parameter("yard_count")
		var clips=a.mesh.material.get_shader_parameter("yards")
		t.check(count==bounds.size() and clips is PackedVector4Array and clips.size()==g.region.ROOF_LIMIT,"rain/snow uniforms "+str(count))
		if clips is PackedVector4Array:
			for rect in bounds:
				t.check(Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y) in clips,"masked "+str(rect))
	g.region.shelter(g,M.CENTER+Vector2(78.45,-19.681))
	t.check(not g.region.covered(M.ORIGIN+Vector3(95.,0.,-23.)),"open lane gets precipitation")
	t.check(not g.life.enclosed() and g.region.covered(g.pawn.position),"canopy out of rain but in wind")

func cafe():
	await leaf(0)
	if row.angles[0]<1.:return false
	t.check(walk(78.45,-21.),"stand under cafe lintel")
	row.operate(g,ROW.KEYS[0]);port.tick(g,.88)
	t.check(not row.opened[0] and row.angles[0]>.12,"leaf stops on pawn")
	row.operate(g,ROW.KEYS[0]);port.tick(g,.88)
	along(A,[[-5.55,-2.685],[-5.94,-3.815]],"cafe window seats to service counter")
	t.check(g.life.enclosed() and ROW.room(g.pawn.position)==0,"enter cafe")
	collect("can_b_tea")
	along(A,[[-4.76,-3.814]],"coffee bar")
	collect("pet_tea")
	along(A,[[-4.72,-2.786],[-2.59,-2.827]],"booth")
	sit(0)
	along(A,[[-4.616,-2.802],[-5.55,-2.734],[-5.55,1.323]],"leave cafe")
	along(A,[[-5.55,3.413],[-3.,3.18]],"beside bench")
	sit(1)
	along(A,[[-.02,3.417],[0.,-3.8],[0.,-5.31]],"walk through front entrance")
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"shared passage is draughty")
	return true

func flats():
	await leaf(2)
	if row.angles[2]>.01:return false
	t.check(is_equal_approx(row.insulation(A+Vector3(2.,.1,-5.3)),1.),"closed family door blocks draft")
	await leaf(2)
	if row.angles[2]<1.:return false
	t.check(row.insulation(A+Vector3(2.,.1,-5.3))<.4,"open family door admits draught")
	along(A,[[3.14,-5.3],[2.565,-3.398],[2.565,-2.37]],"family breakfast table")
	t.check(g.life.enclosed() and ROW.room(g.pawn.position)==2,"second dwelling")
	collect("gauze_family")
	along(A,[[2.565,-3.472],[3.162,-5.553],[3.17,-10.582],[5.849,-10.529],[3.178,-10.55],[3.171,-13.409],[6.428,-13.398],[6.43,-14.85]],"hall, washroom, double bed and bedside lamp")
	collect("meds_family")
	along(A,[[6.428,-13.398],[3.171,-13.409],[3.17,-5.3],[0.,-5.3],[0.,-10.15]],"back into passage at studio door")
	await leaf(1)
	if row.angles[1]<1.:return false
	along(A,[[-4.845,-10.171],[-6.22,-9.591]],"studio kitchenette from passage")
	t.check(g.life.enclosed() and ROW.room(g.pawn.position)==1,"studio behind cafe")
	collect("opener_studio")
	collect("can_a_studio")
	g.active="can_b_tea";g.eat(g.active)
	t.check(g.lock=="open_can","use studio opener on cafe can")
	if g.lock:g.timeline(4.)
	t.check(g.opened.can_b_tea and not g.opened.can_a_studio,"independent cans")
	g.active="";g.refresh()
	along(A,[[-5.254,-10.521],[-5.22,-13.356],[-3.328,-13.371],[-5.227,-13.368],[-5.54,-15.431],[-5.133,-10.162],[0.,-10.141],[0.,-18.58]],"studio shower, single bed, alley and courtyard")
	t.check(not g.life.enclosed() and not g.region.covered(g.pawn.position),"into back yard")
	return true

func outfitter():
	along(M.ORIGIN,[[84.,-40.1],[84.,-43.024]],"clear sightline from courtyard to seat")
	sit(3)
	along(M.ORIGIN,[[84.,-40.1],[110.32,-40.1],[110.32,-33.49]],"behind apartments to delivery ramp")
	await leaf(4)
	if row.angles[4]<1.:return false
	along(S,[[4.82,-6.954],[4.862,-4.853],[3.347,-4.85]],"loading dock to counter")
	t.check(g.life.enclosed() and ROW.room(g.pawn.position)==3 and row.insulation(g.pawn.position)<.4,"delivery door lets wind in")
	for id in ["ammo9_angling","mag9_angling","bird12_angling","buck12_angling"]:
		var x=row.goods[id].x-M.ORIGIN.x
		t.check(walk(x,ROW.OUTLET.z-4.841),"approach "+id)
		collect(id)
	along(S,[[4.929,-4.842],[5.006,-3.786]],"gear shelf")
	collect("ruck_angling")
	t.check(g.kit.home.get("ruck_angling")=="pack","backpack equip slot")
	along(S,[[4.712,-1.217],[-2.54,-1.226],[-2.54,-2.24]],"return past reel cases")
	await leaf(3)
	if row.angles[3]<1.:return false
	along(S,[[-2.54,1.503],[-2.54,3.963],[1.5,3.96]],"return to pavement")
	sit(2)
	along(M.ORIGIN,[[107.,-15.42],[123.,-15.42]],"to grocery entrance")
	var before=metres
	along(M.ORIGIN,[[66.,-15.42]],"walk back along storefronts")
	t.check(absf(metres-before-57.)<.2,"entire 57 m pavement on foot")
	print("WALK ",metres," m, missed ground ",misses)
	t.check(metres>105. and misses<10,"continuous foot route")
	return true

# Check actual stock debits at the end of a reload, then restore the save
# from before the transaction. No guns are granted on the shelf.
func ammunition():
	var items=g.guns.supply
	var ammo=g.guns.ammo
	t.check(items.ready_mag(g,ammo)=="mag9_angling" and items.available(g,ammo,"ammo9")==24,"magazine and cartridges")
	t.check(items.commit(g,ammo,2,false) and ammo[2].mag=="mag9_angling" and ammo[2].rounds==15,"seat market magazine")
	t.check(items.stock(g,ammo,"ammo9_angling")==9 and not g.owns("mag9_angling"),"preserve loose rounds without duplicating magazine")
	for shell in ["bird12","buck12"]:
		ammo[3].choice=shell
		t.check(items.commit(g,ammo,3,false) and ammo[3].kind==shell and ammo[3].rounds==2,"double barrel loads "+shell)
		t.check(items.stock(g,ammo,shell+"_angling")==4,"four remaining "+shell)
	t.check(ammo[3].loose.get("bird12")==2,"recover unfired shells")

func new_record():
	var current=snapshot()
	t.check(g.street.valid(current.duplicate(true)),"valid after whole circuit")
	t.check(current.market[0]==[true,true,true,true,true],"five independent doors")
	for fault in ["angles","type","count","door","partial","stock","bad vector","empty","water","tin","duplicate"]:
		var bad=current.duplicate(true)
		match fault:
			"angles":bad.market[1][2]=1.8
			"type":bad.market[1][1]="closed"
			"count":bad.market[1].pop_back()
			"door":bad.market[0][4]=1
			"partial":bad.erase("market")
			"stock":bad.items.erase("buck12_angling")
			"bad vector":
				bad.items.pet_tea="world"
				bad.scene.drops.pet_tea=[1.,2.,INF]
			"empty":bad.market=null
			"water":bad.loads.erase("pet_tea")
			"tin":bad.opened.can_a_studio=1
			"duplicate":bad.scene.drops.can_b_tea=[0.,0.,0.]
		t.check(not g.street.valid(bad),"reject incomplete market save "+fault)
	ammunition()
	row.opened.fill(false)
	row.angles.fill(.0)
	g.loads.pet_tea=false;g.opened.can_b_tea=false
	load_snapshot()
	t.check(g.opened.can_b_tea and g.loads.pet_tea and g.owns("mag9_angling"),"market pickups persisted")
	t.check(g.guns.supply.available(g,g.guns.ammo,"ammo9")==24 and g.guns.ammo[3].rounds==0,"reload inventory rolled back on restore")
	t.check(row.angles.all(func(a):return absf(a-1.54)<.001) and false not in row.opened,"angles and switches restored")
	await set_at(g.START)
	t.check(not port.root and row.doors.is_empty(),"market unload frees leaves")
	await set_at(S+Vector3(4.814,.056,-11.593))
	var all_open=true
	for door in row.doors:all_open=all_open and absf(door.rotation.y-1.54)<.002
	t.check(row.doors.size()==5 and all_open,"return to same open passage")
	t.check(g.owns("pet_tea") and not g.drops.pet_tea.visible,"streaming cannot duplicate supplies")
	# Restore a partly open rear door with the street door still closed.
	var part=initial.duplicate(true)
	part.market[0][4]=true;part.market[1][4]=.843
	var raw=JSON.stringify(part)
	apply_record(raw)
	t.check(absf(row.doors[4].rotation.y-.843)<.001 and row.angles[3]==0.,"partial travel restored independently")
	port.tick(g,1.)
	t.check(row.angles[4]>1.53 and is_zero_approx(row.angles[3]),"rear door finishes its travel")

func xyz(at):
	return [at.x,at.y,at.z]

func apply_record(raw):
	var file=FileAccess.open(FILE,FileAccess.WRITE)
	file.store_string(raw);file.close()
	load_snapshot()
	t.check(FileAccess.get_file_as_string(FILE)==raw,"input file byte-identical after loading")

func old_street():
	var base=initial.duplicate(true)
	base.erase("market")
	for k in ROW.STOCK:
		base.scene.drops.erase(k);base.items.erase(k)
		base.loads.erase(k);base.opened.erase(k)
	for id in m.IDS:
		base.items[id]="used";base.scene.drops.erase(id)
	base.motor.parts.fill(true);base.motor.metres=971.
	base.motor.driven=true;base.motor.inspected=true;base.motor.fuel=6.5
	var obstruction=A+Vector3(-5.078,.036,-5.076)
	var passable=A+Vector3(0.,.036,-4.595)
	var can=A+Vector3(1.266,.035,-13.91)
	var crate=S+Vector3(2.511,.036,-6.082)
	var car=S+Vector3(.43,.008,-5.136)
	var lane=M.ORIGIN+Vector3(94.08,.008,-23.867)
	t.check(not ROW.parking_blocked(lane,0.) and ROW.parking_blocked(lane,PI*.5),"parallel saved wagon spared; transverse collision detected")
	base.motor.xyz=xyz(car);base.motor.yaw=-1.117
	base.scene.drops.can_port=xyz(can)
	base.freight.p=xyz(crate);base.freight.yaw=.77
	for at in [obstruction,passable,g.START]:
		var data=base.duplicate(true)
		data.p=xyz(at)
		if at==passable:
			data.motor.xyz=xyz(lane);data.motor.yaw=0.
		t.check(g.street.valid(data.duplicate(true)),"prior street data valid")
		apply_record(JSON.stringify(data))
		var delta=g.pawn.position.distance_to(at)
		t.check((.5<delta and delta<5.) if at==obstruction else delta<.07,"pawn displacement "+str(delta))
		t.check(g.drops.can_port.position.distance_to(can)>.15 and g.drops.can_port.position.distance_to(can)<3.,"can out of partition")
		t.check(port.freight.at.distance_to(crate)>.41 and port.freight.at.distance_to(crate)<4. and is_equal_approx(port.freight.heading,.77) and port.freight.hp==4,"loaded box clear of counter")
		t.check(g.slots.pet_tea=="world" and g.loads.pet_tea and not g.opened.can_b_tea,"old save gains correct new supplies")
		t.check(m.position.distance_to(lane)<.016 if at==passable else absf(m.position.z-M.ORIGIN.z)<2.5,"only blocked vehicle moved")
		t.check(is_equal_approx(m.fuel,6.5) and is_equal_approx(m.distance,971.),"fuel and odometer preserved")
		if at==g.START:t.check(not port.root and not port.road,"remove temporary market after remote refit")
		var next=snapshot()
		load_snapshot()
		var again=snapshot()
		t.check(next.p==again.p and next.freight.p==again.freight.p and next.motor.xyz==again.motor.xyz and next.scene.drops.can_port==again.scene.drops.can_port,"refit once only")
	for i in 4:
		var rider=base.duplicate(true)
		rider.motor.seat=i
		rider.active="";rider.stance=0
		rider.p=xyz(car+Basis(Vector3.UP,rider.motor.yaw)*m.SEATS[i])
		t.check(g.street.valid(rider.duplicate(true)),"legacy occupied car "+str(i))
		apply_record(JSON.stringify(rider))
		var dest=m.position+Basis(Vector3.UP,m.heading)*m.SEATS[i]
		t.check(m.seat==i and g.pawn.position.distance_to(dest)<.055 and m.position.z>M.ORIGIN.z-3.,"rider stays in correct seat "+str(i))
		t.check(g.street.valid(snapshot()),"occupied car can be saved again")
	m.release(g)

func trip():
	if not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;service=port.dispatch
	m.release(g)
	g.active="";g.refresh()
	g.zone.shift.set_day(10);g.zone.shift.set_weather(g,1,true);g.zone.shift.snow_depth=0.;g.zone.shift.ice=0.
	row=port.market;retail={"stock":row.goods}
	await set_at(A+Vector3(-5.55,.047,1.319))
	initial=snapshot()
	shelter()
	if await cafe():
		if await flats():
			if await outfitter():
				await new_record()
	old_street()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
