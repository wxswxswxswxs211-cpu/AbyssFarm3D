extends RefCounted

# Track the physical shutter separately from its request. Only a fully
# exposed bay can be looted. Player drops subsequently live outside the bay.
const BAY=Vector3(-6.5,1.21,109.96)
const HIDDEN=["kit_yard","can_yard","gauze_yard"]
const STOCK={
	"kit_yard":["kit",Vector3(-6.78,1.242,109.761)],
	"can_yard":["can_c",Vector3(-6.22,1.242,109.758)],
	"gauze_yard":["gauze_house1",Vector3(-6.487,.832,109.785)],
	"opener_yard":["opener",Vector3(-4.354,.855,110.091)]
}
var opened=false
var fraction=0.
var shutter:StaticBody3D
var slide_sound:AudioStreamPlayer3D

func setup(g):
	for id in STOCK:
		var src=g.WORLD[STOCK[id][0]]
		g.WORLD[id]=[src[0],src[1],STOCK[id][1],src[3]]
	g.opened.can_yard=false
	var z=g.zone
	# The left bay remains sealed. The right leaf runs on two tracks over it.
	z.box(Vector3(-7.23,1.043,109.27),Vector3(2.94,2.049,.159),"454d46","steel",true)
	z.box(Vector3(-7.23,.293,109.57),Vector3(2.943,.568,.872),"454941","steel",true)
	for x in [-8.673,-7.222,-5.776]:
		z.box(Vector3(x,1.296,109.607),Vector3(.066,1.492,.639),"788175","steel",true)
	for y in [.583,.802,1.212,1.689,2.037]:
		z.box(Vector3(-7.23,y,109.644),Vector3(2.94,.049,.596),"79806f","steel",true)
	for y in [.507,2.072]:
		z.box(Vector3(-7.23,y,110.018),Vector3(3.144,.067,.161),"3f3b32","steel")
	z.box(Vector3(-7.951,1.313,109.969),Vector3(1.45,1.46,.06),"535d50","steel",true)
	for y in [.268,.749,1.839]:
		for i in 4:
			z.box(Vector3(-7.955,y+.045*i,110.008),Vector3(.77,.021,.021),"242a27","steel")
	shutter=z.collide(z,BAY,Vector3(1.444,1.471,.06))
	shutter.set_meta("surface","metal")
	slide_sound=AudioStreamPlayer3D.new()
	shutter.add_child(slide_sound)
	slide_sound.unit_size=2.
	slide_sound.max_distance=22.
	z.box(Vector3.ZERO,Vector3(1.444,1.47,.069),"637775","steel",false,shutter)
	for x in [-.653,.653]:
		z.box(Vector3(x,0,.043),Vector3(.079,1.43,.027),"485044","steel",false,shutter)
	for i in 4:
		z.box(Vector3(0,.442+.052*i,.043),Vector3(.79,.022,.019),"313937","steel",false,shutter)
	z.box(Vector3(0,.063,.043),Vector3(.456,.455,.022),"d8cfad","steel",false,shutter)
	for s in [Vector3(.103,.351,.025),Vector3(.351,.103,.025)]:
		z.box(Vector3(0,.063,.068),s,"ac392a","",false,shutter)
	z.box(Vector3(.516,-.04,.114),Vector3(.065,.373,.084),"d3a250","steel",false,shutter)
	for y in [-.196,.111]:
		z.box(Vector3(.516,y,.061),Vector3(.075,.087,.1),"332e24","steel",false,shutter)
	position_leaf()

func position_leaf():
	shutter.position=BAY+Vector3(-1.488*smoothstep(0.,1.,fraction),.082,.097)

func hidden(g,id):
	return id in HIDDEN and id not in g.street.dropped and (not opened or fraction<1.)

# Compare the exposed handle with the closest pickup on screen. The
# usual wide pickup cone would otherwise swallow F even on the handle.
func handle_focused(g,score):
	if not opened or g.pawn.position.z<BAY.z:return false
	var point=shutter.position+Vector3(.516,-.04,.165)
	if g.eye().distance_to(point)>2.22:return false
	return -g.cam.global_basis.z.dot(g.cam.position.direction_to(point))>maxf(.982,score) and g.cast(g.eye(),point).is_empty()

func targeted(g):
	var p=g.pawn.position
	if p.z<BAY.z or g.eye().distance_squared_to(BAY)>8.:return false
	var handle=shutter.position+Vector3(.516,-.04,.165)
	for point in [handle,BAY+Vector3(0,.18,.161)]:
		if g.eye().distance_to(point)>2.22:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(point))<(.8 if g.first else .927):continue
		if g.cast(g.eye(),point).is_empty():return true
	return false

func toggle(g):
	if not targeted(g):return
	opened=not opened
	# The old metal contact recordings play at the rail, independently
	# of footsteps. A quiet close does not retrigger a search.
	var sample=g.zone.audio.get("Metal2.ogg" if opened else "Metal4.ogg")
	if sample and not g.running_tests:
		slide_sound.stream=sample
		slide_sound.pitch_scale=.75 if opened else .91
		slide_sound.volume_db=-5. if opened else -13.
		slide_sound.play()
	if opened:
		g.encounter.yard_noise()
		g.notify("铁柜撞响了滑轨",1.55)
	refresh(g)

func refresh(g):
	for id in HIDDEN:
		g.drops[id].visible=g.slots[id]=="world" and not hidden(g,id)

func tick(g,dt):
	var goal=1. if opened else 0.
	if fraction==goal:return
	fraction=move_toward(fraction,goal,dt*1.64)
	position_leaf()
	if fraction==goal:refresh(g)

func restore(state):
	slide_sound.stop()
	opened=state.get("locker",false)
	fraction=1. if opened else 0.
	position_leaf()

static func adapt(d):
	# Pre-P3I games have neither the sliding leaf nor its supplies. Only the
	# in-memory copy is migrated. Do not silently restock a damaged new save.
	var state=d.get("street",{})
	if state.has("locker"):return state.locker is bool
	for id in STOCK:
		if not d.items.has(id):d.items[id]="world"
	if not d.opened.has("can_yard"):d.opened.can_yard=false
	return true
