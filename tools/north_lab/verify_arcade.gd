extends "res://verify_car_storage.gd"
# --headless -s verify_arcade.gd -- --quay, disposable user profile only.
var store

func check_building():
	var east=port.road.get_node("HarborEast")
	var upper=east.get_node("URBAN_6_Upper")
	var arrays=upper.mesh.surface_get_arrays(0)
	var low=INF
	var high=-INF
	for i in arrays[Mesh.ARRAY_INDEX]:
		var y=arrays[Mesh.ARRAY_VERTEX][i].y
		low=minf(low,y);high=maxf(high,y)
	t.check(is_equal_approx(low,4.) and is_equal_approx(high,17.) and upper.material_override==east.facade and east.facade.get_shader_parameter("slab")==g.zone.materials.pigments.concrete and east.facade.get_shader_parameter("slab_nr")==g.zone.materials.grain.concrete,"original concrete upper stories and texture")
	t.check(store.rails.size()==8,"eight removable garments across side rails and windows")
	var clear=true
	for i in store.STOCK.size():
		var id=store.STOCK[i]
		clear=clear and g.slots[id]=="world" and g.drops[id].position.distance_to(store.ENTRY+store.AT[i])<.002 and g.drops[id].visible==(i>1 and i<store.RAIL_START)
		if i>=store.RAIL_START:clear=clear and store.rails[id].visible
		t.check(g.ui.icon_for(id)!=null and g.kit.home[id]==("pack" if i==3 else "feet" if i==4 else "top"),"real clothing and inventory icon "+id)
	t.check(clear,"only displays and tables are visible before opening drawers")

func archival():
	var data=snapshot()
	t.check(valid_storage(data.duplicate(true)),"initial snapshot with the shop")
	for code in ["absent","half","angle","motion","boolean","stock","position","finite","wet","sole"]:
		var bad=data.duplicate(true)
		match code:
			"absent":bad.erase("arcade")
			"half":bad.arcade[2].pop_back()
			"angle":bad.arcade[1]=NAN
			"motion":bad.arcade[3][1]=.82
			"boolean":bad.arcade[0]=1
			"stock":bad.items.erase(store.STOCK[0])
			"position":bad.scene.drops.erase(store.STOCK[1])
			"finite":bad.scene.drops.boots_arcade[2]=INF
			"wet":bad.clothes.wet.erase(store.STOCK[0])
			"sole":bad.clothes.soles.erase("boots_arcade")
		t.check(not valid_storage(bad),"reject invalid shop "+code)
	data.erase("arcade");data.port.erase("layout")
	for id in store.goods:
		data.items.erase(id);data.scene.drops.erase(id)
		data.clothes.wet.erase(id);data.clothes.soles.erase(id)
	var text=JSON.stringify(data)
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(text);file.close()
	store.opened=true;store.pulled[0]=true;store.tick(g,1.)
	load_file()
	t.check(FileAccess.get_file_as_string(SAVE)==text and m.seat==0,"P4A migration leaves original bytes and driver unchanged")
	t.check(not store.opened and store.travel==[0.,0.] and g.kit.soles.boots_arcade==100. and g.kit.wet.cloth_arcade1==0.,"P4A dry new clothes, restocked and locked away")
	check_building()

func approach_store():
	for i in 460:
		m.drive(g,DT,Vector2.UP,false)
		if i%24==0:g.region.tick(g,.4)
		if m.position.x-M.ORIGIN.x<553.:break
	for i in 120:m.drive(g,DT,Vector2.ZERO,true)
	print("PARK ",m.position-M.ORIGIN)
	t.check(m.speed==0. and m.position.x-M.ORIGIN.x<553.,"drive and brake outside number 55")
	exit_car();g.first=true
	t.check(m.seat<0 and walk(544.47,5.74) and walk(544.47,15.51) and walk(544.,22.59),"walk from estate through parked cars to the shop")
	var handle=store.ENTRY+Vector3(.511,1.04,.031)
	t.check(not g.life.enclosed() and g.cast(g.eye(),handle+Vector3.BACK*.7).get("collider")==store.door,"closed leaf blocks the entrance")
	t.check(g.cast(g.eye(),store.ENTRY+Vector3(4.5,1.32,1.95)).size()>0,"display glass blocks reaches")
	look(handle)
	t.press_key(KEY_F);g.timeline(.076);g.cancel();store.tick(g,.844)
	t.check(not store.opened,"interrupt before latch")
	use(store.KEYS[0],handle)
	store.tick(g,.32)
	var halfway=store.angle
	var d=snapshot()
	t.check(halfway>0. and halfway<1.4 and valid_storage(d.duplicate(true)),"partly opened shop door saved")
	store.tick(g,1.1);load_file()
	t.check(store.opened and is_equal_approx(halfway,store.angle) and is_equal_approx(halfway,store.door.rotation.y),"original angle restored")
	store.tick(g,1.)
	t.check(walk(544.,24.22),"stand in door sweep")
	store.opened=false;store.tick(g,1.)
	t.check(store.angle>.15 and store.angle<store.OPEN,"blocked door cannot crush player")
	store.opened=true;store.tick(g,1.)
	t.check(walk(544.,26.22),"cross shop threshold")
	g.zone.shift.set_weather(g,3,true)
	g.region.ensure(g);g.kit.tick(.29)
	t.check(g.life.enclosed() and g.region.covered(g.pawn.position) and not g.kit.outdoors,"in shelter during rain")
	t.check(Shop.guide(g).contains("抽屉"),"nearby guidance")
	t.check(walk(541.81,28.22),"walk to customer side of counter")

func trays():
	var green=store.STOCK[0]
	var blue=store.STOCK[1]
	t.check(not g.near(green) and not g.take(green),"cannot use or grab through closed drawer")
	t.press_key(KEY_TAB);g.ui.show_tasks(false)
	t.check(g.inspection and not g.ui.uid("near0"),"closed stock absent from vicinity")
	t.press_key(KEY_TAB)
	t.check(walk(540.845,28.22),"try to pull drawer while standing too close")
	use(store.KEYS[1],store.trays[0].to_global(Vector3(0,.749,-.09)))
	store.tick(g,1.)
	t.check(store.travel[0]<.16 and store.pulled[0] and not g.near(green),"drawer stops at player's legs")
	t.check(walk(541.81,28.22),"make space")
	store.tick(g,1.)
	use(store.KEYS[1],store.trays[0].to_global(Vector3(0,.76,-.088)))
	store.tick(g,.26)
	var old=store.travel[0]
	t.check(old>.2 and old<.49 and not g.near(green) and not g.drops[green].visible,"partly closed drawer hides stock")
	var snap=snapshot()
	t.check(valid_storage(snap.duplicate(true)),"moving loaded drawer can be saved")
	store.tick(g,1.);load_file()
	t.check(is_equal_approx(store.travel[0],old) and store.in_tray(g,0),"partly closed drawer and contents stay aligned")
	store.tick(g,1.)
	use(store.KEYS[1],store.trays[0].to_global(Vector3(0,.744,-.088)))
	store.tick(g,1.)
	t.check(g.near(green) and g.drops[green].visible and not g.drops[blue].visible and not g.near(blue),"only open drawer reveals loot")
	t.press_key(KEY_TAB);g.ui.show_tasks(false)
	var free=g.bag_slot()
	t.check(g.ui.uid("near0")==green and free!="","stock in vicinity")
	t.drag("near0",free);t.press_key(KEY_TAB)
	t.check(g.slots[green]==free and not g.drops[green].visible,"drag folded coat into pocket")
	use(store.KEYS[1],store.trays[0].to_global(Vector3(0,.74,-.089)))
	store.tick(g,1.)
	t.check(store.travel[0]==0. and g.owns(green) and not g.drops[green].visible,"closing empty drawer does not steal coat")
	t.check(walk(541.81,29.92),"second handle")
	use(store.KEYS[2],store.trays[1].to_global(Vector3(0,.741,-.09)))
	store.tick(g,1.)
	t.check(g.near(blue) and not g.near(green),"second drawer independent")
	use(blue,g.drops[blue].position+Vector3.UP*.06)
	t.check(g.owns(blue) and g.move_item(blue,"top") and g.kit.equipped("top")==blue,"F take, then wear blue shirt")
	t.check(not store.in_tray(g,1) and not g.drops[blue].visible,"no display duplicate")
	t.check(walk(541.94,29.72),"leave counter")

func take_display(i,x,z):
	var id=store.STOCK[i]
	t.check(walk(544.+x,24.5+z) and g.near(id),"reach "+id)
	use(id,g.drops[id].position+Vector3.UP*g.drop_height(id)*.55)
	t.check(g.owns(id) and not g.drops[id].visible and (not store.rails.has(id) or not store.rails[id].visible),"remove single display item "+id)

func browse_tables():
	t.check(walk(541.78,26.231),"walk past cash register")
	for i in [12,11]:take_display(i,store.AT[i].x,1.754)
	t.check(walk(542.153,26.254),"return past west window")
	take_display(2,-.964,4.77)
	var loose=store.STOCK[11]
	look(store.ENTRY+Vector3(-2.,.3,4.77))
	t.check(g.kit.select(loose) and g.street.drop_active(),"drop removed window coat on open floor")
	t.check(not store.rails[loose].visible and g.drops[loose].visible and g.near(loose),"floor prop folded, display stays empty")
	t.check(g.take(loose),"retrieve dropped garment")
	t.check(walk(543.012,31.237),"walk to rear rack")
	for i in [7,6,5]:take_display(i,store.AT[i].x,7.125)
	t.check(walk(539.019,31.802) and walk(539.019,32.741) and walk(539.019,33.418),"alterations bench around west end of rail")
	t.check(walk(544.957,33.89) and walk(545.343,31.91) and walk(547.039,31.91) and walk(547.039,34.085),"walk into open fitting room")
	t.check(walk(547.039,31.749) and walk(550.376,31.75),"return behind shoe bench")
	for i in [10,9,8]:take_display(i,6.354,store.AT[i].z)
	take_display(4,5.61,3.773)
	take_display(3,3.97,3.773)
	t.check(g.move_item("boots_arcade","feet") and g.move_item("ruck_arcade","pack") and g.kit.bins(2).size()==18,"wear boots and real 18-slot pack")
	t.check(walk(545.427,28.131) and walk(544.,26.458) and walk(544.,22.51),"leave store between displays")
	use(store.KEYS[0],store.door.to_global(Vector3(1.28,1.008,0)))
	store.tick(g,.9)
	t.check(not store.opened and store.angle==0. and not g.life.enclosed(),"shut door and return to weather")
	t.check(walk(544.47,15.51) and walk(544.47,5.74) and wagon_walk(-1.94,3.19) and wagon_walk(0.,3.19),"return to rear hatch")

func transport_coat():
	var id=store.STOCK[0]
	action("1",Vector3(0,.91,2.13))
	look(m.matrix()*Vector3(0,.96,1.96))
	t.press_key(KEY_TAB)
	t.check(g.inspection and m.storage.access(g) and car_grid(),"wagon inventory reachable")
	if not g.inspection:return
	t.drag(g.slots[id],"car10")
	t.check(g.slots[id]=="car10" and not g.drops[id].visible,"move coat to eleventh wagon cell")
	t.press_key(KEY_TAB)
	var parked=snapshot()
	t.check(valid_storage(parked.duplicate(true)) and parked.motor.storage.get("car10")==id,"loaded vehicle and shop valid together")
	port.stream(g,Vector2.ZERO)
	t.check(not port.road and not store.door and not store.trays,"distant map frees display and drawers")
	port.stream(g,M.CENTER)
	t.check(store.door and store.travel[1]>.71 and store.trays[1].position.z<6.57,"restream restores drawer motion")
	store.pulled[1]=false;store.tick(g,1.)
	load_file()
	t.check(g.slots[id]=="car10" and g.slots.cloth_arcade0=="top" and g.slots.boots_arcade=="feet" and g.slots.ruck_arcade=="pack","restored clothing locations")
	t.check(store.travel[1]>.71 and not store.opened,"restored empty drawer and closed door")
	store.pulled[0]=true;store.tick(g,1.);g.refresh()
	var empty=true
	for item in store.STOCK:
		empty=empty and not g.drops[item].visible and g.slots[item]!="world"
	t.check(empty and not g.owns(id) and g.slots[id]=="car10","reopening cannot duplicate any shop item")
	t.press_key(KEY_TAB)
	t.check(g.inspection and g.ui.uid("car10")==id,"correct item after load in Tab")
	if g.inspection:
		t.drag("car10",g.bag_slot());t.press_key(KEY_TAB)
	t.check(g.owns(id) and not g.drops[id].visible,"take back coat from wagon")

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight;store=port.arcade
	archival()
	await t.wait_frames(2)
	approach_store()
	trays()
	browse_tables()
	transport_coat()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
