extends RefCounted
const Poses=preload("res://placed_items.gd")
const World=preload("res://coast_plan.gd")
const MARGIN=.007
const LEDGE=4
const SUPPORT=1|LEDGE
const REACH=1.92
const CAR="车内物品请按 Tab 存放"
var volume=BoxShape3D.new()
var box=AABB()
var guide=Transform3D.IDENTITY
var pivot=Vector3.ZERO
var hit_point=Vector3.ZERO
var show=false
var local_items={}
var prop_list=[]
var sample_origin=Vector3.INF
var clip=PhysicsShapeQueryParameters3D.new()

func prepare(g,id):
	box=Poses.local_box(g,id)
	volume.size=box.size+Vector3(.009,-minf(.005,box.size.y*.18),.009)
	clip.shape=volume;clip.collision_mask=3|LEDGE
	# Limit the work during mouse look. Small props are visual-only and
	# never need player colliders just to keep a tin off a telephone.
	local_items.clear()
	nearby(g)

func nearby(g):
	prop_list.clear()
	sample_origin=g.pawn.position
	for prop in g.get_tree().get_nodes_in_group("small_dressing"):
		if prop.is_visible_in_tree() and prop.global_position.distance_squared_to(sample_origin)<49.:
			prop_list.append(prop)

static func movable(g,body):
	if body==g.motor.body or body.has_meta("street_car") or body.get_parent().has_meta("street_car"):return CAR
	if body.has_meta("quay_crate"):return "木箱要搬动，换个稳固的地方"
	if not body is StaticBody3D:return "请对准稳固的表面"
	if body==g.zone.hinge:return "留出开门的位置"
	for item in g.street.gates:
		if item.body==body:return "留出开门的位置"
	return ""

# Check the full arc rather than the current angle. A closed door may be
# opened on the next frame and an open door must be free to close again.
func near_panel(origin:Vector3,b:Basis,width:float,sweep:float):
	var offset=guide.origin-origin
	if absf(offset.y)>2.54 or offset.length_squared()>15.:return false
	var inv=guide.affine_inverse()
	var center=inv*origin
	var edge=b.orthonormalized()
	var depth=box.size.z*.5+.109
	var span=box.size.x*.5+.109
	var a=Vector2.ZERO
	for i in 29:
		var point=inv*(origin+(edge*Vector3.RIGHT.rotated(Vector3.UP,i*sweep/28.))*width)
		var from=Vector2(center.x,center.z)
		var to=Vector2(point.x,point.z)
		var q=Geometry2D.get_closest_point_to_segment(a,from,to)
		if absf(q.x)<=span and absf(q.y)<=depth:return true
		# The closest point to the centre is not always the first to hit
		# the end of a long, narrow item's footprint.
		if Geometry2D.segment_intersects_segment(from,to,Vector2(-span,-depth),Vector2(-span,depth))!=null:return true
		if Geometry2D.segment_intersects_segment(from,to,Vector2(span,-depth),Vector2(span,depth))!=null:return true
		if Geometry2D.segment_intersects_segment(from,to,Vector2(-span,-depth),Vector2(span,-depth))!=null:return true
		if Geometry2D.segment_intersects_segment(from,to,Vector2(-span,depth),Vector2(span,depth))!=null:return true
	return false

func door_swing(g):
	if near_panel(g.zone.hinge.global_position,g.zone.global_basis,1.37,1.69):return true
	var street=g.street
	for i in street.doors.size()+4+street.gates.size():
		var p=street.panel_for(i)
		if near_panel(p.body.global_position,p.body.get_parent().global_basis,p.width,p.get("swing",1.)*1.54):return true
	return false

func overlaps(g,id):
	var inv=guide.affine_inverse()
	var outer=AABB(Vector3(-.5,0.,-.5)*box.size,box.size).grow(.006)
	for key in g.drops:
		if key==id or g.slots[key]!="world":continue
		var node=g.drops[key]
		if not node.visible or node.position.distance_squared_to(hit_point)>5. or not node.is_visible_in_tree():continue
		if not local_items.has(key):local_items[key]=Poses.raw(g,node)
		if outer.intersects((inv*node.global_transform)*local_items[key]):return true
	if g.pawn.position.distance_squared_to(sample_origin)>4.:nearby(g)
	for prop in prop_list:
		if not is_instance_valid(prop) or not prop.is_visible_in_tree():continue
		if prop.global_position.distance_squared_to(hit_point)>3.:continue
		if outer.intersects((inv*prop.global_transform)*prop.get_meta("dressing_box")):return true
	return false

func solid(g,n):
	# Nine points cover both tips, centre and each edge. A thin ledge or
	# a step underneath one end is not enough for a whole tool.
	var w=maxf(.003,box.size.x*.5-.006)
	var d=maxf(.003,box.size.z*.5-.006)
	for x in [-w,0.,w]:
		for z in [-d,0.,d]:
			var p=guide*Vector3(x,0.,z)
			var hit=g.cast(p+n*.046,p-n*.051,[],SUPPORT)
			if not hit or hit.normal.dot(n)<.975 or absf((p-hit.position).dot(n))>.012 or movable(g,hit.collider):return false
	return true

func probe(g,id,yaw):
	show=false
	var eye=g.eye()
	var origin=g.cam.global_position
	var aim=-g.cam.global_basis.z
	var hit=g.cast(origin,origin+aim*(origin.distance_to(eye)+3.44),[],SUPPORT)
	if not hit:return "请对准桌面或地面"
	var p=hit.position
	var n=hit.normal
	if not n.is_finite() or n.y<Poses.UP_LIMIT:return "这里太陡，换个平面"
	if p.y<World.SEA+.016 and p.x>=3100.:return "水里放不稳"
	if p.distance_squared_to(eye)>6.7:return "离得太远，请靠近"
	var warning=movable(g,hit.collider)
	if warning:return warning
	hit_point=p
	guide=Transform3D(Poses.frame(n,yaw),p+n*MARGIN)
	pivot=guide*(Vector3.UP*box.size.y*.5-box.get_center())
	var aim_point=guide*Vector3(0.,box.size.y*.5,0.)
	if eye.distance_to(aim_point)>REACH:return "离得太远，请靠近"
	if not g.cast(eye,p+n*.021,[],SUPPORT).is_empty() or not g.cast(eye,aim_point,[],SUPPORT).is_empty():return "视线被挡住了"
	show=true
	if door_swing(g):return "留出开门的位置"
	if not solid(g,n):return "边缘悬空，请往里移"
	clip.transform=Transform3D(guide.basis,aim_point)
	if not g.get_world_3d().direct_space_state.intersect_shape(clip,1).is_empty():return "位置被挡住了"
	if overlaps(g,id):return "这里已有物品"
	return ""
