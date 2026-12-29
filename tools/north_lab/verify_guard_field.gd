extends "res://verify_polar_trip.gd"
# Isolated review scene, with streamed sites, character rebuilds,
# inventory swaps, projectile paths and real JSON save/load.
const PathShot=preload("res://shot_path.gd")
const MAIL="ng_plate_hangar"
const KNIT="ng_riot_duty"
const POLICE="ng_patrol"
const POT="ng_steel_duty"

func run():
	await start("lite","vest")
	s=g.outfitter
	await sites()
	await protect()
	end()

func swap_guard(id,where):
	if not g.owns(id):into_pack(id)
	g.use(id)
	t.check(g.slots[id]==where and g.kit.equipped(where)==id,"wear "+where+" "+id)
	t.check(g.active!=id,"free hand after wear "+id)

func bruise(part,seat=false):
	var a=g.encounter
	a.recovery=.0
	a.breathing_room=.0
	var save=g.motor.seat
	if seat:g.motor.seat=0
	g.hp=100
	a.hurt(g.pawn.position+Vector3.FORWARD,20,9.,"contact",part)
	if seat:g.motor.seat=save
	return 100-g.hp

func trace():
	var id="ng_plate_lock"
	var node=g.drops[id]
	var place=node.transform
	node.position=Vector3(0.,20.,2.822)
	var source=node.position+Vector3(.0,.174,1.15)
	var end=source+Vector3.FORWARD*2.36
	var hit=s.first(g,source,end)
	t.check(hit and hit.item==id,"chest intersects actual textile")
	t.check(s.first(g,node.position+U,node.position-U).is_empty(),"neck aperture clears")
	t.check(s.first(g,source,end,{id:true}).is_empty(),"duplicate name rejected")
	var wear=s.condition[id]
	var shot={"p":source,"v":Vector3.FORWARD*64.,"life":1.1,"power":2,"family":"side","damage":40,"barrier":.0,"seen":{}}
	var heavy=shot.duplicate(true)
	heavy.family="heavy_scope";heavy.barrier=1.
	t.check(not PathShot.advance(g.guns,shot,.035,{},{}),"light shot stopped")
	t.check(s.condition[id]<wear and s.condition[id]>.0,"independent damage")
	t.check(PathShot.advance(g.guns,heavy,.035,{},{}),"heavy projectile continues")
	t.check(heavy.damage<40 and heavy.damage>0 and heavy.barrier<1. and id in heavy.get("guards",{}),"remaining energy after plate")
	var left=s.condition[id]
	t.check(PathShot.advance(g.guns,heavy,.03,{},{}) and left==s.condition[id],"no double charge on exit")
	node.transform=place

func protect():
	await warp(Vector3(.0,.03,1.8))
	var before=readback()
	for id in s.stock:
		t.check(g.ui.icon_for(id) is Texture2D and g.ui.icon_for(id).get_width()==72,"bag cutout "+id)
		t.check(g.burden.weigh(g,id)>.4,"nonzero load "+id)
		t.check(id in g.kit.wet and g.kit.home[id] in ["vest","head"],"registered "+id)
	var warm=g.kit.insulation()
	swap_guard(MAIL,"vest")
	swap_guard(KNIT,"head")
	t.check(g.kit.insulation()>warm and not g.kit.allowed(MAIL,"top") and not g.kit.allowed(KNIT,"vest"),"independent layer")
	t.check(g.kit.equipped("top")!="" and not g.cap.visible and not g.looks.hair.visible,"coverage and shirt kept")
	t.check(g.ui.cells.has("vest") and g.ui.cells.has("pack"),"dedicated socket")
	var a=s.condition[MAIL];var h=s.condition[KNIT]
	t.check(bruise("leg")==20 and a==s.condition[MAIL] and h==s.condition[KNIT],"uncovered ankle")
	t.check(bruise("chest",true)==0 and a==s.condition[MAIL],"vehicle check before wear")
	t.check(bruise("chest") in range(1,12) and a>s.condition[MAIL] and h==s.condition[KNIT],"torso absorption")
	a=s.condition[MAIL]
	t.check(bruise("head") in range(1,12) and h>s.condition[KNIT] and a==s.condition[MAIL],"helmet absorption")
	t.check(bruise("face")<20,"closed visor")
	t.press_key(KEY_J)
	t.check(not s.visor_up,"reserve J for weapon strike")
	t.press_key(KEY_I)
	var lens=g.looks.head.get_node("ProtectiveHeadgear/Vizor")
	s.tick(g,.098)
	var angle=lens.rotation.x
	t.check(bruise("face")<20,"face protection follows the moving shield")
	s.tick(g,.311)
	t.check(angle<-.1 and angle>-.99 and lens.rotation.x<angle,"shield hinge swept")
	h=s.condition[KNIT]
	t.check(s.visor_up and bruise("face")==20 and s.condition[KNIT]==h,"open visor exposes face")
	swap_guard(POT,"head")
	t.check(bruise("face")==20 and s.condition[POT]==100.,"steel pot keeps face open")
	t.check(g.slots[KNIT].begins_with("p"),"swap leaves old headgear in bag")
	swap_guard(KNIT,"head")
	swap_guard(POLICE,"vest")
	t.check(g.slots[MAIL].begins_with("p"),"plate returns to pocket")
	var dry=g.burden.weigh(g,POLICE)
	g.kit.wet[POLICE]=73.
	t.check(g.burden.weigh(g,POLICE)>dry and s.condition[POLICE]==100.,"wet armor weighs more without losing condition")
	t.check(bruise("chest")<20 and s.condition[POLICE]<100. and s.condition[MAIL]==a,"two vests independent")
	s.wear(g,POLICE,900.)
	t.check(s.condition[POLICE]==0. and bruise("chest")==20 and g.label(POLICE).contains("破损"),"exhausted protection")
	swap_guard(MAIL,"vest")
	trace()
	var saved=readback()
	s.visor_up=false
	s.condition[MAIL]=.0
	g.hp=9
	g.restore(PATH)
	t.check(g.hp==saved.hp and is_equal_approx(a,s.condition[MAIL]) and s.visor_up and s.condition[POLICE]==.0 and g.kit.wet[POLICE]==73.,"condition and wear in real save")
	t.check(g.kit.equipped("vest")==MAIL and g.kit.equipped("head")==KNIT and g.skin.has_node("ProtectiveVest"),"worn shapes restored")
	for bad in ["overshoot","missing","negative","duplicate","wet","wrong","visor","partial","mixed"]:
		var copy=saved.duplicate(true)
		match bad:
			"overshoot":copy.guard.condition[MAIL]=101.
			"missing":copy.guard.condition.erase(MAIL)
			"negative":copy.guard.condition[KNIT]=-1
			"duplicate":copy.scene.drops[MAIL]=[1,1,1]
			"wet":copy.clothes.wet.erase(MAIL)
			"wrong":copy.items[MAIL]="head";copy.items[KNIT]="vest"
			"visor":copy.guard.shield=1
			"partial":copy.items.erase(MAIL)
			"mixed":copy.erase("guard")
		write_case(copy)
		g.hp=27;g.restore(STAGE)
		t.check(g.hp==27 and is_equal_approx(a,s.condition[MAIL]),"reject damaged manifest "+bad)
	await wagon()
	var prior=before.duplicate(true)
	prior.erase("guard")
	for id in s.stock:
		prior.items.erase(id)
		prior.scene.drops.erase(id)
		prior.clothes.wet.erase(id)
	write_case(prior)
	g.restore(STAGE)
	t.check(g.hp==before.hp and s.condition[MAIL]==100. and not s.visor_up and g.slots[MAIL]=="world","old save gets complete original shelf")
	t.check(readback().guard==before.guard,"upgrade exactly once")

func wagon():
	var m=g.motor
	await warp(m.position+Vector3(4.,.05,3.))
	m.stream(g)
	m.opened[1]=true;m.angles[1]=m.HATCH
	m.sync_body()
	g.pawn.position=m.body.to_global(Vector3(0.,.095,3.17))
	await t.wait_frames(2)
	t.check(m.storage.access(g) and g.move_item(POLICE,"car0"),"worn-out vest in trunk")
	g.store_game("user://guard_trunk.json")
	s.condition[POLICE]=72.
	g.restore("user://guard_trunk.json")
	t.check(g.slots[POLICE]=="car0" and s.condition[POLICE]==.0,"trunk keeps wet damaged vest")
