extends RefCounted
# Chassis support is the four-wheel contact plane, not a terrain height lookup.
# A bridge may therefore sit metres above the sea with land far beneath it.
const PLAN=preload("res://coast_plan.gd")
const SEA=PLAN.SEA
const WARNING=.36
const CUT=.73
const FLOOR=.48
const LIMIT=4.
var depth=0.
var nose=0.
var centre=0.
var dose=0.
var previous=0
var failed=false
var stopped=false

func sample(car):
	if car.site>=0 and car.shell.entry.model=="tender":
		depth=0.;centre=0.;nose=0.;stopped=false;return
	var surface=PLAN.waterline(car.position.x,car.position.z)
	if car.position.y>surface+1.45:
		depth=0.;nose=0.;centre=0.
	else:
		var axes=car.matrix().basis
		centre=surface-car.position.y
		# Front and rear wheel stations, with allowance for a tilted axle.
		var frame=car.ride.axles
		var front=axes.z.y*(-frame.front if axes.z.y>=0. else frame.rear)
		var roll=absf(axes.x.y)*frame.track
		depth=maxf(0.,centre+absf(front)+roll)
		nose=maxf(0.,centre+front)
		centre=maxf(0.,centre)
	stopped=failed or hazard()>=CUT

func hazard():
	return maxf(nose,centre*.89)

func resistance():
	return smoothstep(.015,.85,maxf(centre,depth*.8))

func stage():
	if failed:return 4
	if stopped:return 3
	if depth>=WARNING:return 2
	return 1 if depth>.045 else 0

func instrument():
	return ["","涉水","水深","熄火","报废"][stage()]

func tick(g,dt):
	var car=g.motor
	sample(car)
	if stopped:
		if not failed:
			dose=minf(LIMIT,dose+dt*(1.+3.5*smoothstep(CUT,1.34,hazard())))
			failed=dose>=LIMIT
			if failed and car.lamps:
				car.lamps=false
				car.sync_body()
		car.reset_tach()
	elif dose>0.:
		dose=maxf(0.,dose-dt*.45)
	var next=stage()
	if car.seat>=0 and previous!=next:
		var msg=["驶离水面","车轮触水，放慢速度","水位过高，尽快退回浅滩","发动机进水熄火，刹停后按 F 脱离","车辆泡水报废，停车后按 F 脱离"][next]
		if previous or next:g.notify(msg,2.4)
	previous=next

func record():
	return {"exposure":dose,"wreck":failed}

static func valid(data,prior:=false):
	var y=data.xyz[1]
	if not data.has("water"):return y>=SEA
	var s=data.water
	if not s is Dictionary or not s.get("wreck") is bool:return false
	var n=s.get("exposure")
	if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0. or n>LIMIT:return false
	if s.wreck!=(n==LIMIT) or (s.wreck and data.lights):return false
	# Honor both the coast and the upland channel. Do not accept wrecks
	# elsewhere in the mountains or a position below the local bed.
	var surface=PLAN.waterline(data.xyz[0],data.xyz[2])
	if prior and surface>SEA:surface=PLAN.FLOW.NONE
	if y<SEA or s.wreck or y<surface:
		if surface==PLAN.FLOW.NONE or y<surface-4.2 or not data.driven:return false
		if surface>SEA and s.wreck and y>surface+.85:return false
	return true

func restore(car,data):
	var s=data.get("water",{})
	dose=s.get("exposure",0.)
	failed=s.get("wreck",false)
	sample(car)
	previous=stage()

func exit_point(g,car,side,index,height):
	# Sweep at the door, then check the whole standing volume before releasing
	# the rider. At depth use the waterline, never a faraway checkpoint.
	if car.site>=0 and car.shell.entry.model=="tender":
		return preload("res://launch_water.gd").exit_point(g,car,side,index,height)
	var rear=index==4
	var local=Vector3(0.,0.,3.02) if rear else Vector3((car.ride.axles.half_width+.79)*side,0.,car.seat_offset(index).z)
	var to=car.matrix()*local
	var from=car.matrix()*Vector3(0.,1.,1.41 if rear else local.z)
	var surface=PLAN.waterline(to.x,to.z)
	var rise=Vector3.UP*maxf(1.,surface-to.y+.38)
	var eye=to+rise
	if g.cast(from,eye,[car.body]):return null
	var bottom=g.cast(eye,to-Vector3.UP*.94,[car.body])
	var swim_y=surface-1.09*g.identity.factor()
	if bottom:
		if bottom.position.y>to.y+.52 or (bottom.normal.y<.77 and bottom.position.y>swim_y):return null
		to.y=maxf(bottom.position.y+.025,swim_y)
	elif to.y<surface-.41 and PLAN.REGION.has_point(Vector2(to.x,to.z)):
		to.y=swim_y
	else:return null
	if to.y-car.position.y>1.65:
		# Deep enough for a surface exit. Reject an overhead slab or a
		# barrier alongside the door anywhere on the ascent.
		var base=car.matrix()*local
		if g.cast(base+Vector3.UP*.4,to+Vector3.UP*height,[car.body]):return null
	elif to.y-car.position.y< -1.65:return null
	if car.blocked(g,car.passenger,Transform3D(Basis.IDENTITY,to+Vector3.UP*height*.5)):return null
	return to
