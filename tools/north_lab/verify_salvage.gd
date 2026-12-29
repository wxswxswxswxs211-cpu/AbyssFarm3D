extends "res://verify_remains.gd"

func fence(at):
	var wall=StaticBody3D.new()
	var box=CollisionShape3D.new()
	var shape=BoxShape3D.new()
	shape.size=Vector3(1.6,1.95,.075)
	box.shape=shape
	wall.add_child(box);g.add_child(wall)
	wall.position=at
	return wall

func find_loot(model):
	for key in loot.reserved:
		if g.WORLD[key][1]==model:
			var id=loot.reserved[key][0]
			if not id in loot.marks:return key
	return ""

func run():
	await start("pockets","pockets")
	e=g.encounter;loot=e.remains
	e.restore({});e.populate();e.breathing_room=0.
	var z=pose("1",p)
	face("1")
	var start_at=g.pawn.position
	var wall=fence(start_at+Vector3(0.,.9,.49))
	await t.wait_frames(4)
	t.check(not loot.focus() and not loot.open("fallen:1"),"no reaching through a closed door")
	wall.free()
	await t.wait_frames(2)
	g.interact()
	t.check(g.lock=="take","search sequence before interrupt")
	e.hurt(g.pawn.position+Vector3.FORWARD,4,3.,"中断")
	t.check(g.lock=="" and not g.inspection,"unblocked blow interrupts search")
	g.motor.seat=0
	t.check(not loot.open("fallen:1") and loot.focus()=="","no search from car")
	g.motor.seat=-1
	g.interact()
	g.pawn.position+=Vector3.LEFT*5.
	g.timeline(.59)
	t.check(not g.inspection and not loot.selected,"moved before opening")
	face("1")
	g.toggle_bag()
	var key=loot.remaining("1")[0]
	var bank=g.slots.duplicate()
	for id in g.WORLD:
		if g.slots[id]!="world" or id in loot.reserved:continue
		var empty=g.bag_slot()
		if empty=="":break
		g.slots[id]=empty
	t.check(g.bag_slot()=="" and not loot.take(key) and loot.contains(key) and g.slots[key]=="used","full backpack is non-destructive")
	g.slots=bank
	var avail=g.bag_slot()
	var screen=fence(start_at+Vector3(0.,.9,.49))
	await t.wait_frames(3)
	t.check(not loot.take(key,avail) and loot.contains(key),"obstruction at commit")
	screen.free();await t.wait_frames(3)
	t.check(not loot.take(key,"crew:0") and not loot.take(key,"car1") and not loot.take(key,"grip"),"no direct loot transfer into remote slots")
	g.toggle_bag()
	# 12 m of unobstructed test road, one search at a time.
	var n=0
	var samples={}
	for model in ["mag9","ammo9","gauze","PillBottle_Gdt","fold_blue","tin6","folding","opener","mitts"]:
		var item=find_loot(model)
		t.check(item!="","representative "+model)
		if not item:continue
		var id=loot.reserved[item][0]
		z=pose(id,Vector3(6.4,.024,5.0+n*2.1))
		n+=1
		face(id)
		if not loot.open("fallen:"+id):
			print("NOT REACHABLE ",id," ",model," ",z.position," ",z.model.joint("spine_02"))
			t.check(false,"approach "+id)
			continue
		g.toggle_bag()
		t.check(loot.take(item) and g.owns(item),"collect "+model)
		g.toggle_bag()
		samples[model]=item
	print("VERIFIED TYPES ",samples)
	if samples.size()!=9:end();return
	g.hp=43
	g.use(samples.gauze)
	t.check(g.hp==58 and g.slots[samples.gauze]=="used","usable bandage")
	g.use(samples.PillBottle_Gdt);g.timeline(2.)
	t.check(g.hp==70 and g.slots[samples.PillBottle_Gdt]=="used","medicine plays to completion")
	g.use(samples.mitts)
	t.check(g.kit.equipped("hands")==samples.mitts,"wear recovered gloves")
	g.use(samples.fold_blue)
	t.check(g.kit.equipped("top")==samples.fold_blue,"wear recovered top")
	t.check(g.has_opener() and not g.opened[samples.tin6],"can and opener work with original actions")
	g.use(samples.tin6);g.timeline(3.)
	t.check(g.opened[samples.tin6],"open recovered can")
	g.use(samples.tin6);g.timeline(3.)
	t.check(not g.owns(samples.tin6),"eat recovered food")
	g.active=samples.folding
	t.check(g.play.blade(),"recovered knife is a real blade")
	g.street.detach(samples.folding)
	g.street.land(samples.folding,p)
	g.slots.pistol=g.bag_slot()
	g.active="pistol"
	var amount=loot.rounds(samples.mag9)+loot.rounds(samples.ammo9)
	t.check(g.guns.supply.commit(g,g.guns.ammo,2,false) and g.guns.ammo[2].mag==samples.mag9 and g.guns.ammo[2].rounds==mini(15,amount),"load seized ammunition in service pistol")
	g.refresh()
	t.check(g.store_game(FILE),"serialize partial ammunition and equipment")
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	t.check(e.valid(parsed),"every referenced death belongs to an original spawn")
	var bad=parsed.duplicate(true)
	var owner=loot.reserved[samples.mag9]
	bad.infected.fallen[owner[0]][4]=int(bad.infected.fallen[owner[0]][4])&~owner[1]
	t.check(not load_copy(bad),"reject spoofed unclaimed seated magazine")
	t.check(load_copy(parsed),"restore seated magazine with claimed bit")
	t.check(g.guns.ammo[2].mag==samples.mag9 and g.slots[samples.folding]=="world" and g.drops[samples.folding].position.distance_to(p)<.001,"reload weapon and dropped knife")
	t.check(g.kit.equipped("hands")==samples.mitts and g.kit.equipped("top")==samples.fold_blue,"wearables persist")
	for item in samples.values():
		t.check(not item in loot.remaining(loot.reserved[item][0]),"spent, dropped or in use "+item)
	end()
