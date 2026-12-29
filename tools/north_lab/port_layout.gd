extends RefCounted
# All anchors are measured from the main crossroads. Local -Z leads indoors.
const CLINIC=0
const SHOP=1
const POLICE=2
const FIRE=3
const FLAT=4
const HOSPITAL=5
const DISPATCH="dispatch_11"
const DOCK=Vector3(639.55,.806,-16.22)
const GARAGE_X=7.5
const GATE_LIFT=4.04
const ORIGIN=Vector3(4650.,-15.8,1500.)
const CENTER=Vector2(4650.,1500.)
const DOORS=[Vector3(66.,0.,-21.),Vector3(123.,0.,-21.),Vector3(-48.,0.,22.),Vector3(-84.,0.,22.),Vector3(51.,0.,24.5),Vector3(364.,0.,-24.)]
const NAMES=["港区诊所","港区食品店","港区警察局","港区消防站","港湾路 18 号","滨海市医院 · 急诊入口"]
const SIZES=[Vector2(18.,12.),Vector2(18.,12.),Vector2(20.,14.),Vector2(24.,18.),Vector2(17.,17.),Vector2(38.,24.)]
const STOCK=[
	["gauze_port","kit_port","meds_port"],["can_port","opener_port","pet_port"],
	["pistol_duty","mag9_duty","ammo9_duty"],["axe_fire","kit_fire","boots_fire"],
	["lighter_port","opener_res","can_res","meds_res","cloth_port1","ruck_port","cloth_wash0"],
	["gauze_ward","kit_ward","meds_ward",DISPATCH]]
const MODELS=[
	["gauze0","kit","pills"],["can_b","opener","pet"],
	["pistol","mag9","ammo9"],["axe","kit","boots"],["flip","opener","can_b","pills","cloth1","ruck","cloth0"],
	["gauze0","kit","pills","kit"]]
const GEAR={"boots_fire":"feet","cloth_port1":"top","ruck_port":"pack","cloth_wash0":"top"}
const SIDE_STREETS=[-110.,165.]
const PLANTERS=[-69.37,-60.94,-36.27]
const PLANTER_Z=20.314
const STOP=Vector2(-65.,12.)
const WAREHOUSES=[Vector2(417.,-45.),Vector2(474.,-45.),Vector2(759.,43.),Vector2(821.,43.),Vector2(883.,43.)]
const DEPOT_SIZE=Vector2(46.,27.)
const AVENUE=Rect2(-222.,-19.8,1228.,39.6)

static func orient(i:int,p:Vector3)->Vector3:
	return p if i<POLICE or i==HOSPITAL else Vector3(-p.x,p.y,-p.z)

static func local_to_port(i:int,p:Vector3)->Vector3:
	return DOORS[i]+orient(i,p)

static func port_to_local(i:int,p:Vector3)->Vector3:
	return orient(i,p-DOORS[i])

static func floor_plan(i:int)->Rect2:
	var mid=local_to_port(i,Vector3(0.,0.,-SIZES[i].y*.5))
	return Rect2(CENTER+Vector2(mid.x,mid.z)-SIZES[i]*.5,SIZES[i])

static func porch(i:int)->Rect2:
	var mid=local_to_port(i,Vector3(0.,0.,.83))
	return Rect2(CENTER+Vector2(mid.x,mid.z)-Vector2(2.8,.83),Vector2(5.6,1.66))

static func indoor(p:Vector3):
	if p.y<ORIGIN.y-.15 or p.y>ORIGIN.y+3.65:return -1
	var q=Vector2(p.x,p.z)
	for i in DOORS.size():
		if floor_plan(i).has_point(q):return i
	return -1

static func clear(x:float,z:float):
	return x>4960. and x<5670. and absf(z-1500.)<85.

static func freight_level(p:Vector2,h:float):
	if p.x<4880. or p.x>5750. or absf(p.y-1500.)>182.:return h
	var blend=smoothstep(4880.,4960.,p.x)*(1.-smoothstep(5670.,5750.,p.x))
	return lerpf(h,ORIGIN.y,blend*(1.-smoothstep(88.,182.,absf(p.y-1500.))))

static func side_road(p:Vector3):
	if absf(p.z-CENTER.y)>150.:return false
	for x in SIDE_STREETS:
		if absf(p.x-CENTER.x-x)<3.4:return true
	return false
