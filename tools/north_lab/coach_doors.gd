extends RefCounted
const Metal=preload("res://coach_skin.gd")
const Sites=preload("res://road_sites.gd")
const LIMIT=1.115
var builder=Metal.new()
var state={}
var moving={}

func has(slot,index):
	return (state.get(slot,0)&(1<<index))!=0

func angle(car,index):
	return car.swing[index] if car.has("swing") else 0.

func handle(car,index):
	if car.has("layout"):
		var pair=car.layout.doors[index]
		return pair[0]+Basis(Vector3.UP,angle(car,index)*(-1. if index%2==0 else 1.))*(pair[1]-pair[0])
	var row=Metal.CUTS[car.model][index/2]
	var side=-1. if index%2==0 else 1.
	var hinge=builder.pin(row,side)
	var local=Vector3((row[0]+.009)*side,row[4]-.069,row[2]-.134)
	return hinge+Basis(Vector3.UP,angle(car,index)*side)*(local-hinge)

func choices(car,eye,options):
	var right=eye.x>0.
	if car.has("layout"):
		var d=car.layout
		if d.doors.is_empty():
			options.append(["seat0",d.seat])
			return
		for i in range(1 if right else 0,d.doors.size(),2):
			options.append(["door"+str(i),handle(car,i)])
			if has(car.slot,i):
				options.append(["seat"+str(i),Vector3(.589 if right else -.589,.669+d.lift,d.dz+(-.16 if i<2 else .824))])
		return
	for index in range(1 if right else 0,Sites.seats(car.slot),2):
		var handle_at=handle(car,index)
		var row=Metal.CUTS[car.model][index/2]
		options.append(["door"+str(index),handle_at])
		if has(car.slot,index):
			options.append(["seat"+str(index),Vector3((.589 if right else -.589),.669,lerpf(row[1],row[2],.56))])

func toggle(fleet,car,index):
	var slot=car.slot
	var flags=state.get(slot,0)^(1<<index)
	if flags:state[slot]=flags
	else:state.erase(slot)
	moving[slot]=fleet.ANIMATE
	if has(slot,index):fleet.sound(fleet.matrix(car)*handle(car,index),true,1.095)

func arriving(fleet,car):
	if Sites.seats(car.slot)>1 and (state.has(car.slot) or car.has("leaves")):moving[car.slot]=fleet.RESTORE

func enter(fleet,slot):
	if not state.has(slot):return
	# A newly promoted, drivable copy may not have built its leaves yet.
	# Keep the same aperture until the occupant reaches for the pull.
	var car=fleet.live[slot]
	if not car.has("leaves"):
		arriving(fleet,car)
		apply(fleet,car,0.)
	moving[slot]=fleet.RESTORE

func apply(fleet,car,dt):
	var slot=car.slot
	if not car.has("leaves") and not state.has(slot):
		moving.erase(slot);return
	if not car.has("layout"):builder.fit(fleet,car)
	var rest=true
	for i in car.leaves.size():
		var target=LIMIT if has(slot,i) else 0.
		var before=car.swing[i]
		car.swing[i]=target if moving[slot]==fleet.RESTORE else move_toward(before,target,dt*3.31)
		car.leaves[i].rotation.y=car.swing[i]*(-1. if i%2==0 else 1.)
		car.detail.swing(i,car.leaves[i].rotation.y)
		if before>0. and car.swing[i]==0. and moving[slot]==fleet.ANIMATE:
			fleet.sound(fleet.matrix(car)*handle(car,i),false,1.052)
		if target!=car.swing[i]:rest=false
	if not car.has("layout"):builder.show(car,car.swing.max()>.0001)
	if rest:moving.erase(slot)

func tick(fleet,dt):
	for slot in moving.keys():
		if not fleet.live.has(slot):moving.erase(slot)
		else:apply(fleet,fleet.live[slot],dt)

func record():
	var flags=[]
	for slot in state:flags.append([slot,state[slot]])
	return flags

func restore(fleet,m):
	state.clear()
	moving.clear()
	for row in m.get("side_doors",[]):state[int(row[0])]=int(row[1])
	for car in fleet.live.values():arriving(fleet,car)
	tick(fleet,0.)

static func valid(m):
	var rows=m.get("side_doors",[])
	if not rows is Array or rows.size()>Sites.capacity():return false
	var seen={}
	for row in rows:
		if not row is Array or row.size()!=2:return false
		for n in row:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or floor(n)!=n:return false
		if not Sites.known(int(row[0])):return false
		var slot=int(row[0])
		if Sites.seats(slot)==1 or row[1]<1 or row[1]>=(1<<Sites.seats(slot)) or seen.has(slot):return false
		var active=m.get("road",{})
		if slot==active.get("site",-1) and active.get("seat",-1)==0 and not active.get("off",false):return false
		seen[slot]=true
	return true
