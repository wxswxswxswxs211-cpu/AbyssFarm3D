extends "res://verify_field_route.gd"
const H=preload("res://hollow_plan.gd")
const P=preload("res://coast_plan.gd")
const F=Vector3.FORWARD
const R=Vector3.RIGHT
var halls
var world
var k=0
var b=Vector3.ZERO
var tag=""
func at(d,x=.0,y=.0):
	return b+Vector3(x+H.centre(k,d),H.floor_at(k,d)+y,-d)

func panorama():
	await show_at(tag+"mouth",at(-13.,1.,1.63),at(3.,0.,2.62),52.)
	await show_at(tag+"entry",at(-2.8,.31,1.61),at(12.,0.,1.88),62.)
	await show_at(tag+"back",at(8.,-.11,1.55),at(0.,0.,1.62),62.)
	await show_at(tag+"inside",at(19.,.16,1.55),at(31.,0.,2.11),59.)
	await show_at(tag+"depth",at(35.,-.12,1.58),at(42.,0.,1.62),60.)
	await show_at(tag+"end",at(47.,-.18,1.64),at(54.,0.,1.81),58.)
	if k:await show_at(tag+"exit",at(59.,0.,1.6),at(71.,0.,2.5),61.)
	await show_at(tag+"above",at(-18.,13.,19.),at(6.,0.,5.),61.)

func walk():
	var end=73. if k else 55.
	t.check(g.pawn.position.distance_to(at(-7.4))<.3,"start on apron "+tag)
	g.yaw=.0;g.pitch=0.
	g.pawn.velocity=Vector3.ZERO
	var issue=0
	var damp=0
	var check_roof=0
	var entered=false
	var emerged=false
	var extra=.0
	var previous=-99.
	var blocked=0
	for j in 3040:
		var d=b.z-g.pawn.position.z
		var off=g.pawn.position.x-at(d).x
		if d>=end:break
		if d<previous+.00025:
			blocked+=1
			if blocked>60:break
		else:blocked=0
		previous=d
		var motion=Vector2(at(d+1.27).x-g.pawn.position.x,-1.27).normalized()
		g.travel(1./60.,motion,false,false)
		if j%14==0:world.tick(g,1./60.)
		if d>5. and d<H.SPAN[k]-5.:
			entered=true
			if not g.kit.covered_pixel(g.pawn.position):damp+=1
			if absf(off)>1.39:issue+=1
			extra=maxf(extra,absf(at(d).y-g.pawn.position.y))
			if j%18==0 and not g.cast(g.pawn.position+U*1.71,g.pawn.position+U*12.6):check_roof+=1
		if k and d>71. and not g.kit.covered_pixel(g.pawn.position):emerged=true
	print("WALK ",tag," to ",g.pawn.position-b," damp ",damp," off ",issue," roof ",check_roof," delta ",extra)
	t.check(entered and b.z-g.pawn.position.z>=end-.02,"travel up the gallery "+tag)
	t.check(not issue and extra<.35,"no sudden drops "+tag)
	t.check(not check_roof and not damp,"stone roof and rain shelter "+tag)
	if k:t.check(emerged,"emerge in daylight")

func echoes():
	var p=at(32.,0.,.04)
	g.pawn.position=p
	g.pawn.velocity=Vector3.ZERO
	g.cam.position=p+U*1.66
	halls.delay=.23
	var knocks=halls.knocks
	var first=false
	var strikes=0
	var room=halls.rooms[k]
	if k:
		room.time=4.;room.interval=2.;room.bead.hide()
		strikes=room.falls
	var calls=g.region.fauna.calls
	calls.until.clear()
	for j in 208:
		calls.update(g,1./60.)
		halls.tick(g,1./60.)
		if k and room.bead.visible:first=true
	t.check(halls.knocks>knocks,"local cave sound "+tag)
	if k:
		t.check(first and not room.bead.visible and room.falls==strikes+1 and calls.last_kind=="minedrop","visible drip with water sound")
		t.check(room.pool.material_override.get_shader_parameter("elapsed")<.99,"basin ripple")
		var c=b+room.contact
		await show_at("rings",c+Vector3(-1.19,1.07,1.18),c,45.)
	var f="user://through_stone.json"
	g.store_game(f)
	var d=JSON.parse_string(FileAccess.get_file_as_string(f))
	g.pawn.position=g.START
	g.restore(f)
	t.check(g.pawn.position.distance_to(p)<.06 and g.kit.covered_pixel(p),"retain exact interior "+tag)
	d.erase("shafts")
	d.p=[b.x,at(1.).y+14.,b.z-1.]
	var written=JSON.stringify(d)
	var old=FileAccess.open("user://steppe.json",FileAccess.WRITE)
	old.store_string(written);old.close()
	g.restore("user://steppe.json")
	var q=g.pawn.position
	t.check(not H.reserve(q.x,q.z) and q.distance_to(b)<81. and absf(world.ground_at(q.x,q.z)-q.y)<.07,"recover legacy at open ground "+tag)
	t.check(FileAccess.get_file_as_string("user://steppe.json")==written,"legacy file unchanged "+tag)

func run():
	await start("hollow","rock")
	world=g.region;halls=world.hollows
	for i in 2:
		k=i;b=H.LIST[k];tag="arch_" if k else "mine_"
		await warp(at(-7.4,0.,.035))
		await calendar(11,665.)
		air.set_weather(g,0,true)
		for j in (71 if photos else 7):
			world.tick(g,.041)
			air.tick(g,.027)
			if photos:await process_frame
		g.zone.paint_sky();world.weather(g);world.tick(g,.016)
		t.check(halls.sites[k]!=null and halls.shell[k].faces,"passage loaded "+tag)
		var pf=at(22.)
		t.check(world.ground_at(pf.x,pf.z)>pf.y+6. and world.covered(pf) and not world.covered(pf+U*33.),"mountain above without covering summit "+tag)
		if k:
			t.check(halls.rooms[1].clusters>=18,"dripstone gallery")
			var c=halls.rooms[1]
			var pool=b+c.contact
			await show_at("karst",pool+Vector3(-4.,1.52,1.72),pool+U*1.76,68.)
			await show_at("bowl",pool+Vector3(-1.26,1.18,.915),pool,52.)
		else:t.check(halls.rooms[0].spans==13 and halls.rooms[0].skips==3,"ore skips and sets")
		await panorama()
		await physics_frame
		walk()
		await echoes()
	await warp(g.START)
	t.check(halls.sites==[null,null] and halls.close_to<0,"cleared")
	end()
