extends RefCounted

# A source is a physical shelf, not a random award on an interaction trigger.
# Replenish depleted boxes only. Dropped leftovers, magazines and guns stay unique.
const BOILER=preload("res://boiler_room.gd")
const FAMILIES={
	"pistol":["K9 手枪",.214],"double12":["并列双管猎枪",.81],
	"mag9":["9 mm 弹匣",.127],"ammo9":["9 mm 手枪弹",.109],
	"buck12":["12 号鹿弹",.124],"slug12":["12 号独头弹",.124],"bird12":["12 号鸟弹",.124]
}
const RENEW={"ammo9":420.,"buck12":360.,"slug12":600.,"bird12":300.}
const POINTS={
	"pistol":[2,-.38],"mag9":[2,.32],"ammo9":[1,-.28],
	"mag9_far":[5,.36],"ammo9_far":[5,-.35],"double12":[6,0.],
	"buck12":[6,-.32],"slug12":[0,-.36],"bird12":[3,.36],
	"buck12_far":[8,-.31],"bird12_far":[4,.36]
}
const House=preload("res://household.gd")
var extension=[]
var nodes={}
var delay={}

func setup(g):
	for id in POINTS:
		var pair=POINTS[id]
		var door=g.street.doors[pair[0]].body.get_parent()
		var at=Vector3(1.71,.023,-2.28) if id=="double12" else Vector3(-2.36+pair[1],.825,.31)
		register(g,id,door.to_global(at))
	register(g,"slug12_works",BOILER.BENCH+Vector3(.64,.0,.21))
	register(g,"ammo9_works",BOILER.BENCH+Vector3(.23,.0,.16))
	for row in [["log_works","log0",Vector3(-87.1,.012,-197.57)],["pole_works","pole0",Vector3(-87.1,.013,-198.11)],["lighter_works","lighter",BOILER.BENCH+Vector3(-.61,0,.13)]]:
		var ref=g.WORLD[row[1]]
		g.kit.add(row[0],ref[0],ref[1],ref[3],"world",row[2])
		nodes[row[0]]=row[2]
	House.setup(self,g)

func register(g,id,at):
	var key=id.get_slice("_",0)
	var row=FAMILIES[key]
	g.kit.add(id,row[0],key,g.guns.rack.scales.get(key,row[1]),"world",at,"back2" if key=="double12" else "")
	nodes[id]=at
	if key in RENEW:delay[id]=0.

func tick(g,dt):
	if g.field_test:return
	for id in delay:
		if g.slots[id]!="used":
			delay[id]=0.
			continue
		if g.pawn.position.distance_squared_to(nodes[id])<32.*32.:continue
		var kind=g.WORLD[id][1]
		delay[id]=minf(RENEW[kind],delay[id]+dt)
		if delay[id]<RENEW[kind]:continue
		# Never refill a second source while an unclaimed box is in the same area.
		var nearby=false
		for other in delay:
			if g.slots[other]=="world" and g.WORLD[other][1]==kind and g.drops[other].position.distance_to(nodes[id])<48.:
				nearby=true
				break
		if nearby or not g.guns.replenish(id):continue
		g.slots[id]="world"
		g.drops[id].position=nodes[id]
		g.drops[id].show()
		delay[id]=0.

func save_data():
	return delay.duplicate()

func adapt(d):
	if d.version==3:return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary or not d.scene.get("fires") is Array:return false
	var items=d.items
	var drops=d.scene.drops
	var street=d.get("street",{})
	if not d.has("stockroom"):
		if street.has("boiler") or d.scene.fires.size()>11:return false
		for id in nodes:
			if items.has(id) or drops.has(id):return false
			items[id]="world"
			var p=nodes[id]
			drops[id]=[p.x,p.y,p.z]
		return true
	if not d.stockroom is Dictionary or not House.adapt(self,d):return false
	if d.stockroom.size()!=delay.size() or not d.items.has_all(nodes.keys()):return false
	for id in delay:
		var n=d.stockroom.get(id)
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0. or n>RENEW[id.get_slice("_",0)]:return false
	for id in nodes:
		if (items[id]=="world")!=drops.has(id):return false
	if street.has("doors"):
		var panel=street.get("boiler")
		if not panel is Array or panel.size()!=2 or not panel[0] is bool:return false
		if typeof(panel[1]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(panel[1]) or panel[1]<0. or panel[1]>1.541:return false
		if d.scene.fires.size()!=12:return false
	return true

func restore(_game,d):
	for id in delay:delay[id]=float(d.get("stockroom",{}).get(id,0.))
