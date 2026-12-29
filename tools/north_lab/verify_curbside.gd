extends "res://verify_ward_path.gd"
const City=preload("res://city_blocks.gd")
const Paths=preload("res://city_passage.gd")
const Road=preload("res://road_sites.gd")
const Book=Road.Extra
const Cargo=preload("res://luggage_rack.gd")
const Archive=preload("res://road_archive.gd")

func before():
	var save=record.duplicate(true)
	var table=save.motor.garage.exchange
	table.erase("curb_racks")
	save.town_stage=5.
	for i in range(table.racks.size()-1,-1,-1):
		var row=table.racks[i]
		if Book.curb(int(row[0])):
			for bag in [save.items,save.scene.drops,save.loads,save.wild.ages,save.wild.clocks]:
				bag.erase(row[1])
			table.racks.remove_at(i)
	return save

func validate():
	var old=before()
	var list=old.motor.garage.exchange.racks
	t.check(list.size()+8==record.motor.garage.exchange.racks.size(),"only the new cases are missing")
	var sample=old.duplicate(true)
	t.check(g.street.valid(sample) and sample.motor.garage.exchange.racks.size()==list.size()+8,"pre-street garage is expanded")
	for marker in ["false","broken","forged","oldpartial","newpartial"]:
		var d=before() if marker in ["broken","forged","oldpartial"] else record.duplicate(true)
		var table=d.motor.garage.exchange
		match marker:
			"false":table.curb_racks=false
			"broken":table.curb_racks=true
			"forged":d.items[Cargo.stock(int(record.motor.garage.exchange.racks[-1][0]))]="used"
			_:table.racks.remove_at(0)
		t.check(not g.street.valid(d),"reject "+marker)

func import_bay(v,where):
	var save=before()
	save.p=Move.xyz(where)
	var file=FileAccess.open(OLD,FileAccess.WRITE)
	file.store_string(JSON.stringify(save))
	file.close()
	var digest=FileAccess.get_sha256(OLD)
	g.hp=24.
	g.restore(OLD)
	var p=g.pawn.position
	t.check(g.hp==save.hp and digest==FileAccess.get_sha256(OLD),"read, never rewrite the old save")
	t.check(p.distance_to(where)<18. and v.lane_at(v.here(p)) and not Move.under_car(p,.5),"restore onto adjacent lane "+str(p-where))
	t.check(g.store_game(SNAP),"fresh save on street")
	var d=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	t.check(d.town_stage==Move.STAGE and d.motor.garage.exchange.curb_racks and g.street.valid(d.duplicate(true)),"converted save remains valid")
	for slot in [0,105,106,112]:
		var old=before()
		var car=Road.fresh(slot)
		car.xyz=Move.xyz(where);car.metres=21348.;car.driven=true
		var chair=g.motor.SEATS[0]
		if slot in Book.STOPS:chair=Book.seat(Book.layout(slot),0,g.motor.SEATS)
		old.motor.seat=-1
		old.motor.road={"site":slot,"seat":0,"off":false,"cars":[car]}
		old.p=Move.xyz(Road.at(car)*chair)
		old=JSON.parse_string(JSON.stringify(old))
		t.check(Archive.valid(g.motor,old),"valid original driver "+str(slot))
		Move.adjust(g,old)
		var row=old.motor.road.cars[0]
		var q=Road.origin(row)
		t.check(Archive.valid(g.motor,old) and q.distance_to(where)>4. and not Move.under_car(q,1.42) and v.lane_at(v.here(q)),"safe driver "+str(slot)+" "+str(q-where))
		t.check((Road.at(row)*chair).distance_to(Move.point(old.p))<.01,"driver follows car")
	var parcel=before()
	parcel.p=Move.xyz(v.spot(v.stores[0].at))
	parcel.scene.drops.pet=Move.xyz(where)
	parcel.items.pet="world"
	Move.adjust(g,parcel)
	t.check(v.lane_at(v.here(Move.point(parcel.scene.drops.pet))) and Move.point(parcel.p)==v.spot(v.stores[0].at),"restore dropped goods without shifting occupied shop")

func bays(v):
	var stops=Paths.bays(v)
	var points=[]
	var largest=.0
	for bay in stops:points.append(Road.spawn(bay.slot))
	for bay in stops:
		var slot=bay.slot
		var p=Road.spawn(slot)
		var chassis=Road.at(Road.fresh(slot))
		var dimensions=Book.layout(slot)
		for axle in dimensions.axles:
			for side in [-1.,1.]:
				var tread=chassis*Vector3(side*dimensions.profile[0],.0,axle)
				largest=maxf(largest,absf(tread.y-v.spot(v.here(tread)).y))
		var safe=Move.safe(g,5,p,false,points)
		var driver=Move.safe(g,5,p,true,points)
		var clear=v.spot(bay.center+bay.out*2.)
		t.check(v.lane_at(bay.center) and not v.box_at(bay.center,.9) and absf(v.spot(bay.center).y-p.y)<.156,"paved and level "+str(slot))
		t.check(Move.clear_of(safe,points,3.149) and not Move.under_car(safe,.497) and v.lane_at(v.here(safe)) and not v.box_at(v.here(safe),.486),"on foot "+str(slot)+" "+str(safe-p))
		t.check(Move.clear_of(driver,points,5.66) and not Move.under_car(driver,1.35) and v.lane_at(v.here(driver)),"by car "+str(slot)+" "+str(driver-p))
		t.check(Move.safe(g,5,p+U*4.,false,points)==p+U*4. and Move.safe(g,5,clear,false,points)==clear and Move.safe(g,6,p,false,points)==p,"keep floor above, pavement, and current save "+str(slot))
	t.check(largest<.014,"wheel gap below 14mm "+str(largest))
	return points

func focus_car(slot):
	var m=g.motor
	var fleet=m.fleet
	var road=fleet.road
	await warp(Road.spawn(slot)+Vector3(.8,.18,3.86))
	road.stream(g,m)
	var shell=road.mobile[slot]
	var body=shell.detail
	body.distance_lod(92.*92.)
	t.check(not body.visible and body.far.size()==1 and body.far[0].visible,"intact car batched")
	if body.far:
		var low=body.far[0].mesh
		t.check(low.surface_get_array_len(0)<5400 and shell.entry.contact.visible,"compacted opaque vertices and soft grounding")
		var total=0
		for i in low.get_surface_count():total+=low.surface_get_array_index_len(i)/3
		print("TRAFFIC ",slot," ",low.get_surface_count()," ",total)
		t.check(low.get_surface_count()<=2 and total<5340 and total>912,"visible silhouette budget")
	body.distance_lod(13.*13.)
	t.check(body.visible and not body.far[0].visible,"close panels")
	fleet.set_panel(shell.entry,0,true)
	road.stream(g,m)
	body.distance_lod(92.*92.)
	t.check(body.visible and body.far.is_empty(),"open bonnet stays open at distance")
	fleet.set_panel(shell.entry,0,false)
	var initial=road.approaching.size()
	for frame in 48:road.advance(g,m)
	t.check(initial>0 and not road.approaching,"finish full approach queue")
	await warp(g.START)
	road.stream(g,m)
	t.check(not road.approaching and not road.mobile.has(slot),"ambient car unload")

func run():
	await start("curbs","bays")
	g.running_tests=true
	t.check(g.store_game(SNAP),"baseline data")
	record=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	validate()
	for n in City.IDS:
		var v=g.region.boroughs.plan_for(n)
		var points=bays(v)
		t.check(points.size()==(40 if n==21 else 42),"all distinct reserved bays in "+str(n))
		import_bay(v,points[0])
		await focus_car(200 if n==21 else 300)
	end()
