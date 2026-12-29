extends "res://verify_arcade.gd"
# --headless -s verify_court.gd -- --quay, disposable profile only.
func step56(x,z):
	return walk(564.-x,24.5-z)

func collect56(id):
	use(id,g.drops[id].position+Vector3.UP*g.drop_height(id)*.5)
	t.check(g.owns(id),"carry "+id)

func tour56():
	visit_at(564.,21.4)
	await t.wait_frames(2)
	t.check(step56(0.,-2.11) and step56(0.,-6.28),"street to entrance of flat 01")
	g.kit.tick(.26)
	t.check(g.region.covered(g.pawn.position) and not g.life.enclosed(),"passage shelters from rain but stays cold")
	t.check(not store.ajar[0] and store.ajar[1],"independent doors")
	use(store.KEYS[3],store.leaves[0].to_global(Vector3(1.294,1.19,.05)))
	store.tick(g,1.)
	t.check(store.ajar[0] and step56(3.36,-6.28) and step56(3.177,-4.74),"walk into flat 01")
	g.kit.tick(.26)
	t.check(g.life.enclosed(),"family flat is indoors")
	collect56("boots_court")
	t.check(step56(3.761,-5.91) and step56(3.712,-9.806) and step56(5.613,-9.805),"washroom accessible")
	t.check(step56(3.712,-9.805) and step56(3.712,-13.81) and step56(4.794,-14.217),"family bedroom")
	collect56("cloth_court2")
	t.check(step56(3.712,-13.8) and step56(3.712,-6.28) and step56(0.,-6.28),"leave family flat")
	t.check(step56(0.,-4.211) and step56(-3.51,-4.211) and step56(-4.38,-2.47),"flat 02 repair workbench")
	g.kit.tick(.26)
	t.check(g.life.enclosed(),"workshop is indoors")
	collect56("gauze_court")
	t.check(step56(-2.847,-4.244) and step56(-3.035,-7.112) and step56(-3.55,-8.556) and step56(-3.548,-12.566),"workshop to rear room")
	collect56("ruck_court")
	t.check(step56(-3.55,-8.556) and step56(-3.035,-7.112) and step56(-2.847,-4.211) and step56(0.,-4.211),"back to passage")
	store.ajar[1]=false;store.tick(g,1.)
	var data=snapshot()
	t.check(valid_storage(data.duplicate(true)),"both flats and items saved")
	store.ajar=[false,true];store.tick(g,1.)
	load_file()
	t.check(store.ajar==[true,false] and store.angles[0]>1.4 and store.angles[1]==0.,"individual leaves restored")
	for id in store.COURT.STOCK:t.check(g.owns(id),"restored "+id)
	t.check(step56(0.,-18.89) and walk(564.,52.),"passage exits on play yard")
	t.check(walk(578.,52.) and walk(578.,77.),"play yard to lane")

func refit_old():
	var data=snapshot()
	data.erase("arcade");data.port.erase("layout")
	for id in store.goods:
		data.items.erase(id);data.scene.drops.erase(id)
		data.clothes.wet.erase(id);data.clothes.soles.erase(id)
	var at=M.ORIGIN+Vector3(540.,.036,65.)
	data.p=[at.x,at.y,at.z]
	var bag=M.ORIGIN+Vector3(120.6,.036,-27.51)
	data.scene.drops.ruck_port=[bag.x,bag.y,bag.z]
	var box=M.ORIGIN+Vector3(571.85,.036,48.3)
	data.freight.p=[box.x,box.y,box.z]
	var wagon=M.ORIGIN+Vector3(409.,.008,56.4)
	data.motor.xyz=[wagon.x,wagon.y,wagon.z]
	data.motor.metres=600.
	t.check(valid_storage(data.duplicate(true)),"legacy yard save valid")
	var text=JSON.stringify(data)
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(text);file.close()
	load_file()
	print("REFIT ",g.pawn.position-M.ORIGIN," ",g.drops.ruck_port.position-M.ORIGIN," ",cargo.at-M.ORIGIN," ",m.position-M.ORIGIN)
	t.check(FileAccess.get_file_as_string(SAVE)==text,"old file bytes retained")
	t.check(g.pawn.position.distance_to(at)>.35 and g.pawn.position.distance_to(at)<20.,"clear new housing")
	t.check(g.drops.ruck_port.position.distance_to(bag)>.15 and g.drops.ruck_port.position.distance_to(bag)<6.,"clear market display")
	t.check(cargo.at.distance_to(box)>.42 and cargo.at.distance_to(box)<6.,"clear play equipment")
	t.check(m.position.distance_to(wagon)>2.7 and absf(m.position.z-M.ORIGIN.z)<3.,"park on shoulder")
	t.check(valid_storage(snapshot().duplicate(true)),"resave migrated P4A")

func trip():
	if not OS.get_cmdline_user_args().has("--quay") or FileAccess.file_exists("user://street_01.json") or FileAccess.file_exists(SAVE):
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;gates=port.shutters;cargo=port.freight;store=port.arcade
	t.press_key(KEY_F);g.first=true
	await t.wait_frames(2)
	refit_old()
	await tour56()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
