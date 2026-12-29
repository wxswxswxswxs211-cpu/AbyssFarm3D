extends RefCounted
# Three real supplies per station. They use ordinary slots, drops and cargo
# instead of a second, respawning copy whenever a building streams in.
const SITES=preload("res://coast_plan.gd").SITES
const RECORD=preload("res://service_records.gd")
const PLAN=preload("res://station_shop.gd")
var stock={}
var bases={}
var tills={}
var benches={}
var shelves={}

func setup(g):
	for i in SITES.size():
		var row=SITES[i]
		if row[1]!="fuel":continue
		var origin=Vector3(row[2],g.region.plan.height(row[2],row[3]),row[3])
		bases[i]=origin
		var variant=PLAN.scheme(i)
		var s=PLAN.hand(i)
		var till=origin+Vector3(-2.391*s,1.043,PLAN.desk_depth(variant)+.199)
		var bench=origin+Vector3(.411*s,1.086,-14.011)
		tills[i]=register(g,i,"pet" if i%3==2 else "can_b" if i%3 else "can_c",till)
		benches[i]=register(g,i,"opener" if i%3==0 or i%4==1 else "can_a",bench)
		var shelf=PLAN.ISLANDS[variant]
		var point=origin+Vector3((shelf.x-.286)*s,PLAN.SHELF_Y+.002,shelf.y+.391*shelf.z)
		shelves[i]=register(g,i,"can_b" if i%3==0 else "can_c",point)

func register(g,i,model,point):
	var id=("%s_stop_%02d"%[model,i])
	var original=g.WORLD[model]
	g.kit.add(id,original[0],original[1],original[3],"world",point)
	stock[id]=point
	if model.begins_with("can"):g.opened[id]=false
	if model=="pet":
		g.WATER.append(id);g.loads[id]=true
	return id

func interior(g,point):
	for i in g.region.landmarks:
		if not bases.has(i):continue
		var diff=point-bases[i]
		if absf(diff.x)<5.83 and diff.z< -8.073 and diff.z> -14.82 and diff.y>=-.08 and diff.y<3.:return i
	return -1

func adapt(d):
	var old=not d.has("forecourts")
	if not old and (typeof(d.forecourts) not in [TYPE_INT,TYPE_FLOAT] or d.forecourts!=1 or d.version==3):return false
	var drops={} if d.version==3 else d.scene.drops
	for id in stock:
		var drink=id.begins_with("pet_")
		var food=id.begins_with("can_")
		if old:
			if d.version!=3 and (d.items.has(id) or drops.has(id) or d.opened.has(id) or d.loads.has(id)):return false
		else:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not RECORD.finite_vector(drops[id]):return false
			if food and not d.opened.get(id) is bool:return false
			if drink and not d.loads.get(id) is bool:return false
	if old:
		for id in stock:
			var pos=stock[id]
			if d.version!=3:
				d.items[id]="world";drops[id]=[pos.x,pos.y,pos.z]
			if id.begins_with("can_"):d.opened[id]=false
			if id.begins_with("pet_"):d.loads[id]=true
		if d.version!=3:d.forecourts=1
	return true

# A former shop had one long counter. When importing its positions check
# the precise overlaps first. Only move obstructed saves to the front lane.
func check_position(g,at:Vector3,size:float,crate=false)->Vector3:
	for i in bases:
		var delta=at-bases[i]
		if absf(delta.x)>6.3 or delta.z< -17.33 or delta.z> -7.74 or delta.y<-.21 or delta.y>2.973:continue
		var origin=bases[i]
		var temp
		if not g.region.landmarks.has(i):
			# A loose item can have been dropped a province away from the player.
			temp=preload("res://coast_props.gd").new()
			g.zone.add_child(temp)
			temp.position=origin;temp.setup(g.zone)
			PLAN.new().furnish(temp,i)
			for b in temp.find_children("*","StaticBody3D",true,false):b.force_update_transform()
		var space=g.get_world_3d().direct_space_state
		var params=PhysicsShapeQueryParameters3D.new()
		params.collision_mask=1
		var basis=Basis.IDENTITY
		var height=1.795 if size>.26 else .296
		if crate:
			var freight=g.region.port.freight
			params.shape=BoxShape3D.new()
			params.shape.size=freight.SIZE
			height=freight.SIZE.y
			basis=Basis(Vector3.UP,freight.heading)
			params.exclude=[freight.body.get_rid()]
			params.collision_mask=3
		else:
			params.shape=CapsuleShape3D.new()
			params.shape.radius=size
			params.shape.height=height
			params.exclude=[g.pawn.get_rid()]
		var answer=origin+Vector3(0.,.117,-9.92)
		for point in [at,origin+Vector3(0.,.117,clampf(delta.z,-13.413,-9.412)),answer,origin+Vector3(0.,.117,-11.713),origin+Vector3(0.,.117,-12.801)]:
			params.transform=Transform3D(basis,point+Vector3.UP*(height*.5+.018))
			if not space.intersect_shape(params,1).is_empty():continue
			if point==at and delta.y>.186:
				var ignore=[g.region.port.freight.body] if crate else []
				if not g.cast(at+Vector3.UP*.023,at-Vector3.UP*.174,ignore):continue
			answer=point;break
		if temp:temp.free()
		return answer
	return at

func refit(g):
	if g.motor.seat<0:
		g.pawn.position=check_position(g,g.pawn.position,.328)
		g.kit.previous=g.pawn.position
	var box=g.region.port.freight
	if box.hp>0 and not box.loaded and not box.carrying:
		var corrected=check_position(g,box.at,.4,true)
		if corrected!=box.at:
			box.at=corrected
			box.sync(g)
	for id in g.drops:
		if g.slots[id]!="world" or g.region.port.freight.packed(g,id):continue
		var at=g.drops[id].position
		if at.is_equal_approx(g.WORLD[id][2]):continue
		var revised=check_position(g,at,.123)
		if revised==at:continue
		g.drops[id].position=revised
		if id in g.street.dropped:g.street.dropped[id]=[revised.x,revised.y,revised.z]
