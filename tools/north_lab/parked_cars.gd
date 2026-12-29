extends RefCounted
# Stable save keys, independent of node names, load order and the vehicle
# the player has repaired. Append sites to this list, never reorder them.
const SITES=[
	Vector2(-6.3,9.5),Vector2(12.88,56.21),Vector2(-9.22,159.75),
	Vector2(-1.,-53.),Vector2(12.9,-106.7),Vector2(-53.,-226.3),Vector2(-138.,-214.94),
	Vector2(-164.,-226.4),Vector2(-188.,-220.89),
	Vector2(-138.,10.),Vector2(-40.34,11.32),Vector2(-73.97,11.63),Vector2(-64.14,29.45),
	Vector2(44.,-30.2),Vector2(95.,-30.2),Vector2(144.,-30.2),
	Vector2(409.,8.83),Vector2(446.,8.95),Vector2(470.,-13.8),Vector2(484.,-14.32),
	Vector2(505.,9.11),Vector2(541.4,9.08),Vector2(549.,8.88),Vector2(568.2,-9.1),
	Vector2(612.,9.12),Vector2(650.,9.08),Vector2(686.,9.1),Vector2(413.,-41.),Vector2(402.,-48.6),
	# Air terminal uses absolute positions, unlike the two legacy neighbourhoods.
	Vector2(2760.8,763.),Vector2(2764.,763.),Vector2(2770.4,763.),
	Vector2(2792.8,763.),Vector2(2799.2,763.),Vector2(2802.4,763.),
	Vector2(2757.6,775.),Vector2(2760.8,775.),Vector2(2767.2,775.),
	Vector2(2789.6,775.),Vector2(2796.,775.),Vector2(2799.2,775.),
	# Harbour station. The second row of parking bays faces the old square.
	Vector2(4385.,1690.),Vector2(4391.,1690.),Vector2(4397.,1690.),
	Vector2(4385.,1638.),Vector2(4391.,1638.),Vector2(4397.,1638.)
]
const Sites=preload("res://road_sites.gd")
static func label(id):
	return CARS[id] if CARS.has(id) else Sites.Extra.SERIES[id][0]
const SKIN=preload("res://park_skin.gd")
const PREFIX="motor:park:"
const CARS={"car":"旅行车","quay_bmw":"双门轿跑","quay_renault":"三厢轿车","quay_porsche":"后置跑车"}
const ANIMATE=1
const RESTORE=2
var doors=preload("res://coach_doors.gd").new()
var road=preload("res://road_fleet.gd").new()
var garage
var listeners
var skin=SKIN.new()
var live={}
var state={}
var moving={}

func register_car(zone,node,id,height,body):
	if not CARS.has(id):return
	var xz=Vector2(node.position.x,node.position.z)+node.get_parent().get_meta("parking_offset",Vector2.ZERO)
	var slot=SITES.find(xz)
	if slot<0:return
	var entry=make_entry(zone,node,id,height,body,slot)
	node.tree_exiting.connect(retire.bind(slot,node.get_instance_id()),CONNECT_ONE_SHOT)
	if road.rows.has(slot):
		road.hide_original(entry)
		return
	live[slot]=entry
	doors.arriving(self,entry)
	if state.has(slot):moving[slot]=RESTORE

func make_entry(zone,node,id,height,body,slot):
	var source=node.find_children("*","MeshInstance3D",true,false)[0]
	var frame=Transform3D(Basis(Vector3.UP,-PI*.5 if id=="car" else 0.).scaled(Vector3.ONE*height/SKIN.PROFILE[id][0]),Vector3.ZERO)
	var entry={"slot":slot,"node":node,"zone":zone,"model":id,"body":body,"source":source,"height":height,
		"frame":frame,"rig":null,"panels":[],"bays":[],"angles":[0.,0.],"engine_end":1 if id=="quay_porsche" else 0}
	node.set_meta("street_car",slot)
	# Keep all far detail (including the original wheels) on one branch.
	# The independent collision solid never follows the render LOD.
	var core=node.get_child(0)
	var far=Node3D.new()
	far.name="Stock"
	node.add_child(far)
	core.reparent(far,false)
	entry.far=far
	entry.detail=preload("res://coach_detail.gd").new()
	entry.detail.fit(node,id,slot,[far],frame)
	return entry

func retire(slot,ticket):
	if road.native.has(slot) and road.native[slot].node.get_instance_id()==ticket:road.native.erase(slot)
	if slot in live and live[slot].node.get_instance_id()==ticket:
		live.erase(slot)
		moving.erase(slot)

func opened(car,end):
	return (state.get(car.slot,0) & (1<<end))!=0

func target(car,end):
	if car.has("layout"):return (1.18 if end==car.engine_end else 1.51) if opened(car,end) else 0.
	return SKIN.PROFILE[car.model][end+1][5] if opened(car,end) else 0.

func set_panel(car,end,value):
	var flags=state.get(car.slot,0)
	if value:flags|=1<<end
	else:flags&=~(1<<end)
	if flags:state[car.slot]=flags
	else:state.erase(car.slot)
	moving[car.slot]=ANIMATE

func sound(at,opening,pitch=1.):
	if listeners and is_instance_valid(listeners) and not listeners.g.frozen:
		listeners.noise.pulse(listeners,"release" if opening else "latch",at,pitch)

func ensure_rig(car):
	# Doors and bonnets can be restored in the same frame. Whichever
	# builds the body first must also install the saved mechanical set.
	if car.rig:return
	skin.build(car.zone,car)
	if garage:garage.yard.dress(car,garage)

func tick(dt):
	doors.tick(self,dt)
	if moving.is_empty():return
	for slot in moving.keys():
		if not live.has(slot):
			moving.erase(slot)
			continue
		var car=live[slot]
		if not car.rig:
			if not state.has(slot):
				moving.erase(slot)
				continue
			ensure_rig(car)
		var rest=true
		for end in 2:
			var goal=target(car,end)
			if car.angles[end]==goal:continue
			var speed=3.21 if end==1 and car.model=="car" else 2.58
			car.angles[end]=goal if moving[slot]==RESTORE else move_toward(car.angles[end],goal,dt*speed)
			if car.has("layout"):
				var service=end==car.engine_end
				var up=service and car.layout.category not in ["bike","boat"]
				var drop=not service and car.model in ["rail","frame","forge","tarp"]
				car.panels[end].rotation.x=car.angles[end]*(1. if up or drop else -1.)
				car.bays[end].visible=service and car.angles[end]>.09
			else:skin.pose(car,end)
			if car.angles[end]==0. and moving[slot]==ANIMATE:sound(center(car,end),false,.92 if end==1 else 1.04)
			if car.angles[end]!=goal:rest=false
		if rest:moving.erase(slot)

func matrix(car):
	return car.node.global_transform*car.frame

func center(car,end):
	if car.has("layout"):
		var at=car.layout.front if end==car.engine_end else car.layout.back
		var pin=car.panels[end].position
		var point=pin+car.panels[end].basis*(at-pin)
		# Keep the near rim usable when a tall liftgate swings out of reach.
		if point.y>2.39:point=Vector3(at.x,2.39,at.z)
		return matrix(car)*point
	var row=SKIN.PROFILE[car.model][end+1]
	var x=SKIN.sign_at(end)
	var angle=car.angles[end]
	var point=Vector3(0.,row[6],row[3]*x)
	if angle>.0:
		var pin=SKIN.hinge(car.model,end)
		point=pin+SKIN.bracket(car.model,end,angle)+Basis(Vector3.RIGHT,-x*angle)*(point-pin)
	return matrix(car)*point

func close_to(g,car,end):
	if g.motor.seat!=-1 or not is_instance_valid(car.node) or not car.node.is_visible_in_tree():return false
	var point=matrix(car).affine_inverse()*g.eye()
	var depth=point.z*SKIN.sign_at(end)
	if car.has("layout"):
		var reach=absf(car.layout.front.z if end==car.engine_end else car.layout.back.z)
		if depth<reach-.61 or absf(point.x)>1.62:return false
	elif depth<1.32 or depth>4.39 or absf(point.x)>1.64 or point.y<.05 or point.y>2.74:return false
	var tip=center(car,end)
	return g.eye().distance_squared_to(tip)<6.915 and g.cast(g.eye(),tip,[car.body]).is_empty()

func key(slot,end):
	return PREFIX+str(slot)+":"+str(end)

func afloat(token):
	if not token is String or not (token.begins_with(PREFIX) or token.begins_with(road.service.PREFIX)):return false
	var slot=int(token.get_slice(":",2))
	return live.has(slot) and live[slot].model=="tender"

func focus(g):
	var eye=g.eye()
	var best=""
	var score=.81 if g.first else .928
	for slot in live:
		var car=live[slot]
		if eye.distance_squared_to(car.node.global_position)>81.:continue
		var option=road.service.focus(g,self,car,score)
		if option:best=option[0];score=option[1]
		var local_z=(matrix(car).affine_inverse()*eye).z
		var end=0 if local_z<0. else 1
		if not close_to(g,car,end):continue
		var where=center(car,end)
		var dot=-g.cam.global_basis.z.dot(g.cam.position.direction_to(where))
		if dot>score:
			best=key(slot,end)
			score=dot
	return best

func hint(token):
	var slot=int(token.get_slice(":",2));var end=int(token.get_slice(":",3))
	if not live.has(slot) or end<0 or end>1:return ""
	var car=live[slot]
	if end==1 and garage and garage.yard.cases.bike(slot) and listeners:
		var msg=garage.yard.cases.label(listeners.g,slot)
		if msg:return msg
	var what="发动机盖" if car.engine_end==end else ("前备箱" if end==0 else "后备箱")
	return "F    "+("关闭" if opened(car,end) else "打开")+label(car.model)+" · "+what

func operate(g,token):
	var slot=int(token.get_slice(":",2));var end=int(token.get_slice(":",3))
	if not live.has(slot) or end<0 or end>1:return
	var car=live[slot]
	if not close_to(g,car,end):return
	if end==1 and garage.yard.cases.bike(slot) and garage.yard.cases.operate(g,car):return
	var opening=not opened(car,end)
	set_panel(car,end,opening)
	if opening:
		sound(center(car,end),true,1.062 if end==car.engine_end else .968)
		if end==car.engine_end:
			var block=["直列四缸","V6","V8","V12"][garage.yard.power(slot)]
			g.notify(road.service.stamp(label(car.model)+" · "+block,road.status(slot))+"    对准机舱检修")
		else:g.notify(("前备箱" if not end else "后备箱")+"  ·  靠近按 Tab 存取物品")

func record():
	var rows=[]
	for i in state:
		if state.has(i):rows.append([i,state[i]])
	return rows

static func valid(rows):
	if not rows is Array or rows.size()>Sites.capacity():return false
	var seen={}
	for row in rows:
		if not row is Array or row.size()!=2:return false
		for n in row:
			if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(n) or n!=floor(n):return false
		if not Sites.known(int(row[0])) or row[1]<1 or row[1]>3:return false
		if seen.has(int(row[0])):return false
		seen[int(row[0])]=true
	return true

func restore(data):
	doors.restore(self,data)
	state.clear()
	moving.clear()
	for row in data.get("street_cars",[]):state[int(row[0])]=int(row[1])
	for slot in live:
		if live[slot].rig or state.has(slot):moving[slot]=RESTORE
	tick(0.)
