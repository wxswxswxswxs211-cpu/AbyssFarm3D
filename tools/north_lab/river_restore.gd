extends RefCounted
# Before this reach existed the valley was solid hills. Do not let an
# existing survivor fall a hundred metres, wake in the rock or lose the
# wagon on first load. New saves retain their actual swimming position.
const B=preload("res://current_basin.gd")
const U=Vector3.UP
const R=Vector3.RIGHT

const H=preload("res://hollow_plan.gd")

static func relevant(p,d):
	if not d.has("river_valley") and B.margin(p.x,p.z)<185.:return true
	if not d.has("shafts"):
		for k in 2:
			var r=p-H.LIST[k]
			if absf(r.x)<76. and r.z<66. and r.z> -H.SPAN[k]-66.:return true
	return false

static func clear(g,q,car):
	var shape=BoxShape3D.new()
	shape.size=Vector3(2.16,1.73,4.82) if car else Vector3(.71,1.82,.71)
	var query=PhysicsShapeQueryParameters3D.new()
	query.collision_mask=1
	query.shape=shape
	var skip=[g.pawn.get_rid()]
	if car and is_instance_valid(g.motor.body):skip.append(g.motor.body.get_rid())
	query.exclude=skip
	query.transform=Transform3D(Basis(U,g.motor.heading if car else 0.),q+U*(1.41 if car else 1.06))
	return g.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

static func safe(g,origin,car):
	var survey=g.region.falls
	var reach=2.49 if car else .66
	var grade=.64 if car else .315
	for j in 36:
		var n=1 if not j else 20
		for i in n:
			var offset=R.rotated(U,i*TAU/n+.137*j)*(j*2.+.12*j*j)
			var q=origin+offset
			if B.margin(q.x,q.z)<(9. if car else 4.):continue
			if absf(q.z-B.LIP)<33. and absf(q.x-B.AXIS)<61.:continue
			# A grid cell over a portal no longer has a ground face.
			# Leave a clearance apron before trying either side of the ridge.
			if H.reserve(q.x,q.z) or g.region.ranger.BOUNDS.grow(3.2 if car else .7).has_point(Vector2(q.x,q.z)):continue
			q.y=survey.ground(g,q.x,q.z)
			var free=true
			for d in [R,-R,Vector3.FORWARD,Vector3.BACK]:
				var next=q+d*reach
				if absf(survey.ground(g,next.x,next.z)-q.y)>grade:
					free=false;break
			if free and clear(g,q,car):return q+U*(.015 if car else .04)
	return origin

static func changed(g,point,d,car):
	if relevant(point,d):return true
	if not d.has("ridge_watch") and g.region.ranger.BOUNDS.grow(2.5).has_point(Vector2(point.x,point.z)):return true
	if d.has("ridge_path") or not B.RIDGE.BOUNDS.has_point(Vector2(point.x,point.z)):return false
	var water=B.water(point.x,point.z)
	# The actual river has not moved. A swimmer keeps their depth and a
	# previously drowned vehicle must never become a dry inland wreck.
	if car and g.motor.water.failed:return false
	if water>point.y and g.region.falls.ground(g,point.x,point.z)<point.y+.03:return false
	return true

static func rebase(g,d):
	if d.has("river_valley") and d.has("shafts") and d.has("ridge_path") and d.has("ridge_watch"):return
	var wagon=g.motor
	var start=g.pawn.position
	if wagon.driven and changed(g,wagon.position,d,true):
		var q=safe(g,wagon.position,true)
		wagon.position=q
		wagon.slope=Vector2.ZERO
		wagon.distance=maxf(wagon.distance,q.distance_to(wagon.base+Vector3(14.,.008,7.)))
		wagon.water.sample(wagon)
		wagon.sync_body()
		if wagon.body:wagon.body.force_update_transform()
		if wagon.seat>=0:g.pawn.transform=wagon.matrix().translated_local(wagon.SEATS[wagon.seat])
	if wagon.seat<0 and changed(g,start,d,false):g.pawn.position=safe(g,start,false)
	if g.pawn.position!=start:
		g.region.ensure(g)
		g.kit.previous=g.pawn.position
	g.region.falls.points.clear()
