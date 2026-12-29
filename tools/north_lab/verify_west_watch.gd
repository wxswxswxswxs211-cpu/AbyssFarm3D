extends "res://verify_drive_watch.gd"

const B=preload("res://west_beats.gd")
const W=B.W
const U=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT

func place(x,z,y=INF):
	return B.at(Vector2(x,z),y)

func film(key,eye,to):
	if DisplayServer.get_name()=="headless":return
	var visible=[g.ui.visible,g.pawn.visible,g.hand_view.visible]
	var tr=g.cam.transform
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	g.cam.look_at_from_position(W.A+eye,W.A+to)
	await t.snap("west_"+key)
	g.cam.transform=tr
	g.ui.visible=visible[0];g.pawn.visible=visible[1];g.hand_view.visible=visible[2]
	await physics_frame

func populate_city():
	await arrive(place(70.,-35.))
	var roster=B.build()
	var routes={}
	var max_live=0
	var q=PhysicsShapeQueryParameters3D.new()
	q.collision_mask=1
	var shape=CapsuleShape3D.new()
	shape.radius=.348;shape.height=1.9
	q.shape=shape
	var state=g.pawn.get_world_3d().direct_space_state
	for id in roster:
		var row=roster[id]
		var open=true
		t.check(e.outpost_kind(id)==row[0],"persist "+id)
		for i in 37:
			var at=row[1].lerp(row[2],i/36.)
			if id not in ["west_registry","west_files"]:at.y=place(at.x-W.A.x,at.z-W.A.z).y
			q.transform=Transform3D(Basis.IDENTITY,at+U*1.007)
			var hit=state.intersect_shape(q,1)
			if hit:
				print("BLOCK ",id," ",at-W.A," ",hit[0].collider.get_path()," ",hit[0].collider.global_position-W.A)
				open=false;break
		t.check(open,"clear path "+id)
	var first=place(70.,-35.)
	var peak=e.blocks.live.size()
	for index in 2:
		for z in [-234.,-114.,6.,126.]:
			for x in [-300.,-180.,-60.,60.,180.,300.]:
				var p=place(x+index*42.,z-index*22.)
				set_player(p)
				e.near_outposts()
				max_live=maxi(max_live,e.blocks.live.size())
				for id in e.blocks.live:
					if not routes.has(id):
						routes[id]=true
						t.check(e.outposts[id].home.distance_to(p)>=S.ROOM_BUFFER,"no ambush on load "+id)
	var missing=[]
	for id in roster:
		if not routes.has(id):missing.append(id)
	print("VISITED ",routes.size()," max ",max_live," centre ",peak," missing ",missing)
	t.check(max_live<=S.MAX_WEST and peak>=12 and not missing,"resident budget and coverage")
	await arrive(first)

func approach_city():
	await arrive(place(-484.,0.))
	await settle()
	for step in 1441:
		var x=-484.+step*.67
		set_player(place(x,0.),-PI*.5)
		e.near_outposts()
		observe()
		if step%60==0:await physics_frame
	print("APPROACH ",births," min ",nearest," peak ",maxima," surprise ",spotted," departures ",departures)
	t.check(maxima<=S.MAX_WEST and births>40,"city drive budget")
	t.check(nearest>S.TURN_BUFFER-.002 and not spotted and not departures,"no nearby visible pop-in on the highway")
	await arrive(g.START)

func journey(z,mark,hear,goal,tag):
	var from=z.position
	set_player(mark)
	z.enter("idle")
	z.velocity=Vector3.ZERO
	z.investigate(hear)
	var best=1000.
	var lost=0
	var sample=[]
	for i in 4600:
		z.tick(D)
		best=minf(best,z.position.distance_to(goal))
		if not z.is_on_floor() and i>8:lost+=1
		if best<1.25:break
		if i%360==0:sample.append(z.position-W.A)
		if i%480==0:await physics_frame
		if z.state=="idle":break
	print("JOURNEY ",tag," from ",from-W.A," best ",best," end ",z.position-W.A," air ",lost," ",sample," route ",z.search_path)
	t.check(best<1.25 and lost<24,"follow "+tag)

func hall():
	var place_=place(70.5,-40.)
	await arrive(place_)
	g.zone.paint_sky();g.region.weather(g);g.region.tick(g,.41)
	await film("district",Vector3(72.38,1.714,-11.49),Vector3(69.,6.121,-62.4))
	await film("registrar",Vector3(72.48,2.716,-67.84),Vector3(67.,2.583,-75.65))
	var inside=place(70.5,-72.,1.04)
	for id in ["west_registry","west_steps","west_pond"]:
		t.check(id in e.outposts,"live "+id)
		if not e.outposts.has(id):return
	var z=e.outposts.west_registry
	var solo=[z,e.outposts.west_steps,e.outposts.west_pond]
	for id in e.blocks.live:
		var other=e.outposts[id]
		if not solo.has(other):other.collision_layer=0
	for who in solo:
		set_player(who.home+Z*16.)
		var corner=who.corner
		var turn=false
		for i in 3870:
			who.tick(D)
			if who.corner!=corner:turn=true
			if turn and who.corner==corner:break
		t.check(turn and who.corner==corner,"out and back "+who.station+" "+str(who.position-W.A))
	var at=place(80.,-47.)
	await journey(z,place(56.,0.),at,at,"hall to far arcade")
	await journey(z,place(55.,-5.),inside,inside,"return via steps")
	at=place(91.,-15.)
	await journey(e.outposts.west_pond,place(66.,-1.),at,at,"detour round fenced lawn")
	await arrive(g.START)
	t.check(e.blocks.live.is_empty() and not g.region.west.paths,"street plan released")
	await arrive(place_)
	e.alert(.13)
	var soft=0
	for id in e.blocks.live:
		var a=e.outposts[id]
		if a.memory>0.:soft+=1
	e.alert()
	var loud=0
	for id in e.blocks.live:
		var a=e.outposts[id]
		if a.memory>0.:loud+=1
	t.check(soft<=3 and loud>=10,"gun report and muffled shot "+str([soft,loud]))
	for i in 337:
		for id in e.blocks.live:e.outposts[id].tick(D)
		if i<17 or i%40==0:await physics_frame
	await film("converge",Vector3(75.1,3.1,-26.3),Vector3(67.3,1.31,-40.))
	await film("square",Vector3(58.84,1.61,-36.79),Vector3(69.71,1.5,-41.52))
	print("PATH PLANS ",g.region.west.paths.plans)
	t.check(g.region.west.paths.plans<=e.blocks.live.size()*3,"detour budget")
	await arrive(g.START)

func retention():
	var at=place(70.5,-40.)
	await arrive(at)
	var tag="west_registry"
	if not tag in e.outposts:
		t.check(false,"missing resident");return
	var z=e.outposts[tag]
	z.damage("arm",16,true,2)
	var hp=z.hp
	e.outposts.west_steps.damage("head",102,true)
	var d={}
	e.save_into(d)
	t.check(e.valid(d) and d.infected.roam[tag][0]==hp and d.infected.roam.west_steps[0]==0 and d.infected.cuts[tag]==3,"individual cuts and deaths")
	var bad=d.duplicate(true)
	bad.infected.roam.west_queue_999=[100,false,false]
	t.check(not e.valid(bad),"no invented patrols")
	await arrive(g.START)
	t.check(not is_instance_valid(z),"retired out of view")
	await arrive(at)
	var back=e.outposts.get(tag)
	t.check(back and back.hp==hp and back.cuts==3 and not e.outposts.has("west_steps"),"return to district")
	await arrive(g.START)
	e.restore(JSON.parse_string(JSON.stringify(d)))
	await arrive(at)
	back=e.outposts.get(tag)
	t.check(back and back.hp==hp and back.cuts==3 and not e.outposts.has("west_steps"),"reload same district")
	await arrive(g.START)

func run():
	if FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;e=g.encounter;t.g=g
	await t.wait_frames(4)
	t.check(g.identity.locked and g.portrait_stage==null and not g.running_tests and not g.field_test,"normal life")
	await t.wait_frames(5)
	g.set_physics_process(false)
	g.zone.shift.set_day(10);g.zone.shift.set_time(780.)
	g.zone.shift.set_weather(g,0,true);g.zone.shift.snow_depth=0.
	e.breathing_room=0.
	await approach_city()
	await populate_city()
	await hall()
	await retention()
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
