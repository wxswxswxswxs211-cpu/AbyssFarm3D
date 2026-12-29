extends RefCounted
# Only the pending gesture belongs to the player. A released item has
# its own transform, collision path and inventory identity until impact.
const Sea=preload("res://sea_crossing.gd")
const Release=preload("res://airborne_item.gd")
const TAP=.29
const FULL=1.24
const SEND=.152
const LIMIT=4
var held=""
var seconds=.0
var strike=-1.
var flights=[]
var last_hit=Vector3.ZERO
var last_range=.0
var follow=.0
var two_hands=false
var offhand=false
const RECOVER=.35

func capable(g,id):
	if id=="" or not g.owns(id) or g.active!=id or g.hp<=0:return false
	if g.lock!="" or g.inspection or g.play.atlas or g.portrait or g.frozen:return false
	if g.motor.seat>=0 or g.rest_seat.sitting or g.placing.pending():return false
	if g.region.port.freight.carrying or Sea.swimming(g) or g.studio_active():return false
	return g.slots[id] not in g.kit.WORN or g.slots[id] in ["back1","back2"]

func returning(g):
	return follow>0. and not held and not g.active and not g.held and not g.lock and not g.play.guarding and not g.portrait and g.motor.seat<0 and not g.rest_seat.sitting and not g.region.port.freight.carrying and not Sea.swimming(g)

func start(g):
	if held or not capable(g,g.active):return
	g.play.clear()
	held=g.active
	seconds=0.
	strike=-1.

func cancel():
	held=""
	strike=-1.
	seconds=0.

func intercept(g,e):
	if not held:return false
	if not capable(g,held):
		cancel()
		return false
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed:cancel()
			return true
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			cancel()
			return false
		return true
	if not e is InputEventKey:return false
	if e.keycode==KEY_G:
		if not e.pressed and strike<0.:
			if seconds<TAP:
				cancel()
				g.street.drop_active()
			elif flights.size()>=LIMIT:
				cancel();g.notify("等上一件落地再投掷")
			else:strike=0.
		return true
	if not e.pressed or e.echo:return false
	if e.keycode==KEY_ESCAPE:
		cancel()
		return true
	if e.keycode in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT,KEY_CTRL,KEY_Q,KEY_E,KEY_H,KEY_V,KEY_F11]:return false
	cancel()
	return false

func force_ratio():
	return clampf((seconds-TAP)/(FULL-TAP),0.,1.)

func bearing():
	return held!="" and seconds>=TAP

func gesture():
	if not bearing():return Vector3.ZERO
	var pull=smoothstep(TAP,TAP+.36,seconds)*(.72+.28*force_ratio())
	var sweep=smoothstep(0.,.94,strike/SEND)
	# In the rig's frame forward is +Z. A short preparatory draw gives
	# the elbow time to lift, followed by extension at release.
	return (Vector3(-.077,.102,-.076)*pull*(1.-sweep)+Vector3(.053,.095,.184)*sweep)

func tick(g,dt):
	if follow>0.:follow=maxf(0.,follow-dt) if returning(g) else 0.
	for i in range(flights.size()-1,-1,-1):
		if flights[i].advance(g,dt):
			last_hit=flights[i].impact
			last_range=flights[i].travel()
			flights.remove_at(i)
	if not held:return
	if not capable(g,held):
		cancel()
		return
	if strike<0.:
		seconds=minf(FULL,seconds+dt)
		return
	strike+=dt
	if strike<SEND:return
	var projectile=Release.new()
	var ratio=force_ratio()
	var id=held
	two_hands=g.play.long_item() or g.guns.equipped>=0 or g.burden.weigh(g,id)>2.
	offhand=g.left_hand
	cancel()
	if projectile.launch(g,id,ratio):
		follow=RECOVER
		flights.append(projectile)

func settle(g):
	# Never serialise a transient slot. Finish the same swept path on
	# save/quit without simulating the player, season or other actors.
	for projectile in flights:projectile.advance(g,Release.TIMEOUT+.1)
	flights.clear()

func discard(g):
	follow=0.
	cancel()
	for projectile in flights:projectile.restore_prop(g)
	flights.clear()
