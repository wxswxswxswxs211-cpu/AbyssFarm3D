extends RefCounted
# The works district is east of the hospital's streaming radius. Parent it to
# the long quay road, never to the city centre or its legacy door arrays.
const MAP=preload("res://port_layout.gd")
const LANE=preload("res://dock_lane.gd")
const ROOM=preload("res://dock_canteen.gd")
const RECORD=preload("res://service_records.gd")
const ENTRY=Vector3(894.,0.,-23.)
const DOOR=MAP.ORIGIN+ENTRY
const CENTER=MAP.CENTER+Vector2(ENTRY.x,ENTRY.z)
const FLOOR=Rect2(CENTER-Vector2(9.,12.),Vector2(18.,12.))
const AWNING=Rect2(CENTER-Vector2(2.8,0.),Vector2(5.6,1.66))
const OPEN=1.54
const STOCK=["can_dock","opener_dock","pet_dock","lighter_dock"]
const MODELS=["can_b","opener","pet","flip"]
const TASKS=["进入船厂食堂","拿到开罐器","打开并吃掉罐头","喝水并留下瓶子","带上打火机","在食堂长椅休息","到南岸船厂码头"]

var root:Node3D
var leaf:StaticBody3D
var angle=0.
var opened=false
var visited=false
var rested=false
var arrived=false

func setup(g):
	for i in STOCK.size():
		var source=g.WORLD[MODELS[i]]
		g.kit.add(STOCK[i],source[0],source[1],source[3],"world",DOOR+ROOM.SUPPLIES[i])
	g.opened.can_dock=false
	g.loads.pet_dock=true

func stream(g,road,p:Vector2):
	var distance=p.distance_squared_to(CENTER)
	if root and (not road or distance>875.*875.):
		root.free();root=null;leaf=null
	if root or not road or distance>745.*745.:return
	root=Node3D.new()
	root.name="SouthYard"
	road.add_child(root)
	LANE.build(g,root)
	var unit=Node3D.new()
	root.add_child(unit)
	unit.position=ENTRY
	leaf=ROOM.construct(g,unit)
	leaf.rotation.y=angle
	g.region.port.flush_bodies(root)

func inside(at:Vector3):
	return absf(at.y-DOOR.y-1.72)<1.88 and FLOOR.has_point(Vector2(at.x,at.z))

func focused(g):
	if not leaf:return false
	var target=leaf.to_global(Vector3(1.04,1.16,0.))
	return g.eye().distance_squared_to(target)<5.76 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))>.58 and g.cast(g.eye(),target,[leaf]).is_empty()

func tick(g,dt):
	if not leaf:return
	angle=g.region.port.swing(g,leaf,angle,OPEN if opened else 0.,dt)
	if not g.dock_test:return
	if inside(g.pawn.position):
		visited=true
		if g.rest_seat.sitting and g.rest_seat.elapsed>=1.:rested=true
	elif not arrived and absf(g.pawn.position.z-MAP.ORIGIN.z)<24. and absf(g.pawn.position.x-5770.)<50. and goals(g).slice(0,6).count(true)==6:
		arrived=true
		g.notify("补给齐全，已到南岸船厂。",5.)

func goals(g):
	return [visited,g.owns("opener_dock"),g.slots.can_dock=="used",g.owns("pet_dock") and not g.loads.pet_dock,g.owns("lighter_dock"),rested,arrived]

func guide(g):
	var done=goals(g)
	if not visited:return "沿北侧路肩向东走约 270 米。\n过四座油罐，找左手边的食堂。"
	if not done[1] or not done[2]:return "入口左侧有开罐器和罐头。\n拿齐后双击开盖，再双击食用。"
	if not done[3]:return "入口右侧有一瓶水。\n喝完带上空瓶。"
	if not done[4]:return "顺着中间的过道走到底，\n找一只金属打火机。"
	if not rested:return "到食堂后方左侧的长椅前，\n按 F 坐下歇一秒，再按 F 起身。"
	if not arrived:return "出门左转沿主路继续向东。\n穿过蓝色门架，前方就是码头。"
	return "已到码头。沿路向西可以回到\n11 号加油站和滨海市医院。"

# The road, tank farm and station already existed in P3W. Only evacuate
# the newly occupied footprints. This also works for saves in distant cells.
func occupied(at:Vector3,pad:float):
	var p=Vector2(at.x,at.z)
	if absf(p.x-CENTER.x)>110. or absf(p.y-MAP.CENTER.y)>90.:return false
	if FLOOR.grow(pad).has_point(p):return true
	for r in LANE.footprints():
		if r.grow(pad).has_point(p-MAP.CENTER):return true
	return false

func shoulder(at:Vector3):
	return Vector3(at.x,DOOR.y+.008,MAP.CENTER.y+(-12. if at.z<MAP.CENTER.y else 12.))

func adapt(d):
	if d.version==3:
		if d.has("dock"):return false
		d.opened.can_dock=false;d.loads.pet_dock=true
		return true
	var drops=d.scene.drops
	if d.has("dock"):
		var r=d.dock
		if not r is Array or r.size()!=2 or not r[0] is bool:return false
		if typeof(r[1]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(r[1]) or r[1]<0. or r[1]>OPEN+.0001:return false
		if not d.opened.get("can_dock") is bool or not d.loads.get("pet_dock") is bool:return false
		for id in STOCK:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not RECORD.finite_vector(drops[id]):return false
		return true
	if d.opened.has("can_dock") or d.loads.has("pet_dock"):return false
	for id in STOCK:
		if d.items.has(id) or drops.has(id):return false
	for i in STOCK.size():
		var point=DOOR+ROOM.SUPPLIES[i]
		d.items[STOCK[i]]="world"
		drops[STOCK[i]]=[point.x,point.y,point.z]
	d.opened.can_dock=false;d.loads.pet_dock=true
	if d.has("motor"):
		var m=d.motor
		var at=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
		if occupied(at,3.):
			var safe=shoulder(at)
			if m.seat>=0:
				var old=Basis.from_euler(Vector3(m.slope[0],m.yaw,m.slope[1]))
				var offset=old.inverse()*(Vector3(d.p[0],d.p[1],d.p[2])-at)
				var rider=safe+Basis(Vector3.UP,m.yaw)*offset
				d.p=[rider.x,rider.y,rider.z]
			m.xyz=[safe.x,safe.y,safe.z];m.slope=[0.,0.]
			m.metres=maxf(m.metres,safe.distance_to(Vector3(5284.,-15.792,1479.)))
	return true

func restore(g,d):
	var r=d.get("dock",[false,0.])
	opened=r[0];angle=r[1]
	if leaf:
		leaf.rotation.y=angle;leaf.force_update_transform()
	if d.has("dock"):return
	if g.motor.seat<0 and occupied(g.pawn.position,.44):
		var safe=shoulder(g.pawn.position)
		if safe.distance_to(g.motor.position)<3.7:safe.x+=4.2
		g.pawn.position=safe;g.kit.previous=safe
	for id in g.drops:
		if g.slots[id]!="world":continue
		var at=g.drops[id].position
		if at.is_equal_approx(g.WORLD[id][2]) or not occupied(at,.2):continue
		var pt=shoulder(at)+Vector3.UP*.028
		if pt.distance_to(g.motor.position)<3.7:pt.x-=4.2
		g.drops[id].position=pt
		if id in g.street.dropped:g.street.dropped[id]=[pt.x,pt.y,pt.z]
