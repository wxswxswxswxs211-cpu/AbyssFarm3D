extends RefCounted
# Street-level interactions on the two adjacent URBAN lots. Keep the
# geometry disposable while inventory and door states outlive streaming.
const COURT=preload("res://quay_court.gd")
const MAP=preload("res://port_layout.gd")
const RECORD=preload("res://service_records.gd")
const ENTRY=MAP.ORIGIN+Vector3(544.,0.,24.5)
const FLOOR=Rect2(MAP.CENTER+Vector2(535.5,24.5),Vector2(17.,17.))
const CANOPY=Rect2(MAP.CENTER+Vector2(542.38,22.93),Vector2(3.24,1.57))
const RECEIVING=ENTRY+Vector3(.9,0.,16.878)
const BACK_EAVE=Rect2(MAP.CENTER+Vector2(543.12,41.5),Vector2(3.56,1.404))
const BACK_STOCK={
	"cloth_stock1":["cloth1",Vector3(-2.732,.939,13.679)],
	"trousers_stock":["trousers",Vector3(-4.163,.939,13.679)],
	"boots_stock":["boots",Vector3(4.772,.977,11.712)]
}
const OPEN=1.54
const EXTENT=.72
const KEYS=["port:clothiers","port:drawer0","port:drawer1","port:flat01","port:flat02","port:receiving"]
# First two are the drawer contents. Keep numeric colour suffixes for Tailor.
const STOCK=["cloth_arcade1","cloth_arcade0","cloth_arcade2","ruck_arcade","boots_arcade",
	"cloth_west0","cloth_west2","cloth_west1","cloth_east1","cloth_east0","cloth_east2",
	"cloth_window2","cloth_window0"]
# The till faces across the shop towards +X. Its return shelf is behind
# the cashier, against the west wall. Stock anchors follow the fixture.
const TILL=Transform3D(Vector3.BACK,Vector3.UP,Vector3.LEFT,Vector3(3.62,0.,4.57))
const AT=[TILL*Vector3(-.85,.603,7.603),TILL*Vector3(.85,.603,7.603),
	Vector3(.18,.832,4.77),Vector3(3.97,.832,2.711),Vector3(5.61,.832,2.711),
	Vector3(-3.36,1.695,8.42),Vector3(-1.87,1.695,8.42),Vector3(-.32,1.695,8.42),
	Vector3(7.48,1.695,3.47),Vector3(7.48,1.695,4.95),Vector3(7.48,1.695,6.24),
	Vector3(-5.56,1.765,.65),Vector3(-3.97,1.765,.65)]
const RAIL_START=5
var rails={}
var equipment={}
var goods={}
var leaves=[]
var ajar=[false,true]
var angles=[0.,OPEN]
var rear_door:StaticBody3D
var receiving=false
var rear_angle=0.
var door:StaticBody3D
var opened=false
var angle=0.
var trays=[]
var pulled=[false,false]
var travel=[0.,0.]

func setup_stock(g):
	for i in STOCK.size():
		var id=STOCK[i]
		var source="cloth"+id.right(1) if id.begins_with("cloth_") else id.get_slice("_",0)
		register(g,id,source,ENTRY+AT[i])
	for id in BACK_STOCK:
		var back=BACK_STOCK[id]
		register(g,id,back[0],ENTRY+back[1])
	for id in COURT.STOCK:
		var item=COURT.STOCK[id]
		var at=item[1]
		register(g,id,item[0],COURT.ENTRY+Vector3(-at.x,at.y,-at.z))

func register(g,id,source,point):
	var model=g.WORLD[source]
	var slot=g.kit.home.get(source,"")
	equipment[id]=slot
	goods[id]=point
	g.kit.add(id,model[0],model[1],model[3],"world",point,slot)
	if slot in ["top","legs"]:g.kit.cloths.append(id)

func attach(g,group):
	var shop=preload("res://clothiers.gd").new()
	group.add_child(shop)
	shop.name="Clothiers"
	shop.position=ENTRY-MAP.ORIGIN
	shop.setup(g.zone)
	shop.build(self)
	leaves=COURT.construct(g,group)
	pose()
	refresh(g)

func detach():
	door=null
	rear_door=null
	trays.clear()
	rails.clear()
	leaves.clear()

static func inside(pt:Vector3):
	return absf(pt.y-ENTRY.y-1.9)<2.06 and FLOOR.has_point(Vector2(pt.x,pt.z))

func pose():
	if not door:return
	for i in leaves.size():
		leaves[i].rotation.y=angles[i]
		leaves[i].force_update_transform()
	rear_door.rotation.y=rear_angle
	rear_door.force_update_transform()
	door.rotation.y=angle
	door.force_update_transform()
	for i in 2:
		trays[i].position.z=7.27-travel[i]
		trays[i].force_update_transform()

func socket(i):
	return ENTRY+AT[i]-TILL.basis.z*travel[i]

func in_tray(g,i):
	var id=STOCK[i]
	return g.slots[id]=="world" and g.drops[id].position.distance_squared_to(socket(i))<.000004

func hidden(g,id):
	if id!=STOCK[0] and id!=STOCK[1]:return false
	var i=0 if id==STOCK[0] else 1
	return travel[i]<.54 and in_tray(g,i)

func refresh(g):
	for i in 2:
		var id=STOCK[i]
		g.drops[id].visible=g.slots[id]=="world" and not hidden(g,id)
	# A coat on a rail and its folded world prop share the same inventory
	# ID. Taking it leaves the hanger, dropping it never restocks the rail.
	for i in range(RAIL_START,STOCK.size()):
		var id=STOCK[i]
		var loose=g.slots[id]=="world"
		var hanging=loose and g.drops[id].position.distance_squared_to(ENTRY+AT[i])<.000004
		if rails.has(id):rails[id].visible=hanging
		g.drops[id].visible=loose and not hanging

func focused(g):
	if not door:return ""
	var at=g.pawn.position
	if at.distance_squared_to(ENTRY)>150. and at.distance_squared_to(COURT.ENTRY)>132. and at.distance_squared_to(RECEIVING)>13.:return ""
	var a=g.eye()
	var hit=g.cast(a,a-g.cam.global_basis.z*2.42)
	if not hit:return ""
	if hit.collider==door:return KEYS[0]
	if hit.collider==rear_door:return KEYS[5]
	var flat=leaves.find(hit.collider)
	if flat>=0:return KEYS[flat+3]
	var i=trays.find(hit.collider)
	return KEYS[i+1] if i>=0 else ""

func drawer_target(g,item):
	if item!=STOCK[0] and item!=STOCK[1]:return ""
	var i=0 if item==STOCK[0] else 1
	if not in_tray(g,i):return ""
	var key=focused(g)
	return key if key==KEYS[i+1] else ""

func hint(key):
	if key==KEYS[5]:return "F    "+("关门" if receiving else "开门")+"    55 号 · 服装店收货口"
	var i=KEYS.find(key)-1
	if i>1:return "F    "+("关门" if ajar[i-2] else "开门")+"    56 号楼 · 0"+str(i-1)+" 室"
	if i<0:return "F    "+("关门" if opened else "开门")+"    港湾服装店"
	return "F    "+("推回" if pulled[i] else "拉开")+"    柜台抽屉 "+str(i+1)

func operate(g,key):
	if key==KEYS[5]:
		receiving=not receiving
		g.encounter.service_noise(RECEIVING,8.)
		return
	var i=KEYS.find(key)-1
	if i>1:
		ajar[i-2]=not ajar[i-2]
		g.encounter.service_noise(leaves[i-2].global_position,6.)
	elif i<0:
		opened=not opened
		g.encounter.service_noise(ENTRY,7.)
	else:
		pulled[i]=not pulled[i]
		g.encounter.service_noise(trays[i].global_position,4.)

func tick(g,dt):
	if not door:return
	for j in leaves.size():
		angles[j]=g.region.port.swing(g,leaves[j],angles[j],OPEN if ajar[j] else 0.,dt)
	angle=g.region.port.swing(g,door,angle,OPEN if opened else 0.,dt)
	rear_angle=g.region.port.swing(g,rear_door,rear_angle,OPEN if receiving else 0.,dt)
	for i in 2:
		var wanted=EXTENT if pulled[i] else 0.
		if is_equal_approx(wanted,travel[i]):continue
		var step=move_toward(travel[i],wanted,dt*1.42)
		var p=trays[i].to_local(g.pawn.position)
		if step>travel[i] and absf(p.x)<1.11 and p.y> -2. and p.y<.94:
			# Sweep the full path even when a long frame spans the whole pull.
			step=minf(step,travel[i]+maxf(0.,-p.z-.43))
			if is_equal_approx(step,travel[i]):
				g.notify("后退一步，给抽屉留点位置",.38)
				continue
		var follow=in_tray(g,i)
		travel[i]=step
		trays[i].position.z=7.27-step
		trays[i].force_update_transform()
		if follow:
			g.drops[STOCK[i]].position=socket(i)
			g.drops[STOCK[i]].visible=step>=.54

func record():
	return [opened,angle,pulled.duplicate(),travel.duplicate(),ajar.duplicate(),angles.duplicate(),receiving,rear_angle]

static func bounded(v,limit):
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=0. and v<=limit+.00001

func protection():
	return lerpf(1.,.32,maxf(rear_angle,angle)/OPEN)

# A six-entry archive predates the stockroom. Add the three new items
# once, only if no duplicate, location or condition for them exists.
func restore_stock(d,ids):
	for id in ids:
		if d.items.has(id) or d.scene.drops.has(id) or d.clothes.wet.has(id) or d.clothes.soles.has(id):return false
	for id in ids:
		var at=goods[id]
		d.items[id]="world"
		d.scene.drops[id]=[at.x,at.y,at.z]
		if equipment[id] in ["top","feet","legs"]:d.clothes.wet[id]=0.
		if equipment[id]=="feet":d.clothes.soles[id]=100.
	return true

func adapt(d):
	if d.version==3:return not d.has("arcade")
	if not d.get("clothes") is Dictionary or not d.clothes.get("wet") is Dictionary or not d.clothes.get("soles") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("arcade"):
		if not restore_stock(d,goods):return false
		d.arcade=[false,0.,[false,false],[0.,0.],[false,true],[0.,OPEN],false,0.]
		return true
	var row=d.arcade
	if not row is Array or row.size() not in [6,8] or not row[0] is bool or not bounded(row[1],OPEN):return false
	for c in [2,3,4,5]:
		if not row[c] is Array or row[c].size()!=2:return false
	for i in 2:
		if not row[4][i] is bool or not bounded(row[5][i],OPEN):return false
		if not row[2][i] is bool or not bounded(row[3][i],EXTENT):return false
	if row.size()==6:
		if not restore_stock(d,BACK_STOCK):return false
		row.append_array([false,0.])
	if not row[6] is bool or not bounded(row[7],OPEN):return false
	for id in goods:
		if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
		if drops.has(id) and not RECORD.finite_vector(drops[id]):return false
	return true

func restore(g,d):
	var row=d.get("arcade",[false,0.,[false,false],[0.,0.],[false,true],[0.,OPEN]])
	opened=row[0];angle=row[1]
	receiving=row[6] if row.size()>6 else false
	rear_angle=row[7] if row.size()>6 else 0.
	ajar=row[4].duplicate();angles=row[5].duplicate()
	pulled=row[2].duplicate();travel=row[3].duplicate()
	pose()
	refresh(g)
