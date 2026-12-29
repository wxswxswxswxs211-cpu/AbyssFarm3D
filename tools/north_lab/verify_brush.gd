extends "res://verify_field_route.gd"

func run():
	await start("brush","bird")
	await calendar(8,799.)
	var dog=zoo.chase
	var calls=zoo.calls
	var litter=zoo.litter
	await warp(g.START)
	var c=zoo.birds[0]
	print("LANE ",dog.origin," ",dog.state," birds ",zoo.birds.size()," ",c.n.position," ",zoo.bases)
	t.check(zoo.birds.size()==7 and zoo.poles.size()>7 and zoo.nuts.size()==2,"perches and field actors")
	t.check(c.n.visible and absf(c.n.position.z-7.68)<.01,"wire")
	var spot=c.n.position
	await show_at("post",spot+Vector3(1.53,.28,-.86),spot+U*.15,22.)
	await show_at("line",Vector3(2.8,1.77,13.8),spot+U*.13,37.)
	for a in zoo.birds:
		t.check(a.n.visible and (a.kind=="rook" or not a.n.get_node("Body/West").visible),"perched "+str(a.n.position))
		if a.kind=="finch":
			await show_at("perch"+str(zoo.birds.find(a)),a.n.position+Vector3(.52,.2,.64),a.n.position+U*.096,18.)
	var h=zoo.nuts[0]
	t.check(h.taken and h.n.visible,"squirrel under tree")
	await show_at("nut",h.n.position+Vector3(.83,.22,-.68),h.n.position+U*.16,21.)
	g.pawn.position=h.tree+Vector3.RIGHT*1.5
	for i in 24:zoo.tick(g,.024)
	await show_at("tree",h.n.position+Vector3(.59,-.28,-.35),h.n.position+U*.05,43.)
	for i in 22:zoo.tick(g,.024)
	t.check(h.height>.9 and h.n.position.y>1.82,"climbs trunk on approach")
	g.pawn.position=Vector3(-3.91,0.,16.4);g.cam.position=g.eye()
	for i in 65:zoo.tick(g,.018)
	t.check(litter.active and litter.flies.visible and litter.scuttle.visible and litter.top.distance_to(Vector3(-3.93,.97,17.84))<.03,"summer bin")
	var prev=litter.first_fly
	zoo.tick(g,.05)
	t.check(not prev.is_equal_approx(litter.first_fly),"moving cloud")
	await show_at("flies",litter.top+Vector3(.53,.32,-.68),litter.top+U*.106,36.)
	await show_at("beetle",litter.ground+Vector3(-.52,.26,-.75),litter.ground+Vector3(0.,.01,-.46),48.)
	g.pawn.position=litter.ground+Vector3.RIGHT*.71
	zoo.tick(g,.32);t.check(litter.scatter>.7,"scattering")
	g.kit.raining=true;zoo.tick(g,.06)
	t.check(not litter.flies.visible,"no flies in rain")
	await calendar(24,813.)
	zoo.tick(g,.06)
	t.check(not litter.flies.visible and not litter.scuttle.visible,"winter")
	await calendar(4,921.)
	print("CHASE ",dog.origin," ",dog.state)
	t.check(dog.state!="away","clear chase in starting area")
	if dog.state!="away":
		g.pawn.position=dog.hen.position+Vector3.BACK*5.4;g.cam.position=g.eye()
		zoo.tick(g,.016)
		await show_at("before",dog.hen.position+Vector3(1.06,.4,1.01),dog.hen.position+U*.23,21.)
		var views={}
		var closest=INF
		var high=.0
		for i in 240:
			zoo.tick(g,.05)
			closest=minf(closest,dog.hen.position.distance_to(dog.dog.position))
			high=maxf(high,dog.hen.position.y)
			if dog.state not in views and dog.spent>(.36 if dog.state=="flush" else 1.3):
				views[dog.state]=i
				var mid=(dog.hen.position+U*.26+dog.dog.position)*.5
				var eye=mid+Vector3(.17,1.05,2.34) if dog.state=="flush" else mid+Vector3(.22,.71,-3.3)
				await show_at(dog.state,eye,mid+U*.17,63. if dog.state=="flush" else 81.)
			if i%30==0:print(i," ",dog.state," ",dog.dog.position," ",dog.hen.position)
		t.check(closest>1. and closest<3. and high>3. and dog.seen>0,"dog closes and hen escapes")
		t.check("run" in views and "flush" in views and "retire" in views,"independent chase phases")
	g.pawn.position=g.START
	g.encounter.alert(1.)
	t.check(calls.hush>10. and c.scare,"gun alerts wildlife")
	for i in 32:zoo.tick(g,.04)
	await show_at("launch",c.n.position+Vector3(-.6,.33,1.28),c.n.position+U*.13,44.)
	t.check(c.n.position.y>7. and c.air>.93,"rising over street")
	var start_calls=calls.calls
	for i in 65:zoo.tick(g,.1)
	t.check(calls.calls==start_calls and c.air<.1,"silence and touchdown")
	g.cam.position=g.eye()
	for a in calls.samples:
		for v in calls.samples[a]:
			t.check(v!=null and v.get_length()>.12 and not v.loop,"short spot "+a)
	calls.age+=35.;calls.hush=.0
	var pos=g.cam.position+U*.2
	t.check(calls.call_at("rook",pos,-18.,8.,true) and calls.last_pos==pos,"local cue")
	var first=calls.last_sample["rook"]
	calls.age+=22.
	t.check(calls.call_at("rook",pos,-18.,8.,true) and calls.last_sample["rook"]!=first,"rotation")
	g.frozen=true;g._physics_process(.03)
	for a in calls.voices:t.check(not a.playing and not a.stream,"pause silences the pool")
	g.frozen=false
	await calendar(7,99.)
	zoo.tick(g,.1)
	t.check(not dog.hen.visible and not c.n.visible and not h.n.visible,"resting at night")
	await calendar(7,636.)
	for pt in [Vector2(-950.,-640.),Vector2(-3241.,-1433.),Vector2(2746.,758.),Vector2(1406.,1271.)]:
		await warp(Vector3(pt.x,g.region.plan.height(pt.x,pt.y),pt.y))
		print("WOOD ",pt," ",zoo.bases.size())
		var active=0
		for a in zoo.birds:
			if a.n.visible:
				active+=1
				t.check(a.n.position.distance_to(g.pawn.position)<94. and a.kind!="rook","anchored close after stream")
		if zoo.bases.size()>=6:
			t.check(active>=4 and h.n.visible,"resident songbirds and squirrels")
			if pt.x<0.:await show_at("pines"+str(absi(int(pt.x))),h.n.position+h.axis*.38+h.axis.rotated(U,PI*.5)*1.19+U*.27,h.n.position+U*.19,24.)
	await warp(Vector3(7220.,-21.,310.))
	t.check(not c.n.visible and not h.n.visible and not dog.hen.visible,"no land fauna in ocean")
	await warp(g.START)
	t.check(c.n.visible and h.n.visible,"return")
	end()
