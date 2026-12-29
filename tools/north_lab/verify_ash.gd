extends "res://verify_parked.gd"
var ash
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var count_cars=0
var fires_seen=0

func light(hour,w=0):
	g.zone.shift.set_time(hour*60.);g.zone.shift.set_weather(g,w,true)
	g.zone.paint_sky();g.region.weather(g)
	g.region.tick(g,.11)

func frame(view,aim):
	g.cam.look_at_from_position(view,aim)
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func admire(tag,root_,offset,watch):
	if DisplayServer.get_name()=="headless":return
	var view=root_.to_global(offset)
	var aim=root_.to_global(watch)
	await snap(tag,view,aim)
	if tag!="engine" and not tag.begins_with("fire_far") and not tag.begins_with("fire_shop"):return
	# Identical pose and light, first with just the lamps then with actual geometry.
	var smoke=tag.begins_with("fire_far")
	var plumes=root_.find_children("Plume_*","MeshInstance3D",true,false)
	var prev=g.cam.transform;var fov=g.cam.fov
	var visible=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	g.cam.fov=42.;g.ui.hide();g.pawn.hide();g.hand_view.hide()
	for n in plumes:n.layers=0
	var clear_=await frame(view,aim)
	for n in plumes:n.layers=1
	var live=await frame(view,aim)
	var altered=0
	for y in range(0,int(live.get_height()*(.45 if smoke else .85)),3):
		for x in range(0,live.get_width(),3):
			var a=clear_.get_pixel(x,y)
			var b=live.get_pixel(x,y)
			if smoke:
				if a.get_luminance()-b.get_luminance()>.106:altered+=1
			elif b.r-a.r>.32 and b.r>.81 and b.g>.215 and b.b<.684:altered+=1
	print("COVERAGE ",tag," ",altered)
	if tag=="fire_far_wall":t.check(altered<12,"an opaque wall hides the plume")
	else:t.check(altered>65,"visible particle coverage "+tag)
	g.cam.transform=prev;g.cam.fov=fov;g.ui.visible=visible[0];g.pawn.visible=visible[1];g.hand_view.visible=visible[2]

func test_row(index):
	var site=ash.SCENES[index]
	var facing=Basis(Vector3.UP,site[1])
	var road=site[2]
	await relocate(site[0]+facing*Vector3(-6.,.072,road))
	if not ash.districts.has(index):t.check(false,"missing fire row "+str(index));return
	var scene=ash.districts[index]
	var node=scene.root
	light(15.5)
	var burning=0
	var charred=0
	for wreck in scene.traffic:
		var tag=" "+str(index)+" "+str(count_cars)
		count_cars+=1
		var p=wreck.global_position
		t.check(wreck.get_meta("ash_shell",false) and not wreck.has_meta("street_car") and wreck.collision_layer==1,"solid black frame only"+tag)
		var h=g.cast(p+Y*.82,p-Y*2.22,[wreck])
		t.check(not h.is_empty() and absf(h.position.y-p.y)<.135,"wreck supported"+tag)
		var skin=wreck.find_children("*","MeshInstance3D",true,false)
		t.check(skin.size()>=5 and skin.all(func(mesh):return mesh.material_override is ShaderMaterial),"source atlas and altered body"+tag)
		var detail=wreck.get_node("Coachwork")
		t.check(detail.loaded and detail.indicators.z==1. and detail.panels.Hull.get_child_count()>0 and not detail.panels.Hull.get_child(0).visible,"wreck uses stripped, scorched shell"+tag)
		var side=1. if wreck.position.z>road else -1.
		var at=p-facing.z*side*2.32
		look_at_(at,p+Y*.702)
		var token=m.focus(g)
		var key="motor:ash" if wreck.get_meta("burning") else "motor:wreck"
		t.check(token==key and "无法修复" in m.hint(g,token),"wreck identity"+tag+" "+token)
		m.operate(g,token)
		t.check(m.seat==-1 and m.site<0 and not fleet.road.rows,"black frame never driven"+tag)
		if wreck.get_meta("burning"):burning+=1
		else:charred+=1
	fires_seen+=burning
	t.check(scene.fires.size()==3+burning and charred>=2 and burning>0,"shop, parked fires and burnt shells")
	for fire in scene.fires:
		t.check(fire.node.mesh==ash.generator.sheet and fire.node.mesh.get_faces().size()==408,"one low cost shared plume")
	var shape=BoxShape3D.new();shape.size=Vector3(4.51,1.31,2.13)
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=shape;q.exclude=[g.pawn.get_rid()];q.collision_mask=1
	for i in range(-53,54):
		var point=node.to_global(Vector3(i*.5,.921,road))
		point.y=g.region.ground_at(point.x,point.z)+.921
		q.transform=Transform3D(facing,point)
		t.check(g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(),"through lane "+str(index)+" "+str(i))
	g.pawn.position=node.to_global(Vector3(0.,.076,road))
	var hp=g.hp
	ash.tick(g,.86)
	t.check(hp==g.hp and ash.intensity==0.,"safe escape lane")
	var near=node.to_global(Vector3(-.64,.211,4.518))
	g.pawn.position=near
	ash.tick(g,.76)
	t.check(ash.intensity>.46 and g.hp<hp and "灼人" in g.note and scene.fires[-2].audio.playing,"edge burns at live grille "+str(index))
	var protected=g.hp
	var screen=g.zone.collide(node,Vector3(-.64,1.378,4.628),Vector3(2.,2.74,.081))
	screen.force_update_transform()
	g.pawn.position=node.to_global(Vector3(-.64,.076,4.97))
	ash.tick(g,.65)
	t.check(ash.intensity==0. and g.hp==protected,"solid wall shields heat")
	screen.free()
	g.hp=hp
	g.pawn.position=node.to_global(Vector3(-8.,.09,road+1.2))
	ash.warning=0.
	light(15.2)
	await admire("fire_shop"+str(index),node,Vector3(-6.035,1.879,road+7.6),Vector3(-.12,2.53,2.96))
	await admire("fire_lane"+str(index),node,Vector3(-30.,2.669,road+1.),Vector3(0.,1.903,road-2.))
	if index==0:
		await admire("engine",node,Vector3(-3.96,1.617,road+.96),Vector3(-7.819,.912,road-3.862))
		light(20.97)
		await admire("fire_night",node,Vector3(-11.286,1.72,road-.197),Vector3(-2.25,2.016,4.02))
		light(13.,2)
		await admire("fire_rain",node,Vector3(16.365,1.84,road+.48),Vector3(-11.,2.522,road-2.826))
	light(13.)
	if index==2:
		await admire("fire_far_wall",node,Vector3(-105.3,15.895,road+38.),Vector3(4.54,14.46,2.664))
	var eye=Vector3(-105.3,15.895,road+38.) if index==0 else Vector3(-105.3,18.235,road+.264)
	await admire("fire_far"+str(index),node,eye,Vector3(4.54,14.46,2.664))

const MOVE=preload("res://town_clearance.gd")
func legacy():
	const path="user://fire_before.json"
	var origin=ash.SCENES[0][0]
	await relocate(origin+Z*10.546+Y*.059)
	g.store_game(path)
	var original=JSON.parse_string(FileAccess.get_file_as_string(path))
	t.check(MOVE.valid(original) and original.town_stage==MOVE.STAGE,"streets have generation")
	for v in [false,null,"1",.9,MOVE.STAGE+.25]:
		var bad=original.duplicate(true);bad.town_stage=v
		t.check(not MOVE.valid(bad),"no spoofed street stage")
	var old=original.duplicate(true)
	old.erase("town_stage")
	old.p=MOVE.xyz(origin)
	var drop=MOVE.SITES.fresh(0)
	drop.xyz=MOVE.xyz(origin+ash.vehicle(0,0)[0]);drop.metres=29338.;drop.driven=true
	old.motor.road={"site":-1,"seat":-1,"off":false,"cars":[drop]}
	var saved=FileAccess.open(path,FileAccess.WRITE)
	saved.store_string(JSON.stringify(old));saved.close()
	var before=FileAccess.get_file_as_bytes(path)
	g.restore(path)
	await physics_frame
	t.check(g.pawn.position.distance_to(origin)<38. and MOVE.in_fire(g.pawn.position,.42)<0 and absf(g.pawn.position.x-origin.x)>21.,"former shop floor clears to open lane")
	if not m.fleet.road.rows.has(0):
		t.check(false,"orphan car loaded "+g.note);return
	var car_at=MOVE.SITES.origin(m.fleet.road.rows[0])
	t.check(g.pawn.position.distance_to(car_at)>4. and MOVE.in_fire(car_at,2.47)<0,"parked car, survivor apart")
	t.check(FileAccess.get_file_as_bytes(path)==before,"read leaves old file alone")
	old.motor.road.site=0;old.motor.road.seat=0
	old.p=MOVE.xyz(MOVE.SITES.at(drop)*m.SEATS[0])
	t.check(g.street.valid(old.duplicate(true)),"valid old seat first")
	MOVE.adjust(g,old)
	t.check(MOVE.in_fire(MOVE.point(old.p),.43)<0 and g.street.valid(old.duplicate(true)),"seat and odometer survive displacement")
	var now=original.duplicate(true)
	now.p=MOVE.xyz(origin+Z*4.)
	MOVE.adjust(g,now)
	t.check(MOVE.point(now.p).is_equal_approx(origin+Z*4.),"current data never moved")

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	fleet=m.fleet;ash=g.region.ash
	g.zone.shift.set_day(9)
	for i in ash.SCENES.size():await test_row(i)
	t.check(count_cars==21 and fires_seen==5,"21 wrecks, 5 burning cars")
	await relocate(M.ORIGIN+Vector3(408.,.112,2.))
	t.check(ash.districts.is_empty() and not ash.intensity,"unload heat, collision, audio and lights")
	await legacy()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
