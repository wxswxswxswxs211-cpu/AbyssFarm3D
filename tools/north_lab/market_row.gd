extends RefCounted
# Local dimensions are relative to PortLayout.ORIGIN. The shop and the
# ground floor are streamed with Primorsk, while their states persist.
const M=preload("res://port_layout.gd")
const R=preload("res://service_records.gd")
const ROOMS=preload("res://market_buildings.gd")
const HOUSE=Vector3(84.,0.,-21.)
const OUTLET=Vector3(105.5,0.,-21.8)
const HOUSE_PLOT=Rect2(75.5,-38.,17.,17.)
const STORE_PLOT=Rect2(98.3,-32.3,14.4,10.5)
# Include relocated street furniture when testing a previous save. The
# original lane remains open between the buildings.
const CHANGES=[HOUSE_PLOT,STORE_PLOT,Rect2(73.45,-19.61,3.26,1.96),Rect2(85.43,-19.2,1.,1.),
	Rect2(75.99,-44.31,4.69,1.51),Rect2(87.38,-44.31,4.69,1.51),Rect2(82.51,-44.33,2.98,.66)]
const SHELTER=[HOUSE_PLOT,STORE_PLOT,Rect2(75.51,-21.,7.75,1.53),Rect2(82.38,-21.,3.24,1.56),Rect2(98.21,-21.8,14.58,1.43),Rect2(108.73,-33.55,3.19,1.25)]
const KEYS=["port:tea","port:studio","port:family","port:angler","port:loading"]
const NAMES=["海风咖啡馆","14A · 01 室","14A · 02 室","渔猎用品店","后院卸货门"]
# Relative to the street facade of each building. A door's local -Z
# always points into the room, including the doors off the shared hall.
const FACES=[Vector3(-5.55,0,0),Vector3(-1.26,0,-10.15),Vector3(1.26,0,-5.3),Vector3(-2.54,0,0),Vector3(4.82,0,-10.5)]
const YAW=[0.,PI*.5,-PI*.5,0.,PI]
const BENCH=M.ORIGIN+HOUSE+Vector3(-2.604,.505,-3.67)
const SEATS=[BENCH,M.ORIGIN+Vector3(81.,.618,-18.7),M.ORIGIN+Vector3(107.,.618,-18.7),M.ORIGIN+Vector3(84.,.581,-43.984)]
const STOCK={
	"can_b_tea":["can_b",HOUSE+Vector3(-5.942,.967,-4.792)],
	"pet_tea":["pet",HOUSE+Vector3(-4.76,.967,-4.782)],
	"opener_studio":["opener",HOUSE+Vector3(-6.341,.914,-8.536)],
	"can_a_studio":["can_a",HOUSE+Vector3(-5.608,.914,-8.506)],
	"gauze_family":["gauze0",HOUSE+Vector3(3.499,.797,-2.338)],
	"meds_family":["pills",HOUSE+Vector3(6.423,.712,-15.733)],
	"buck12_angling":["buck12",OUTLET+Vector3(-.37,1.013,-5.791)],
	"bird12_angling":["bird12",OUTLET+Vector3(.599,1.013,-5.791)],
	"mag9_angling":["mag9",OUTLET+Vector3(2.376,1.013,-5.799)],
	"ammo9_angling":["ammo9",OUTLET+Vector3(3.348,1.013,-5.799)],
	"ruck_angling":["ruck",OUTLET+Vector3(5.916,.634,-3.761)]
}
var goods={}
var doors=[]
var opened=[false,false,true,false,false]
var angles=[0.,0.,1.54,0.,0.]

func setup(g):
	for id in STOCK:
		var model=STOCK[id][0]
		var source=g.WORLD[model]
		var pt=M.ORIGIN+STOCK[id][1]
		goods[id]=pt
		g.kit.add(id,source[0],source[1],source[3],"world",pt,g.kit.home.get(model,""))
		if model=="pet":
			g.WATER.append(id)
			g.loads[id]=true
		elif id.begins_with("can_"):g.opened[id]=false

static func local(p):
	return Vector2(p.x-M.ORIGIN.x,p.z-M.ORIGIN.z)

static func room(p):
	if p.y-M.ORIGIN.y<-.16 or p.y-M.ORIGIN.y>3.656:return -1
	var q=local(p)
	if STORE_PLOT.has_point(q):return 3
	if not HOUSE_PLOT.has_point(q) or absf(q.x-HOUSE.x)<1.26:return -1
	if q.x>HOUSE.x:return 2
	return 0 if q.y>HOUSE.z-7.68 else 1

static func near_change(at,pad):
	var pt=local(at)
	for lot in CHANGES:
		if lot.grow(pad).has_point(pt):return true
	return false

# A fixed 2.7 m buffer would evict a parallel-parked wagon in the lane.
# Check both the building axes and the car axes, including rotated corners.
static func parking_blocked(at,yaw):
	var pt=local(at)
	var side=Vector2.from_angle(-yaw)
	var along=side.orthogonal()
	const EXTENTS=Vector2(.993,2.303)
	for lot in CHANGES:
		var offset=pt-lot.get_center()
		var clear=false
		for axis in [Vector2.RIGHT,Vector2.DOWN,side,along]:
			var limit=lot.size.dot(axis.abs())*.5+EXTENTS.x*absf(side.dot(axis))+EXTENTS.y*absf(along.dot(axis))
			if absf(offset.dot(axis))>limit:
				clear=true
				break
		if not clear:return true
	return false

static func roofs(bounds,p):
	var pt=p-M.CENTER
	if not HOUSE_PLOT.grow(120.).has_point(pt):return
	for r in SHELTER:bounds.append(Rect2(M.CENTER+r.position,r.size))

static func nearest_seat(feet):
	if not HOUSE_PLOT.grow(7.).expand(STORE_PLOT.end).grow(2.).has_point(local(feet)):return -1
	var limit=4.98
	var which=-1
	for i in SEATS.size():
		var distance=feet.distance_squared_to(SEATS[i])
		if distance<limit:
			which=i;limit=distance
	return which

func door_code():
	var mask=0
	for i in angles.size():
		if angles[i]>=1.12 and opened[i]:mask|=1<<i
	return mask

func insulation(at):
	var i=room(at)
	if i<0:return 1.
	var opening=angles[i]
	if i==3:opening=maxf(opening,angles[4])
	return lerpf(1.,.32,opening/1.54)

func attach(g,node):
	doors=ROOMS.new().build_row(g.zone,node,self)
	for i in doors.size():
		doors[i].rotation.y=angles[i]
		doors[i].force_update_transform()

func focused(g):
	if doors.is_empty() or not near_change(g.pawn.position,3.2):return ""
	var a=g.eye()
	var hit=g.cast(a,a-g.cam.global_basis.z*2.45)
	if not hit:return ""
	var idx=doors.find(hit.collider)
	return KEYS[idx] if idx>=0 else ""

func hint(key):
	var i=KEYS.find(key)
	return "F    "+("关门" if opened[i] else "开门")+"    "+NAMES[i]

func operate(g,key):
	var i=KEYS.find(key)
	opened[i]=not opened[i]
	g.encounter.service_noise(doors[i].global_position,6.)

func tick(g,dt):
	for i in doors.size():
		angles[i]=g.region.port.swing(g,doors[i],angles[i],1.54 if opened[i] else 0.,dt)

func record():
	return [opened.duplicate(),angles.duplicate()]

func adapt(d):
	var old=not d.has("market")
	if d.version==3 and not old:return false
	var drops=d.scene.drops if d.version!=3 else {}
	if not old:
		var state=d.market
		if not state is Array or state.size()!=2 or not d.has("forecourts"):return false
		for arr in state:
			if not arr is Array or arr.size()!=KEYS.size():return false
		for i in KEYS.size():
			var a=state[1][i]
			if not state[0][i] is bool or typeof(a) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(a) or a<0. or a>1.54001:return false
	for id in STOCK:
		if old:
			if d.version!=3 and (d.items.has(id) or drops.has(id) or d.opened.has(id) or d.loads.has(id)):return false
		else:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not R.finite_vector(drops[id]):return false
			if id.begins_with("can_") and not d.opened.get(id) is bool:return false
			if id.begins_with("pet_") and not d.loads.get(id) is bool:return false
	if old:
		for id in STOCK:
			var pt=goods[id]
			if d.version!=3:
				d.items[id]="world";drops[id]=[pt.x,pt.y,pt.z]
			if id.begins_with("can_"):d.opened[id]=false
			if id.begins_with("pet_"):d.loads[id]=true
		if d.version!=3 and d.has("motor"):
			var at=Vector3(d.motor.xyz[0],d.motor.xyz[1],d.motor.xyz[2])
			if parking_blocked(at,d.motor.yaw):preload("res://quay_lane.gd").move_wagon(d)
		if d.version!=3:d.market=[[false,false,true,false,false],[0.,0.,1.54,0.,0.]]
	return true

func restore(d):
	var data=d.get("market",[[false,false,true,false,false],[0.,0.,1.54,0.,0.]])
	opened=data[0].duplicate()
	angles=data[1].duplicate()
	for i in doors.size():
		doors[i].rotation.y=angles[i]
		doors[i].force_update_transform()
