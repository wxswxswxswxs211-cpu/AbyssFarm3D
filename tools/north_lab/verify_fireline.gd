extends "res://verify_field_route.gd"
const Line=preload("res://fireline.gd")
const FILE="user://airfield_case.json"
var f
var seen={}
func snap(id):
	if not photos:return
	await t.wait_frames(2)
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	t.check(im.save_jpg(album+"/"+filter+id+".jpg",.96)==OK,"real lens "+id)
func click(k,on=true):
	var e=InputEventMouseButton.new()
	e.button_index=k;e.pressed=on
	f.input(e)
func check_ammo(key):
	var a=f.ammo[2].precision[key]
	var mag=Line.MAG[key]
	var box=Line.CASE[key]
	var max_rounds=f.SUPPLY.SIZE[mag]
	var loose=f.SUPPLY.SIZE[box]
	var part=Line.FIT[key]
	t.check(a.rounds==0 and not a.mag and f.stock(mag)==0 and f.stock(box)==loose,key+" clean supply")
	var keep=g.slots[mag]
	g.slots[mag]="world"
	f.reload(false)
	t.check(not f.mode and f.stock(box)==loose,key+" another family's magazine refused")
	g.slots[mag]=keep
	f.reload(false);f.tick(f.duration*.327)
	await frame()
	await snap(key+"_load")
	g.guns.stop()
	t.check(g.owns(mag) and a.rounds==0 and f.stock(box)==loose,key+" no debit on cancel")
	f.reload(false);f.tick(f.duration*.419)
	await frame()
	await snap(key+"_feed")
	f.tick(f.duration*.59)
	t.check(a.mag==mag and a.rounds==max_rounds and g.slots[mag]=="used" and f.stock(box)==loose-max_rounds,key+" valid magazine and remainder")
	var mass=g.burden.weigh(g,key)
	t.check(mass>Line.WEIGHT[key],key+" mass of loaded weapon")
	await frame()
	await snap(key+"_ready")
	var aim=MOUSE_BUTTON_RIGHT
	click(aim)
	await frame()
	t.check(f.ads and is_equal_approx(g.cam.fov,float(Line.AIM.get(key,46.))) and f.line.optic.visible==(key!="eagle"),key+" one view through optical sight")
	await snap(key+"_aim")
	click(MOUSE_BUTTON_LEFT)
	t.check(f.mode=="fire" and f.live.size()==1 and not f.trigger_held and a.rounds==max_rounds-1,key+" single trigger")
	t.check(f.sound.stream not in seen and f.sound.stream is AudioStreamOggVorbis,key+" sound")
	seen[f.sound.stream]=key
	f.live.clear()
	click(MOUSE_BUTTON_LEFT,false)
	click(aim,false)
	f.tick(f.duration*.085)
	await frame()
	await snap(key+"_kick")
	f.tick(f.duration*.39)
	await frame()
	await snap(key+"_bolt")
	f.tick(2.)
	t.check(a.rounds==max_rounds-1 and f.mode=="",key+" no repeating trigger")
	for p in Line.FIT.values():
		t.check(f.quiet.compatible(g,p,key)==(p==part),key+" mount "+p)
	f.quiet.install(g,part,key)
	t.check(f.quiet.mounts.get(key)==part and g.hand_prop.find_child("QuietPart",true,false)!=null and g.pov_prop.find_child("QuietPart",true,false)!=null,key+" accessory on both models")
	t.check(g.burden.weigh(g,key)>mass,key+" accessory adds mass")
	f.inspect_weapon()
	for i in range(1,11):
		f.tick(f.duration*.1)
		await frame(.09)
		if i in [3,6]:await snap(key+"_see"+str(i))
	f.stop()
	for stance in [0,1,2]:
		g.play.posture(stance,true);g.first=true
		await frame()
		if stance==0:await snap(key+"_quiet")
		click(MOUSE_BUTTON_LEFT)
		t.check(f.mode=="fire" and is_equal_approx(f.kick,Line.PUNCH[key]*f.BRACE[stance]) and f.sound.stream==f.quiet.reports[part],key+" reduced kick "+str(stance))
		t.check(f.sound.stream not in seen or seen[f.sound.stream]==part,key+" distinct quiet signature")
		seen[f.sound.stream]=part
		f.live.clear()
		click(MOUSE_BUTTON_LEFT,false)
		f.tick(2.)
	t.check(a.rounds==max_rounds-4 and f.quiet.left[part]==f.quiet.PARTS[part][2]-3,key+" only live quiet rounds wear part")
	g.play.posture(0,true)
	g.first=false
	await frame()
	await snap(key+"_chase")
	g.cam.fov=38.
	g.cam.look_at_from_position(g.pawn.position+Vector3(1.83,1.46,-1.38),g.pawn.position+Vector3(0,1.31,-.334))
	await snap(key+"_body")
	g.pawn.show()
	g.first=true
	g.change_hand()
	await frame()
	await snap(key+"_other")
	g.change_hand()
	f.reload(true);f.tick(3.)
	t.check(not a.mag and not a.rounds and g.owns(mag) and f.stock(mag)==max_rounds-4,key+" retained partial")
	f.reload(false);f.tick(4.)
	t.check(a.mag==mag and a.rounds==mini(max_rounds,loose-4),key+" partial seated")
	t.check(a.rounds+f.stock(box)==loose-4,key+" total after unloading")
func save_test():
	g.store_game(FILE)
	var read=FileAccess.get_file_as_string(FILE)
	var d=JSON.parse_string(read)
	if not d:
		t.check(false,"saved");return
	var mounted=f.quiet.record()
	for k in ["missing","count","negative","duplicate","badfamily","truncated","missingpart","corrupt","corruptbox","mark","nostock","forever"]:
		var bad=d.duplicate(true)
		var a=bad.guns[2].precision.awm
		match k:
			"missing":bad.guns[2].erase("precision")
			"count":a.rounds=6
			"negative":a.rounds=-1
			"duplicate":bad.items.a_mag="p19"
			"badfamily":a.mag="e_mag"
			"truncated":bad.guns[2].precision.erase("eagle")
			"missingpart":bad.quiet.left.erase("quiet_b")
			"corrupt":bad.quiet.mounts.awm="quiet_b"
			"corruptbox":bad.guns[2].packs.e_box=40
			"mark":bad.erase("fireline")
			"nostock":a.mag="";a.rounds=0
			"forever":bad.quiet.left.quiet_e=300
		var out=FileAccess.open(FILE,FileAccess.WRITE)
		out.store_string(JSON.stringify(bad));out.close()
		g.hp=63;g.restore(FILE)
		t.check(g.hp==63 and f.quiet.record()==mounted,"reject invalid "+k)
	var out=FileAccess.open(FILE,FileAccess.WRITE)
	out.store_string(read);out.close()
	f.restore({})
	g.restore(FILE)
	t.check(g.hp==d.hp and f.quiet.record()==mounted and f.ammo[2].precision==f.supply.restore(d)[2].precision,"save survives reload")
	for key in Line.RIG:
		t.check(f.ammo[2].precision[key].mag==Line.MAG[key] and f.quiet.mounts.get(key)==Line.FIT[key],key+" seat linkage")
func legacy():
	g.store_game(FILE)
	var before=JSON.parse_string(FileAccess.get_file_as_string(FILE))
	before.erase("fireline")
	before.guns[2].erase("precision")
	for k in Line.ART.STOCK:
		before.scene.drops.erase(k);before.items.erase(k);before.quiet.left.erase(k)
	var out=FileAccess.open(FILE,FileAccess.WRITE)
	out.store_string(JSON.stringify(before));out.close()
	var raw=FileAccess.get_file_as_bytes(FILE)
	g.hp=61;g.restore(FILE)
	t.check(g.hp==before.hp and FileAccess.get_file_as_bytes(FILE)==raw,"P4F25 save remains byte-for-byte")
	for k in Line.ART.STOCK:
		t.check(g.slots.get(k)=="world" and g.drops[k].visible and g.drops[k].position.distance_to(f.line.spots[k])<.003 and g.ui.icon_for(k)!=null,"field supply "+k)
func drill():
	g.flags.append("--arsenal")
	g.encounter.drill(0)
	t.check(g.active=="sling1","practice standard")
	press(KEY_6)
	t.check(g.active=="eagle" and g.quick.slice(0,3)==["eagle","awm","barrett"],"alternate practice")
	for i in 3:
		if i>0:press(KEY_1+i)
		f.tick(.9);f.reload(false);f.tick(4.)
		t.check(g.active==g.quick[i] and f.ammo[2].precision[g.active].rounds>0,"practice "+str(i))
	press(KEY_F7)
	t.check(g.active=="eagle" and f.stock("e_box")==14,"restart keeps choice")
	press(KEY_6)
	t.check(g.active=="sling1" and g.quick[4]=="pistol","original set retained")
func run():
	await start("fireline","bench")
	f=g.guns
	g.running_tests=true;g.field_test=false
	await calendar(8,822.)
	g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky()
	g.pawn.show()
	legacy()
	for id in Line.ART.STOCK:
		g.slots[id]=g.bag_slot()
	g.refresh()
	for key in Line.RIG:
		g.first=true
		g.note_time=0.;g.ui.status()
		t.head(g.START,0.,-.045)
		t.check(g.kit.select(key),"select "+key)
		f.tick(.8);f.stop()
		await frame()
		await check_ammo(key)
	save_test()
	drill()
	end()
