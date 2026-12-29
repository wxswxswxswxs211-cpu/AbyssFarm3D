extends SceneTree
# --range in a separate review profile. Exercise the real hit resolver.
var g
var f
var t=preload("res://checks.gd").new()
var cpu=true
var fp
var field
var original={}
var peak=.0
var peak_name=""
const SET=["sling1","sling2","pistol","double12","ns_gold","ns_akm","ns_bk43","ns_cross","awm"]

func _initialize():call_deferred("run")
func grip(node):
	for m in node.find_children("*","SkeletonModifier3D",true,false):
		if m.has_method("supports_grip"):return m

func equip(id,stance=0):
	f.stop()
	g.active=id
	g.slots=original.duplicate()
	g.slots[id]="p2"
	g.play.posture(stance,true)
	g.refresh()
	f.bash.clear()
	f.tick(.85);f.stop()
	g.anim.play(g.play.clip(false),0.);g.anim.seek(.1,true);g.anim.pause()
	g.energy=100.
	g.camera_tick(.5)

func test_rules():
	g.encounter.drill(0)
	original=g.slots.duplicate()
	t.head(g.encounter.RANGE,PI*.5,-.09)
	var z=g.encounter.mob[0]
	var loc=g.pawn.position
	var target=loc+Vector3.LEFT*.915
	var n=g.encounter.noise
	var count=n.count
	z.position=target
	equip("ns_gold")
	var state=f.supply.state(g,f.ammo,2)
	state.rounds=0
	var hp=z.hp
	t.press_key(KEY_J)
	t.check(f.mode=="bash" and f.bash.short and g.energy==94.,"pistol and empty chamber")
	t.mouse_press(MOUSE_BUTTON_LEFT);t.press_key(KEY_Y)
	f.tick(f.duration*(f.bash.CONTACT-.002))
	t.check(not f.bash.committed and z.hp==hp and not g.left_hand and not f.trigger_held,"no hit during anticipation, busy hands")
	f.tick(.005)
	t.check(f.bash.committed and f.bash.connected and z.hp<hp and z.state=="stagger","stagger on contact")
	hp=z.hp
	f.tick(.041);f.tick(.31)
	t.check(z.hp==hp and not f.mode and state.rounds==0 and n.count==count+1 and n.latest=="bash","one hit and one local noise, zero ammo")
	t.mouse_press(MOUSE_BUTTON_XBUTTON1)
	t.check(f.mode=="bash" and f.bash.second,"alternate follow-up and mouse side key")
	z.position=loc+Vector3.LEFT*2.
	f.tick(1.)
	t.check(f.bash.committed and not f.bash.connected and z.hp==hp,"motion beyond reach dodges hit even after a hitch")
	equip("sling1")
	z.position=target
	t.mouse_press(MOUSE_BUTTON_RIGHT);t.press_key(KEY_J)
	t.check(f.mode=="bash" and not f.bash.short and not f.ads and not f.clearance.held,"lower the sight before a stock check")
	f.tick(.071);t.press_key(KEY_ESCAPE);t.press_key(KEY_J);f.tick(.80)
	t.check(z.hp==hp and not f.mode and not g.frozen,"cancel before impact, no instant restart")
	g.energy=1.
	t.press_key(KEY_J)
	t.check(not f.mode and g.energy==1.,"exhaustion")
	g.energy=90.;g.jumped=true
	t.press_key(KEY_J)
	t.check(not f.mode,"no attack in midair")
	g.jumped=false
	f.inspect_weapon();t.press_key(KEY_J)
	t.check(f.mode=="inspect" and g.energy==90.,"inspection is not interrupted")
	f.stop()
	var barrier=StaticBody3D.new()
	var body=CollisionShape3D.new()
	body.shape=BoxShape3D.new()
	body.shape.size=Vector3(.09,2.,1.4)
	barrier.add_child(body);g.add_child(barrier)
	barrier.position=loc+Vector3(-.391,.91,0.)
	await t.wait_frames(2)
	t.press_key(KEY_J);f.tick(1.)
	t.check(z.hp==hp and not f.bash.connected,"wall blocks contact")
	barrier.free()
	await t.wait_frames(2)
	var ammo=f.ammo.duplicate(true)
	t.press_key(KEY_J);f.tick(.92)
	t.check(f.bash.connected and z.hp<hp and f.ammo==ammo,"stock check connects exactly once on a long frame")
	g.encounter.reset()
	g.encounter.active=false

func check_grip(label):
	var error=.0
	for m in [fp,field]:
		error=maxf(error,maxf(m.primary_error,m.support_error))
		if not m.last_model.is_finite() or not m.posed:return false
	if error>peak:
		peak=error;peak_name=label
	return error<.004

func photograph(id,stage,pov):
	var name="check_"+id+"_"+stage+("_near" if pov else "_side")
	if not pov:
		g.actor.show()
		g.cam.fov=39.
		t.aim(g.pawn.position+Vector3(-1.52,1.47,1.48),g.pawn.position+Vector3(-.19,1.357,0.))
	await t.snap(name)
	g.cam.fov=g.pref.fov

func poses():
	t.head(g.encounter.RANGE,PI*.5,-.065)
	g.jumped=false
	if not cpu:g.ui.hide()
	for id in SET:
		for stance in 3:
			if not cpu and (stance or id not in ["sling1","ns_gold","ns_akm"]):continue
			g.first=true
			equip(id,stance)
			var ammo=f.ammo.duplicate(true)
			var label=id+" / "+str(stance)
			t.press_key(KEY_J)
			t.check(f.mode=="bash" and f.equipped>=0,label+" begin")
			var frames=0
			var amount=.0
			for rel in [.08,.2,.31,.425,.55,.73,.94]:
				f.tick(f.duration*(rel-amount));amount=rel
				g.first=true;g.camera_tick(.016)
				await t.wait_pose()
				var mark=label+" / "+str(rel)
				var ok=check_grip(mark)
				if ok:frames+=1
				else:print("CONTACT_ERROR ",mark," ",fp.primary_error," ",fp.support_error," ",field.primary_error," ",field.support_error)
				if not cpu and rel in [.2,.425,.73]:
					await photograph(id,str(roundi(100.*rel)),true)
					g.first=false;g.camera_tick(.03)
					await photograph(id,str(roundi(100.*rel)),false)
			f.tick(.9)
			t.check(frames==7 and g.play.stance==stance and f.ammo==ammo and not f.mode,label+" linked through recovery")
			if cpu:
				t.press_key(KEY_Y)
				t.press_key(KEY_J)
				f.tick(f.duration*.425);g.camera_tick(.04)
				await t.wait_pose()
				t.check(g.left_hand and check_grip(label+" mirrored") and g.pov_prop.visible,label+" alternate hand")
				f.tick(1.);t.press_key(KEY_Y)
	print("PEAK ",peak," ",peak_name)

func run():
	if not OS.get_cmdline_user_args().has("--range"):quit(2);return
	cpu=DisplayServer.get_name()=="headless"
	g=load("res://review.tscn").instantiate()
	if FileAccess.file_exists(g.auto_path()) or FileAccess.file_exists(g.path_save()):g.free();quit(2);return
	root.add_child(g)
	t.g=g;f=g.guns
	await t.wait_frames(6)
	g.set_physics_process(false)
	original=g.slots.duplicate()
	if cpu:await test_rules()
	fp=grip(g.hand_view);field=grip(g.actor)
	await poses()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
