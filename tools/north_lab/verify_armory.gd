extends "res://verify_field_route.gd"
# Each entry must survive an entire life cycle. Never access a player save.
const Book=preload("res://arsenal_book.gd")
const FILE="user://armory_legacy.json"
const PHOTOS=["ns_gold","ns_silver","ns_akm","ns_1911","ns_g19","ns_pump","ns_cross","ns_revolver","ns_mosin","ns_mp5","ns_aug","ns_svd","ns_akdrum","ns_bk43","ns_m4glass"]
var f
var clean={}
var keep=[]
var captured=0

func click(k,on=true):
	var e=InputEventMouseButton.new()
	e.button_index=k;e.pressed=on
	f.input(e)

func write_file(data):
	var out=FileAccess.open(FILE,FileAccess.WRITE)
	out.store_string(JSON.stringify(data))
	out.close()

func give(id):
	if g.owns(id):return
	var place=g.bag_slot()
	if not place:return
	g.slots[id]=place

func reset_inventory():
	f.stop()
	f.live.clear()
	g.active=""
	g.slots=clean.duplicate()
	f.restore({})
	g.quick=keep.duplicate()
	g.refresh()

func saves():
	g.store_game(FILE)
	var full=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	t.check(full!=null and full.guns[2].rack.size()==Book.GUNS.size(),"full armory saved")
	if not full:return
	for kind in ["orphan","missing","over","foreign","na","loops","unit","dup","blank","partial"]:
		var d=full.duplicate(true)
		var rack=d.guns[2].rack
		match kind:
			"orphan":d.items.ns_gold_clip="used"
			"missing":rack.erase("ns_silver")
			"over":rack.ns_akm.rounds=100
			"foreign":rack.ns_gold.mag="ns_m16_clip";d.items.ns_m16_clip="used"
			"na":rack.ns_pump.rounds="1"
			"loops":rack.ns_bk43.loose={"bird12":3}
			"unit":rack.ns_cross.reserve=-1
			"dup":
				rack.ns_gold.mag="ns_gold_clip"
				rack.ns_silver.mag="ns_gold_clip"
				d.items.ns_gold_clip="used"
			"blank":d.guns[2].erase("rack")
			"partial":d.items.erase("ns_1911_box")
		t.check(not f.valid(d) or not f.rack.adapt(d),"reject "+kind)
	var legacy=full.duplicate(true)
	legacy.guns[2].erase("rack")
	for id in f.rack.spots:
		legacy.items.erase(id)
		legacy.scene.drops.erase(id)
	write_file(legacy)
	var bytes=FileAccess.get_file_as_bytes(FILE)
	g.hp=65
	g.restore(FILE)
	t.check(g.hp==legacy.hp and FileAccess.get_file_as_bytes(FILE)==bytes,"old save read without rewriting")
	t.check(f.ammo[2].rack==Book.new_chambers() and g.slots.has_all(f.rack.spots.keys()),"older chambers isolated")
	give("ns_gold");give("ns_silver");give("e_mag");give("e_box")
	g.kit.select("ns_gold");f.stop()
	f.reload(false);f.tick(4.)
	var a=f.ammo[2].rack
	t.check(a.ns_gold.rounds==7 and a.ns_gold.mag=="e_mag","standard magazine feeds gold")
	f.reload(true);f.tick(4.)
	g.kit.select("ns_silver");f.stop()
	f.reload(false);f.tick(4.)
	t.check(not a.ns_gold.mag and a.ns_silver.mag=="e_mag" and a.ns_silver.rounds==7 and f.stock("e_box")==7,"shared magazine not cloned")
	g.store_game(FILE)
	f.restore({})
	g.hp=61;g.restore(FILE)
	t.check(g.hp==legacy.hp and f.ammo[2].rack.ns_silver.mag=="e_mag" and f.stock("e_box")==7 and g.active=="ns_silver","same gun and mag restored")
	reset_inventory()

func test_unit(id):
	reset_inventory()
	t.head(g.START,0.,-.045)
	var clip=id+"_clip" if Book.mag(id) else ""
	var box=id+"_box"
	give(id);give(box)
	var icon_ok=g.ui.icon_for(id)!=null and g.ui.icon_for(box)!=null
	if clip:icon_ok=icon_ok and g.ui.icon_for(clip)!=null
	t.check(icon_ok and g.kit.select(id),"equip "+id)
	f.tick(1.);f.stop()
	if clip:
		f.reload(false)
		t.check(not f.mode,"empty well "+id)
		give(clip)
	var start_mass=g.burden.weigh(g,id)+g.burden.weigh(g,box)
	if clip:start_mass+=g.burden.weigh(g,clip)
	var a=f.ammo[2].rack[id]
	var count=f.stock(box)
	f.reload(false);f.tick(f.duration*.336);f.stop()
	t.check(not a.rounds and not a.mag and f.stock(box)==count and (not clip or g.owns(clip)),"cancel "+id)
	f.reload(false)
	var shoot=photos and id in PHOTOS
	if shoot:
		f.tick(f.duration*.43)
		await frame()
		if id in ["ns_gold","ns_akm","ns_bk43","ns_pump","ns_revolver","ns_mosin","ns_cross"]:await picture(id+"_load")
	f.tick(6.)
	var total=mini(count,Book.feed(id)[1])
	t.check(total==a.rounds and (not clip or a.mag==clip and g.slots[clip]=="used") and f.stock(box)==count-total,"load "+id)
	var mass=g.burden.weigh(g,id)
	if g.owns(box):mass+=g.burden.weigh(g,box)
	else:mass+=g.burden.dry_mass(box)
	t.check(absf(mass-start_mass)<.0005,"conserve "+id)
	if shoot:
		await frame()
		await picture(id+"_grip")
		f.inspect_weapon()
		f.tick(f.duration*.339)
		await frame()
		await picture(id+"_see")
		f.stop()
	click(MOUSE_BUTTON_RIGHT)
	g.camera_tick(.45)
	if shoot:
		await frame()
		await picture(id+"_aim")
	t.check(f.ads and absf(g.cam.fov-f.lens())<.002 and f.line.optic.visible==f.scope(),"aim "+id)
	click(MOUSE_BUTTON_LEFT)
	t.check(f.mode=="fire" and a.rounds==total-1 and f.trigger_held==Book.automatic(id) and f.live.size()==(6 if id in Book.MIXED else 1),"fire "+id)
	click(MOUSE_BUTTON_LEFT,false);click(MOUSE_BUTTON_RIGHT,false)
	f.live.clear();f.tick(4.)
	f.reload(true);f.tick(5.)
	t.check(not a.rounds and (not clip or g.owns(clip) and f.stock(clip)==total-1) and not a.mag,"eject "+id)
	f.reload(false);f.tick(5.)
	t.check(a.rounds+f.stock(box)==count-1,"return "+id)
	var part=Book.mount(id)
	if part:
		give(part)
		t.check(f.quiet.install(g,part,id) and f.quiet.mounts.get(id)==part and g.hand_prop.find_child("QuietPart",true,false)!=null and g.pov_prop.find_child("QuietPart",true,false)!=null,"fit "+id)
	if id in Book.MIXED:
		var other="slug12"
		give(other)
		press(KEY_B)
		f.reload(false);f.tick(10.)
		t.check(a.kind=="slug12" and a.rounds>0 and a.loose.get("buck12",0)==count-1-f.stock(box),"independent shells "+id)
	if id in Book.SLING:
		g.active=""
		g.slots[id]="back2"
		g.refresh()
		var sling=g.kit.back[g.kit.BACK_ITEMS.find(id)]
		t.check(sling.visible,"sling "+id)
		var keeper=sling.get_node_or_null("Keeper")
		t.check(keeper and keeper.mesh.get_surface_count()==1 and keeper.get_aabb().is_finite(),"measured sling loops "+id)

func locking_slide():
	for id in ["ns_gold","ns_silver","eagle","ns_1911"]:
		reset_inventory()
		t.head(g.START,.0,-.047)
		give(id)
		var clip=id+"_clip" if id!="eagle" else "e_mag"
		var box=id+"_box" if id!="eagle" else "e_box"
		give(clip)
		give(box)
		g.kit.select(id)
		f.tick(1.)
		f.stop()
		f.reload(false)
		t.check(f.slide_phase(.4)<.02 and f.slide_phase(.689)<.02 and f.slide_phase(.75)>.99 and f.slide_phase(.83)<.02,"closed then chamber "+id)
		f.tick(5.)
		var a=f.supply.state(g,f.ammo,2)
		t.check(a.rounds>1 and f.slide_phase(.684)==0.,"loaded slide "+id)
		for i in a.rounds:
			f.fire()
			f.live.clear()
			f.tick(f.duration*.48)
			t.check(is_equal_approx(f.slide_phase(.0),1. if not a.rounds else .0),"slide return "+id+" "+str(i))
			f.tick(1.)
		if photos:
			await frame()
			await picture(id+"_open")
		t.check(a.mag==clip and not a.rounds and f.slide_phase(0.)==1.,"lock on last "+id)
		f.reload(false)
		f.tick(f.duration*.41)
		t.check(f.mode=="reload" and f.slide_phase(f.load_phase())>.99 and f.slide_phase(.77)<.01,"change from open "+id)
		f.stop()
		t.check(f.slide_phase(.0)>.99 and a.mag==clip and a.rounds==0,"cancel without duplicating "+id)
		f.reload(false)
		f.tick(4.)
		t.check(a.rounds>0 and f.slide_phase(.0)<.01,"return to battery "+id)

func run():
	await start("armory","arm")
	f=g.guns
	g.running_tests=true
	g.field_test=false
	await calendar(8,822.)
	air.set_weather(g,0,true)
	g.zone.paint_sky()
	g.pawn.show()
	clean=g.slots.duplicate()
	keep=g.quick.duplicate()
	saves()
	for id in Book.GUNS:
		if photos and id not in PHOTOS:continue
		await test_unit(id)
	await locking_slide()
	reset_inventory()
	end()
