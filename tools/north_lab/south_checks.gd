extends RefCounted

const LINE=preload("res://south_line.gd")
const DT=1./60.
const STANDS={
	"gauze_post":Vector3(-8.17,.004,52.4),
	"can_depot":Vector3(-6.08,.004,117.7),
	"meds_ticket":Vector3(14.45,.004,158.52),
	"can_train":Vector3(22.95,.004,159.3)
}
var t
var g

func run(suite):
	t=suite
	g=t.g
	g.cancel()
	g.field_test=false
	g.first=true
	g.active=""
	g.play.clear()
	g.play.posture(0,true)
	g.refresh()
	# Preserve the previous scenario's valid inventory as a pre-railway fixture.
	t.press_key(KEY_F5)
	var legacy=JSON.parse_string(FileAccess.get_file_as_string(g.path_save()))
	legacy.street.erase("hall")
	for id in LINE.LOOT:
		legacy.items.erase(id)
		legacy.opened.erase(id)
		legacy.scene.drops.erase(id)
	await routes()
	await hall()
	await supplies()
	persistence(legacy)

# Only the start is placed directly. Exercise every intermediate step through
# the same velocity, floor snap and collision code used by a walking player.
func march(target_z:float):
	var start:Vector3=g.pawn.position
	var dz=signf(target_z-start.z)
	for i in 5200:
		g.travel(DT,Vector2.UP,false,false)
		var p:Vector3=g.pawn.position
		if not g.pawn.is_on_floor() or absf(p.x-start.x)>.16:return false
		if (p.z-target_z)*dz>=0.:return absf(p.z-target_z)<.09
	return false

func routes():
	var paper=preload("res://north_index.gd").new()
	t.check(is_equal_approx(LINE.START.distance_to(LINE.END),156.) and is_equal_approx(paper.distances[paper.site(14)],156.),"railway walk matches 156 m on paper")
	await t.floor_start(LINE.START+Vector3.UP*.005,PI)
	var safe=march(LINE.END.z)
	t.check(safe and g.pawn.position.distance_to(LINE.END)<.15,"unbroken street to railway at "+str(g.pawn.position))
	await t.floor_start(Vector3(6.5,.005,149.5),PI*.5)
	t.check(cross_to(-21.),"freight apron connects to western footpath "+str(g.pawn.position))
	g.yaw=0.
	t.check(march(12.15),"western path returns to Station Street "+str(g.pawn.position))
	await t.floor_start(Vector3(6.5,.005,52.39),PI*.5)
	t.check(cross_to(-8.16) and g.life.enclosed() and g.near("gauze_post"),"enter post through the gap in the barriers "+str(g.pawn.position))
	await t.floor_start(Vector3(6.5,.005,117.84),PI*.5)
	t.check(cross_to(-6.08) and g.near("can_depot"),"depot supplies reachable from road "+str(g.pawn.position))
	await t.floor_start(Vector3(0.,.005,169.13),PI)
	t.check(march(190.),"both railway tracks crossed on foot")
	await t.floor_start(Vector3(-21.,.005,144.))
	safe=march(36.)
	t.check(safe and g.pawn.position.distance_to(Vector3(-21.,0.,36.))<.15,"western return lane at "+str(g.pawn.position))
	var edge=g.cast(Vector3(0,1,192.),Vector3(0,1,194.))
	t.check(not edge.is_empty() and edge.collider.get_meta("surface","")=="boundary","far side of railway has a physical limit")

func cross_to(x):
	var z=g.pawn.position.z
	for i in 920:
		g.travel(DT,Vector2.UP,false,false)
		if not g.pawn.is_on_floor() or absf(g.pawn.position.z-z)>.22:return false
		if g.pawn.position.x<=x:return true
	return false

func hall():
	var panel=g.street.hall
	var a=Vector3(18.,1.14,152.62)
	var b=Vector3(18.,1.14,155.34)
	await t.floor_start(Vector3(18.,.005,a.z),PI)
	g.camera_tick(.2)
	t.check(g.focused()=="home:9" and g.cast(a,b).get("collider")==panel.body,"closed freight door blocks the north entrance")
	t.press_key(KEY_F)
	g.timeline(.97)
	g.street.tick_doors(1.)
	await t.wait_frames(2)
	t.check(panel.open and panel.body.rotation.y>1.52 and g.cast(a,b).is_empty(),"F opens the freight door from outside")
	var entered=march(154.64)
	t.check(entered and g.life.enclosed(),"step over the station threshold into shelter")
	panel.open=false
	g.street.tick_doors(1.)
	t.check(panel.body.rotation.y>.2,"closing freight door yields to player in swing arc")
	var clear=march(157.)
	g.street.tick_doors(1.)
	t.check(clear and is_zero_approx(panel.body.rotation.y),"freight door closes once aisle is clear")
	t.check(not g.cast(g.eye(),g.eye()+Vector3.UP*30.).is_empty(),"waiting hall roof intercepts rain")
	var reached=march(165.25)
	t.check(reached and not g.life.enclosed(),"walk out onto the platform through the south exit")

func supplies():
	for id in STANDS:
		var p=STANDS[id]
		g.pawn.position=p
		var aim=g.eye().direction_to(g.drops[id].position+Vector3.UP*g.WORLD[id][3]*.5)
		t.head(p,atan2(-aim.x,-aim.z),asin(aim.y))
		await t.wait_frames(2)
		var focus=g.focused()
		t.press_key(KEY_F)
		g.timeline(1.2)
		t.check(focus==id and g.owns(id) and not g.drops[id].visible,"railway F pickup "+id+" targeting "+focus)

func persistence(legacy):
	var file=g.path_save()
	g.street.hall.open=true
	g.street.tick_doors(1.)
	var saved_at:Vector3=g.pawn.position
	t.press_key(KEY_F5)
	var fresh=JSON.parse_string(FileAccess.get_file_as_string(file))
	g.street.hall.open=false
	g.street.tick_doors(1.)
	g.pawn.position=g.START
	for id in LINE.LOOT:g.slots[id]="world"
	t.press_key(KEY_F9)
	t.check(g.street.hall.open and g.street.hall.body.rotation.y>1.52 and g.pawn.position.is_equal_approx(saved_at),"F5/F9 restores hall position and open hinge")
	var retained=true
	for id in LINE.LOOT:
		retained=retained and g.owns(id) and not g.drops[id].visible
	t.check(retained,"all four station supplies stay looted on reload")
	g.hp=65
	g.use("meds_ticket");g.timeline(1.8)
	t.check(g.hp==77 and not g.owns("meds_ticket"),"ticket counter medicine applies once")
	fresh.street.hall=[true,7.]
	fresh.hp=1
	t.write_fixture(fresh)
	t.press_key(KEY_F9)
	t.check(g.note=="审核存档不完整" and g.hp!=1 and g.street.hall.open,"invalid railway hinge rejected before applying state")
	t.write_fixture(legacy)
	var before=FileAccess.get_file_as_bytes(file)
	for id in LINE.LOOT:g.drops[id].position=Vector3.ZERO
	g.restore()
	var stocked=true
	for id in LINE.LOOT:
		stocked=stocked and g.slots[id]=="world" and g.drops[id].visible and g.drops[id].position.is_equal_approx(LINE.LOOT[id][1])
	t.check(stocked and not g.opened.can_train and not g.opened.can_depot,"P3G supplies appear unopened on their own shelves")
	t.check(not g.street.hall.open and is_zero_approx(g.street.hall.body.rotation.y) and before==FileAccess.get_file_as_bytes(file),"P3G defaults to closed freight door without rewriting original")
