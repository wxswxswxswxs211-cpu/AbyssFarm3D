extends "res://verify_ward_path.gd"
const Cities=preload("res://city_blocks.gd")
const West=preload("res://west_layout.gd")

func import_city(v):
	var old=record.duplicate(true)
	old.wayside-=1
	old.town_stage=4
	for id in Wayside.POSTS[-1]:
		for table in [old.items,old.scene.drops,old.opened,old.loads,old.wild.ages,old.wild.clocks]:
			table.erase(id)
	var plot=v.stores[0]
	var middle=v.spot(plot.at)
	old.p=Move.xyz(middle)
	var file=FileAccess.open(OLD,FileAccess.WRITE)
	file.store_string(JSON.stringify(old));file.close()
	var before=FileAccess.get_file_as_bytes(OLD)
	g.hp=16
	g.restore(OLD)
	t.check(g.hp==old.hp and before==FileAccess.get_file_as_bytes(OLD),"untouched source file "+str(v.index))
	var p=g.pawn.position
	t.check(not v.box_at(v.here(p),.482) and p.distance_to(middle)<47. and v.lane_at(v.here(p)),"resettle on clear lane "+str(p-middle))
	var errors=[]
	var goods=Fitting.loads(true)
	for id in goods:
		if g.slots[id]!="world" or g.drops[id].position.distance_to(goods[id][1])>.002:errors.append(id)
	t.check(errors.is_empty(),"migrate new stock without moving it "+str(errors.slice(0,3)))
	var traffic=[middle]
	for j in 3:
		var dest=Move.safe(g,4,middle,true,traffic)
		t.check(Move.clear_of(dest,traffic,5.66) and not v.box_at(v.here(dest),2.54) and v.lane_at(v.here(dest)),"clear car at "+str(dest-middle))
		traffic.append(dest)
	t.check(Move.safe(g,Move.STAGE,middle,false,[])==middle,"current site stable")

func old_drivers(v):
	# Simulate saves captured on the old empty ground. Restore the actual
	# mounted seat, including the offset cab and the saddle, after relocation.
	const Site=preload("res://road_sites.gd")
	const Archive=preload("res://road_archive.gd")
	for slot in [0,105,106,112]:
		var old=record.duplicate(true)
		old.town_stage=4
		old.active="";old.stance=0
		var car=Site.fresh(slot)
		var center=v.spot(v.stores[1].at)
		car.xyz=Move.xyz(center);car.metres=20300.;car.driven=true
		var chair=g.motor.SEATS[0]
		if Site.Extra.STOPS.has(slot):chair=Site.Extra.seat(Site.Extra.layout(slot),0,g.motor.SEATS)
		old.motor.seat=-1
		old.motor.road={"site":slot,"seat":0,"off":false,"cars":[car]}
		old.p=Move.xyz(Site.at(car)*chair)
		old=JSON.parse_string(JSON.stringify(old))
		t.check(Archive.valid(g.motor,old),"original occupied road save "+str(slot))
		Move.adjust(g,old)
		var driver=old.motor.road.cars[0]
		var q=v.here(Site.origin(driver))
		t.check(Archive.valid(g.motor,old) and v.lane_at(q) and not v.box_at(q,2.55) and Site.origin(driver).distance_to(center)>.5,"occupied vehicle on lane "+str(slot))
		var facing=Vector2(sin(driver.yaw),cos(driver.yaw))
		var along=false
		for road in v.lanes:
			if road.has_point(q+facing*4.15) and road.has_point(q-facing*4.15):along=true
		t.check(along and (Site.at(driver)*chair).distance_to(Move.point(old.p))<.01,"orientation and seating "+str(slot))

func approach(stream,v):
	# Inspect a road approach without teleporting straight into the centre.
	var point=v.center+v.outside.end+Vector2(520.,.0)
	stream.stream(g,point)
	var ward=stream.places[v.index]
	t.check(ward.pending.size()>32 and ward.built==0,"defer shells at outer sightline "+str(v.index))
	stream.tick(g)
	t.check(ward.built>0 and not ward.pending.is_empty(),"incremental street build "+str(v.index))
	var partial=weakref(ward.root)
	stream.stream(g,point+Vector2(700.,.0))
	t.check(not partial.get_ref() and not stream.places.has(v.index),"discard partial queue on U-turn "+str(v.index))

func shop_nav(v):
	var nav=g.region.west.paths
	if not nav.ready:nav.build(g)
	for lot in v.stores:
		var a=Vector2i(((lot.entry+lot.front*3.2)/nav.CELL).round())
		var b=Vector2i(((lot.entry-lot.front*2.2)/nav.CELL).round())
		var c=Vector2i(((lot.at-lot.front*(lot.dim.y*.5-.145))/nav.CELL).round())
		nav.draw(Rect2i(a.min(c),abs(c-a)+Vector2i.ONE).grow(10))
		t.check(not nav.grid.get_id_path(a,b).is_empty() and absf(nav.waypoint(b).y-lot.floor)<.01,"shop access for pursuit "+lot.type)
		t.check(nav.grid.is_point_solid(c),"rear wall detour "+lot.type)

func run():
	await start("streets","city")
	g.running_tests=true
	g.pawn.show()
	t.check(g.store_game(SNAP),"initial save")
	record=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	air.snow_depth=.271
	var stream=g.region.boroughs
	var prior=null
	for n in Cities.IDS:
		var v=stream.plan_for(n)
		approach(stream,v)
		var t0=Time.get_ticks_usec()
		await warp(v.spot(Vector2.ZERO)+U*.086)
		t.check(n in stream.places and stream.places.size()==1,"local only "+str(n))
		var scene=stream.places[n]
		t.check(not scene.pending and scene.built+v.flats.size()==v.lots.size() and scene.rooms.size()==v.stores.size(),"all lots loaded "+str(n))
		print("DISTRICT ",n," ",scene.built," + ",v.flats.size()," shells. triangles ",scene.triangles," transfer ms ",(Time.get_ticks_usec()-t0)/1000)
		if prior:t.check(prior.get_ref()==null,"unloaded "+str(n))
		prior=weakref(scene.root)
		car_sweep(v)
		if n==Cities.WEST:shop_nav(v)
		for lot in v.stores:
			door(v,lot)
			collect(v,lot)
		var mask=g.kit.rain.mesh.material.get_shader_parameter("ward_count")
		t.check(mask==5,"rain covers five rooms")
	t.check(checked==Fitting.loads(true).size() and rooms==10 and camera_hits==checked and routed==checked,"all retail, contact and stock paths")
	t.check(g.store_game(SNAP),"save after consumption")
	await warp(g.START)
	t.check(not prior.get_ref() and not stream.places and g.kit.rain.mesh.material.get_shader_parameter("ward_count")==0,"no residue in streaming")
	g.hp=14
	g.restore(SNAP)
	t.check(not kept.is_empty() and g.owns(kept) and g.hp!=14,"stock persists across unload")
	var live=[]
	for id in Wayside.POSTS[-1]:
		if g.slots[id]=="world" or g.drops[id].visible:live.append(id)
	t.check(live.is_empty(),"no respawn after circuit "+str(live.slice(0,3)))
	for n in Cities.IDS:
		import_city(stream.plan_for(n))
		old_drivers(stream.plan_for(n))
	var foyer=West.A+Vector3(70.5,1.06,-73.)
	t.check(Move.safe(g,4,foyer,false,[])==foyer,"keep original hall elevation")
	var v=Cities.sea()
	var street=v.spot(Vector2(-110.,-258.))
	var original=Vector3(street.x,-15.764,street.z)
	t.check(absf(Move.safe(g,4,original,false,[]).y-street.y)<.1,"old coastal road settles at new level")
	await warp(street+U*.125)
	air.snow_depth=.297
	t.check(g.region.boroughs.paved(street) and g.region.powder_at(g,street)==.0,"snow and paved street agree")
	print("TOWNS ",rooms," shops, ",checked," pickups, ",roads," road samples. ",distribution)
	end()
