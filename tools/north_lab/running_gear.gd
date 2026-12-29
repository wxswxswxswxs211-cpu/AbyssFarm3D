extends RefCounted
# Axle positions come from the fitted wheel centres. Distances in metres,
# velocity in m/s. The last eight fields describe North Shore's driving tune:
# mass, static front fraction, drive split, steering lock, response, brakes,
# resistance to body roll, and rough-road grip adjustment.
const STOCK={
	"quay_estate":[1145.,.55,.82,.540,1.,1.,1.,.00],
	"car":[1320.,.57,1.,.57,.96,.96,.88,.018],
	"quay_renault":[1080.,.52,.0,.59,1.09,.96,1.03,.0],
	"quay_bmw":[1470.,.53,.0,.554,1.04,1.075,1.23,-.022],
	"quay_porsche":[1160.,.42,.0,.524,1.24,1.096,1.36,-.062]
}
const Book=preload("res://convoy_catalog.gd")
var type=""
var weight=1145.
var nose=.55
var drive_split=.82
var lock=.54
var response=1.
var brakes=1.
var stiffness=1.
var dirt=.0
var track=.82
var front=-1.39
var rear=1.39
var span=2.78
var radius=.33
var half_width=.94
var half_length=2.275
var patch=.112
var bumper_y=.906
var foot=[Vector3(-.82,0.,-1.39),Vector3(.82,0.,-1.39),Vector3(-.82,0.,1.39),Vector3(.82,0.,1.39)]
var rolls=PackedFloat32Array([0.,0.,0.,0.])
var steering=PackedFloat32Array([0.,0.])
var rpm_factor=1.
var torque_factor=1.
var top_speed=1.
var fuel_factor=1.
var heading_lag=0.
var pitch_load=0.
var contact_boost=1.
var motor_torque=1.

func fit(car):
	var id="quay_estate" if car.site<0 else car.shell.entry.model
	type=""
	if Book.SERIES.has(id):
		var d=Book.data(id)
		type=d.category
		var dims_=d.profile if type!="boat" else [.68,.24,-1.22,1.24]
		configure(Book.SERIES[id][3],dims_,1.,car.obstacle.size)
		bumper_y=d.height-car.obstacle.size.y*.5
		if type=="bike":
			track=.054
			for i in 4:foot[i].x=track*(-1. if i%2==0 else 1.)
			torque_factor=1.57 if id=="scout" else 1.81
			fuel_factor=.47
		elif type=="boat":
			fuel_factor=.78;torque_factor=.71;top_speed=.65
		elif d.axles.size()==3:
			foot.append(Vector3(-track,0.,d.axles[2]))
			foot.append(Vector3(track,0.,d.axles[2]))
			rear=(rear+d.axles[2])*.5
			span=rear-front
			rolls.resize(6)
		if weight>2000.:
			top_speed=clampf(1.06-weight*.000061,.51,.98)
			fuel_factor=1.+weight*.00018
			rpm_factor=radius/.347
		rolls.fill(car.roll)
		return
	var dims=preload("res://coach_detail.gd").SPECS[id]
	var factor=1. if car.site<0 else car.shell.entry.frame.basis.get_scale().x
	configure(STOCK[id],dims,factor,Vector3(1.88,1.17,4.55) if car.site<0 else car.obstacle.size)
	rolls.fill(car.roll)

func configure(row,dims,factor,box):
	foot.resize(4);rolls.resize(4)
	weight=row[0];nose=row[1];drive_split=row[2];lock=row[3]
	response=row[4];brakes=row[5];stiffness=row[6];dirt=row[7]
	track=dims[0]*factor;radius=dims[1]*factor
	front=dims[2]*factor;rear=dims[3]*factor;span=rear-front
	half_width=box.x*.5;half_length=box.z*.5
	patch=clampf(radius*.34,.077,.2)
	bumper_y=.906
	for i in 4:
		foot[i]=Vector3(-track if i%2==0 else track,0.,front if i<2 else rear)
	torque_factor=pow(1145./weight,.52)
	rpm_factor=1.;top_speed=1.;fuel_factor=1.
	rest()

func rest():
	steering.fill(0.);heading_lag=0.;pitch_load=0.;contact_boost=1.;motor_torque=1.

func angles(steer):
	# The radii of the two front tyres meet on the rear axle, so the
	# inside wheel winds farther onto lock than the outside one.
	var delta=tan(steer)
	steering[0]=atan2(span*delta,span+track*delta)
	steering[1]=atan2(span*delta,span-track*delta)

func rotate_wheels(metres,curvature):
	# Integrated travel rather than absolute odometer * current steer:
	# straightening up must not snap a tyre back to a different angle.
	for i in foot.size():
		var proportion=1.-foot[i].x*curvature
		if i<2:proportion=sqrt(proportion*proportion+span*span*curvature*curvature)
		rolls[i]=wrapf(rolls[i]-metres*proportion/radius,-PI,PI)

func guide(car,input,dt,grip):
	var v=absf(car.speed)
	var angle=input.x*lerpf(lock,.235*minf(1.,lock/.54),minf(1.,v/18.))
	var returning=absf(angle)<absf(car.steer) or angle*car.steer<0.
	var rate=1.76*response*lerpf(grip,1.,.27)
	if returning:rate*=1.+.27*smoothstep(1.,12.,v)
	car.steer=move_toward(car.steer,angle,dt*rate)
	angles(car.steer)

func thrust(car,tune,dt,grip):
	var top=car.garage.LIMIT[tune]*top_speed
	var speed=absf(car.speed)
	# Shift interruption and reduced headroom at the top of a gear.
	var band=clampf(speed/top,0.,1.)
	var torque=1.-.245*band*band
	if car.shift_remaining>0.:torque*=1.-.24*smoothstep(0.,.14,car.shift_remaining)
	# The driven axle unloads under pitch. On hard ground engine torque
	# is normally the limit; in slush the tyre/axle share matters more.
	var load=clampf(nose-pitch_load,.24,.79)
	var share=lerpf(1.-load,load,drive_split)+.38*(1.-absf(2.*drive_split-1.))
	contact_boost=lerpf(clampf(share/.54,.68,1.13),1.,smoothstep(.32,.93,grip))
	motor_torque=lerpf(motor_torque,torque,1.-exp(-dt*18.))
	return car.garage.TORQUE[tune]*torque_factor*contact_boost*motor_torque

func axle_centre(heading,next,curve,delta):
	# Position reported to the world is the body origin, not the rear
	# axle. Account for the arc of the wheelbase at parking speeds.
	if absf(curve)<.00001:return Vector3.ZERO
	var pivot=rear*(1.-clampf(absf(delta)*.92,.0,.64))
	return (Basis(Vector3.UP,heading).z-Basis(Vector3.UP,next).z)*pivot

func lateral_limit(car,dt,grip):
	var k=clampf((car.speed-car.ride.previous)/maxf(.001,dt),-14.,11.)
	pitch_load=lerpf(pitch_load,k*.54/(9.81*span),1.-exp(-dt*10.))
	var unbalance=clampf((nose-.5)*.77+pitch_load*.52,-.18,.18)
	# Pressing the brake during a turn consumes part of the lateral budget.
	var drag=clampf(absf(k)/(13.4*grip),0.,1.)
	var combined=sqrt(maxf(.49,1.-.49*drag*drag))
	return 9.8*grip*combined*(1.-unbalance)*sqrt(stiffness)
