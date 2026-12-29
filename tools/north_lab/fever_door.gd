extends RefCounted

# A short-lived contact belongs to the actor. Do not retain a Node, a
# district dictionary or an instance reference across a streaming boundary.
const SHOP=0
const STREET=1
const QUAY=2
const LIMIT=3
var frame=0
var hits=0
var left=.0
var probe=.0
var seam=Vector3.ZERO
var origin=Vector3.ZERO

func reset():
	frame=0
	hits=0
	left=.0
	probe=.0

func advance(dt):
	probe=maxf(.0,probe-dt)
	left=maxf(.0,left-dt)
	if frame and left<=.0:reset()

# Verify the real leaf struck by the chest ray. Sliding gates, shutters,
# vehicles, props, locked story panels and arbitrary walls are never doors.
func identify(g,body):
	if body==g.zone.hinge:
		if g.zone.door_goal or absf(g.zone.angle)>.03:return []
		return [SHOP,0,1.37,1.]
	var street=g.street
	for i in street.doors.size()+4:
		var panel=street.panel_for(i)
		if body!=panel.body:continue
		if panel.open or absf(body.rotation.y)>.03:return []
		return [STREET,i,panel.width,panel.get("swing",1.)]
	var port=g.region.port
	var index=port.leaves.find(body)
	if index<0 or port.opened[index] or absf(port.angles[index])>.03:return []
	return [QUAY,index,body.get_meta("swing_width",1.65),1.]

func find(z,at):
	if not at.is_finite() or absf(at.y-z.position.y)>1.4:return []
	var axis=(at-z.position).slide(Vector3.UP)
	if axis.length_squared()<.2:return []
	var a=z.position+Vector3.UP*1.13
	var ray=z.g.cast(a,a+axis.limit_length(2.68))
	if ray.is_empty():return []
	var leaf=ray.collider
	var data=identify(z.g,leaf)
	if not data:return []
	var actor=leaf.to_local(z.position)
	var beyond=leaf.to_local(at)
	# Strike from the push side and only toward the last known sound.
	if actor.z*data[3]<.16 or actor.z*data[3]>2.31 or beyond.z*data[3]>-.12:return []
	var p=leaf.to_local(ray.position)
	if p.x<.045 or p.x>data[2]-.045 or absf(actor.y)>.34:return []
	return [leaf,data,leaf.to_global(Vector3(clampf(p.x,data[2]*.41,data[2]*.83),1.13,0.))]

func approach(z):
	if probe>0. or z.low or z.leg or z.memory<=0. or z.tracking or z.cooldown>.0:return Vector3.INF
	# Use a throttle off the door. Once committed, steer at physics rate.
	var target=z.combat.trail
	var result=find(z,target)
	if not result:
		probe=.22
		return Vector3.INF
	var diff=(result[2]-z.position).slide(Vector3.UP)
	var aim=diff.normalized()
	if diff.length()>.89 or (-z.basis.z).dot(aim)<.88:return diff
	var id=result[0].get_instance_id()
	if frame!=id:reset()
	frame=id
	left=4.1
	seam=result[2]
	origin=target
	z.enter("batter")
	return Vector3.ZERO

# A hand at the handle or a bystander behind the door blocks the full
# arc before it opens. Normal hinge physics remains in charge of rotation.
func occupied(g,body,info):
	var local=body.to_local(g.pawn.position)
	var p=Vector2(local.x,local.z)
	for i in range(1,21):
		var a=i*.085*info[3]
		var edge=Vector2(cos(a),-sin(a))*info[2]
		if local.y> -1.8 and local.y<2.43 and p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2.ZERO,edge))<.396:return true
		for other in g.encounter.mob:
			if other.hp<=0 or other.position.distance_squared_to(body.global_position)>6.25:continue
			var q=body.to_local(other.position)
			if absf(q.y)>.89:continue
			if Vector2(q.x,q.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(q.x,q.z),Vector2.ZERO,edge))<other.personal_space+.04:return true
	return false

func impact(z):
	if not frame or z.low or z.leg:return
	var g=z.g
	var result=find(z,origin)
	if not result or frame!=result[0].get_instance_id():
		reset()
		return
	var leaf=result[0]
	var info=result[1]
	var delta=(result[2]-z.position).slide(Vector3.UP)
	if delta.length()>1.05 or delta.normalized().dot(z.strike_dir)<.83:return
	hits+=1
	left=4.1
	z.arena.noise.play("woodhit" if hits%2 else "woodcrack",seam,.9+.055*hits)
	z.combat.summon(z,seam,11.,"batter")
	if hits<LIMIT:return
	if occupied(g,leaf,info):
		hits=LIMIT-1
		return
	match info[0]:
		SHOP:g.zone.door_goal=true
		STREET:g.street.panel_for(info[1]).open=true
		QUAY:g.region.port.toggle(info[1])
	z.route_code=-1
	reset()
