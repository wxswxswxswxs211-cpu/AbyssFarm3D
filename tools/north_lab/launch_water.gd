extends RefCounted
# Coastal tender. The saved datum is the waterline, including while planing.
# Hitting a piling and running out of depth are separate stop conditions.
const PLAN=preload("res://coast_plan.gd")
const SEA=PLAN.SEA
const UP=Vector3.UP

static func clear_bottom(g,m,pose):
	# The ferry ramp overlays the triangulated seabed. Probe the full outboard
	# draft separately, so the motor cannot back onto an otherwise clear slip.
	var prop=pose*m.shell.entry.layout.propeller
	var shoe=prop-UP*.169
	if g.region.ground_at(shoe.x,shoe.z)>shoe.y:return false
	if g.cast(prop+UP*.662,shoe,[m.body]):return false
	for p in [Vector3(0.,-.19,-1.81),Vector3(-.68,-.14,-1.02),
		Vector3(.68,-.14,-1.02),Vector3(-.68,-.14,1.36),Vector3(.68,-.14,1.36)]:
		var toe=pose*p
		if g.region.ground_at(toe.x,toe.z)>toe.y:return false
	# The helm is open. Allow a high bridge while stopping short of a low deck.
	var head=pose*m.shell.entry.layout.seat
	return not g.cast(head,head+UP*(1.26*g.identity.factor()),[m.body])

static func advance(g,m,step) -> bool:
	if absf(step)<.000001:return true
	var ride=m.ride
	var ax=ride.axles
	var speed=absf(m.speed)
	var surf=smoothstep(.5,9.,speed)
	var turn=-step*ride.curve*(.77-.19*surf)
	var yaw=wrapf(m.heading+turn,-PI,PI)
	var drift=clampf(ride.slip*.36+ride.curve*surf*.47,-.19,.19)
	var path=Basis(UP,m.heading+turn*.5+drift*signf(step))
	var target=m.position-path.z*step
	if not PLAN.REGION.grow(-2.5).has_point(Vector2(target.x,target.z)):return false
	target.y=PLAN.waterline(target.x,target.z)
	if target.y!=SEA or absf(target.y-m.position.y)>.25:return false
	var axes=Basis(UP,yaw)
	var span=m.distance+absf(step)
	# Trim rises as the hull comes on plane. The outside tube lifts in a turn.
	var pitch=surf*(.044+.016*sin(span*1.33))*signf(step)
	var bank=-clampf(ride.curve*speed*speed*.018,-.132,.132)+surf*.014*sin(span*.94)
	var tilt=Vector2(pitch,bank)
	var pose=Transform3D(axes,target)
	# Reserve the stationary draft before applying speed trim. Otherwise a
	# stern-first approach can lift the skeg up a ramp and trap it on restart.
	if not clear_bottom(g,m,pose):return false
	if not tilt.is_zero_approx():
		var trimmed=Transform3D(Basis.from_euler(Vector3(pitch,yaw,bank)),target)
		if clear_bottom(g,m,trimmed):pose=trimmed
		else:tilt=Vector2.ZERO
	if m.contacts.static_hit(g,m,pose) or not m.contacts.contact(g,m,pose):return false
	var old_y=m.position.y
	m.heading=yaw;m.slope=tilt;m.position=target;m.distance=span
	m.roll=wrapf(m.roll-step/.104,-PI,PI)
	if not m.water.stopped and not m.engine.cut:
		m.fuel=maxf(0.,m.fuel-absf(step)*m.garage.BURN[m.garage.tune(m)]*ax.fuel_factor)
	# Keep four waterline supports for the ride cradle. Never stamp tyre marks.
	ride.locking=0.;ride.sideways=0.
	ride.support(m,axes,[target.y,target.y,target.y,target.y],old_y)
	return true

static func landing(g,m,point,height):
	if not PLAN.REGION.grow(-1.).has_point(Vector2(point.x,point.z)):return null
	var surface=PLAN.waterline(point.x,point.z)
	if surface!=SEA:return null
	var eye=point+UP*1.17
	var base=m.matrix()*m.shell.entry.layout.seat
	if g.cast(base+UP*.71,eye,[m.body]):return null
	var swim_y=surface-1.09*g.identity.factor()
	var bed=g.cast(eye,Vector3(point.x,swim_y-.15,point.z),[m.body])
	if bed:
		if bed.position.y>surface+.68 or (bed.position.y>=swim_y and bed.normal.y<.77):return null
		point.y=maxf(swim_y,bed.position.y+.026)
	else:
		if g.region.ground_at(point.x,point.z)>swim_y:return null
		point.y=swim_y
	if g.cast(base+UP*.18,point+UP*maxf(.69,surface-point.y+.51),[m.body]):return null
	if m.blocked(g,m.passenger,Transform3D(Basis.IDENTITY,point+UP*height*.5)):return null
	return point

static func exit_point(g,m,side,index,height):
	# Prefer the requested gunwale. Try the opposite side and search along
	# the tube before dropping the swimmer into deep water, never onto the prop.
	var best=null
	var axes=Basis(UP,m.heading)
	var first=side if index!=4 else -1.
	for s in [first,-first]:
		for z in [.52,1.19,-.38,-1.21]:
			var dest=landing(g,m,m.position+axes*Vector3(s*1.51,0.,z),height)
			if dest==null:continue
			if dest.y>=SEA-.06:return dest
			if best==null or dest.y>best.y+.04:best=dest
	return best
