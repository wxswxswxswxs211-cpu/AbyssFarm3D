extends "res://verify_west_stock.gd"
const Tide=preload("res://white_tide.gd")
const O=Tide.A
const Road=preload("res://coast_plan.gd")
var plant

func sky(hour,w=0):
	g.zone.shift.set_time(hour*60.);g.zone.shift.set_weather(g,w,true)
	g.zone.paint_sky();g.region.weather(g)
	g.region.tick(g,.11)
	for n in plant.root.get_children():
		if n is Tide.Props:n.update_weather()

func shot(tag,eye,aim):
	if DisplayServer.get_name()=="headless":return
	await snap("tide_"+tag,O+eye,O+aim)

func vista():
	sky(10.8)
	await shot("hill",Vector3(-267.,57.76,287.),Vector3(-18.,28.,-22.))
	await shot("mouth",Vector3(1.238,1.73,182.),Vector3(-4.,10.,105.))
	await shot("skirt",Vector3(-138.7,1.72,136.43),Vector3(-66.1,32.,-31.))
	await shot("stack",Vector3(114.,1.71,12.),Vector3(61.,19.,-39.))
	await shot("office",Vector3(42.94,1.71,92.),Vector3(41.18,1.718,81.))
	await shot("roof",Vector3(261.,117.,248.),Vector3(5.,7.,-6.))
	await shot("beam",Vector3(-161.,2.01,51.6),Vector3(-63.,9.,21.7))
	await shot("gate",Vector3(-24.19,1.59,140.8),Vector3(-16.,1.8,132.97))
	await shot("break",Vector3(28.,1.72,51.6),Vector3(47.,9.,.0))
	await shot("power",Vector3(88.3,1.71,43.11),Vector3(128.,13.,-45.))
	sky(18.65)
	await shot("west",Vector3(-289.,7.11,50.74),Vector3(-39.,21.,10.))
	sky(21.8)
	await shot("dusk",Vector3(2.8,1.71,139.),Vector3(47.,14.,-12.1))
	sky(12.71,1)
	await shot("rain",Vector3(-14.5,1.71,115.),Vector3(49.,12.,-15.))
	await shot("inside",Vector3(-15.,1.781,133.16),Vector3(-20.,1.288,128.))

func no_obstruction():
	var shape=BoxShape3D.new();shape.size=Vector3(2.356,1.67,4.656)
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=shape;q.exclude=[g.pawn.get_rid()];q.collision_mask=1
	var state=g.pawn.get_world_3d().direct_space_state
	var surveys=0;var misses=0
	for line in [Road.LINES[-2],Road.LINES[-1]]:
		for i in range(1,line.size()):
			var a=Vector3(line[i-1][0],line[i-1][2],line[i-1][1])
			var b_=Vector3(line[i][0],line[i][2],line[i][1])
			await relocate(a.lerp(b_,.5)+U*.18)
			var steps=ceili(a.distance_to(b_)*2.)
			var rot=Basis.looking_at(a.direction_to(b_))
			for j in steps+1:
				var at=a.lerp(b_,j/float(steps))
				surveys+=1
				q.transform=Transform3D(rot,at+U*1.035)
				var hit=state.intersect_shape(q,1)
				if hit:
					misses+=1
					if misses<8:print("BLOCK ",at," ",hit[0].collider.get_path())
				if absf(g.region.ground_at(at.x,at.z)-at.y)>.167:misses+=1
	print("ROAD samples ",surveys," issues ",misses)
	t.check(surveys>=2600 and not misses,"both gates and spurs passable")

func on_foot():
	for r in [Tide.GATE,Tide.OFFICE]:
		var start=Vector3(r.get_center().x,.057,r.end.y+5.33)
		var end_=Vector3(start.x,.033,r.get_center().y)
		await relocate(O+start)
		g.pawn.velocity=Vector3.ZERO
		g.jumped=false
		t.check(not g.life.enclosed() and not g.region.covered(g.pawn.position),"open walk")
		var entrance=O+end_-W.A
		await walk_to(entrance.x,entrance.y,entrance.z)
		t.check(g.life.enclosed() and g.region.covered(g.pawn.position) and g.kit.covered_pixel(g.pawn.position),"rain shelter "+str(r))
		var back=O+start-W.A
		await walk_to(back.x,back.y,back.z)
		t.check(not g.life.enclosed(),"exit "+str(r))
	t.check(plant.paved(O) and not plant.paved(g.START),"hardstanding not global")
	t.check(plant.shade(O+Vector3(.0,1.6,125.)) and not plant.inside(O+Vector3(.0,1.6,125.)),"open gate awning")
	var ash=plant.smoke[4]
	await relocate(ash.node.global_position+Vector3(.0,-1.389,1.251))
	g.hp=100
	for i in 8:g.region.ash.tick(g,.08,plant.tick(g,.08))
	t.check(g.hp>0 and g.hp<100,"spill fire contact")

func legacy_works():
	const Save=preload("res://town_clearance.gd")
	for at in [O+Vector3(54.,.0,-38.),O+Vector3(-125.,.0,42.),O+Vector3(.0,.0,151.)]:
		var spot=Save.safe(g,2,at,true,[at])
		t.check(Save.safe(g,Save.STAGE,at,true,[at])==at,"preserve current")
		t.check(spot.distance_to(O)>298. and Road.road_gap(spot.x,spot.z)<2. and absf(spot.y-Save.height(Vector2(spot.x,spot.z)))<.037,"relocate safely to road")
		var who=Save.safe(g,2,at,false,[spot])
		t.check(who.distance_to(spot)>2.9,"keep occupants clear")
	t.check(Save.safe(g,2,g.START,false,[])==g.START,"leave other towns alone")

func examine():
	var old=weakref(plant.root)
	print("BUILT ",plant.root.get_child_count()," sections, ",plant.cost," us")
	t.check(plant.root and plant.smoke.size()==6,"ruined works")
	t.check(plant.root.find_children("*","StaticBody3D",true,false).size()>250,"compound collisions")
	t.check(plant.fracture.mesh.get_aabb().size.y>45.,"ruptured outline")
	legacy_works()
	await vista()
	await no_obstruction()
	await on_foot()
	await relocate(g.START)
	t.check(not old.get_ref() and not plant.root and not plant.smoke,"clean unload")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;plant=g.region.works
	g.zone.shift.set_day(38)
	await relocate(O+Vector3(.0,.085,88.))
	await t.wait_frames(3)
	await examine()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
