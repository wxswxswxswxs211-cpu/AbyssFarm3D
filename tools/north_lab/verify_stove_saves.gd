extends SceneTree

class FireProbe extends "res://life.gd":
	func nearby():
		return 0

class FuelProbe extends RefCounted:
	var twigs=2
	var bark=0

class AuditProbe extends RefCounted:
	const BINS=["p0","p1","p2"]
	var WORLD={"shirt":[],"trousers":[],"lighter":[],"coat":[]}
	var slots={"shirt":"top","trousers":"legs","lighter":"p1","coat":"world"}
	var drops={}
	var inspection=false
	var note=""
	var life=FireProbe.new()
	var wild=FuelProbe.new()
	# The current slot validator distinguishes bags from car storage even
	# in an older save with no vehicles. Use its real bin parser.
	var motor={"storage":preload("res://car_storage.gd").new()}
	var kit=preload("res://tailor.gd").new()
	var play=preload("res://motion.gd").new()

	func begin():
		life.g=self
		life.add_child(life.bite)
		life.add_child(life.crackle)
		kit.g=self
		kit.home=kit.GEAR.duplicate()
		kit.storage=["coat"]
		drops.coat=Node3D.new()
		life.add_child(drops.coat)
		for i in 3:
			var s={"f":0.,"kind":false,"on":false,"loaded":false,"light":Node3D.new(),"flame":Node3D.new(),"logs":Node3D.new()}
			for name in ["light","flame","logs"]:life.add_child(s[name])
			life.stoves.append(s)
		play.setup(self)

	func notify(message):
		note=message

	func owns(id):
		return id in slots and slots[id] not in ["used","world"]

var g := AuditProbe.new()
var checks := 0
var fails := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	checks+=1
	if not ok:fails+=1
	print(("PASS  " if ok else "FAIL  ")+label)

func payload(rows: Array) -> Dictionary:
	var data={"version":4,"items":g.slots.duplicate(),"quick":["lighter","","","",""],"active":"lighter","stance":0,"clothes":g.kit.data(),"scene":g.life.data()}
	data.scene.fires=rows
	return data

func invalid(rows: Array) -> bool:
	return not g.play.load_state(payload(rows))

func run():
	g.begin()
	root.add_child(g.life)
	var early := [20.,true,false]
	var low := [6.25,true,true]
	var ready := [55.,true,false]
	var cold := [0.,false,false]
	var source := payload([ready,early,low])
	source.scene.drops.coat=[1.25,0.,-2.]
	var temp := "user://p3-fire-test-legacy-only.json"
	var original := JSON.stringify(source)
	var f := FileAccess.open(temp,FileAccess.WRITE)
	f.store_string(original)
	f.close()
	var readback = JSON.parse_string(FileAccess.get_file_as_string(temp))
	var restored: bool = g.play.load_state(readback)
	check(restored and g.play.restored_legacy_stoves,"108-format JSON accepted by actual motion.load_state")
	if not restored:
		finish()
		return
	check(readback.scene.fires==[[55.,true,false,true],[20.,true,false,false],[6.25,true,true,true]],"exact remaining time, kindling, flame, and legacy relight eligibility")
	check(FileAccess.get_file_as_string(temp)==original,"legacy file bytes unchanged")
	check(readback.items==source.items and readback.quick==source.quick and readback.active=="lighter","inventory and quick links unchanged")
	g.life.restore(readback.scene)
	check(is_equal_approx(g.life.stoves[2].f,6.25) and g.life.stoves[2].flame.visible and g.life.stoves[2].light.visible,"actual life.restore keeps a low-fuel active stove visibly lit")
	check(g.drops.coat.position==Vector3(1.25,0.,-2.),"existing dropped item location preserved")
	g.life.fire_action("light")
	check(g.life.stoves[0].on and g.life.stoves[0].f==55.,"stopped legacy stove with more than 20 seconds can relight without adding fuel")
	var bystander := payload([early,cold,[35.,false,false]])
	check(g.play.load_state(bystander) and bystander.scene.fires[2]==[35.,false,false,true],"unlit historical stove with fuel keeps it, without inventing tinder")
	g.life.restore(bystander.scene)
	g.life.fire_action("light")
	check(not g.life.stoves[0].on and g.life.stoves[0].f==20.,"twigs alone do not ignite")
	var modern := payload([[40.,true,false,false],[20.,true,false,false],[6.25,true,true,true]])
	var expected: Array = modern.scene.fires.duplicate(true)
	check(g.play.load_state(modern) and not g.play.restored_legacy_stoves and modern.scene.fires==expected,"183-format loaded false is not inferred away")
	g.life.restore(modern.scene)
	g.life.fire_action("light")
	check(not g.life.stoves[0].on and g.life.stoves[0].f==40.,"multiple modern tinder loads do not turn into wood")
	check(g.life.data().fires==expected,"next explicit save still uses four fields")
	check(invalid([ready,[20.,true,false,false],cold]),"mixed schemas rejected")
	check(invalid([[15.,true],early,cold]),"truncated stove tuple rejected")
	check(invalid([ready,early]),"wrong stove count rejected")
	check(invalid([["55",true,false],early,cold]),"numeric string rejected")
	check(invalid([[-1.,true,false],early,cold]),"negative fuel rejected")
	check(invalid([[INF,true,false],early,cold]),"nonfinite fuel rejected")
	check(invalid([[55.,1,false],early,cold]),"non-boolean flags rejected")
	check(invalid([[0.,true,true],early,cold]),"impossible burning empty stove rejected")
	check(invalid([[20.,true,true,false],[20.,true,false,false],[0.,false,false,false]]),"impossible modern burning with no load rejected")
	var bad := payload([ready,early,low])
	bad.quick[0]="not_a_real_item"
	check(not g.play.load_state(bad) and bad.scene.fires[0].size()==3 and g.life.data().fires==expected,"bad hotbar rejects load without mutating pending rows or current stoves")
	var v3 := payload([cold,cold,cold])
	v3.version=3;v3.items.lighter="grip";v3.items.erase("coat")
	v3.erase("stance");v3.erase("scene");v3.erase("clothes");v3.erase("active")
	check(g.play.load_state(v3) and v3.active=="lighter" and v3.items.lighter=="p0" and not g.play.restored_legacy_stoves,"older v3 grip migration still works")
	finish()

func finish():
	g.life.free()
	print("RESULT ",checks," checks, ",fails," failures")
	quit(1 if fails else 0)
