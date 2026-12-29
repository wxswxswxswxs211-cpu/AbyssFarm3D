extends RefCounted
const Support=preload("res://surface_space.gd")
const Poses=Support.Poses
const TIMEOUT=6.
const STEP=1./90.
const UP=Vector3.UP
const GRAVITY=Vector3(0.,-12.,0.)
var id=""
var point=Vector3.ZERO
var velocity=Vector3.ZERO
var origin=Vector3.ZERO
var impact=Vector3.ZERO
var rotation=Basis.IDENTITY
var spin_axis=Vector3.ZERO
var spin=.0
var age=.0
var radius=.0
var mass=.0
var center=Vector3.ZERO
var box=AABB()
var safe={}
var contact=false
var bounce=0
var sweep=PhysicsShapeQueryParameters3D.new()

func travel():
	return (impact-origin).slide(UP).length()

func launch(g,key,force):
	id=key
	mass=g.burden.weigh(g,id)
	# An engine block stays with its carrier. A short G still sets it down.
	if mass>16.:
		g.notify("太重了    轻按 G 放下")
		return false
	var node=g.drops[id]
	rotation=node.basis
	var raw=Poses.raw(g,node)
	center=raw.get_center()
	box=Poses.local_box(g,id)
	radius=clampf(minf(box.size.x,box.size.z)*.46,.037,.152)
	var sphere=SphereShape3D.new()
	sphere.radius=radius
	sweep.shape=sphere
	sweep.exclude=[g.pawn.get_rid()]
	sweep.collision_mask=Support.SUPPORT
	var dir=-g.cam.global_basis.z
	var side=g.cam.global_basis.x*(-1. if g.left_hand else 1.)
	var eye=g.eye()
	# Use the survivor's shoulder, even when the third-person camera
	# can see over a ledge. The first sweep begins at eye level.
	point=eye+dir*.532+side*.133-UP*.122
	if wall(g,eye,point):
		g.notify("前方太近    后退一点")
		return false
	safe=g.cast(eye,g.pawn.position-UP*2.6,[],Support.SUPPORT)
	if not safe or safe.normal.y<.4:
		g.notify("站稳后再投掷")
		return false
	origin=point
	var pitch=clampf(asin(clampf(dir.y,-1.,1.))+.19,-1.27,1.48)
	dir=dir.slide(UP).normalized()*cos(pitch)+UP*sin(pitch)
	var strength=lerpf(5.75,16.9,force)*lerpf(.72,1.,clampf(g.energy/38.,0.,1.))
	var speed=strength/(.96+.223*mass+.097*maxf(box.size.length()-.25,0.))
	velocity=dir*speed+g.pawn.velocity.limit_length(5.)*.43
	spin_axis=(side+dir*.26+UP*.47).normalized()
	spin=clampf(speed*.88,3.4,13.)
	age=0.
	g.street.detach(id)
	g.slots[id]="air"
	g.placing.placed.reset(g,id)
	g.street.dropped.erase(id)
	g.wild.long_wood=g.kit.count("pole")
	g.energy=maxf(0.,g.energy-clampf(.61+mass*.71+force*2.1,.6,13.))
	g.refresh()
	paint(g)
	return true

func paint(g):
	var node=g.drops[id]
	var b=Basis(spin_axis,age*spin)*rotation
	node.transform=Transform3D(b,point-b*center)
	node.show()

func restore_prop(g):
	var node=g.drops[id]
	node.basis=rotation
	node.hide()

func wall(g,a,b):
	var delta=b-a
	if delta.length_squared()<.00000001:return {}
	sweep.transform=Transform3D(Basis.IDENTITY,a)
	sweep.motion=delta
	var space=g.get_world_3d().direct_space_state
	var fraction=space.cast_motion(sweep)
	if fraction.size()>=2 and fraction[0]<1.:
		# Resolve the actual normal at the earliest sphere contact.
		# A centre ray alone would miss a bottle clipping a lamp post.
		sweep.motion=Vector3.ZERO
		sweep.transform.origin=a+delta*fraction[1]+delta.normalized()*.001
		var info=space.get_rest_info(sweep)
		if info:
			return {"position":info.point,"normal":info.normal,"collider":instance_from_id(info.collider_id),"center":a+delta*fraction[0]}
	var straight=g.cast(a,b,[],Support.SUPPORT)
	if straight:straight.center=straight.position+straight.normal*radius
	return straight

func advance(g,interval):
	var remaining=interval
	while remaining>.0000001:
		var dt=minf(STEP,remaining)
		remaining-=dt;age+=dt
		var dest=point+velocity*dt+GRAVITY*(.5*dt*dt)
		velocity+=GRAVITY*dt
		var hit=wall(g,point,dest)
		if hit:dest=hit.center
		if not contact and point.distance_squared_to(dest)>.00000001:
			var victim=g.encounter.trace(point,dest)
			if victim:
				# A thrown object cannot inherit the axe held after release.
				var power=roundi(clampf(velocity.length()*(.44+minf(2.3,mass)*.47),2.,26.))
				g.encounter.apply_hit(victim.target,victim.point,velocity.normalized(),victim.zone,power,false,true)
				hit={"position":victim.point,"normal":-velocity.normalized(),"center":victim.point,"collider":null}
		if hit:
			point=hit.center
			if collide(g,hit):return true
		else:point=dest
		if age>=TIMEOUT or not point.is_finite() or point.y< -500.:
			set_down(g,safe)
			return true
	paint(g)
	return false

func collide(g,hit):
	var n:Vector3=hit.normal
	var body=hit.collider
	if not contact:
		contact=true
		impact=hit.position
		var soft=body and body.get_meta("surface","") in ["snow","grass","cloth","dirt"]
		if g.WORLD[id][1]=="glass" and (not soft or velocity.length()>8.8):
			restore_prop(g)
			g.life.drop(id,impact)
			g.encounter.fragile.burst(g,id,impact,velocity.normalized())
			return true
		g.encounter.noise.contact(g,id,impact,false,clampf(.98+velocity.length()*.041,1.,1.83))
	if n.y>.61 and body:
		if Support.movable(g,body)=="":
			set_down(g,hit)
			return true
	if n.length_squared()<.55 or bounce>=5:
		var below=g.cast(point+UP*.05,point-UP*7.,[],Support.SUPPORT)
		set_down(g,below if below and below.normal.y>.61 and not Support.movable(g,below.collider) else safe)
		return true
	# Deflect from walls once and let gravity finish the descent. Only
	# the first strike makes noise or damages an actor.
	bounce+=1
	point+=n*.013
	velocity=velocity.bounce(n)*.27
	if n.y>.61:
		# Clear a bonnet or loose crate instead of gluing a drop to it.
		var away=(origin-hit.position).slide(UP).normalized()
		if away.is_zero_approx():away=Vector3.RIGHT
		velocity=away*2.48+UP*1.4
	return false

func seat(g,floor_hit,heading):
	var n:Vector3=floor_hit.normal
	if n.y<Poses.UP_LIMIT:n=UP
	var tilt=Poses.frame(n,heading)
	var c=floor_hit.position+n*.009
	var w=maxf(.008,box.size.x*.47)
	var d=maxf(.008,box.size.z*.47)
	for end in [tilt.x*w,-tilt.x*w,tilt.z*d,-tilt.z*d]:
		if g.cast(c,c+end,[],Support.SUPPORT):return false
		var check=g.cast(c+end+UP*.037,c+end-UP*(.064+end.length()*.18),[],Support.SUPPORT)
		if not check or check.normal.y<.55 or Support.movable(g,check.collider):return false
	g.placing.placed.attach(g,id,heading,n)
	var p=c+tilt*(UP*(box.size.y*.5)-box.get_center())
	g.street.land(id,p)
	return true

func set_down(g,hit):
	restore_prop(g)
	if not contact:
		impact=hit.position
		g.encounter.noise.contact(g,id,impact,false)
	var angle=wrapf(velocity.signed_angle_to(Vector3.FORWARD,UP)+age*spin,-PI,PI)
	if seat(g,hit,angle):return
	var extent=clampf(maxf(box.size.x,box.size.z)*.52,.14,.86)
	for j in 9:
		var side=Vector3.RIGHT.rotated(UP,angle+float(j)*2.4)
		var a=hit.position+UP*.088
		var b=a+side*extent*(.57+.13*j)
		if g.cast(a,b,[],Support.SUPPORT):continue
		var floor_hit=g.cast(b,b-UP*.85,[],Support.SUPPORT)
		if floor_hit and floor_hit.normal.y>.66 and not Support.movable(g,floor_hit.collider) and seat(g,floor_hit,wrapf(angle+j*PI*.5,-PI,PI)):return
	# Retain the original item even when a thrown long tool reaches
	# a roof edge narrower than its support. Use a verified fallback.
	if seat(g,safe,0.):return
	var fallback=Transform3D(rotation,Vector3.ZERO)*Poses.raw(g,g.drops[id])
	g.street.land(id,safe.position+UP*(.028-fallback.position.y))
