extends "res://verify_field_route.gd"
const Wards=preload("res://borough_plan.gd")
const Fitting=preload("res://borough_fittings.gd")
const Wayside=preload("res://wayside.gd")
const Move=preload("res://town_clearance.gd")
const SNAP="user://precinct_sweep.json"
const OLD="user://precinct_old.json"
var checked=0
var roads=0
var rooms=0
var camera_hits=0
var kept=""
var record

func car_sweep(v):
	var box=BoxShape3D.new()
	box.size=Vector3(2.364,1.514,4.67)
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=box;query.collision_mask=1;query.exclude=[g.pawn.get_rid()]
	for lane in v.lanes:
		var ew=lane.size.x>lane.size.y
		var axis=Vector2.RIGHT if ew else Vector2.DOWN
		var length=maxf(lane.size.x,lane.size.y)-6.7
		var stops=ceili(length/2.05)
		var faults=[]
		for i in stops+1:
			var pt=lane.get_center()+axis*(float(i)/stops-.5)*length
			var p=v.spot(pt)
			var rise_x=(v.spot(pt+Vector2.RIGHT*1.671).y-v.spot(pt-Vector2.RIGHT*1.671).y)/3.342
			var rise_z=(v.spot(pt+Vector2.DOWN*1.671).y-v.spot(pt-Vector2.DOWN*1.671).y)/3.342
			var car=v.basis*Basis(Quaternion(U,Vector3(-rise_x,1.,-rise_z).normalized()))*Basis(U,PI*.5 if ew else 0.)
			query.transform=Transform3D(car,p+U*1.024)
			var hits=g.get_world_3d().direct_space_state.intersect_shape(query,1)
			if hits and faults.size()<3:faults.append([pt,hits[0].collider.get_parent().name])
			roads+=1
		t.check(not faults,"road clearance "+str(v.index)+" "+str(lane)+" "+str(faults))

func door(v,lot):
	var frame=v.origin_pose()*v.pose(lot)
	var d=lot.dim.y*.5
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=g.pawn.get_child(0).shape if g.pawn.get_child(0) is CollisionShape3D else CapsuleShape3D.new()
	q.collision_mask=1
	q.exclude=[g.pawn.get_rid()]
	var issues=[]
	var last=INF
	var apron=3.514
	for k in 37:
		var pos=frame*Vector3(.0,.0,d+apron-.217*k)
		var support=g.cast(pos+U*.372,pos-U*.773)
		if not support:
			issues.append(["no floor",k]);continue
		pos.y=support.position.y
		if last<INF and absf(pos.y-last)>.231:issues.append(["riser",k,last,pos.y])
		last=pos.y
		q.transform=Transform3D(frame.basis,pos+U*.995)
		var hit=g.get_world_3d().direct_space_state.intersect_shape(q,1)
		if hit and issues.size()<3:issues.append([k,hit[0].collider.get_parent().name])
	t.check(not issues,"clear threshold "+lot.type+" "+str(issues.slice(0,3)))
	var house=g.region.boroughs.places[v.index].rooms[lot.type]
	var contact=house.material_override.get_shader_parameter("interior_field")
	t.check(contact and contact.get_image().has_mipmaps() and house.material_override.get_shader_parameter("floorplate")==lot.dim,"contact field follows room "+lot.type)
	var through=[]
	for prop in house.find_children("prop_*","Node3D",true,false):
		for vis in prop.find_children("*","MeshInstance3D",true,false):
			var bounds=(house.global_transform.affine_inverse()*vis.global_transform)*vis.get_aabb()
			var low=bounds.position
			var high=bounds.end
			if low.x< -lot.dim.x*.5+.022 or high.x>lot.dim.x*.5-.022 or low.z< -d+.022 or high.z>d-.022 or low.y<-.054 or high.y>3.568:
				through.append([prop.name,low.snapped(Vector3.ONE*.01),high.snapped(Vector3.ONE*.01)])
	t.check(through.is_empty(),"all objects within walls "+lot.type+" "+str(through.slice(0,2)))
	var mid=frame*Vector3(.0,.095,.0)
	var left=frame*Vector3(-lot.dim.x*.5+.168,.018,lot.dim.y*.5-.5)
	var right=frame*Vector3(lot.dim.x*.5+.059,.15,lot.dim.y*.5-.311)
	t.check(g.region.covered(mid) and g.region.covered(left) and not g.region.covered(right) and not g.region.covered(mid+U*5.),"shelter outline "+lot.type)
	var roof=g.cast(mid+U*1.74,mid+U*4.05)
	t.check(roof and roof.position.y>lot.floor+2.91 and g.region.powder_at(g,mid)==.0,"dry interior with roof "+lot.type)
	for ps in [g.kit.rain,g.kit.flakes]:
		var material=ps.mesh.material
		t.check(material.get_shader_parameter("ward_count")==v.stores.size(),"active precipitation mask "+lot.type)
	var panel=g.cast(frame*Vector3(-2.462,1.557,d-.75),frame*Vector3(-2.462,1.557,d+.75))
	t.check(not panel.is_empty(),"glass collision "+lot.type)
	rooms+=1

var routed=0
var visits=0
var distribution={}

func pass_at(query,pose,location):
	query.transform=Transform3D(pose.basis,pose*location+U*.941)
	return g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func walk(pose,stage):
	# Flood from the mat. Test the actual player capsule every 27 cm and
	# sample the final step from the aisle to the pickup's standing point.
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.shape=g.pawn.get_child(0).shape
	shape.collision_mask=1
	shape.exclude=[g.pawn.get_rid()]
	var root=Vector3(.0,.0,stage.d-1.217)
	var queue=[Vector2i.ZERO]
	var used={Vector2i.ZERO:true}
	var left={}
	var distance=.278
	for key in stage.selected:
		var item=stage.selected[key]
		var loc=item[0]+item[1]
		loc.y=.0
		distribution[stage.tags[key]]=distribution.get(stage.tags[key],0)+1
		if not pass_at(shape,pose,loc):
			t.check(false,"occupied standing point "+stage.role+" "+key+" "+str(loc))
			continue
		left[key]=loc
	var index=0
	while index<queue.size() and not left.is_empty():
		var cell=queue[index]
		index+=1
		var at=root+Vector3(cell.x,0.,cell.y)*distance
		for key in left.keys():
			if at.distance_squared_to(left[key])<distance*distance and pass_at(shape,pose,at.lerp(left[key],.5)):
				left.erase(key)
				routed+=1
		for delta in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var next=cell+delta
			if used.has(next):continue
			used[next]=true
			var p=root+Vector3(next.x,0.,next.y)*distance
			if absf(p.x)>stage.w-.424 or absf(p.z)>stage.d-.413:continue
			if pass_at(shape,pose,p):queue.append(next)
	visits+=index
	t.check(left.is_empty(),"walk from mat to all points "+stage.role+" "+str(left.keys()))

func collect(v,lot):
	var pose=v.origin_pose()*v.pose(lot)
	var stage=Fitting.layout(lot)
	walk(pose,stage)
	for key in stage.selected:
		var id=Fitting.stock_id(v.index,lot,key)
		var base=g.drops[id].position
		var support=g.cast(base+U*.088,base-U*.114)
		t.check(support and absf(support.position.y-base.y)<.026,"surface supports "+id+" "+stage.tags[key])
		var foot=base+pose.basis*stage.selected[key][1]
		foot.y=lot.floor+.021
		var target=base+U*g.drop_height(id)*.5
		t.head(foot,0.,-.715)
		var dir=g.eye().direction_to(target)
		t.head(foot,atan2(-dir.x,-dir.z),asin(dir.y))
		var f=g.focused()
		t.check(g.near(id) and f==id,"focus "+id+" actual "+str(f))
		if f!=id:continue
		camera_hits+=1
		g.prompts=g.action_hint(f);t.press_key(KEY_F);g.timeline(1.24)
		t.check(g.owns(id) and not g.drops[id].visible,"take "+id)
		if not g.owns(id):continue
		if kept.is_empty():kept=id
		else:g.consume(id)
		checked+=1

func import_save():
	var old=record.duplicate(true)
	old.wayside-=2
	old.town_stage=3
	for id in Wayside.POSTS[-2].keys()+Wayside.POSTS[-1].keys():
		old.items.erase(id);old.scene.drops.erase(id);old.opened.erase(id);old.loads.erase(id)
		old.wild.ages.erase(id);old.wild.clocks.erase(id)
	var v=Wards.fetch(23)
	old.p=Move.xyz(v.spot(v.stores[0].at))
	var file=FileAccess.open(OLD,FileAccess.WRITE)
	file.store_string(JSON.stringify(old));file.close()
	var before=FileAccess.get_file_as_bytes(OLD)
	g.hp=15
	g.restore(OLD)
	t.check(g.hp==old.hp and before==FileAccess.get_file_as_bytes(OLD),"old save migration leaves source intact")
	t.check(g.pawn.position.distance_to(v.spot(v.stores[0].at))<47. and not v.box_at(v.here(g.pawn.position),.48),"old player clears bakery")
	var missing=[]
	var source=Fitting.loads()
	source.merge(Fitting.loads(true))
	for id in source:
		if g.slots[id]!="world" or g.drops[id].position.distance_to(source[id][1])>.002:missing.append(id)
	t.check(missing.is_empty(),"retail goods migrate once at original surfaces "+str(missing.slice(0,3)))
	var tamper=old.duplicate(true)
	tamper.items[kept]="world"
	t.check(not g.street.valid(tamper),"reject extra pre-migration stock")

func run():
	await start("precincts","ward")
	g.running_tests=true
	g.pawn.show()
	t.check(g.store_game(SNAP),"initial state")
	record=JSON.parse_string(FileAccess.get_file_as_string(SNAP))
	air.snow_depth=.271
	var prior=null
	for n in Wards.DISTRICTS:
		var v=Wards.fetch(n)
		await warp(v.spot(Vector2.ZERO)+U*.086)
		if prior:t.check(prior.get_ref()==null,"detached previous district before "+str(n))
		var stream=g.region.boroughs
		t.check(n in stream.places and stream.places.size()==1,"only local district "+str(n))
		var active=stream.places[n]
		prior=weakref(active.root)
		t.check(not active.pending and active.built+v.flats.size()==v.lots.size() and active.rooms.size()==v.stores.size(),"stream complete before arrival "+str(n))
		car_sweep(v)
		for lot in v.stores:
			door(v,lot)
			collect(v,lot)
	t.check(checked==Fitting.loads().size() and rooms==22,"all services, counters and goods inspected")
	t.check(g.store_game(SNAP),"store consumed goods")
	await warp(g.START)
	t.check(not prior.get_ref() and not g.region.boroughs.places and g.kit.rain.mesh.material.get_shader_parameter("ward_count")==0,"unload all town resources")
	g.hp=9
	g.restore(SNAP)
	t.check(not kept.is_empty() and g.owns(kept) and g.hp!=9,"stock persists across unload and restore")
	var live=[]
	for id in Wayside.POSTS[-2]:
		if g.slots[id]=="world" or g.drops[id].visible:live.append(id)
	t.check(live.is_empty(),"no respawn after full loop "+str(live.slice(0,3)))
	import_save()
	t.check(routed==checked and distribution.size()>=10 and distribution.counter*2<routed,"varied placements across all rooms")
	print("WALK ",routed," reached with ",visits," steps. ",distribution)
	print("WARD rooms ",rooms," pickups ",checked," camera ",camera_hits," road samples ",roads)
	end()
