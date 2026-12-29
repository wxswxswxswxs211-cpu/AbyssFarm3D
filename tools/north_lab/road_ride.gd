extends RefCounted
# Commands are the driveline's. This layer resolves available grip, weight
# transfer, compression and the four accepted contact points.
const DRY=0
const WET=1
const SNOW=2
const GRAVEL=3
const ROAD=preload("res://coast_plan.gd")
const MOUNTS=preload("res://wagon_body.gd").MOUNTS
var bank=.0
var axles=preload("res://running_gear.gd").new()
var marks=preload("res://tyre_marks.gd").new()
var sound=preload("res://tyre_audio.gd").new()
var surface=DRY
var load_kg=0.
var mass_scale=1.
var grip=1.
var depth=0.
var slip=0.
var curve=0.
var sideways=0.
var locking=0.
var slowing=false
var steer_stress=0.
var previous=0.
var offset=Vector3.ZERO
var velocity=Vector3.ZERO
var cradle=Transform3D.IDENTITY
var contact=[]
var supports=PackedFloat32Array([0.,0.,0.,0.])
var previous_plane=Vector2.ZERO
var delta_y=0.

func setup(g):
	marks.setup(g.zone)
	sound.setup(g.zone)

func rest():
	axles.rest();bank=.0
	slip=0.;curve=0.;sideways=0.;locking=0.;steer_stress=0.;slowing=false
	offset=Vector3.ZERO;velocity=Vector3.ZERO
	cradle=Transform3D.IDENTITY
	contact.clear();supports.fill(0.)
	sound.reset();marks.detach()

func weigh(g,car):
	load_kg=0.
	for id in g.slots:
		if car.storage.owner_of(g.slots[id])==car.site or (car.site<0 and g.slots[id] in ["rack","cargo"]) or g.owns(id):
			load_kg+=g.burden.weigh(g,id)
	if car.site<0 and g.region.port.freight.loaded:load_kg+=26.
	# Include the driver's luggage so moving an item between a pocket
	# and an interior bin does not change the mass in motion.
	mass_scale=1.+clampf((load_kg-18.)/axles.weight,0.,.46)
	previous_plane=car.slope

func road(g,car):
	var p=car.position
	var shift=g.zone.shift
	var ice=clampf(g.region.wet_road(g),0.,1.)
	depth=smoothstep(.035,.28,g.region.powder(g))
	var wet=clampf(shift.wetness,0.,1.)
	var rough=not (g.terrain.road(p) or g.region.works.paved(p) or g.region.west.layout.paved(p) or g.region.boroughs.paved(p) or ROAD.PORT.side_road(p) or g.region.airport.paved(p) or g.region.railway.terminal.paved(p) or g.region.port.square.PAVED.has_point(Vector2(p.x,p.z)) or ROAD.road_gap(p.x,p.z)<ROAD.HALF_ROAD+.58 or g.region.covered(p))
	surface=SNOW if ice>.105 or depth>.16 else GRAVEL if rough else WET if wet>.15 else DRY
	grip=clampf(1.-ice*.53-depth*.27-maxf(0.,wet-ice)*.22-(.146-axles.dirt if rough else 0.),.295,1.)
	previous=car.speed
	previous_plane=car.slope
	contact.clear();delta_y=0.
	return grip

func bend(car,brake,reversing,dt):
	var v=absf(car.speed)
	slowing=brake or reversing
	var demand=tan(car.steer)/axles.span
	var thrust=v*v*absf(demand)
	var lateral=axles.lateral_limit(car,dt,grip)/sqrt(mass_scale)
	var excess=smoothstep(lateral*.71,lateral*1.95,thrust)
	var hard=smoothstep(5.7*grip+1.6,10.*grip+1.8,v) if brake else 0.
	if reversing and not brake and v>8. and grip<.55:hard=maxf(hard,.26)
	locking=hard
	steer_stress=clampf(thrust/lateral,0.,1.)*signf(demand)
	# Limit curvature: demanding more lateral force than the tyres support
	# broadens the turn. Velocity lags the nose, then recentres on release.
	var limit_curve=demand*minf(1.,lateral/maxf(.001,thrust))
	var frequency=lerpf(33.,15.,smoothstep(1.,17.,v))*axles.response
	axles.heading_lag=lerpf(axles.heading_lag,limit_curve,1.-exp(-dt*frequency))
	curve=axles.heading_lag if v>.45 else limit_curve
	var goal=excess*signf(demand)*(.25+.24*(1.-grip)+hard*.11)
	var lag=lerpf(slip,goal,1.-exp(-dt*(8.3 if absf(goal)>absf(slip) else 6.7*grip)))
	# Initial lateral demand cannot turn the velocity away from a straight
	# approach. Only a fraction of yaw accumulates as sideslip per step.
	slip=move_toward(slip,lag,.89*absf(curve)*v*dt) if absf(lag)>absf(slip) else lag
	if v<1.3:slip=0.
	sideways=clampf(absf(slip)*3.55,0.,1.)
	if v>1. and sideways>.03:
		car.speed=move_toward(car.speed,0.,dt*sideways*v*.234)
	if v<.45 or (sideways<.1 and locking<.1):marks.detach()

func support(car,axes,ys,old_y):
	contact.clear()
	var plane=car.matrix()
	for i in axles.foot.size():
		var offset_pos=axles.foot[i]
		var foot=car.position+axes*offset_pos
		foot.y=ys[i]
		contact.append(foot)
		supports[i]=clampf(foot.y+.008-(plane*offset_pos).y,-.113,.113)
	delta_y+=car.position.y-old_y
	if axles.type=="boat" or car.water.depth>.032 or (sideways<.1 and locking<.1):
		marks.detach()
		return
	marks.stamp(contact,locking,sideways,surface,signf(car.speed))

func settle(g,car,dt):
	if axles.type!="boat" and not contact.is_empty() and absf(car.speed)>.06:
		sound.mix(g,car,dt,surface,locking,sideways,slowing)
	else:
		sound.hush();marks.detach()
		if not car.speed:slip=0.;sideways=0.;locking=0.;steer_stress=0.
	var accel=clampf((car.speed-previous)/maxf(.001,dt),-17.,17.)
	var bump=clampf(delta_y/maxf(.005,dt)-sin(previous_plane.x)*car.speed,-1.55,1.55)
	var tilt=car.slope-previous_plane
	var roll=steer_stress*.038/axles.stiffness*minf(1.,absf(car.speed)*.38)
	if axles.type=="bike":roll=-atan(clampf(car.speed*car.speed*curve/9.81,-.62,.62))
	var dip=-.012*absf(steer_stress)-.024*bump
	if surface==GRAVEL and absf(car.speed)>1.9:
		dip+=(.008*sin(car.distance*2.87)+.005*sin(car.distance*5.43))*minf(absf(car.speed)*.16,1.)
	var target=Vector3(accel*.0032/axles.stiffness-tilt.x*1.9,roll-tilt.y*1.7,dip)
	var n=clampi(ceili(dt*120.),1,40)
	var h=minf(dt,.32)/float(n)
	for i in n:
		velocity+=((target-offset)*241.*axles.stiffness/mass_scale-velocity*19.4*sqrt(axles.stiffness))*h
		offset+=velocity*h
	offset=offset.clamp(Vector3(-.064,-.055,-.052),Vector3(.049,.055,.043))
	if axles.type=="bike":
		bank=lerpf(bank,roll,1.-exp(-dt*6.2))
		offset.y=bank
	cradle=Transform3D(Basis.from_euler(Vector3(offset.x,0.,offset.y)),Vector3.UP*offset.z)

func pose(car):
	if car.seat!=0:return
	# The chassis leans over independently supported wheels. Their hub
	# orientations and contact heights must not copy chassis roll.
	var counter=cradle.affine_inverse()
	if car.site>=0:
		car.shell.spin(car.roll,car.steer,counter,supports,axles)
		return
	car.shell.detail.spin(car.roll,car.steer,counter,supports,axles)
	for i in 4:
		var hub=car.shell.mounts[i+2]
		hub.transform=counter*Transform3D(hub.basis,MOUNTS[i+2]+Vector3.UP*supports[i])
