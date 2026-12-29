extends RefCounted
# Transition from wading to treading, with a waterline measured relative to
# each survivor. Keep the ordinary collision capsule so a jetty is still solid.
const PLAN=preload("res://coast_plan.gd")
const SEA=PLAN.SEA

static func line(g):
	var at=g.pawn.position
	return PLAN.waterline(at.x,at.z)

static func depth(g):
	if g.motor.seat>=0:return 0.
	return maxf(0.,line(g)-g.pawn.position.y)

static func swimming(g):
	return depth(g)>.91*g.identity.factor()

static func submerged(g):
	if g.motor.seat<0:return depth(g)
	return maxf(0.,line(g)-g.pawn.position.y-g.motor.water.FLOOR)

static func wet(g,dt):
	var level=submerged(g)
	if level<.035:return
	var weight=level/g.identity.factor()
	for id in g.kit.wet:
		var slot=g.slots[id]
		if slot not in g.kit.WORN:continue
		var start=.012 if slot=="feet" else .145 if slot=="legs" else .57 if slot=="hands" else .72 if slot=="top" else 1.27
		if weight>start:g.kit.wet[id]=minf(100.,g.kit.wet[id]+dt*39.)
	var chilled=clampf(.82-g.zone.shift.air*.018,.25,1.72)
	g.kit.temperature=maxf(32.,g.kit.temperature-dt*.071*smoothstep(.15,1.,weight)*chilled)

static func transit(g,dt,input):
	var pawn=g.pawn
	var h=g.identity.factor()
	if g.lock:g.cancel()
	if g.play.stance:g.play.posture(0,true)
	g.play.clear()
	g.guns.stop()
	g.legs.angle=0.;g.gait.last_beat=-1
	g.jumped=false;g.run=false;g.portrait=false
	g.play.landing_time=0.
	var moving=input.length()>.08
	var effort=lerpf(1.,1.85,clampf(g.energy/25.,0.,1.))
	var vec=Vector3(input.x,0.,input.y).rotated(Vector3.UP,g.yaw)*effort
	if pawn.position.x<0.:vec+=PLAN.FLOW.drift(pawn.position)
	var floor_y=line(g)-1.09*h
	var diff=floor_y-pawn.position.y
	var velocity=pawn.velocity.slide(Vector3.UP).move_toward(vec,dt*4.6)
	velocity.y=clampf(diff*5.,-1.15,3.65)
	var bounds=PLAN.REGION.grow(-1.)
	var next=Vector2(pawn.position.x+velocity.x*dt,pawn.position.z+velocity.z*dt)
	if next.x<bounds.position.x or next.x>bounds.end.x:velocity.x=0.
	if next.y<bounds.position.y or next.y>bounds.end.y:velocity.z=0.
	pawn.velocity=velocity
	pawn.rotation.y=g.yaw
	pawn.move_and_slide()
	var active=moving and pawn.get_real_velocity().slide(Vector3.UP).length()>.12
	var clip="stride/paddle" if active else "stride/tread"
	if g.anim.current_animation!=clip:g.anim.play(clip,.16)
	g.anim.speed_scale=.9+.16*(effort-1.) if active else 1.
	g.energy=clampf(g.energy+dt*(-1.65 if active else 2.2),0.,100.)

static func camera(g):
	var surface=line(g)
	if g.pawn.position.y<surface+1.:
		g.cam.position.y=maxf(surface+.19,g.cam.position.y)
	if swimming(g):
		g.hand_view.hide()
		if is_instance_valid(g.hand_prop):g.hand_prop.hide()
		if is_instance_valid(g.pov_prop):g.pov_prop.hide()
