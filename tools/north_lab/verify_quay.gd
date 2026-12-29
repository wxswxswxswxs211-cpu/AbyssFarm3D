extends "res://verify_motor.gd"
# --headless -s verify_quay.gd -- --quay, always in a disposable user profile.
const Lane=preload("res://quay_lane.gd")
const Shop=preload("res://quay_service.gd")
const SAVE="user://quay_trial.json"

func inspect_assets():
	var east=port.road.get_node("HarborEast")
	var lane=east.get_node("RepairRow")
	var total=0
	for i in 8:
		var draw=east.get_node_or_null("URBAN_%d"%i)
		t.check(draw and draw.multimesh.instance_count>0,"original apartment mesh "+str(i))
		if draw:total+=draw.multimesh.instance_count
	var store=east.get_node_or_null("URBAN_6_Upper")
	t.check(store and store.mesh and store.material_override==east.facade and store.position.x==544. and store.position.z==33. and east.has_node("Clothiers"),"original URBAN concrete upper storeys over the clothing store")
	var court=east.get_node_or_null("URBAN_5_Upper")
	t.check(court and court.mesh and court.material_override==east.facade and court.position.x==564. and east.has_node("Court56"),"URBAN brick stories over courtyard passage")
	t.check(total==22 and total+int(store!=null)+int(court!=null)==Lane.HOMES.size() and Lane.HOMES.size()==24,"all extra apartments rendered")
	var slabs=Lane.footprints()
	for i in slabs.size():
		var slab=slabs[i]
		var clear=not slab.intersects(M.AVENUE)
		for j in i:clear=clear and not slab.intersects(slabs[j])
		for wh in M.WAREHOUSES:clear=clear and not slab.intersects(Rect2(wh-M.DEPOT_SIZE*.5,M.DEPOT_SIZE))
		for old in B.footprints():clear=clear and not slab.intersects(old)
		t.check(clear,"footprint separate from previous lots and road "+str(i))
	var collection={}
	for holder in lane.get_children():
		if not holder.has_meta("street_asset"):continue
		var id=holder.get_meta("street_asset")
		if not id in ["car","quay_bmw","quay_renault","quay_porsche"]:continue
		collection[id]=collection.get(id,0)+1
		var box=holder.transform*g.zone.bounds(holder)
		var visible=not box.intersects(AABB(Vector3(390,-1,-6),Vector3(337,4,12)))
		for m0 in holder.find_children("*","MeshInstance3D",true,false):
			var finish=m0.get_active_material(0)
			if finish is ShaderMaterial:
				visible=visible and finish.get_shader_parameter("surface_map") is Texture2D
			else:visible=visible and finish is BaseMaterial3D and finish.albedo_texture!=null
		var at=holder.global_position+Vector3.UP*.68
		var hit=g.cast(at+Vector3.UP*2.,at-Vector3.UP*.55)
		t.check(visible and hit and holder.is_ancestor_of(hit.collider),"visible and solid parked "+id+" "+str(holder.position.x))
	print("CARS ",collection," TREES ",Lane.evergreens().size()+Lane.TREES.size())
	t.check(collection.has_all(["car","quay_bmw","quay_renault","quay_porsche"]),"four source models")
	t.check(m.shell.skins.size()==7 and m.body.has_node("Estate/Shell"),"seven original FBX panels loaded")
	var hinges=["Bonnet","Hatch","FrontL","FrontR","BackL","BackR"]
	for i in 6:
		var piece=m.shell.panels[i].get_node_or_null(hinges[i])
		if not piece:t.check(false,hinges[i]+" missing");continue
		var start=piece.global_transform
		m.opened[i]=true;m.tick(1.)
		t.check(not start.is_equal_approx(piece.global_transform) and not m.ready_to_move(),hinges[i]+" moves and inhibits drive")
		m.opened[i]=false;m.tick(1.)
		t.check(start.is_equal_approx(piece.global_transform) and m.ready_to_move(),hinges[i]+" returns")
	for i in 6:
		m.parts[i]=false
		t.check(not m.ready_to_move(),"missing part "+str(i)+" prevents starting")
		m.parts[i]=true

func drive_street():
	var start=m.fuel
	for i in 780:
		m.drive(g,DT,Vector2.UP,false)
		if i%24==0:g.region.tick(g,.4)
		if m.position.x-M.ORIGIN.x<453. or m.speed<.001:break
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	print("STOP ",m.position-M.ORIGIN," ",m.distance)
	t.check(m.distance-Shop.ARRIVAL_ODOMETER>120. and m.speed==0. and m.fuel<start,"accelerate and brake beside workshop")
	exit_car()
	t.check(m.seat<0,"get out on foot")
	if m.seat>=0:return
	g.first=true
	t.check(walk(436.,4.48) and walk(433.5,-13.) and walk(433.5,-40.),"round bonnet and enter road-side service bay")
	g.zone.shift.set_weather(g,3,true)
	g.region.ensure(g);g.kit.tick(.28)
	t.check(g.life.enclosed() and g.region.covered(g.pawn.position) and not g.kit.outdoors,"dry under shop roof")
	t.check(walk(433.5,-62.) and not g.life.enclosed(),"second exit opens to yard")
	t.check(walk(433.5,-43.91) and walk(425.,-43.91),"walk back to workbench")
	for i in Shop.STOCK.size():
		var id=Shop.STOCK[i]
		var pt=M.ORIGIN+Shop.POINTS[i]
		t.check(walk(Shop.POINTS[i].x,-43.91) and g.near(id),"reach "+id)
		use(id,pt+Vector3.UP*g.drop_height(id)*.5)
		t.check(g.owns(id) and not g.drops[id].visible,"carry "+id)
	t.check(g.life.has_lighter(),"workshop lighter can start a fire")
	var load_weight=g.burden.update(g)
	g.use("pet_quay");g.timeline(3.)
	t.check(is_equal_approx(load_weight-g.burden.update(g),.65),"water is consumed and empty bottle kept")
	t.check(not Shop.goals(g).has(false),"all seven street goals")
	t.check(walk(422.5,-43.91) and walk(422.5,-28.),"leave via repair door")

func snapshot():
	g.running_tests=true;g.field_test=false
	g.store_game(SAVE)
	g.running_tests=false;g.field_test=true
	return JSON.parse_string(FileAccess.get_file_as_string(SAVE))

func save_checks(legacy):
	var full=snapshot()
	t.check(g.street.valid(full.duplicate(true)) and g.play.load_state(full.duplicate(true)),"workshop record valid")
	for fail in ["quay","missing","counterfeit","water"]:
		var bad=full.duplicate(true)
		match fail:
			"quay":bad.erase("quay")
			"missing":bad.items.erase("lighter_quay")
			"counterfeit":bad.scene.drops.gauze_quay=[1.,2.,3.]
			"water":bad.loads.erase("pet_quay")
		t.check(not g.street.valid(bad),"refuse "+fail)
	g.running_tests=true;g.field_test=false
	g.restore(SAVE)
	t.check(g.owns("gauze_quay") and not g.loads.pet_quay and not g.drops.lighter_quay.visible,"no duplication or refilling after load")
	legacy.erase("quay")
	legacy.loads.erase("pet_quay")
	for id in Shop.STOCK:
		legacy.scene.drops.erase(id);legacy.items.erase(id)
	var spot=M.ORIGIN+Vector3(516.,.008,-33.)
	var test=legacy.duplicate(true)
	test.motor.xyz=[spot.x,spot.y,spot.z]
	test.motor.metres=206.
	var pos=spot+Basis(Vector3.UP,test.motor.yaw)*m.SEATS[0]
	test.p=[pos.x,pos.y,pos.z]
	t.check(g.street.valid(test) and m.adapt(test) and test.motor.seat==0 and absf(test.motor.xyz[2]-M.ORIGIN.z)<3.,"legacy driver follows relocated vehicle")
	legacy.motor.seat=-1
	legacy.p=[spot.x,spot.y,spot.z]
	legacy.scene.drops.boots_cedar=legacy.p.duplicate()
	var bytes=JSON.stringify(legacy)
	var file=FileAccess.open(SAVE,FileAccess.WRITE);file.store_string(bytes);file.close()
	g.restore(SAVE)
	t.check(g.pawn.position.distance_to(Lane.shoulder(spot))<.07 and g.drops.boots_cedar.position.distance_to(Lane.shoulder(spot))<.08,"old player and loose item outside new wall")
	t.check(g.loads.pet_quay and g.slots.pet_quay=="world" and FileAccess.get_file_as_string(SAVE)==bytes,"old file unchanged, table stocked once")
	g.running_tests=false;g.field_test=true

func drive_through():
	# Repeat the complete approach. Drive with the same digital inputs as
	# the player instead of moving the car to the workshop threshold.
	m.position=M.ORIGIN+Vector3(572.,.008,2.23)
	m.heading=PI*.5;m.slope=Vector2.ZERO;m.speed=0.;m.steer=0.;m.sync_body()
	m.opened.fill(false);m.tick(1.);m.sit(g,0)
	var success=true
	var aligned=false
	var start=m.distance
	for i in 2200:
		var p=m.position-M.ORIGIN
		var target=atan2(p.x-433.5,6.) if p.x<440.45 else PI*.5
		var angle=m.heading-target
		var slow=p.x<469. and p.z> -18.
		var keys=Vector2(signf(angle) if absf(angle)>.018 else 0.,0. if slow and m.speed>4.33 else -1.)
		m.drive(g,DT,keys,slow and m.speed>4.6)
		if i%24==0:g.region.tick(g,.4)
		if m.speed==0.:success=false;break
		if p.z< -18. and p.z> -20. and absf(p.x-433.5)<.75:aligned=true
		if m.position.z-M.ORIGIN.z< -66.:break
	print("THROUGH ",m.position-M.ORIGIN," ",m.distance-start)
	t.check(aligned,"turn from westbound street into through lane")
	t.check(m.distance-start>199.,"continuous drive from preview spawn through shop")
	t.check(success and m.position.z-M.ORIGIN.z< -66.,"drive through both portals at ground level")
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	exit_car()
	var before=port.road.get_node("HarborEast").get_instance_id()
	port.stream(g,Vector2.ZERO)
	t.check(not port.road and not is_instance_id_valid(before),"street unloaded with road")
	port.stream(g,M.CENTER+Vector2(433.,-18.))
	t.check(port.road.get_node("HarborEast").get_instance_id()!=before,"streamed street returned")
	for stop in [21,22,23,24,14,10,19,20]:
		t.press_key(KEY_F4)
		t.check(g.region.stop==stop,"tour "+str(stop))
		if stop==23:walk_ridge()

func walk_ridge():
	var ridge=Lane.Grove.RIDGE
	var start=g.pawn.position
	var count=0
	for y in [6,7]:
		for x in [20,21,22]:
			var list=ridge.positions(Vector2i(x,y))
			count+=list.size()
			var clear=true
			for tree in list:
				if ridge.clearance(tree[0]):clear=false;break
			t.check(clear,"reserve walking sightline "+str(x)+" "+str(y))
	print("RIDGE ",count," extra trees")
	t.check(count>=450,"forested southern slope")
	var done=true
	for z in range(84,189,4):
		if not walk(ridge.path_x(z),z):
			done=false
			break
	print("ASCENT ",g.pawn.position.y-start.y," ",g.pawn.position-M.ORIGIN)
	t.check(done and g.pawn.position.y-start.y>32.,"continuous ascent to overlooking ridge")
	if not done:return
	for z in range(184,83,-4):
		if not walk(ridge.path_x(z),z):
			done=false
			break
	t.check(done and walk(578.,77.),"continuous return from crest")

func trip():
	if not OS.get_cmdline_user_args().has("--quay"):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	t.check(g.quay_test and g.field_test and m.seat==0 and m.ready_to_move(),"review starts in working estate")
	inspect_assets()
	var legacy=snapshot()
	drive_street()
	save_checks(legacy)
	drive_through()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
