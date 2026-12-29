extends RefCounted
# A barrier is local to a collision shape. In particular, the entire
# district, house or door must never be added to the projectile ignore list.
# Surface costs and damage are balancing units for the game.
const HARDNESS={"wood":1.07,"metal":2.92,"stone":3.43,"glass":.67,"plaster":1.73,"textile":.3}
const STEP=.001
const Coast=preload("res://coast_plan.gd")

# Use the same horizontal water surfaces as vehicles, fish and swimmers.
# The gap at the waterfall is left open; ground is ray-tested first.
static func touches_water(a,b):
	if a.y<=b.y or (a.x<3100. and b.x<3100. and (minf(a.z,b.z)>-2600. or minf(a.x,b.x)>-2450.)):return Vector3.INF
	var line=Coast.waterline(b.x,b.z)
	if line==Coast.FLOW.NONE or b.y>line or a.y<line:return Vector3.INF
	var p=a.lerp(b,(a.y-line)/(a.y-b.y))
	for i in 2:
		line=Coast.waterline(p.x,p.z)
		if line==Coast.FLOW.NONE or b.y>line or a.y<line:return Vector3.INF
		p=a.lerp(b,(a.y-line)/(a.y-b.y))
	return p

static func exit_face(hit,direction,credit):
	if credit<=0.:return {}
	var collider=hit.collider
	if not is_instance_valid(collider) or not collider is StaticBody3D:return {}
	var material=collider.get_meta("surface","stone")
	if not material in HARDNESS or collider.get_meta("impervious",false):return {}
	if not hit.has("shape") or hit.normal.length_squared()<.99:return {}
	var slot=collider.shape_find_owner(hit.shape)
	if slot<0 or collider.is_shape_owner_disabled(slot):return {}
	var box=null
	for i in collider.shape_owner_get_shape_count(slot):
		if collider.shape_owner_get_shape_index(slot,i)==hit.shape:
			box=collider.shape_owner_get_shape(slot,i)
			break
	if not box is BoxShape3D:return {}
	var tr=collider.global_transform*collider.shape_owner_get_transform(slot)
	if absf(tr.basis.determinant())<.00001:return {}
	var inverse=tr.affine_inverse()
	var start=inverse*hit.position
	var travel=inverse.basis*direction
	var half=box.size*.5
	var distance=INF
	var face=Vector3.ZERO
	for axis in 3:
		if absf(travel[axis])<.000001:continue
		var sign_dir=signf(travel[axis])
		var along=(sign_dir*half[axis]-start[axis])/travel[axis]
		if along<distance:
			distance=along;face=Vector3.ZERO;face[axis]=sign_dir
	var cost=distance*HARDNESS[material]+.2
	if distance<=STEP or cost>credit:return {}
	var normal=(inverse.basis.transposed()*face).normalized()
	if normal.dot(direction)<.03:return {}
	return {"point":hit.position+direction*distance,"normal":normal,
		"cost":cost,"distance":distance,"ref":weakref(collider),"pose":tr,"owner":slot}

static func begin_cover(f,shot,hit,dir):
	var opening=exit_face(hit,dir,shot.get("barrier",0.))
	if opening.is_empty():return false
	# Stop on overlapping structural layers even if one alone is thin.
	if not f.g.cast(hit.position+dir*STEP,opening.point,[hit.collider]).is_empty():return false
	shot.barrier-=opening.cost
	shot.damage=maxi(1,roundi(shot.damage*(.77-opening.cost*.43)))
	shot.pending=opening
	return true

static func animal(f,shot,end):
	var g=f.g
	var near=INF
	var index=-1
	for j in g.life.hounds.size():
		if g.life.dead[j]:continue
		var prey=g.life.hounds[j]
		var center=prey[0].position+Vector3.UP*.25
		var closest=Geometry3D.get_closest_point_to_segment(center,shot.p,end)
		var gap=shot.p.distance_squared_to(closest)
		if gap>=near or closest.distance_squared_to(center)>.283*.283:continue
		if not g.cast(closest,center).is_empty():continue
		index=j;near=gap
	if index<0:return false
	var hit=g.life.hounds[index]
	hit[2]-=shot.power
	f.feedback="×";f.feedback_time=.18
	if hit[2]<=0:
		g.life.dead[index]=true;hit[0].hide()
		g.life.drop("meat"+str(index),hit[0].position+Vector3.UP*.036)
	return true

static func advance(f,shot,dt,crates,damaged):
	var g=f.g
	var elapsed=minf(dt,shot.life)
	shot.life-=dt
	var vector=shot.v*elapsed+Vector3.DOWN*4.9*elapsed*elapsed
	shot.v.y-=9.8*elapsed
	var distance=vector.length()
	if distance<=.0000001:return shot.life>0.
	var direction=vector/distance
	var family=shot.get("family","buck" if shot.power==1 else "rifle")
	# Body and surface budgets bound the number of intersections even if
	# several animated targets and a wall share a single physics step.
	for iteration in 12:
		if shot.has("pending"):
			var exit=shot.pending
			var body=exit.ref.get_ref()
			if not is_instance_valid(body) or not exit.owner in body.get_shape_owners():return false
			if not (body.global_transform*body.shape_owner_get_transform(exit.owner)).is_equal_approx(exit.pose):return false
			if distance<exit.distance:
				exit.distance-=distance
				shot.p=shot.p.move_toward(exit.point,distance)
				return shot.life>0.
			distance-=exit.distance+STEP
			f.impacts.contact(f,{"collider":body,"normal":exit.normal,"position":exit.point},family,true)
			shot.erase("pending")
			shot.p=exit.point+direction*STEP
		if distance<.0000001:return shot.life>0.
		var end=shot.p+direction*distance
		var hit=g.cast(shot.p,end)
		if hit:end=hit.position
		var enemy=g.encounter.trace(shot.p,end,shot.get("seen",{}))
		if enemy:end=enemy.point
		var goods=g.encounter.fragile.first(g,shot.p,end)
		if goods:end=goods.point
		var gear=g.outfitter.first(g,shot.p,end,shot.get("guards",{}))
		if gear:end=gear.point
		var splash=touches_water(shot.p,end)
		if splash.is_finite():end=splash
		if animal(f,shot,end):return false
		if splash.is_finite():
			f.impacts.spray.impact(splash,Vector3.UP,"water",family)
			return false
		if gear:
			f.impacts.spray.impact(end,gear.normal,"glass" if gear.glass else "metal",family)
			if not g.outfitter.hit(g,shot,gear,family):return false
			distance-=shot.p.distance_to(end)+STEP
			shot.p=end+direction*STEP
			continue
		if goods:
			damaged[goods.item]=[end,direction]
			return false
		distance-=shot.p.distance_to(end)
		shot.p=end
		if enemy:
			var victim=enemy.target
			var infected=victim in g.encounter.mob
			var carry=g.encounter.apply_hit(victim,end,direction,enemy.zone,shot.get("damage",15 if shot.power==1 else 39),true,false,family)
			if not infected or carry<=.0 or shot.get("bodies",0)<=0:return false
			shot.seen[victim.get_instance_id()]=true
			shot.bodies-=1
			shot.damage=maxi(1,roundi(shot.damage*shot.residual*carry))
			shot.barrier*=.65*carry
			continue
		if not hit:return shot.life>0.
		if hit.collider.get_meta("quay_crate",false):
			crates[hit.collider]=[hit,family]
			return false
		f.impacts.contact(f,hit,family)
		if not begin_cover(f,shot,hit,direction):return false
	return false

static func volley(f,dt):
	# A pellet may not open a path for the other pellets of the same shot.
	var crates={}
	var damaged={}
	for i in range(f.live.size()-1,-1,-1):
		if not advance(f,f.live[i],dt,crates,damaged):f.live.remove_at(i)
	for id in damaged:f.g.encounter.fragile.burst(f.g,id,damaged[id][0],damaged[id][1])
	for body in crates:
		if not f.g.region.port.freight.hit(f.g,body,4):
			var family=crates[body][1]
			f.impacts.contact(f,crates[body][0],family)
