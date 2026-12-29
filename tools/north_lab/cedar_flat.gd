extends RefCounted
# Junction 06 keeps world loot and hinge state alive when the mesh is evicted.
const ROOM=preload("res://cedar_home.gd")
const CABINET=preload("res://cedar_cupboard.gd")
const DOOR=Vector3(4180.,26.,-2260.)+preload("res://cedar_lane.gd").THRESHOLD
const FLOOR=Rect2(DOOR.x-8.5,DOOR.z-17.,17.,17.)
const CANOPY=Rect2(DOOR.x-1.72,DOOR.z,3.44,1.58)
const OPEN=1.54
const STOCK=["cloth_cedar1","ruck_cedar","can_cedar","opener_cedar","boots_cedar","pet_cedar"]
const SOURCES=["cloth1","ruck","can_b","opener","boots","pet"]
const SLOTS=["top","pack","","","feet",""]
const TASKS=["进入雪松镇 06 号楼","换上衣柜里的外套","穿好床边的靴子","背上帆布背包","用开罐器开罐","吃罐头，喝瓶装水","回公交亭坐下歇脚"]
var cabinets=CABINET.new()
var leaf:StaticBody3D
var opened=false
var angle=0.
var visited=false
var rested=false
var stock={}

func setup(g):
	for i in STOCK.size():
		var id=STOCK[i]
		var source=g.WORLD[SOURCES[i]]
		var at=CABINET.stock(i) if i<4 else ROOM.BOOTS if i==4 else ROOM.BOTTLE
		stock[id]=DOOR+at
		g.kit.add(id,source[0],source[1],source[3],"world",stock[id],SLOTS[i])
	g.kit.cloths.append(STOCK[0])
	g.opened.can_cedar=false
	g.loads.pet_cedar=true

func inside(at:Vector3):
	return absf(at.y-DOOR.y-1.7)<1.86 and FLOOR.has_point(Vector2(at.x,at.z))

func build(g,root):
	var unit=Node3D.new()
	unit.name="Cedar06"
	root.add_child(unit);unit.position=DOOR-root.global_position
	leaf=ROOM.construct(g,unit)
	leaf.rotation.y=angle
	cabinets.build(g,unit)
	cabinets.refresh(g)
	g.region.port.flush_bodies(unit)

func detach():
	cabinets.leaves.clear()
	leaf=null

func focus(g):
	if not leaf or not FLOOR.grow(3.).has_point(Vector2(g.pawn.position.x,g.pawn.position.z)):return ""
	var target=leaf.to_global(Vector3(1.04,1.16,0.))
	if g.eye().distance_squared_to(target)<5.76 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))>.58 and g.cast(g.eye(),target,[leaf]).is_empty():
		return "flat06:door"
	return cabinets.target(g)

func operate(g,id):
	if focus(g)!=id:return
	if id=="flat06:door":
		opened=not opened
		g.encounter.service_noise(leaf.global_position,7.)
	else:
		var i=int(id.get_slice(":",1))
		cabinets.opened[i]=not cabinets.opened[i]
		g.encounter.service_noise(cabinets.leaves[i].global_position,4.)

func hint(id):
	if id=="flat06:door":return "F    "+("关门" if opened else "开门")+"    雪松镇 06 号楼"
	var i=int(id.get_slice(":",1))
	return "F    "+("关上" if cabinets.opened[i] else "打开")+CABINET.LABELS[i]

func tick(g,dt):
	if not leaf:return
	angle=g.region.port.swing(g,leaf,angle,OPEN if opened else 0.,dt)
	cabinets.tick(g,dt)
	if not g.home_test:return
	if inside(g.pawn.position):visited=true
	if not rested and g.rest_seat.sitting and g.rest_seat.elapsed>=1. and goals(g).slice(0,6).count(true)==6:
		var bus=g.region.cedar.BASE+g.region.cedar.LANE.SEAT
		if g.pawn.position.distance_squared_to(bus)<3.:
			rested=true;g.notify("补给齐了。沿公路向西返回诊所。",5.)

func goals(g):
	return [visited,g.slots.cloth_cedar1=="top",g.slots.boots_cedar=="feet",g.slots.ruck_cedar=="pack",g.opened.can_cedar,g.slots.can_cedar=="used" and g.owns("pet_cedar") and not g.loads.pet_cedar,rested]

func guide(g):
	var done=goals(g)
	if not visited:return "从诊所沿路向东约 120 米。\n跟着 ДОМ 06 路牌，找北侧蓝门牌。"
	if not done[1] or not done[2] or not done[3]:return "左边床脚有靴子。沿过道向里走，\n左侧衣柜两扇门里有外套和背包。"
	if not done[4]:return "过道右侧食品柜有两扇门。\n取走罐头和开罐器，双击罐头。"
	if not done[5]:return "再双击一次吃罐头。\n厨房餐桌上有一瓶水，喝完留瓶。"
	if not rested:return "出门过马路，向西走约 30 米。\n在电话亭旁的公交亭按 F 坐下。"
	return "已完成补给。按 F 起身。\n从这里向西北走可回到诊所。"

func state():
	return {"door":[opened,angle],"doors":[cabinets.opened.duplicate(),cabinets.angles.duplicate()]}

func adapt(d):
	if d.version==3:
		if d.has("home06"):return false
		d.opened.can_cedar=false;d.loads.pet_cedar=true
		return true
	if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary or not d.clothes.get("soles") is Dictionary:return false
	var cond=d.clothes
	var drops=d.scene.drops
	if d.has("home06"):
		var r=d.home06
		if not d.has("cedar") or not r is Dictionary or not r.get("door") is Array or r.door.size()!=2:return false
		var a=r.door[1]
		if not r.door[0] is bool or typeof(a) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(a) or a<0. or a>OPEN+.0001:return false
		if not cabinets.valid(r.get("doors")):return false
		if not d.opened.get("can_cedar") is bool or not d.loads.get("pet_cedar") is bool:return false
		if not cond.wet.has_all(["cloth_cedar1","boots_cedar"]) or not cond.soles.has("boots_cedar"):return false
		for id in STOCK:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not preload("res://service_records.gd").finite_vector(drops[id]):return false
		return true
	# Upgrade only complete pre-06 records. A missing hinge block on a later
	# save must never respawn equipment or refill a partly used container.
	if d.opened.has("can_cedar") or d.loads.has("pet_cedar"):return false
	if cond.wet.has("cloth_cedar1") or cond.wet.has("boots_cedar") or cond.soles.has("boots_cedar"):return false
	for id in STOCK:
		if d.items.has(id) or drops.has(id):return false
	for id in STOCK:
		var p=stock[id]
		d.items[id]="world";drops[id]=[p.x,p.y,p.z]
	cond.wet.cloth_cedar1=0.;cond.wet.boots_cedar=0.;cond.soles.boots_cedar=100.
	d.opened.can_cedar=false;d.loads.pet_cedar=true
	return true

func restore(g,d):
	var record=d.get("home06",{})
	var door=record.get("door",[false,0.])
	opened=door[0];angle=door[1]
	if leaf:
		leaf.rotation.y=angle;leaf.force_update_transform()
	cabinets.restore(g,record.get("doors"))
