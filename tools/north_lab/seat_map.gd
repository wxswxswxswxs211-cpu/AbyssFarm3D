extends RefCounted
# Only instantiated seats participate. A cushion belongs to one streamed
# district and is recorded in world space after its building has turned.
const Bits=preload("res://street_bits.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const TILE=4.
var points=[]
var cells={}

static func cell(p:Vector3):
	return Vector2i((Vector2(p.x,p.z)/TILE).floor())

static func mark(node:Node3D,where:Vector3,outward:Vector3,kind:String,side=false):
	var at=node
	while at and not at.has_meta("seat_map"):at=at.get_parent()
	if not at:return
	var bank=at.get_meta("seat_map")
	var pos=node.to_global(where)
	var face=(node.global_basis*outward).slide(U).normalized()
	var key=cell(pos)
	var row={"point":pos,"face":face,"tag":kind,"side":side,"owner":at.get_instance_id()}
	if not bank.cells.has(key):bank.cells[key]=[]
	bank.cells[key].append(row)
	bank.points.append(row)

static func planks(parent:Node3D,pose:Transform3D,k:int,tag:String):
	# The bucket and parcel keep their share of the bench.
	var spaces=[-.353] if k==1 else [.367] if k==2 else [-.377,.377]
	for x in spaces:mark(parent,pose*Vector3(x,.474,.009),pose.basis.z,tag)

static func cloth(node,chair:String,height:float):
	if chair=="conference_chair":
		mark(node,U*(height*.462),-Z,"chair",true)
	# Upholstery extends well past the frame. Sit on the front half so
	# both shins clear the upholstered rail, not down inside the cushion.
	elif chair=="armchair_red":
		mark(node,U*height*.522+Z*.142,Z,"armchair")
	elif chair=="couch_green":
		for x in [-.341,.341]:mark(node,U*height*.522+X*x+Z*.139,Z,"sofa")

# Painted slats on a steel chassis for the village. Shorter moulded
# cushions share a beam in waiting rooms. The feet touch the slab and
# the back leans out, leaving the centre of the seat unobstructed.
static func row(parent:Node3D,at:Vector3,yaw:float,tag:String):
	var inside=tag=="waiting"
	var m=Bits.new()
	var width=1.944 if inside else 2.241
	var frame=Bits.INK if inside else Color("494944")
	var r=Basis(U,yaw)
	var base=Transform3D(r,at)
	var brace=width*.364
	m.box(U*.339,Vector3(width-.212,.086,.089),frame)
	for s in [-1.,1.]:
		var a=X*brace*s
		m.box(a+U*.177,Vector3(.078,.394,.088),frame)
		m.box(a+U*.029,Vector3(.109,.083,.471),frame)
		m.box(a+U*.378,Vector3(.075,.062,.461),frame)
		m.strap(a-Z*.163+U*.313,a-Z*.293+U*.794,.053,.043,frame)
		m.close_up=true
		for x in [-1.,1.]:m.box(a+U*.076+Z*.172*x,Vector3(.033,.012,.033),Bits.STEEL)
		m.close_up=false
	if inside:
		for j in 3:
			var p=X*(j-1)*.625
			var shade=Color("42686a") if j!=1 else Color("547979")
			m.box(p+U*.426,Vector3(.579,.074,.443),shade)
			m.box(p+U*.397+Z*.209,Vector3(.569,.058,.056),shade,Basis(X,.418))
			m.box(p+U*.641-Z*.174,Vector3(.579,.355,.061),shade,Basis(X,-.124))
			m.close_up=true
			m.box(p+U*.805-Z*.196,Vector3(.557,.043,.069),Color("789391"))
			m.close_up=false
	else:
		var wood=Color("966944") if tag=="halt" else Color("796046")
		for j in 4:
			var z=(j-1.5)*.121
			var tone=wood.lightened(.063*j) if j==1 else wood.darkened(.042*j)
			m.box(U*.438+Z*z,Vector3(width,.067,.113),tone)
		for j in 3:
			m.box(U*(.539+j*.115)-Z*(.204+.021*j),Vector3(width,.102,.057),wood.darkened(.074*j),Basis(X,-.142))
		m.close_up=true
		for s in [-1.,1.]:
			for j in 4:m.box(X*brace*s+U*.473+Z*((j-1.5)*.121),Vector3(.018,.005,.018),Bits.STEEL)
		m.close_up=false
	var mesh=m.submit(parent,"WaitingSeat",72.)
	mesh.transform=base
	parent.block(base*(U*.222),Vector3(width,.482,.471),"metal" if inside else "wood",r)
	parent.block(base*(U*.645-Z*.227),Vector3(width,.392,.093),"metal" if inside else "wood",r)
	for j in 3:
		var offset=(j-1)*(.625 if inside else .691)
		mark(parent,base*Vector3(offset,.463 if inside else .472,.015),r.z,tag)

func candidates(g):
	var where=g.pawn.position
	var here=cell(where)
	var best=null
	var limit=INF
	var eye=g.eye()
	for i in range(-1,2):
		for j in range(-1,2):
			var key=here+Vector2i(i,j)
			if not cells.has(key):continue
			for spot in cells[key]:
				var off:Vector3=where-spot.point
				if off.y<-.753 or off.y>-.23:continue
				var d=off.slide(U)
				if d.length_squared()>2.756 or d.length_squared()<.263:continue
				if spot.face.dot(d)<(-.873 if spot.side else .124):continue
				var aim=spot.point+U*.131
				var dot=-g.cam.global_basis.z.dot(g.cam.global_position.direction_to(aim))
				if dot<.917:continue
				var score=(1.-dot)*6.+d.length()*.135
				if score>=limit:continue
				best=spot
				limit=score
	if best==null:return null
	# Pick the aimed cushion before ray tests. If it is hidden behind a
	# divider, never snap sideways onto another cushion on the same beam.
	if g.cast(eye,best.point+U*.612):return null
	var hit=g.cast(eye,best.point+U*.131)
	if hit:
		# The shared hull may include the seat's own arms and back.
		var off=hit.position-best.point
		if off.slide(U).length()>.477 or off.y>.548:return null
	return best

static func nearby(g):
	for scene in g.region.boroughs.places.values():
		if not scene.has("seats"):continue
		var spot=scene.seats.candidates(g)
		if spot!=null:return spot
	return null

static func exit_point(g,spot):
	# Keep the capsule on the side from which the player approached.
	# A table, bin, wall or second visitor must never be crossed on exit.
	var start=g.pawn.position
	var toward=(start-spot.point).slide(U).normalized()
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=g.pawn.get_child(0).shape.duplicate()
	query.shape.height=maxf(query.shape.height,1.835*g.identity.factor())
	query.exclude=[g.pawn.get_rid()]
	query.collision_mask=g.pawn.collision_mask
	var space=g.get_world_3d().direct_space_state
	var d=(start-spot.point).slide(U).length()
	for gap in [minf(d,.877),minf(d,1.079),minf(d,1.266),d]:
		var q=spot.point+toward*gap
		var ground=g.cast(q+U*.085,q-U*.835)
		if not ground or ground.normal.y<.85:continue
		var p=ground.position+U*.008
		if q.y-p.y<.251 or absf(p.y-start.y)>.229:continue
		query.transform=Transform3D(Basis.IDENTITY,p+U*(.015+query.shape.height*.5))
		if not space.intersect_shape(query,1).is_empty():continue
		if not g.cast(start+U*.53,p+U*.53).is_empty():continue
		return p
	return null
