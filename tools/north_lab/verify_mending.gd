extends "res://verify_armory.gd"
# Run using --armory in an isolated APPDATA. Covers both headless and
# Forward+ for actual inventory events; never touch the player's slot.
const STITCH="mend_desk"
const BRUSH="clean_patrol"
const TARGET="ns_gold"
const CHECKPOINT="user://upkeep_v4.json"
var w
var tools
var kit
var original
var sole_copy

func read_back():
	g.store_game(CHECKPOINT)
	return JSON.parse_string(FileAccess.get_file_as_string(CHECKPOINT))

func fresh():
	g.hp=100
	g.encounter.recovery=0.;g.encounter.breathing_room=0.
	kit.soles=sole_copy.duplicate()
	w.restore({"upkeep":original})
	reset_inventory()
	g.street.last_weapon=""
	g.chosen=""
	t.head(g.START,0.,-.061)
	g.pawn.show()

func poke(slot):
	var e=InputEventMouseMotion.new()
	e.position=g.ui.cells[slot].get_global_rect().get_center()
	g.ui._input(e)

func hit(attack,power=14):
	var zone="leg" if attack in ["攫踝","咬踝","俯抓"] else "face" if attack=="撕咬" else "chest"
	g.encounter.hurt(g.pawn.position+Vector3.FORWARD,power,12.,"接触 · "+attack,zone,attack)

func grades():
	var values=[100.,80.,79.9,30.01,30.,.033,.0]
	for j in values.size():
		t.check(w.GRADE[w.index(values[j])]==["全新","全新","损坏","损坏","严重损坏","严重损坏","损毁"][j],"grade edge "+str(values[j]))
	var slots={}
	var count=0
	for id in g.WORLD:
		if id in g.outfitter.stock:
			t.check(not w.tracked(id) and id in g.outfitter.condition,"no double wear on armor "+id)
		elif f.is_gun(id):
			count+=1
			t.check(w.weapons.has(id) and w.tracked(id) and not w.fabric.has(id),"individual action "+id)
		elif kit.home.get(id,"") in ["feet","top","legs","hands","head"]:
			slots[kit.home[id]]=true
			t.check(w.fabric.has(id) and not w.weapons.has(id),"individual textile "+id)
		elif id not in tools.items and g.WORLD[id][1].begins_with("carton_"):
			t.check(not w.tracked(id),"ammunition unaffected "+id)
	t.check(slots.size()==5 and w.weapons.size()==count and count>=50,"categories")
	print("COVERAGE ",w.weapons.size()," weapons ",w.fabric.size()," garments ",tools.items.size()," cases")
	for id in tools.items:
		var s=g.drops[id]
		t.check(s and s.get_meta("pickup_height",0.)>.02 and s.get_meta("pickup_height",0.)<.032,"flat and scaled "+id)
		var clear=INF
		var other=""
		for k in g.WORLD:
			if k==id or g.slots[k]!="world":continue
			var d=g.drops[k].position.distance_to(s.position)
			if d<clear:clear=d;other=k
		print("STOCK ",id," ",s.position," nearest ",other," ",clear)
		t.check(clear>.149,"physical clearance "+id)
		var nearest_shell=INF
		for guard in g.outfitter.stock:
			if g.slots[guard]=="world":
				nearest_shell=minf(nearest_shell,s.position.distance_to(g.drops[guard].position))
		t.check(nearest_shell>.43,"clear of armor "+id)

func contact():
	fresh()
	var total=kit.insulation()
	g.motor.seat=0;hit("撕咬")
	g.motor.seat=-1
	t.check(g.hp==100 and w.tears==0,"sheltered")
	g.encounter.hurt(g.pawn.position+Vector3.FORWARD,3,1.,"鸟喙")
	t.check(w.tears==0,"wildlife not credited to infected")
	g.encounter.recovery=0.
	hit("撕咬");hit("攫踝")
	t.check(w.tears==1 and w.grade("shirt")==1 and w.value("shoes")==100. and kit.insulation()<total,"bite and invulnerability")
	g.encounter.recovery=0.;hit("攫踝")
	t.check(w.grade("shoes")==1 and w.value("shoes")==kit.soles.shoes,"ankle")
	var amount=w.value("shoes")
	kit.wear(77.)
	t.check(w.value("shoes")<amount and w.value("shoes")==kit.soles.shoes,"walking still wears the same pair")
	g.encounter.recovery=0.;hit("俯抓",22)
	t.check(w.grade("trousers")==1,"low attack")
	var old=w.record()
	t.check(not w.strike("撕咬",28,true) and w.record()==old,"blocked")
	w.set_value("shoes",.0001);kit.wear(.42)
	t.check(w.dead("shoes") and not kit.equipped("feet") and not g.move_item("shoes","feet") and not kit.select("shoes"),"lost sole")
	give("boots")
	t.check(g.move_item("boots","feet") and kit.equipped("feet")=="boots" and w.dead("shoes") and w.grade("boots")==0,"replacement")

func cases():
	fresh()
	give(STITCH);give(BRUSH);give(TARGET)
	var upper=kit.equipped("top")
	w.damage(upper,73.)
	w.damage(TARGET,88.)
	var p=tools.charges.duplicate()
	t.check(not w.service(STITCH,TARGET) and not w.service(BRUSH,upper) and not w.service(STITCH,"trousers") and p==tools.charges,"wrong kit or pristine")
	t.check(not w.service(STITCH,"cloth_court2") and p==tools.charges,"distant target")
	g.toggle_bag()
	poke("top")
	var theme=g.ui.condition_strips.top
	t.check(g.inspection and theme[0].visible and theme[1].size.x<theme[0].size.x*.31 and "严重损坏" in g.ui.tips.text,"hover stage")
	if photos:
		# The inherited world photographer suppresses all inspection layers.
		g.ui.status()
		poke("top")
		await t.wait_frames(3)
		await RenderingServer.frame_post_draw
		var shot=root.get_texture().get_image()
		t.check(g.ui.tips.is_visible_in_tree() and g.ui.bag.is_visible_in_tree(),"visible condition and instructions")
		t.check(shot.save_jpg(album+"/"+filter+"bag.jpg",.97)==OK,"inventory photograph")
	t.drag(g.slots[STITCH],"top")
	t.check(w.value(upper)==60. and tools.charges[STITCH]==3,"drag onto textile")
	g.use(STITCH)
	t.check(w.value(upper)==100. and tools.charges[STITCH]==2,"automatic textile")
	t.drag(g.slots[TARGET],g.slots[BRUSH])
	t.check(w.value(TARGET)==60. and tools.charges[BRUSH]==2,"reverse drop")
	g.toggle_bag()
	kit.select(TARGET);f.stop()
	g.toggle_bag()
	t.drag(g.slots[BRUSH],"grip")
	t.check(w.value(TARGET)==100. and tools.charges[BRUSH]==1 and g.active==TARGET,"drag to hand")
	g.toggle_bag()
	f.stop()
	w.damage(TARGET,37.);g.use(BRUSH)
	t.check(w.value(TARGET)==100. and not tools.charges[BRUSH] and g.slots[BRUSH]=="used","last charge")
	w.damage("trousers",79.)
	for j in 2:g.use(STITCH)
	t.check(w.value("trousers")==100. and not tools.charges[STITCH] and g.slots[STITCH]=="used","empty sewing case")
	w.damage("trousers",31.)
	t.check(not w.service(STITCH,"trousers") and w.value("trousers")==69.,"no fresh stock from an empty case")
	var d=read_back()
	t.check(w.valid(d),"exhausted kits persist")

func discharge():
	fresh()
	give(TARGET);give(BRUSH);give("ns_silver")
	kit.select(TARGET);f.stop()
	f.fire()
	t.check(w.value(TARGET)==100.,"empty trigger")
	give("e_mag");give("e_box")
	f.reload(false);f.tick(5.);f.stop()
	var chamber=f.ammo[2].rack[TARGET]
	var count=chamber.rounds
	t.check(count>1 and g.slots.e_mag=="used","live magazine")
	g.move_item(TARGET,"q3")
	g.street.last_weapon=TARGET
	w.set_value(TARGET,.49)
	t.check(w.spread(TARGET)>w.spread("ns_silver"),"worn sight")
	f.fire()
	t.check(w.value(TARGET)<.49 and w.value(TARGET)>0. and chamber.rounds==count-1 and f.live.size()==1,"one discharge")
	var saved=w.value(TARGET)
	f.fire()
	t.check(w.value(TARGET)==saved and chamber.rounds==count-1,"cooldown")
	f.live.clear();f.tick(1.)
	f.fire()
	t.check(w.dead(TARGET) and chamber.rounds==count-2 and f.live.size()==1,"last legal round in flight")
	t.check(g.active=="" and f.equipped<0 and TARGET not in g.quick and not g.street.last_weapon and not f.trigger_held,"ruined aliases")
	f.fire();f.reload(false);f.inspect_weapon()
	t.check(not f.mode and f.live.size()==1 and chamber.rounds==count-2 and f.stock("e_mag")==count-2,"disabled action")
	t.check(not kit.select(TARGET) and not g.move_item(TARGET,"q1") and not g.move_item(TARGET,"grip") and not w.service(BRUSH,TARGET),"cannot reuse or repair")
	t.check(w.value("ns_silver")==100. and tools.charges[BRUSH]==3,"other gun and tool undisturbed")
	var d=read_back()
	t.check(w.valid(d) and f.valid(d),"spent firearm can be saved")
	w.set_value(TARGET,100.)
	g.restore(CHECKPOINT)
	t.check(w.dead(TARGET) and not g.active and g.slots.e_mag=="used","spent firearm stays disabled")
	g.toggle_bag()
	poke(g.slots[TARGET])
	var event=InputEventKey.new()
	event.pressed=true;event.keycode=KEY_G
	g.ui._input(event)
	t.check(g.slots[TARGET]=="world" and g.drops[TARGET].visible and w.dead(TARGET),"discard damaged receiver")
	g.toggle_bag()
	give("ns_akm")
	g.move_item("ns_akm","back1")
	w.damage("ns_akm",200.)
	t.check(w.dead("ns_akm") and not kit.equipped("back1") and not g.move_item("ns_akm","back1"),"unhook broken sling")

func overflow():
	fresh()
	var saved=[]
	for id in tools.items:give(id)
	for id in ["knife","cap","pet","mask","boots","torch","ns_mosin","axe","can_a","can_b","can_c","glove","cloth1","ns_gold","ns_silver"]:
		if not g.bag_slot():break
		give(id)
	var before=g.slots.duplicate()
	for id in g.slots:
		if before[id].begins_with("p") and before[id]!="pack":saved.append(id)
	t.check(not kit.space() and saved.size()==24,"full pockets")
	var dropped=0
	w.damage("shirt",100.)
	for id in saved:
		if g.slots[id]=="world":
			dropped+=1
			t.check(g.drops[id].visible and g.drops[id].position.distance_to(g.pawn.position)<1.3,"nearby "+id)
		else:t.check(g.owns(id) and g.slots[id]==before[id],"retained "+id)
	t.check(dropped==12 and g.slots.shirt=="world" and not kit.equipped("top"),"protected contents")
	w.damage("trousers",100.)
	var d=read_back()
	t.check(w.valid(d) and g.street.valid(d) and g.play.load_state(d),"world without storage slots")
	for id in saved:t.check(g.slots[id]=="world" and g.drops[id].visible,"preserved "+id)
	g.street.land("cloth2",g.pawn.position+Vector3(.15,.04,-.24))
	t.check(g.take("cloth2") and g.slots.cloth2=="top" and kit.space(),"wear spare when out of pockets")

func persistence():
	fresh()
	var legacy=read_back()
	legacy.erase("upkeep")
	for id in tools.items:
		legacy.scene.drops.erase(id)
		legacy.items.erase(id)
	legacy.clothes.soles.shoes=56.75
	write_file(legacy)
	g.hp=8
	g.restore(FILE)
	t.check(g.hp==100 and w.value("shoes")==56.75 and w.value("shirt")==100. and tools.charges==tools.capacity and g.slots[STITCH]=="world","v4 without wear record")
	give(STITCH)
	w.damage("shirt",43.25)
	w.damage("ns_akm",34.)
	w.tears=35
	var data=read_back()
	w.tears=0
	w.set_value("shirt",100.)
	g.restore(CHECKPOINT)
	t.check(w.tears==35 and is_equal_approx(w.value("shirt"),56.75) and w.value("ns_akm")==66. and w.value("shoes")==56.75,"precise durability across save")
	for change in ["empty","sealed","quick","points","nan","worn","aliases","negative","charge","tools","kit_world","feet","repeat","no_patch"]:
		var d=data.duplicate(true)
		match change:
			"empty":d.upkeep={}
			"sealed":d.upkeep.points["missing"]=4
			"quick":d.upkeep.points[STITCH]=0.;d.quick[2]=STITCH
			"points":d.upkeep.points.erase("shirt")
			"nan":d.upkeep.points.shirt=NAN
			"worn":d.upkeep.points.trousers=0.
			"aliases":d.upkeep.points.ns_akm=0.;d.active="ns_akm"
			"negative":d.upkeep.points.shirt=-1
			"charge":d.upkeep.charges[STITCH]=2.1
			"tools":d.upkeep.charges[STITCH]=0
			"kit_world":d.scene.drops[STITCH]=[0.,0.,0.]
			"feet":d.clothes.soles.shoes=0.
			"repeat":d.upkeep.hits=4.2
			"no_patch":d.erase("upkeep")
		t.check(not g.play.load_state(d),"reject "+change)
	write_file(data)
	g.identity.respawn()
	t.check(w.value("shirt")==100. and w.value("shoes")==100. and w.value("ns_akm")==66. and w.tears==0,"new clothes, unchanged supplies")

func protection():
	fresh()
	var h="ng_riot_duty"
	var v="ng_patrol"
	for id in [h,v,STITCH]:give(id)
	g.move_item(v,"vest");g.move_item(h,"head")
	var armor=g.outfitter
	var worn=kit.equipped("top")
	var old_top=w.value(worn)
	g.encounter.hurt(g.pawn.position+Vector3.FORWARD,20,12.,"护盔","head","重击")
	t.check(armor.condition[h]<100. and w.value(worn)==old_top and armor.condition[v]==100.,"helmet takes overhead contact")
	g.encounter.recovery=0.
	hit("横挠",20)
	t.check(armor.condition[v]<100. and 100.-g.hp<40,"armor intervenes before garment wear")
	var state=armor.condition.duplicate()
	t.check(not w.service(STITCH,h) and not w.service(STITCH,v) and state==armor.condition,"needle cannot restore a hard shell")
	for id in [h,v]:armor.condition[id]=100.

func salvage():
	fresh()
	for id in [TARGET,"e_box","e_mag","quiet_e"]:give(id)
	kit.select(TARGET);f.stop()
	f.reload(false);f.tick(5.);f.stop()
	f.quiet.install(g,"quiet_e",TARGET)
	f.stop()
	w.set_value(TARGET,.01)
	f.fire()
	var spare=f.stock("e_mag")
	var remaining=f.quiet.left["quiet_e"]
	t.check(spare>0 and w.dead(TARGET) and w.recoverable(TARGET)=="e_mag" and f.quiet.mounts.get(TARGET)=="quiet_e","mag and part on dead weapon")
	var before=g.slots.duplicate()
	for id in tools.items:give(id)
	t.check(not g.bag_slot() and w.salvage(TARGET) and w.recoverable(TARGET)=="e_mag" and f.stock("e_mag")==spare and g.slots.e_mag=="used","no room for parts, no loss")
	g.slots=before;g.refresh()
	g.toggle_bag();poke(g.slots[TARGET])
	var key=InputEventKey.new()
	key.keycode=KEY_U;key.pressed=true
	g.ui._input(key)
	t.check(g.owns("e_mag") and f.stock("e_mag")==spare and f.ammo[2].rack[TARGET].rounds==0 and w.recoverable(TARGET)=="quiet_e","safely recover the existing loaded magazine")
	poke(g.slots[TARGET])
	g.ui._input(key)
	t.check(g.owns("quiet_e") and f.quiet.left["quiet_e"]==remaining and not f.quiet.mounts.has(TARGET) and not w.recoverable(TARGET),"recover real suppressor after final shot")
	var finished=g.slots.duplicate()
	g.ui._input(key)
	t.check(not w.salvage(TARGET) and finished==g.slots and not g.active,"no duplicate and no reactivation")
	g.toggle_bag()
	var data=read_back()
	t.check(w.valid(data) and f.valid(data),"parts and counts satisfy save")
	g.hp=17
	g.restore(CHECKPOINT)
	t.check(g.hp==100 and w.dead(TARGET) and g.owns("quiet_e") and g.owns("e_mag") and f.stock("e_mag")==spare,"load salvaged parts once")

func retry_drill():
	fresh()
	g.encounter.drill(0)
	for id in ["shirt","trousers","shoes","sling1"]:w.damage(id,110.)
	tools.charges[STITCH]=0
	g.slots[STITCH]="used"
	w.tears=21
	t.check(w.dead("shirt") and w.dead("shoes") and not g.active,"torn training outfit")
	g.encounter.drill(1)
	for id in ["shirt","trousers","shoes","sling1"]:
		t.check(w.value(id)==100. and g.slots[id] in kit.WORN,"fresh training kit "+id)
	t.check(w.tears==0 and tools.charges[STITCH]==tools.capacity[STITCH] and g.slots[STITCH]=="world","new opponent gets independent supplies")

func run():
	await start("armory","maintenance")
	g.running_tests=true;g.field_test=false
	f=g.guns;w=g.upkeep;kit=g.kit;tools=w.kits
	await calendar(6,704.)
	air.set_weather(g,0,true);g.zone.paint_sky()
	clean=g.slots.duplicate();keep=g.quick.duplicate()
	original=w.record();sole_copy=kit.soles.duplicate()
	grades()
	contact()
	await cases()
	discharge()
	protection()
	salvage()
	overflow()
	persistence()
	retry_drill()
	end()
