extends "res://verify_curbside.gd"
const Belt=preload("res://windbreak.gd")
const Margin=Belt.Beds
const L=Belt.Land
const Grove=Belt.Grove
var parked=[]
var largest=0.
var longest=-1
var high=Vector3.ZERO
var total=[0,0,0,0]
var stems_seen=0

func positions(n):
	var v=g.region.boroughs.plan_for(n)
	var beds=Margin.new()
	beds.restore(Belt.chart(n)[0])
	var rows=Belt.chart(n)[1]
	var copies=Belt.obstructions(n)
	var counts=[0,0,0,0]
	var clearance=0
	var stray=0
	var branch=0
	var planted={}
	var max_error=.0
	var miss=Vector3i.ZERO
	for i in range(0,rows.size(),6):
		var p=Vector3(rows[i],rows[i+1],rows[i+2])
		var point=Vector2(p.x,p.z)
		var cut=beds.cut(point)
		var k=int(rows[i+5])
		var at=v.here(p)
		var y=v.spot(at).y
		max_error=maxf(max_error,absf(y-p.y))
		counts[k]+=1
		total[k]+=1
		if cut==0 or L.road_sample(point).x<6.4 or L.RAIL.reserve(point) or y<L.SEA+.59:clearance+=1
		if v.lane_at(at) or v.box_at(at,.181):stray+=1
		if n==21 and StreetsWest.hard_at(at):stray+=1
		for plot in L.plots[L.cell_at(point.x,point.y)]:
			if plot[4]==n:continue
			var gap=(point-plot[0]).abs()-plot[1]
			if maxf(gap.x,gap.y)<2.4:stray+=1
		if k==Grove.Kind.SCRUB:continue
		if copies[branch]!=p or planted.has(p):stray+=1
		planted[p]=true
		branch+=1
		if cut!=Margin.WILD or v.outside.grow(5.53).has_point(at) or L.RAIL.locate(point).x<10.73 or not Move.clear_of(p,parked,5.5):clearance+=1
		# Every single new trunk, including the edges of the oblique town.
		for j in 3:
			var length=4.7 if j==1 else largest
			var car={"length":length,"neighbour":largest*.5+.184} if j else null
			var shifted=Move.safe(g,6,p,j>0,parked,car)
			var pad=.76 if j==0 else sqrt(length*length*.25+1.92)+.31
			if shifted==p or not Move.clear_of(shifted,copies,pad) or Move.safe(g,6,shifted,j>0,parked,car)!=shifted:miss[j]+=1
			high[j]=maxf(high[j],shifted.distance_to(p))
		if Move.safe(g,Move.STAGE,p,false,parked)!=p or Move.safe(g,6,p+U*7.,false,parked)!=p+U*7.:stray+=1
	t.check(stray==0 and clearance==0,"paths and neighbouring plots remain clear "+str([n,stray,clearance]))
	t.check(max_error<.004 and branch==copies.size(),"survey follows the actual land "+str([n,max_error]))
	t.check(miss==Vector3i.ZERO,"legacy pedestrian, car and longest vehicle "+str([n,miss]))
	t.check(counts[0]>0 and counts[1]>0 and counts[3]>100,"local mix "+str([n,counts]))
	t.check(not beds.cut(v.global(v.lanes[0].get_center())) and not beds.cut(v.global(v.stores[0].entry)),"road and shop door "+str(n))
	v.heights.clear()

const StreetsWest=preload("res://west_layout.gd")
func revisit(n):
	var trees=Belt.obstructions(n)
	var at=trees[trees.size()/2]
	await warp(at+U*.061)
	for j in 2:await physics_frame
	var scene=g.region.boroughs.places[n]
	var wood=scene.root.get_node("WoodMargins/OuterTrunks")
	t.check(wood.get_shape_owners().size()==trees.size(),"one collision per trunk "+str(n))
	var ss=g.get_world_3d().direct_space_state
	var traced=0
	var off=0
	for idx in range(0,trees.size(),maxi(1,trees.size()/11)):
		var eye=trees[idx]+U
		var query=PhysicsRayQueryParameters3D.create(eye+Vector3.RIGHT*.71,eye-Vector3.RIGHT*.71,1,[g.pawn.get_rid()])
		var hit=ss.intersect_ray(query)
		if not hit or hit.collider!=wood:off+=1
		else:traced+=1
	t.check(traced>0 and not off,"wood ray tests "+str([n,traced,off]))
	var herbs=g.region.herbs
	for j in 370:
		if not herbs.queue and not herbs.pending:break
		herbs.step(g)
		await process_frame
	t.check(not herbs.queue and not herbs.pending and herbs.samples.size()<=81,"bounded local grass "+str(n))
	var mismatch=0
	var size=0
	for key in herbs.samples:
		var task=herbs.Survey.new(g.region,key,herbs.shade)
		if task.district==null:continue
		task.run()
		for group in [[herbs.samples,task.rows,.046],[herbs.turf,task.low,.009]]:
			var draw=group[0].get(key)
			var batch=group[1]
			if (draw.multimesh.instance_count if draw else 0)*16!=batch.size():mismatch+=1
			if not draw:continue
			for i in range(0,batch.size(),16):
				var pt=draw.position+Vector3(batch[i+3],batch[i+7],batch[i+11])
				var xz=Vector2(pt.x,pt.z)
				var d=(xz-task.district.center).abs()-task.district.bounds
				if maxf(d.x,d.y)>-.002:continue
				size+=1
				if not task.district.cut(xz) or L.RAIL.reserve(xz):mismatch+=1
				if absf(pt.y+group[2]-g.region.ground_at(pt.x,pt.z))>.006:mismatch+=1
	stems_seen+=size
	t.check(size>300 and not mismatch,"settled meadow ground, clearance and reload "+str([n,size,mismatch]))
	return weakref(wood)

func saves():
	var trees=Belt.obstructions(21)
	var trunk=trees[2]
	g.street.release("pet",trees[1])
	g.street.release("ammo9",trees[4])
	g.pawn.position=trunk
	t.check(g.store_game(SNAP),"record drops via both inventory paths")
	var old=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	old.town_stage=6
	var f=FileAccess.open(OLD,FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var digest=FileAccess.get_sha256(OLD)
	g.hp=28.
	var read=g.restore(OLD)
	t.check(read,"read actual street save")
	if not read:return
	t.check(g.hp==old.hp and digest==FileAccess.get_sha256(OLD),"old file stays byte-identical")
	t.check(g.pawn.position.distance_to(trunk)<1.1 and Move.clear_of(g.pawn.position,trees,.74),"saved walker beside trunk")
	t.check(g.store_game(SNAP),"write current test save")
	var now=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	t.check(now.town_stage==Move.STAGE and g.street.valid(now.duplicate(true)),"current save version")
	var parcel=Move.point(now.street.dropped.pet)
	var box=Move.point(now.scene.drops.ammo9)
	t.check(now.items.ammo9=="world" and Move.clear_of(box,trees,.74) and box.distance_to(trees[4])<1.37,"loose ammunition still reachable")
	t.check(now.items.pet=="world" and Move.clear_of(parcel,trees,.74) and parcel.distance_to(trees[1])<1.36,"old dropped bottle reaches neighbouring ground")
	for slot in [0,105,longest]:
		var old_car=record.duplicate(true)
		old_car.town_stage=6
		var state=Road.fresh(slot)
		state.xyz=Move.xyz(trunk);state.metres=22451.;state.driven=true
		var seat=g.motor.SEATS[0] if slot==0 else Book.seat(Book.layout(slot),0,g.motor.SEATS)
		old_car.motor.seat=-1
		old_car.motor.road={"site":slot,"seat":0,"off":false,"cars":[state]}
		old_car.p=Move.xyz(Road.at(state)*seat)
		old_car=JSON.parse_string(JSON.stringify(old_car))
		t.check(Archive.valid(g.motor,old_car),"original driver "+str(slot))
		Move.adjust(g,old_car)
		var car=old_car.motor.road.cars[0]
		var q=Road.origin(car)
		t.check(Archive.valid(g.motor,old_car) and (Road.at(car)*seat).distance_to(Move.point(old_car.p))<.01 and q.distance_to(trunk)>1.2,"move driver along with vehicle "+str(slot))
		var copy=old_car.duplicate(true)
		Move.adjust(g,copy)
		t.check(copy==old_car,"stable on second pass "+str(slot))

func run():
	await start("margin","margin")
	g.running_tests=true
	t.check(g.store_game(SNAP),"private margin baseline")
	record=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	for i in Road.START.size():parked.append(Road.spawn(i))
	for i in Book.STOPS:
		parked.append(Road.spawn(i))
		var model=Book.layout(i)
		if model.category!="boat" and model.size.z>largest:largest=model.size.z;longest=i
	for n in City.IDS+Wards.DISTRICTS:positions(n)
	var prev
	for n in [21,20,23,27,30,21]:
		var tree=await revisit(n)
		if prev:t.check(not prev.get_ref(),"old stand removed at "+str(n))
		prev=tree
	saves()
	print("WOOD ",total," lifts ",high," traced plants ",stems_seen," longest ",largest)
	end()
