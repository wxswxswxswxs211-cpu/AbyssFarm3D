extends SceneTree
const TEST=preload("res://checks.gd")
const ST=preload("res://night_walk.gd").Stage
const DT=1./60.
var g
var probe=TEST.new()

func _initialize():call_deferred("route")

func settle():
	for i in 8:await physics_frame
	g=current_scene
	probe.g=g
	g.set_physics_process(false)

func leg(axis:int,target:float):
	var sign_=signf(target-g.pawn.position[axis])
	g.yaw=-sign_*PI*.5 if axis==0 else PI if sign_>0. else 0.
	var budget=ceili(absf(target-g.pawn.position[axis])*60.)+90
	for i in budget:
		var braking=(target-g.pawn.position[axis])*sign_<.08
		g.travel(DT,Vector2.ZERO if braking else Vector2.UP,false,false)
		g.encounter.tick(DT)
		g.night_walk.advance(g,DT)
		if i%30==0:
			g.zone.shift.tick(g,.5);g.kit.tick(.5);g.identity.tick(.5)
		if braking and g.pawn.velocity.length()<.05:
			print("WALK ",g.pawn.position," t=",g.night_walk.seconds," hp=",g.hp," stage=",g.night_walk.stage)
			return absf(g.pawn.position[axis]-target)<.87
	return false

func route():
	if not OS.get_cmdline_user_args().has("--return"):
		push_error("Use -- --return in an isolated preview profile")
		quit(1)
		return
	change_scene_to_file("res://review.tscn")
	await settle()
	probe.check(g.night_walk and g.field_test and g.first and g.focused()=="feeder","standalone --return selects isolated fog trial")
	if not g.night_walk:
		await probe.finish()
		return
	probe.check(g.encounter.mob.size()==1 and g.encounter.worker and g.encounter.active,"only the works walker is awake")
	probe.press_key(KEY_F);g.timeline(.96)
	probe.check(g.zone.beacons.powered and g.encounter.worker.memory>0.,"worker investigates at switch contact")
	g.night_walk.stage=ST.TO_SHOP
	g.hp=1;g.hydration=0;g.identity.damage_clock=5.99
	g.identity.tick(DT);g.night_walk.advance(g,DT)
	probe.check(g.night_walk.stage==ST.FAILED and g.hp>0 and g.encounter.worker.memory==0.,"death from thirst and respawn at shop are not a success")
	probe.press_key(KEY_F7)
	await settle()
	probe.check(g.night_walk.stage==ST.READY and not g.zone.beacons.powered and g.encounter.mob.size()==1 and g.encounter.worker.memory==0.,"F7 clean retry")
	var hp=g.hp
	probe.press_key(KEY_F);g.timeline(.96)
	g.zone.shift.ice=.85
	probe.check(leg(2,-222.) and leg(0,6.5) and g.night_walk.stage==ST.TO_HUT,"take the far shoulder to the turn")
	probe.check(g.hp==hp and g.encounter.worker.state=="idle","across-road route loses pursuit")
	probe.check(leg(2,-174.) and g.night_walk.stage==ST.TO_SHOP,"warm hut checkpoint")
	probe.check(leg(2,10.5) and g.night_walk.stage==ST.HOME,"reach Station Street by the shop")
	var spent=g.night_walk.seconds
	g.night_walk.advance(g,1.)
	probe.check(spent>90. and spent<180. and spent==g.night_walk.seconds and g.zone.shift.fog>.98,"time freezes on arrival within fog window")
	probe.press_key(KEY_F4)
	probe.check(g.night_walk==null and not g.encounter.active and g.season_spot==0,"F4 exits to quiet tour")
	probe.press_key(KEY_F5);probe.press_key(KEY_F9)
	probe.check(not FileAccess.file_exists(g.path_save()) and not FileAccess.file_exists(g.auto_path()),"retry and full route leave both slots untouched")
	# Thousands of simulated footsteps can be processed inside one frame.
	# Release the queued playbacks before shutting the engine down.
	g.zone.stop_sounds()
	for i in 5:await process_frame
	print("RESULT ",probe.count," checks, ",probe.errors," failures")
	await probe.finish()
