extends "res://verify_field_route.gd"
const Duty=preload("res://fever_duty.gd")
const W=Duty.Work
const Watch=preload("res://duty_patrol.gd")
const Suit=preload("res://fever_body.gd")
var e
var rack

func post(i:int):
	var a=rack.anchors[i]
	await warp(a+Vector3(0.,.07,21.))
	e.near_outposts()
	await t.wait_frames(3)
	var rows=[]
	for id in Watch.POSTS:
		var spec=Watch.POSTS[id]
		if spec[1]!=i:continue
		rows.append(id)
		t.check(e.outposts.has(id),"loaded "+id)
		if not id in e.outposts:continue
		var z=e.outposts[id]
		var end=Watch.floor_at(g,a,spec[3])
		var at=Watch.floor_at(g,a,spec[2])
		var from=z.global_transform
		from.origin=at+U*.045
		var clear=at.is_finite() and end.is_finite() and not z.test_move(from,(end-at).slide(U))
		if not clear:
			print("BLOCK ",id," ",z.position-a," ",end-a)
			if at.is_finite() and end.is_finite():
				for h in [.16,.86,1.44]:
					var hit=g.cast(at+U*h,end+U*h)
					if hit:print("OBJECT ",hit.position-a," ",hit.collider.get_path())
		t.check(clear,"patrol clearance "+id)
		t.check(z.model.occupation==(W.SOLDIER if i in [0,3,9] else W.PATROL),"occupation "+id)
		t.check(not e.remains.goods[id].is_empty() and id in e.remains.places,"held stock "+id)
		t.check(z.resident_id==id and z.home.distance_to(a)>1.5 and z.hp>0,"identity "+id)
		z.model.pose("idle",.29,0.,.032)
	if i==0:
		for x in [13.,21.]:
			var eye=a+Vector3(x,1.55,-2.)
			t.check(not g.cast(eye,eye+U*2.2).is_empty() and g.cast(eye,eye+Vector3.BACK*6.).is_empty(),"covered, open front "+str(x))
		await show_at("camp",a+Vector3(23.,3.3,19.),a+Vector3(11.,1.45,-.4),44.)
		await show_at("radio",a+Vector3(12.47,1.63,2.94),a+Vector3(13.14,1.13,-2.27),43.)
		await show_at("apron",a+Vector3(15.2,1.61,6.5),a+Vector3(11.41,1.4,-1.5),55.)
	if i==3 or i==1:await show_at("patrol"+str(i),a+Vector3(-4.16,1.53,-.267),a+Vector3(2.02,1.24,-.05),34.)
	return rows

func route_trial():
	var a=rack.anchors[0]
	var z=e.outposts.get("camp_radio")
	if z==null:return
	# Damp the other guards and keep the player hidden across the apron.
	for actor in e.outposts.values():
		if actor==z:continue
		actor.collision_layer=0
		actor.collision_mask=0
	z.sight=0.
	z.combat.role=z.combat.Role.ORDINARY
	g.pawn.position=a+Vector3(23.,.1,22.)
	g.cam.position=g.eye()
	var destinations=[Vector3(-2.94,.075,0.),Vector3(21.,.079,-2.8),Vector3(12.,.03,-7.5),Vector3(13.,.079,-2.)]
	for local in destinations:
		var goal=a+local
		z.investigate(goal)
		z.memory=60.
		z.cooldown=70.
		z.next_call=50.
		var spent=0
		var lane=[]
		for i in 1750:
			if i%96==0:lane.append((z.position-a).snapped(Vector3.ONE*.1))
			if (z.position-goal).slide(U).length()<=.947:break
			spent=i+1
			z.tick(1./60.)
		print("DEST ",local," ",spent," ",z.position-a," ",lane)
		t.check(spent<1750 and z.position.y>a.y-.1,"follows actual aisle "+str(local))

func compatibility():
	var file="user://garrison_compatibility.json"
	t.check(g.store_game(file),"save patrol inventory")
	var data=JSON.parse_string(FileAccess.get_file_as_string(file))
	t.check(data.pockets==e.remains.EDITION and g.street.valid(data.duplicate(true)),"JSON patrol version")
	var prior=data.duplicate(true)
	prior.pockets=1
	prior.infected.erase("roam")
	var count=0
	for key in e.remains.reserved:
		var id=e.remains.reserved[key][0]
		if e.remains.first_edition(id)>1:
			prior.items.erase(key)
			prior.guns[2].packs.erase(key)
			prior.clothes.wet.erase(key)
			prior.opened.erase(key)
			count+=1
	var corrupt=prior.duplicate(true)
	var seed=e.remains.goods.camp_gate[0]
	corrupt.items[seed]="p0"
	t.check(not e.remains.adapt(corrupt),"reject a guard pocket injected into old save")
	t.check(g.street.valid(prior) and prior.items.size()==data.items.size() and prior.items[seed]=="used","extend previous street pockets")
	print("NEW GOODS ",count)
	var cut=data.duplicate(true)
	cut.items.erase(seed)
	t.check(not g.street.valid(cut),"reject missing physical goods")

func run():
	await start("garrison","garrison")
	e=g.encounter
	g.field_test=false;g.night_walk=false;g.running_tests=true
	rack=g.guns.rack
	await calendar(10,856.)
	air.set_weather(g,0,true)
	e.restore({})
	e.populate()
	var counts={}
	for key in e.remains.places:
		var role=Duty.job(key,Suit.OUTFITS.get(key,0))
		counts[Duty.LABEL[role]]=counts.get(Duty.LABEL[role],0)+1
	print("FAMILIES ",counts)
	t.check(counts.size()==Duty.LABEL.size() and counts["游客"]>=12 and counts["厨师"]>=2,"distinct professions")
	for id in ["port_police","watch_records","port_duty","watch_unit","west_registry","west_steps"]:
		t.check(e.remains.title(id).begins_with("巡警"),"local police "+id)
	for id in ["dock_hall","watch_tea"]:t.check(e.remains.title(id).begins_with("厨师"),"kitchen "+id)
	for id in ["watch_queue","port_bus","west_bench","west_street"]:t.check(e.remains.title(id).begins_with("游客"),"visitors "+id)
	var previous=[]
	for i in [1,2,7,3,9,0]:
		var guards=await post(i)
		for key in previous:t.check(key not in e.outposts,"left behind "+key)
		previous=guards
	if e.outposts.has("camp_radio"):
		var guard=e.outposts.camp_radio
		guard.hp-=9
		var injured=guard.hp
		var a=rack.anchors[0]
		guard.investigate(a+Vector3(.0,.09,.0))
		guard.guide(.017)
		t.check(guard.search_path.size()>=4 and absf(guard.search_path[0].x-a.x-13.)<.1 and guard.search_path[0].z<a.z+1. and guard.search_path[1].z>a.z+2. and guard.search_path[2].z>a.z+4. and guard.search_path[3].z<a.z+3.,"leave tent via door to investigate hall")
		await warp(a+Vector3(0.,.1,230.))
		e.near_outposts()
		t.check(not "camp_radio" in e.outposts,"archived")
		await warp(a+Vector3(0.,.07,20.))
		e.near_outposts()
		t.check("camp_radio" in e.outposts and e.outposts.camp_radio.hp==injured,"retains wounds")
		var d={}
		e.save_into(d)
		t.check(e.valid(d) and d.infected.roam.camp_radio[0]==injured,"valid outpost save")
		d.infected.roam.camp_unknown=[4,false,false]
		t.check(not e.valid(d),"reject invented garrison")
	compatibility()
	await physics_frame
	route_trial()
	end()
