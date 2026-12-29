extends "res://verify_frontage.gd"
# One pass in the source-only art workspace. Photos are raw game views.
const FLAT=preload("res://housing_block.gd")
func place(base):
	g.pawn.position=base
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	g.region.ensure(g)
	await t.wait_frames(3)
func light(hour,day=10,sky=1):
	var sh=g.zone.shift
	sh.set_day(day);sh.set_time(hour);sh.set_weather(g,sky,true)
	for i in 12:
		g.region.tick(g,.2)
		sh.tick(g,.16)
	g.zone.paint_sky();g.region.weather(g)
	for node in g.zone.find_children("*","Node3D",true,false):
		if node.has_method("update_weather") and node.get_script()==preload("res://coast_props.gd"):node.update_weather()
func trip():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	prefix="plate_"
	change_scene_to_file("res://review.tscn")
	for j in 13:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base
	m.release(g)
	var east=port.arcade.ENTRY
	await place(east+Vector3(.32,.03,-3.6))
	port.arcade.opened=true;port.arcade.angle=port.arcade.OPEN;port.arcade.pose()
	for time in [1135.,1228.,1330.]:
		light(time,16)
		port.road.get_node("HarborEast/Clothiers").update_weather()
		await frame(east,Vector3(3.7,1.56,-8.47),Vector3(3.844,2.34,.4),"shop%d"%time,65.)
		await frame(east,Vector3(2.42,1.35,-5.17),Vector3(1.77,1.77,1.71),"sign%d"%time,61.)
	light(804.,16)
	await frame(M.ORIGIN,Vector3(567.,1.45,5.78),Vector3(544.,2.49,21.),"avenue",58.)
	await frame(M.ORIGIN,Vector3(565.,1.74,1.1),Vector3(556.,1.57,17.),"run",69.,true)
	await place(M.ORIGIN+Vector3(79.,.025,-14.))
	for time in [846.,1081.,1175.]:
		light(time,16)
		await frame(M.ORIGIN,Vector3(76.,1.63,-7.8),Vector3(76.18,2.19,-20.),"row%d"%time,62.)
		await frame(M.ORIGIN,Vector3(100.1,1.44,-12.4),Vector3(91.177,2.04,-19.),"street%d"%time,54.)
		await frame(M.ORIGIN,Vector3(94.34,1.312,-19.13),Vector3(90.6,1.05,-28.51),"car%d"%time,56.)
	var cafe=M.ORIGIN+preload("res://market_row.gd").HOUSE
	await place(cafe+Vector3(-4.7,.04,-1.))
	for clock in [824.,1091.,1194.]:
		light(clock,16)
		await frame(cafe,Vector3(-5.508,1.601,-1.049),Vector3(-4.638,1.284,-7.138),"bar%d"%clock,69.)
		await frame(cafe,Vector3(-7.932,1.569,-4.648),Vector3(-4.317,1.346,-3.88),"service%d"%clock,68.)
	var er=M.ORIGIN+M.DOORS[M.HOSPITAL]
	await place(er+Vector3(0,.04,-3.))
	light(850.)
	port.opened[M.HOSPITAL]=true
	port.angles[M.HOSPITAL]=1.54
	port.leaves[M.HOSPITAL].rotation.y=1.54
	await frame(er,Vector3(.28,1.58,-1.4),Vector3(-3.41,1.42,-12.1),"ward",69.)
	await frame(er,Vector3(1.74,1.61,-3.107),Vector3(-4.35,1.287,-12.29),"ward2",61.)
	var station=g.region.landmarks[11].position
	await place(station+Vector3(.12,.05,-4.))
	for time in [1155.,1315.]:
		light(time,16)
		await frame(station,Vector3(-1.67,1.555,-1.78),Vector3(-2.187,1.76,-8.2),"fuel%d"%time,64.)
	await place(FLAT.ENTRY+Vector3(.31,.04,-1.))
	light(820.)
	await frame(FLAT.ENTRY,Vector3(3.31,1.566,-3.119),Vector3(-1.385,1.42,-3.221),"house",63.)
	await frame(FLAT.ENTRY,Vector3(.055,1.613,-1.385),Vector3(-1.565,1.427,-7.664),"hall",62.)
	var ridge=Vector3(-1961.,0.,-4869.)
	ridge.y=g.region.plan.height(ridge.x,ridge.z)
	await place(ridge)
	ridge.y=g.region.ground_at(ridge.x,ridge.z)
	light(1010.,24,0)
	await frame(ridge,Vector3(0.,1.82,0.),Vector3(-12.,-2.9,11.),"ridge",70.)
	await frame(ridge,Vector3(0.,1.82,0.),Vector3(-14.,-.16,-9.),"snow",68.)
	await landscape(-1001.,193.,Vector3(1.29,-.119,-1.933),26,709.,"rime")
	await landscape(-1112.,15.,Vector3(-1.42,.13,.21),18,-16.,"embers")
	var coast=preload("res://coast_plan.gd").shore(2240.)-21.
	await landscape(coast,2240.,Vector3(.92,.08,-.28),9,10.,"dawn")
	await wildlife()
	var base=preload("res://airfield.gd").BASE
	await place(base+Vector3(-36.,.108,-59.))
	light(899.,10,0)
	for i in 122:
		g.region.tick(g,.022);await process_frame
	await frame(base,Vector3(-14.55,1.825,-112.63),Vector3(-36.,3.68,-87.),"airbridge",37.)
	await frame(base,Vector3(-40.,1.797,-64.46),Vector3(-35.,2.973,-82.),"airramp",47.)
	await frame(base,Vector3(1.6,1.701,7.02),Vector3(-11.,2.238,-4.2),"lounge",56.)
	light(1113.,13,0)
	await frame(base,Vector3(-17.,2.33,-106.82),Vector3(-36.,3.204,-86.),"medevac",38.)
	await place(g.START)
	light(985.,16,1)
	g.encounter.drill(0)
	g.pawn.hide();g.ui.hide();g.hand_view.hide()
	await t.wait_frames(2)
	var where=g.encounter.mob[0].position
	await frame(where,Vector3(2.88,1.388,.147),Vector3(.0,1.301,.629),"range",51.)
	await frame(where,Vector3(1.681,1.379,-.735),Vector3(.0,1.376,-.175),"range2",58.)
	g.encounter.reset()
	light(1157.,16,0)
	await frame(Vector3.ZERO,Vector3(3.271,1.66,9.216),Vector3(-1.04,1.77,1.433),"start",60.)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()

func landscape(x,z,toward,day,clock,tag):
	var base=Vector3(x,g.region.ground_at(x,z)+.08,z)
	await place(base)
	for i in 146:
		if i>81 and g.region.herbs.queue.is_empty():break
		g.region.tick(g,1./55.)
		await process_frame
	light(720.,day)
	var sh=g.zone.shift
	light((sh.sunset if clock<0. else sh.sunrise)+clock if absf(clock)<60. else clock,day)
	var where=Vector3(x,g.region.ground_at(x,z),z)
	await frame(where,Vector3.UP*1.65,Vector3.UP*1.65+toward,tag,65.)

func wildlife():
	var herd=g.region.fauna.herd
	var center=Vector3(219.,g.region.plan.height(219.,49.),49.)
	await place(center+Vector3(-2.,.12,29.))
	herd.next_update=0.
	light(488.,15,0)
	var deer=herd.active.get("stag.219.49.0")
	t.check(deer!=null,"wildlife route has deer")
	if not deer:return
	var head=deer.model.position+Vector3.UP*1.06
	var f=deer.direction()
	var right=f.cross(Vector3.UP)
	await frame(head,(f*.62+right)*5.+Vector3.UP*.145,-right*.84,"grazing",34.)
	await frame(head,(f*.84-right)*6.+Vector3.UP*.086,right*1.05,"crest",28.)
	await frame(head,(-f*.56+right)*4.+Vector3.UP*.29,-right*.6,"atwood",43.)
	await frame(head,(f*.27-right)*5.+Vector3.UP*.215,right*.792,"springtide",35.)
