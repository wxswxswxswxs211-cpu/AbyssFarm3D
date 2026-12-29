extends RefCounted
# A shallow medical wall cabinet. The door slides to the right in world X.
# Its contents become available only after the covered half is clear.
const SHELF=Vector3(-138.887,1.171,-197.383)
const HANDLE=Vector3(-.302,.184,-.462)
const HIDDEN=["gauze_service","kit_service","nf_meter","nf_iodine"]
var leaf:StaticBody3D
var sound:AudioStreamPlayer3D
var opened=false
var fraction=0.

func setup(z):
	for side in [-1,1]:
		z.box(SHELF+Vector3(.446*side,.212,0),Vector3(.047,.945,.636),"927f69","steel",true)
	for h in [-.229,-.026,.388,.66]:
		z.box(SHELF+Vector3(0,h,0),Vector3(.948,.051,.626),"899284","steel",true)
	z.box(SHELF+Vector3(0,-.139,-.32),Vector3(.91,.142,.042),"52675e","steel",true)
	for h in [-.278,.694]:
		z.box(SHELF+Vector3(.446,h,-.364),Vector3(1.927,.043,.094),"49433e","steel",true)
	leaf=z.collide(z,SHELF+Vector3(0,.211,-.362),Vector3(.93,.933,.059))
	leaf.set_meta("surface","metal")
	z.box(Vector3.ZERO,Vector3(.934,.933,.062),"c6bea1","steel",false,leaf)
	z.box(Vector3(0,.039,-.038),Vector3(.461,.461,.017),"296355","steel",false,leaf)
	for size in [Vector3(.087,.326,.024),Vector3(.32,.091,.024)]:
		z.box(Vector3(.0,.039,-.056),size,"e2dec6","plaster",false,leaf)
	for h in [-.343,.396]:
		z.box(Vector3(.0,h,-.041),Vector3(.811,.021,.019),"867966","steel",false,leaf)
	z.box(Vector3(-.302,-.027,-.073),Vector3(.051,.299,.101),"544a39","steel",false,leaf)
	sound=AudioStreamPlayer3D.new()
	leaf.add_child(sound)
	sound.unit_size=1.6;sound.volume_db=-6.;sound.max_distance=17.

func hidden(g,id):
	if id not in HIDDEN or (opened and fraction>=1.):return false
	# Player drops and subsequently moved items have their own saved position.
	return not g.drops.has(id) or g.drops[id].position.distance_squared_to(g.WORLD[id][2])<.000025

func refresh(g):
	for id in HIDDEN:g.drops[id].visible=g.slots[id]=="world" and not hidden(g,id)

func tick(g,dt):
	var goal=1. if opened else 0.
	if fraction==goal:return
	fraction=move_toward(fraction,goal,dt*2.36)
	pose()
	refresh(g)

func pose():
	leaf.position=SHELF+Vector3(smoothstep(.0,1.,fraction)*.955,.211,-.362)

func focused(g,best=.0):
	if g.pawn.position.z>SHELF.z-.3 or g.eye().distance_squared_to(SHELF)>8.:return false
	var handle=leaf.position+HANDLE-Vector3(.0,.211,-.362)
	for p in [handle,leaf.position+Vector3.FORWARD*.063]:
		if g.eye().distance_squared_to(p)>4.75:continue
		var dot=-g.cam.global_basis.z.dot(g.cam.position.direction_to(p))
		if dot>maxf(best,.892 if g.first else .957) and g.cast(g.eye(),p).is_empty():return true
	return false

func toggle(g):
	if not focused(g):return
	opened=not opened
	refresh(g)
	var clip=g.zone.audio.get("Metal2.ogg" if opened else "Metal4.ogg")
	if clip and not g.running_tests:
		sound.stream=clip
		sound.pitch_scale=1.09 if opened else .94
		sound.play()
	if opened:g.encounter.service_noise(SHELF,13.)

func restore(g,open_state):
	opened=open_state
	fraction=1. if opened else .0
	pose()
	refresh(g)
