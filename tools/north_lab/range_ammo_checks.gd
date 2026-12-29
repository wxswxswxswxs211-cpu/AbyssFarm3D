extends RefCounted

# Use the same input, inventory and real chamber transitions as survival.
# Only local snapshots are used. Never touch a save file here.
func button(g,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	g.route_input(e)

func run(test):
	var g=test.g
	var f=g.guns
	var old={"guns":f.ammo.duplicate(true),"slots":g.slots.duplicate(),"quick":g.quick.duplicate(),
		"active":g.active,"stance":g.play.stance,"first":g.first,"position":g.pawn.position,"yaw":g.yaw,"pitch":g.pitch}
	var legacy={"guns":[f.DEFAULT[0].duplicate(true),{"rounds":0,"reserve":7}]}
	test.check(f.valid(legacy),"two-weapon legacy data accepted")
	f.restore(legacy)
	test.check(f.ammo.size()==4 and f.ammo[1].reserve==7 and f.ammo[2].mag=="" and f.ammo[3].rounds==0,"upgrade preserves cartridges and starts new guns empty")
	var found={}
	for id in g.WORLD:
		var key=g.WORLD[id][1]
		if key in f.SUPPLY.SIZE:
			g.slots[id]="world"
			if key not in found:found[key]=id
	test.check(found.size()==11 and found.has_all(f.SUPPLY.SIZE.keys()),"all eleven ammunition and magazine models registered")
	if found.has_all(["mag9","ammo9","buck12","slug12","bird12"]):
		g.first=true;g.quick=["pistol","double12","sling2","sling1",""]
		g.slots.merge({"pistol":"p0","double12":"p1","sling2":"back2","sling1":"back1"},true)
		g.active="";g.refresh()
		test.head(g.START,0.,-.04)
		g.kit.select("pistol");f.stop();g.camera_tick(.2)
		test.check(g.pov_prop.find_child("Slide",true,false)!=null and g.hand_view.visible,"pistol uses the avatar and a sliding upper")
		g.slots[found.ammo9]="p2";f.reload(false)
		test.check(not f.mode and f.stock(found.ammo9)==24,"9mm cartridges require a magazine")
		g.slots[found.mag9]="p3";g.quick[4]=found.mag9
		f.reload(false);f.tick(.8);f.stop()
		test.check(f.stock(found.ammo9)==24 and g.owns(found.mag9),"cancelled reload preserves all loose ammo and magazine")
		f.reload(false);f.tick(2.)
		var p=f.ammo[2]
		test.check(p.rounds==15 and f.stock(found.ammo9)==9 and f.in_use(found.mag9) and not g.owns(found.mag9) and not g.quick[4],"seated 15-round magazine has a single owner")
		button(g,true);f.tick(.49);button(g,false)
		test.check(p.rounds==14,"pistol is semiautomatic")
		var saved=JSON.parse_string(JSON.stringify({"guns":f.ammo,"items":g.slots,"fireline":true}))
		test.check(f.valid(saved) and f.supply.restore(saved)==f.ammo,"json round trip retains loaded magazine and partial box")
		saved.items[found.mag9]="p3"
		test.check(not f.valid(saved),"reject magazine both seated and in a bag")
		f.reload(true);f.tick(2.)
		test.check(g.owns(found.mag9) and f.stock(found.mag9)==14 and not p.mag and not p.rounds,"unload returns the actual partial magazine")
		f.reload(false);f.tick(2.)
		test.check(p.rounds==15 and f.stock(found.ammo9)==8,"reload tops up a partially filled magazine")
		for n in 8:
			f.fire();f.tick(.24)
		f.reload(false);f.tick(2.)
		test.check(g.slots[found.ammo9]=="used" and f.stock(found.ammo9)==0 and f.replenish(found.ammo9) and not f.replenish(found.mag9),"spent boxes may be replenished but seated mags may not")
		g.slots[found.ammo9]="world"
		test.check(f.stock(found.ammo9)==24,"fresh box restored to full quantity")
		for i in 3:g.slots[found[f.SUPPLY.SHELLS[i]]]="p"+str(4+i)
		g.kit.select("double12");f.stop();g.camera_tick(.3)
		var a=f.ammo[3]
		test.check(f.views[3]==g.hand_view and g.pov_prop.is_visible_in_tree() and g.pov_prop.find_child("##sosgStock_twin",true,false)!=null and g.hand_prop.find_child("##sosgStock_twin",true,false)!=null,"double barrel has paired tubes on the third-person prop and the shared first-person rig")
		for i in 3:
			if i:test.press_key(KEY_B)
			var kind=f.SUPPLY.SHELLS[i]
			f.reload(false);f.tick(3.1)
			test.check(a.rounds==2 and a.kind==kind and f.stock(found[kind])==4,"two "+kind+" loaded and deducted")
			f.live.clear();f.fire()
			test.check(a.rounds==1 and f.live.size()==[6,1,14][i] and f.live[0].damage==[15,86,6][i],"one barrel fires "+kind+" group with correct damage")
			f.tick(.55)
		test.check(a.loose.buck12==1 and a.loose.slug12==1 and f.valid({"guns":f.ammo,"fireline":true}),"changing shell type retains unfired rounds")
		f.fire();f.tick(.55);f.fire()
		test.check(not a.rounds and not f.mode,"double barrel needs reloading after second shot")
		test.press_key(KEY_B);f.reload(false);f.tick(3.1)
		test.check(a.rounds==2 and f.stock(found.buck12)==3,"reload consumes recovered shell before boxed ammunition")
		g.kit.select("sling2");f.stop();test.press_key(KEY_B);f.reload(false);f.tick(3.1)
		test.check(f.ammo[1].kind=="slug12" and f.stock(found.slug12)==3 and f.ammo[1].reserve==7,"single barrel shares slug boxes without changing legacy buckshot")
		g.kit.select("sling1");f.stop()
		var recoil=[]
		for i in 3:
			g.play.posture(i,true);test.head(g.START,0.,0.)
			f.fire();recoil.append(g.pitch);f.tick(.23)
		test.check(recoil[1]>0. and recoil[1]<recoil[2] and recoil[2]<recoil[0],"crouching and prone both permit shooting and reduce recoil")
		var m=f.ammo[0]
		var initial=m.rounds
		button(g,true)
		for frame in 27:f.tick(1./60.)
		button(g,false)
		var after=m.rounds
		f.tick(.46)
		test.check(initial-after==5 and after==m.rounds,"M4 hold fires five times over 450 ms and release stops it")
		button(g,true);g.kit.select("pistol");f.tick(.8);button(g,false)
		test.check(m.rounds==after-1 and p.rounds==15 and not f.trigger_held,"weapon switch clears the trigger")
	g.slots=old.slots;g.quick=old.quick;g.first=old.first;g.active=old.active
	g.play.posture(old.stance,true);f.restore(old);g.refresh();f.stop()
	test.head(old.position,old.yaw,old.pitch)
	await test.wait_frames(2)
