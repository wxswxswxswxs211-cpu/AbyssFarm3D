extends "res://infected.gd"
const LOOP=[
	Vector3(-145.1,.03,-201.1),Vector3(-145.1,.03,-205.96),
	Vector3(-141.63,.03,-205.96),Vector3(-135.4,.03,-205.96),
	Vector3(-130.48,.03,-205.96),Vector3(-130.48,.03,-201.14),
	Vector3(-135.42,.03,-201.14),Vector3(-139.2,.03,-201.14),
	Vector3(-139.2,.03,-202.99),Vector3(-142.23,.03,-202.99),
	Vector3(-142.23,.03,-205.96),Vector3(-145.1,.03,-205.96)
]
var corner=1
var pause=.71
var return_leg=[]

func enter(next):
	if next=="idle" and state!="idle":
		pause=1.24
		var closest=INF
		var nav=arena.routes
		if not nav.query.shape:nav.configure(g)
		var space=get_world_3d().direct_space_state
		for i in LOOP.size():
			var dist=position.distance_squared_to(LOOP[i])
			if dist<closest and nav.clear(space,position,LOOP[i]):
				closest=dist;corner=i
		return_leg=[] if is_finite(closest) else nav.solve(g,position,LOOP[corner])
	super.enter(next)

func idle_step(dt:float)->Vector3:
	if pause>0.:
		pause-=dt
		return Vector3.ZERO
	var at=LOOP[corner] if return_leg.is_empty() else return_leg[0]
	var delta=(at-position).slide(Vector3.UP)
	if delta.length()<.193:
		if not return_leg.is_empty():return_leg.pop_front()
		else:
			pause=1.67 if corner in [1,4,7] else .21
			corner=(corner+1)%LOOP.size()
		return Vector3.ZERO
	var dir=steer(delta.normalized(),dt)
	rotation.y=rotate_toward(rotation.y,atan2(-dir.x,-dir.z),dt*TURN[kind])
	return dir*(.44 if low or leg else .886)*maxf(0.,(-basis.z).dot(dir))
