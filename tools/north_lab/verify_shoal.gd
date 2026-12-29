extends "res://verify_field_route.gd"
const P=preload("res://coast_plan.gd")
const B=P.FLOW
const DT=1./60.
var fish
var region
var calls

func place(p):
	await warp(Vector3(p.x,P.height(p.x,p.y),p.y))
	g.pawn.position.y=region.ground_at(p.x,p.y)+.035
	g.pawn.velocity=Vector3.ZERO
	g.cam.position=g.eye()
	air.set_weather(g,0,true)
	await calendar(11,573.)
	fish.finish()
	fish.search=.0
	for i in 64:
		air.tick(g,DT)
		region.tick(g,DT)
		if photos and i%3==0:await process_frame
	g.zone.paint_sky()
	region.weather(g)
	region.tick(g,DT)
	await t.wait_frames(2)

func scouts(point,expected,id):
	await place(point)
	var label=" "+id
	print("SHOAL ",id," point=",g.pawn.position," found=",fish.kind," size=",fish.size," patch=",fish.where)
	t.check(fish.kind==expected and fish.size==(5 if expected=="trout" else 9),"species and school"+label)
	if not fish.kind:return
	t.check(not g.cast(g.eye(),fish.where+U*.08),"bank sightline"+label)
	var start=fish.where
	g.yaw=PI*.5
	g.cam.rotation.y=g.yaw
	fish.tick(g,calls,DT)
	t.check(fish.where==start,"anchored while turning"+label)
	var root=fish.stock[0].node
	t.check(root.name.begins_with(expected) and root.get_node("Body/Wrist/Fork").mesh!=null,"independent caudal joint"+label)
	var old=fish.stock[0].p
	var fin=fish.stock[0].muscle
	await show_at(id+"_patch",start+Vector3(.68,4.71,1.63),start,59.)
	await show_at(id+"_bank",g.eye(),start,46.)
	var done=fish.entries
	var heard=fish.sounds
	var visible=false
	var escaped=false
	var greatest=.0
	var shifted=.0
	var expired=false
	for i in 985:
		calls.update(g,DT)
		fish.tick(g,calls,DT)
		for a in fish.stock:
			if fish.depth(g,a.p)<.23:escaped=true
			greatest=maxf(greatest,a.p.distance_to(fish.centre))
		shifted=maxf(shifted,old.distance_to(fish.stock[0].p))
		if fish.jumping>=0:
			var leap=fish.stock[fish.jumping]
			if not visible and leap.air/leap.duration>=.454:
				visible=true
				var up=leap.node.position
				var side=Vector3(leap.n.y,0.,-leap.n.x)
				t.check(leap.node.visible and up.y>fish.spot(leap.p).y+.123,"mesh clears water"+label)
				await show_at(id+"_turn",up+side*1.17+U*.252,up,36.)
				await show_at(id+"_rise",start+Vector3(1.,1.9,5.),up-U*.2,37.)
		elif fish.entries>done and not expired:
			if fish.splash.z>.175:
				t.check(fish.drops.visible,"splash spray"+label)
				expired=true
				var at=fish.spot(Vector2(fish.splash.x,fish.splash.y))
				await show_at(id+"_ring",at+Vector3(1.,.91,.2),at,43.)
		if expired and fish.splash.w<=.0:break
	print("LIFE ",fish.where," max ",greatest," drift ",shifted," splash ",fish.entries-done," sound ",fish.sounds-heard)
	t.check(shifted>.35 and fish.stock[0].muscle!=fin,"moving and flexing"+label)
	t.check(not escaped and greatest<11.75,"stay off gravel"+label)
	t.check(visible and fish.entries>done and fish.splash.w<=.0 and not fish.drops.visible,"breach followed by fading rings"+label)
	t.check(fish.sounds>heard and calls.last_kind=="fish","local reentry sound"+label)
	zoo.panic(fish.where+U*1.2,1.)
	for i in 52:fish.tick(g,calls,DT)
	t.check(fish.stock[0].dive>=.76 and fish.alarm>2.,"dive at report"+label)
	fish.alarm=0.
	fish.jump_in=.0
	air.ice=1.
	for i in 360:fish.tick(g,calls,DT)
	t.check(fish.jumping<0 and fish.entries==done+1,"no leap below ice"+label)
	air.ice=.0

func run():
	await start("shoal","shoal")
	region=g.region
	calls=zoo.calls
	fish=zoo.fish
	t.check(not fish.kind and fish.root.get_child_count()==0,"no fish in town")
	await scouts(Vector2(-2884.814,-2896.),"trout","lake")
	await scouts(Vector2(5831.047,1295.),"herring","sea")
	await scouts(Vector2(-2818.354,-3488.),"trout","bend")
	await warp(g.START)
	t.check(fish.root.get_child_count()==0 and fish.stock.is_empty() and fish.size==0,"no stranded nodes")
	t.check(fish.material.get_shader_parameter("school")==Vector4.ZERO and fish.material.get_shader_parameter("dimple")==Vector4.ZERO,"no stale shadow at next water")
	end()
