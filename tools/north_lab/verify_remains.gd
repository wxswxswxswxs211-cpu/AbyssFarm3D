extends "res://verify_field_route.gd"
# Startup requires a clean, disposable Godot profile.
const FILE="user://pocket_check.json"
var e
var loot
var p=Vector3(6.5,.026,14.45)

func pose(id,at):
	if id=="works" and not e.worker:e.post_worker()
	var z=e.residents.get(id)
	if not z:
		z=e.spawn(loot.places[id],at)
		e.outposts[id]=z
		e.register(z,id)
	z.position=at
	z.rotation.y=0.
	z.model.reveal=1.
	z.model.approach(2.)
	z.damage("head",12,true)
	z.tick(1.5)
	return z

func face(id):
	var torso=loot.subject(id).joint("spine_02")
	g.pawn.position=torso.slide(Vector3.UP)+Vector3(0.,.018,-1.12)
	g.first=true
	g.cam.look_at_from_position(g.eye(),torso,Vector3.UP)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	g.pawn.rotation.y=g.yaw
	g.ui.status()

func click(key):
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_LEFT
	mouse.pressed=true
	mouse.double_click=true
	mouse.position=g.ui.cells[key].get_global_rect().get_center()
	g.ui._input(mouse)

func snap(id):
	if not photos:return
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_png(album.path_join("pockets_"+id+".png"))==OK,"capture "+id)

func load_copy(data):
	var fd=FileAccess.open(FILE,FileAccess.WRITE)
	fd.store_string(JSON.stringify(data));fd.close()
	g.note=""
	g.restore(FILE)
	return "恢复" in g.note or "读取" in g.note

func run():
	await start("remains","pockets")
	e=g.encounter
	loot=e.remains
	e.restore({})
	e.populate();e.breathing_room=0.
	var total=0
	var empty=0
	var types={}
	for id in loot.places:
		var items=loot.goods[id]
		t.check(items.size()<=2,"bounded clothes "+id)
		if items.is_empty():empty+=1
		for key in items:
			total+=1
			var item=g.WORLD[key][1]
			types[item]=1+types.get(item,0)
			t.check(g.slots[key]=="used" and not g.owns(key) and not g.near(key) and not g.drops[key].visible and g.ui.icon_for(key)!=null,"reserved "+key)
	print("ROSTER ",loot.places.size()," empty ",empty," pieces ",total," types ",types)
	t.check(loot.places.size()>150 and empty>12 and types.size()>=13 and total==loot.reserved.size(),"stable civilian and duty tables")
	var z=e.mob[0]
	z.position=p
	z.rotation.y=0.
	g.pawn.position=p+Vector3.FORWARD*1.21
	g.cam.look_at_from_position(g.eye(),p+Vector3.UP*.12,Vector3.UP)
	t.check(not loot.focus() and not loot.open("fallen:0"),"no access to live actors")
	z.enter("down");z.phase=1.
	t.check(not loot.open("fallen:0") and not loot.marks.has("0"),"a traffic knockdown is not a kill")
	z.enter("idle")
	z.damage("torso",450,false)
	t.check(z.hp==0 and loot.marks.has("0") and not loot.open("fallen:0"),"no looting during collapse")
	z.tick(1.32)
	face("0")
	print("AIM ",z.position," torso ",loot.target("0")," cam ",g.cam.position," focus ",g.focused()," available ",loot.remaining("0"))
	t.check(loot.focus()=="fallen:0" and g.focused()=="fallen:0" and "搜查" in g.action_hint(g.focused()),"spatial focus + hint")
	g.interact()
	t.check(g.lock=="take","interaction animates")
	g.timeline(.48)
	t.check(g.inspection and g.ui.pockets_on and g.ui.pocket_heading.visible,"pockets opened")
	if not g.inspection:end();return
	await snap("resident")
	var key=loot.remaining("0")[0]
	var before=g.pawn.position
	g.pawn.position+=Vector3.RIGHT*5.
	t.check(not loot.take(key) and g.slots[key]=="used","recheck reach at commit")
	g.pawn.position=before
	var occupied=g.slots[g.slots.keys().filter(func(k):return g.slots[k] in g.BINS)[0]] if g.slots.keys().any(func(k):return g.slots[k] in g.BINS) else "top"
	t.check(not loot.take(key,occupied) and not loot.take(key,"q1"),"no swap or shortcut forgery")
	var place=g.bag_slot()
	t.check(place!="" and g.ui.uid("near0")==key,"item addresses")
	click("near0")
	t.check(g.slots[key]==place and g.owns(key) and not loot.take(key) and not key in loot.remaining("0"),"double click exactly once")
	g.toggle_bag()
	var police=""
	for id in loot.places:
		if loot.goods[id].size()==2 and loot.goods[id].any(func(k):return g.WORLD[k][1]=="mag9"):
			police=id;break
	t.check(police!="","duty pair")
	if police=="":end();return
	z=pose(police,p+Vector3.RIGHT*3.)
	face(police)
	g.toggle_bag()
	t.check(g.ui.pockets_on and loot.selected==police and g.ui.uid("near1")!="","Tab distinguishes nearby bodies")
	await snap("uniform")
	var pair=loot.remaining(police)
	var k=pair[0]
	var dest=g.bag_slot()
	g.ui.place_item(k,dest)
	var stock=loot.rounds(k)
	t.check(stock>0 and g.guns.stock(k)==stock and g.slots[k]==dest and loot.remaining(police)==[pair[1]],"dragged real ammunition or magazine")
	g.toggle_bag()
	var at=z.position
	e.archive(police)
	e.remains.tick(e,.3)
	t.check(e.remains.subject(police)!=null and loot.place(police).is_equal_approx(at),"outpost unload retains position")
	t.check(g.store_game(FILE),"save partial search")
	var data=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	t.check(e.valid(data) and data.infected.fallen.size()==2,"save two different death sites")
	g.restore(FILE)
	e.populate();loot.tick(e,.31)
	t.check("恢复" in g.note and loot.remaining(police)==[pair[1]] and g.slots[k]==dest and g.guns.stock(k)==stock and not key in loot.remaining("0"),"restore carrier, rounds, pockets")
	if not loot.subject(police):end();return
	face(police)
	g.interact();g.timeline(.49)
	t.check(g.inspection and g.ui.uid("near0")==pair[1],"resume at original site")
	click("near0")
	t.check(loot.remaining(police).is_empty() and g.ui.blank.get_parent().visible and g.ui.blank.text=="衣袋已空","empty state")
	await snap("empty")
	g.toggle_bag()
	g.pawn.position+=Vector3.RIGHT*64.
	loot.tick(e,.24)
	t.check(not loot.exhibits.has(police),"stream out corpse visual")
	g.pawn.position=before
	loot.tick(e,.24)
	t.check(loot.exhibits.has(police) and loot.remaining(police).is_empty(),"return without respawning goods")
	for issue in ["alive","invalid_mask","missing","foreign","unclaimed","invalid_position","bad_item"]:
		var bad=data.duplicate(true)
		match issue:
			"alive":bad.infected.street[0][0]=10
			"invalid_mask":bad.infected.fallen[police][4]=4
			"missing":bad.infected.fallen.erase(police)
			"foreign":bad.infected.fallen.unregistered=[0.,0.,0.,0.,0]
			"unclaimed":bad.infected.fallen[police][4]=0
			"invalid_position":bad.infected.fallen[police][1]=999999.
			"bad_item":bad.items.erase(pair[1])
		t.check(not load_copy(bad) and g.owns(pair[1]) and loot.remaining(police).is_empty(),"reject before mutation "+issue)
	var legacy=data.duplicate(true)
	legacy.erase("pockets");legacy.infected.erase("fallen")
	for item in loot.reserved:
		legacy.items.erase(item);legacy.opened.erase(item);legacy.clothes.wet.erase(item)
		legacy.guns[2].packs.erase(item)
	t.check(load_copy(legacy) and loot.marks.is_empty() and g.slots[key]=="used","legacy migration no invented items")
	e.populate()
	t.check(e.mob[0].hp==0 and not e.mob[0].visible and not loot.open("fallen:0"),"legacy death remains closed")
	end()
