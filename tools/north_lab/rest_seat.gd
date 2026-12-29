extends RefCounted
# A seat has a visible cushion and a clear standing point immediately in front.
# The capsule and save position stay at that point, never inside furniture.
var pose=preload("res://wagon_pose.gd").new()
var sitting=false
var at_dock=false
var at_market=false
var at_terminal=false
var at_farm=false
var at_square=false
var at_west=false
var at_ridge=false
var at_halt=false
var at_depot=false
var hp=0
var point=Vector3.ZERO
var front=1.
var glance=0.
var elapsed=0.
const Cushions=preload("res://seat_map.gd")
var borough=null
var direction=Vector3.BACK
var actor_at=Vector3.ZERO
var orbit_angle=.549
var eye_level=1.245
var sight=.0

func target(g):
	if sitting:return false
	var c=g.region.cedar
	var dock=g.region.port.dock
	var canteen=dock.inside(g.pawn.position)
	if g.jumped or g.play.stance==2:return false
	borough=Cushions.nearby(g)
	if borough!=null:
		point=borough.point
		direction=borough.face
		front=1. if direction.z>.0 else -1.
		at_dock=false;at_market=false;at_terminal=false;at_farm=false
		at_square=false;at_west=false;at_ridge=false;at_halt=false;at_depot=false
		return true
	var market=g.region.port.market
	var seat_index=market.nearest_seat(g.pawn.position) if g.region.port.root else -1
	var airline=g.region.airport.bench(g.pawn.position)
	var square=g.region.port.square.bench(g)
	var west=g.region.west.bench(g)
	var ridge=g.region.falls.trail.bench(g)
	if ridge==null:ridge=g.region.ranger.bench(g)
	var depot=g.region.railway.terminal.bench(g)
	var train=g.region.railway.halt.bench(g.pawn.position)
	var porch=g.region.valley.shop.bench(g.pawn.position)
	if seat_index<0 and airline==null and porch==null and train==null and depot==null and square==null and west==null and ridge==null and not (dock.leaf if canteen else c.leaf):return false
	var clinic=c.inside(g.pawn.position)
	var seat=c.DOOR+c.CLINIC.SEAT if clinic else c.BASE+c.LANE.SEAT
	if canteen:seat=dock.DOOR+dock.ROOM.SEAT
	if seat_index>=0:seat=market.SEATS[seat_index]
	if airline!=null:seat=airline
	if porch!=null:seat=porch
	if train!=null:seat=train
	var facing=1. if clinic or canteen or seat_index>=0 or porch!=null or airline!=null else -1.
	if depot!=null:seat=depot[0];facing=depot[1]
	if square!=null:seat=square[0];facing=square[1]
	if west!=null:seat=west[0];facing=west[1]
	if ridge!=null:seat=ridge[0];facing=ridge[1]
	var delta=g.pawn.position-seat
	if absf(delta.x)>1.18 or delta.z*facing<.36 or delta.z*facing>1.72 or absf(delta.y+.5)>.24:return false
	var aim=seat+Vector3.UP*.15
	if -g.cam.global_basis.z.dot(g.cam.position.direction_to(aim))<.78 or not g.cast(g.eye(),aim).is_empty():return false
	direction=Vector3.BACK*facing
	point=seat;front=facing;at_dock=canteen;at_market=seat_index>=0;at_terminal=airline!=null;at_farm=porch!=null;at_halt=train!=null;at_depot=depot!=null;at_square=square!=null;at_west=west!=null;at_ridge=ridge!=null
	return true

func enter(g):
	if not target(g):return
	if g.slots.get(g.active,"")=="grip":
		g.notify("请先收好手中物品");return
	var foot=Cushions.exit_point(g,borough) if borough!=null else stand(g)
	if foot==null:
		g.notify("座位旁没有足够的起身空间");return
	g.play.posture(1,true);g.street.reset_view();g.guns.stop()
	g.active="";g.refresh()
	g.pawn.position=foot;g.kit.previous=foot;g.pawn.velocity=Vector3.ZERO
	g.run=false;g.portrait=false
	g.yaw=(PI if front>0. else 0.) if borough==null else atan2(-direction.x,-direction.z)
	g.pitch=-.09;g.pawn.rotation.y=g.yaw
	actor_at=Vector3(0.,point.y-foot.y-.49,.693)
	if borough!=null:
		var rise=.49+.57*(g.identity.factor()-1.)
		actor_at=g.pawn.to_local(point+direction*.092-Vector3.UP*rise)
		orbit_angle=angle_for(g)
	glance=0.;elapsed=0.;hp=g.hp;sitting=true
	pose.apply(g,1,0.)
	pose.seated.on_bench=true
	if borough!=null:
		var center=g.pawn.to_global(actor_at)
		var side=Vector3.UP.cross(direction)
		for s in [-1.,1.]:
			var toe=center+side*(.153*s)+direction*.463
			var slab=g.cast(toe+Vector3.UP*.191,toe-Vector3.UP*.189)
			var support=slab.position.y if slab and slab.normal.y>.866 else foot.y-.008
			pose.seated.soles[s]=clampf(support-center.y,-.068,.096)
	eye_level=1.245+.67*(g.identity.factor()-1.)
	g.orbit.reset()
	# Enter via the same cleanup as later seat frames. Looking down at a
	# cushion may have left the first person leg mesh on for this frame.
	g.camera_tick(.0)

# Select a stable shoulder on entry. Trace to the head and both shoulders
# as a book, a till or a narrow post can block just one of the three.
func angle_for(g):
	var mid=point+Vector3.UP*.717+direction*.092
	var flank=Vector3.UP.cross(direction)
	var best=.549
	var span=-1.
	for angle in [.549,-.549,1.041,-1.041,.0,1.43,-1.43,1.836,-1.836]:
		var reach=direction.rotated(Vector3.UP,angle)*2.568+Vector3.UP*.255
		var to=mid+reach
		var limit=2.568
		for start in [mid,mid-Vector3.UP*.072+flank*.179,mid-Vector3.UP*.072-flank*.179]:
			var hit=g.cast(start,to)
			if hit:limit=minf(limit,mid.distance_to(hit.position))
		if limit>span:span=limit;best=angle
		if limit>=2.567:break
	return best

func stand(g):
	var foot=point+Vector3(0.,0.,front*.802)
	var floor_hit=g.cast(foot+Vector3.UP*.1,foot-Vector3.UP*.72)
	if not floor_hit or floor_hit.normal.y<.85:return null
	foot=floor_hit.position+Vector3.UP*.008
	var sphere=PhysicsShapeQueryParameters3D.new()
	sphere.shape=g.pawn.get_child(0).shape
	sphere.transform=Transform3D(Basis.IDENTITY,foot+Vector3.UP*(.015+sphere.shape.height*.5))
	sphere.exclude=[g.pawn.get_rid()];sphere.collision_mask=g.pawn.collision_mask
	if not g.get_world_3d().direct_space_state.intersect_shape(sphere,1).is_empty():
		return null
	return foot

func leave(g):
	if not sitting:return
	sitting=false;pose.release(g);borough=null
	g.actor.position=Vector3.ZERO
	g.play.posture(0)
	g.orbit.reset();g.camera_tick(.1)

func handle(g,e):
	if g.frozen:return false
	if e is InputEventMouseMotion:
		glance=clampf(glance-g.mouse_turn(e.relative.x),-1.28,1.28)
		g.pitch=clampf(g.pitch-g.mouse_turn(e.relative.y,true),-.66,.47)
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_F11,KEY_F5,KEY_F9:return false
			KEY_H,KEY_V:g.first=not g.first
			KEY_F,KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE:leave(g)
			KEY_TAB,KEY_M,KEY_F4,KEY_F6:
				leave(g);return false
	return true

func tick(g,dt):
	elapsed+=dt
	var loaded=g.region.port.dock.leaf if at_dock else g.region.cedar.leaf
	if at_west:loaded=g.region.west.root
	if at_square:loaded=g.region.port.square.p
	if at_ridge:loaded=g.region.falls.root
	if at_market:loaded=g.region.port.root
	if at_terminal:loaded=g.region.airport.root
	if at_farm:loaded=g.region.valley.p
	if at_depot:loaded=g.region.railway.terminal.p
	if at_halt:loaded=g.region.railway.halt.p
	if borough!=null:loaded=is_instance_id_valid(borough.owner)
	if g.hp<hp or not loaded or g.pawn.position.distance_to(point)>(1.893 if borough!=null else 1.45):
		leave(g);return
	if elapsed>.5:g.energy=minf(100.,g.energy+dt*16.*g.nutrition.recovery(g))
	if g.energy>=19.:g.play.exhausted=false

func view(g):
	var ease=smoothstep(0.,.4,elapsed)
	pose.seated.influence=ease
	g.actor.position=actor_at*ease
	var anchor=g.actor.global_position+Vector3.UP*eye_level
	g.cam.fov=68.;g.hand_view.hide()
	if g.first:
		g.cam.position=anchor+Vector3.UP*.015+direction*.126
		g.cam.rotation=Vector3(g.pitch,g.yaw+glance,0.)
		g.actor.hide()
	else:
		var aim=anchor-Vector3.UP*.369
		# Starting a camera ray at the chest is inside the simple hull of
		# armchairs and cafe backs. Pivot above that hull at shoulder level.
		var pivot=anchor-Vector3.UP*.038
		var angle=orbit_angle if borough!=null else .549
		var offset=direction.rotated(Vector3.UP,angle+glance*.66)*2.568+Vector3.UP*(.165-g.pitch)
		var wall=g.cast(pivot,pivot+offset)
		if wall:offset=offset.normalized()*maxf(.0,pivot.distance_to(wall.position)-.159)
		sight=offset.length()
		if sight>.68:
			g.cam.look_at_from_position(pivot+offset,aim)
			g.actor.show()
		else:
			g.cam.position=anchor+Vector3.UP*.015+direction*.126
			g.cam.rotation=Vector3(g.pitch,g.yaw+glance,0.)
			g.actor.hide()
	g.body_shadow.sync(g)
