extends "res://verify_field_route.gd"
const Book=preload("res://arsenal_book.gd")
const CHECKPOINT="user://armory_trail.json"
var rack

func access(a,n):
	var h=g.cast(a+Vector3(0.,1.,0.),a-Vector3(0.,.85,0.))
	var entrance=g.cast(a+Vector3(0.,1.06,3.82),a+Vector3(0.,1.06,0.))
	var clear=g.cast(a+Vector3(-3.97,1.07,0.),a+Vector3(3.97,1.07,0.))
	t.check(h and absf(h.position.y-a.y-.059)<.021,"floor "+str(n))
	t.check(not entrance and not clear,"door and aisle "+str(n))
	if entrance:print("ENTRY ",entrance.collider.get_path()," ",entrance.position-a)
	if clear:print("AISLE ",clear.collider.get_path()," ",clear.position-a)
	if h:print("WALK ",n," ",h.position-a," ",h.collider.get_path())
	t.check(not g.cast(a+Vector3(0.,1.2,0.),a+U*4.6).is_empty(),"shelter "+str(n))
	for i in [-3.8,-1.9,0.,1.9,3.8]:
		var hit=g.cast(a+Vector3(i,2.6,0.),a+Vector3(i,.13,0.))
		t.check(not hit,"overhead "+str(n)+" "+str(i))
		if hit:print("GAP ",hit.collider.get_path())

func walk(a,n):
	var records=rack.benches[n]
	t.check(records.size()<=8 and records.size()>=1,"racks "+str(n))
	for record in records:
		var id=record[1]
		var row=record[0]
		var keep=g.slots.duplicate()
		var shortcuts=g.quick.duplicate()
		var good=true
		for key in [id,id+"_clip",id+"_box"]:
			if not rack.spots.has(key):continue
			var c=rack.spots[key]
			g.pawn.position=Vector3(c.x,a.y+.064,a.z+row.z-.942*signf(row.z))
			g.cam.position=g.eye()
			var visible=g.drops[key].is_visible_in_tree()
			var reached=g.near(key)
			var path=g.cast(g.pawn.position+U*.96,Vector3(c.x,a.y+1.024,a.z))
			if path:
				print("BLOCKED ",key," ",path.collider.get_path())
				good=false
			var lift=g.take(key)
			if not reached or not lift or not visible:
				var hit=g.cast(g.eye(),c+U*.055)
				print("MISS ",n," ",key," ",visible," ",reached," ",lift," ",g.eye()-a," ",g.drops[key].position-a," ",hit.collider.get_path() if hit else "none")
				good=false
		t.check(good and g.owns(id) and g.owns(id+"_box"),"reach "+id)
		g.slots=keep
		g.quick=shortcuts
		g.refresh()
	g.pawn.position=a+U*.067

func run():
	await start("stock-route","counter")
	rack=g.guns.rack
	g.running_tests=true
	await calendar(10,856.)
	air.set_weather(g,0,true)
	var total=0
	for n in rack.anchors.size():
		var a=rack.anchors[n]
		await warp(a+U*.062)
		g.zone.paint_sky()
		t.check(n in rack.nodes,"arrive "+str(n))
		access(a,n)
		total+=rack.benches[n].size()
		walk(a,n)
		if n in [0,1,3,5,7,8]:
			await show_at("hall"+str(n),a+Vector3(-3.88,1.681,.43),a+Vector3(-.455,.99,-.56),62.)
			await show_at("shed"+str(n),a+Vector3(-3.73,2.36,9.7),a+U*1.53,59.)
			var station=a+rack.benches[n][0][0]
			await show_at("table"+str(n),station+Vector3(.44,1.1,1.06),station+U*.065,49.)
	t.check(total==Book.GUNS.size(),"all sites represented")
	g.store_game(CHECKPOINT)
	var b=g.hp
	g.hp=11.
	g.restore(CHECKPOINT)
	t.check(g.hp==b,"independent save route")
	var first=rack.anchors[0]
	await warp(first+U*.06)
	t.check(rack.nodes.has(0) and rack.nodes.size()<rack.anchors.size(),"return and unload")
	var first_gun=rack.benches[0][1]
	g.pawn.position=first+Vector3(first_gun[0].x,.062,first_gun[0].z+1.)
	t.check(g.near(first_gun[1]),"available after return")
	end()
