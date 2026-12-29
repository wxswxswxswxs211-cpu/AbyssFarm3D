extends RefCounted

# Additional short patrols in the dense blocks, expressed in port metres.
# First and second endpoints are in the same room or on the same pavement.
# Save IDs never depend on the order in which buildings are visited.
const West=preload("res://west_beats.gd")
const Pedestrian=preload("res://avenue_patrol.gd")
const Dealer=preload("res://showroom_patrol.gd")
const SHOWROOM=["watch_sedan","watch_sales","watch_bike","watch_show"]
const MAX_WEST=26
const MAP=preload("res://port_layout.gd")
const CITY={
	"anvil_outlet":[2,Vector2(22.2,8.12),Vector2(33.,8.12)],
	"anvil_apron":[2,Vector2(395.,-8.15),Vector2(406.,-8.15)],
	"bridge_mall":[5,Vector2(4.7,8.19),Vector2(15.3,8.19)],
	"bridge_arcade":[5,Vector2(-106.8,-8.41),Vector2(-118.8,-8.41)],
	"bridge_transit":[5,Vector2(328.1,-9.6),Vector2(339.2,-9.6)],
	# The bandstand, the theatre tram stop and the old coach route.
	"mirth_bandstand":[0,Vector2(-67.4,8.5),Vector2(-56.8,8.5)],
	"mirth_balcony":[1,Vector2(73.,8.13),Vector2(83.,8.13)],
	"mirth_transfer":[1,Vector2(352.8,7.78),Vector2(342.5,7.78)],
	# Police and fire station
	"watch_records":[3,Vector2(-52.82,32.54),Vector2(-50.76,32.54)],
	"watch_bay":[0,Vector2(-84.,24.8),Vector2(-84.,29.33)],
	"watch_unit":[0,Vector2(-55.82,14.15),Vector2(-52.06,14.15)],
	"watch_island":[4,Vector2(-42.,7.2),Vector2(-46.95,7.2)],
	"watch_parade":[1,Vector2(-77.,-9.1),Vector2(-57.,-9.1)],
	"watch_ladder":[3,Vector2(-91.,13.8),Vector2(-85.72,13.8)],
	# Apartments, cafe and shops
	"watch_tea":[3,Vector2(78.61,-24.73),Vector2(78.61,-22.77)],
	"watch_family":[4,Vector2(86.956,-35.254),Vector2(86.956,-31.76)],
	"watch_outlet":[0,Vector2(102.85,-25.73),Vector2(102.85,-23.69)],
	"watch_yard":[0,Vector2(94.1,-40.52),Vector2(83.99,-40.52)],
	"watch_queue":[0,Vector2(68.85,-16.42),Vector2(63.78,-16.42)],
	"watch_curbs":[3,Vector2(62.7,-8.),Vector2(74.88,-8.)],
	"watch_median":[4,Vector2(95.07,-12.6),Vector2(88.34,-12.6)],
	"watch_meter":[1,Vector2(123.44,8.13),Vector2(107.44,8.13)],
	"watch_trolley":[0,Vector2(136.46,-15.13),Vector2(129.2,-15.13)],
	"watch_stairs":[3,Vector2(44.38,15.93),Vector2(49.41,15.93)],
	# Emergency, intake, gurney aisle, road to the workshop
	"watch_beds":[4,Vector2(351.96,-41.21),Vector2(358.24,-41.21)],
	"watch_pharmacy":[3,Vector2(369.76,-34.97),Vector2(371.43,-34.97)],
	"watch_surgery":[2,Vector2(364.,-45.9),Vector2(364.,-37.47)],
	"watch_taxi":[0,Vector2(361.36,-16.31),Vector2(366.72,-16.31)],
	"watch_shoulder":[0,Vector2(370.25,-8.36),Vector2(361.89,-8.36)],
	"watch_bus":[3,Vector2(344.53,-10.92),Vector2(352.1,-10.92)],
	"watch_cross":[5,Vector2(387.4,7.5),Vector2(372.5,7.5)]
}
const DEPOT={
	"anvil_works":[2,Vector2(423.72,-24.2),Vector2(430.75,-24.2)],
	"mirth_assembly":[0,Vector2(444.,-59.6),Vector2(444.,-49.6)],
	"watch_lift":[4,Vector2(407.6,-51.704),Vector2(416.33,-51.704)],
	"watch_racks":[3,Vector2(433.5,-49.32),Vector2(433.5,-42.16)],
	"watch_meadow":[0,Vector2(416.26,-24.2),Vector2(422.31,-24.2)],
	"watch_chain":[0,Vector2(444.,-45.24),Vector2(444.,-35.07)],
	"watch_sedan":[0,Vector2(984.5,-12.),Vector2(990.5,-12.)],
	"watch_sales":[2,Vector2(1007.5,-12.),Vector2(1001.5,-12.)],
	"watch_bike":[3,Vector2(984.5,12.),Vector2(990.5,12.)],
	"watch_show":[1,Vector2(1007.5,12.),Vector2(1001.5,12.)]
}
const ADD_RANGE=109.
const SLEEP_RANGE=148.
const MAX_ACTIVE=18
const ROOM_BUFFER=5.8
const TURN_BUFFER=15.
const MARGIN=76.
var last=Vector3.INF
var sweep=0
var waiting=[]
var live={}
var start=false

static func kind(id):
	if id in CITY:return CITY[id][0]
	if id is String and id.begins_with(West.PREFIX):return West.build().get(id,[-1])[0]
	if id in DEPOT:return DEPOT[id][0]
	return -1

static func point(row,n):
	if row[n] is Vector3:return row[n]
	return MAP.ORIGIN+Vector3(row[n].x,.028,row[n].y)

func reset():
	last=Vector3.INF
	sweep=0
	start=false
	waiting.clear()
	live.clear()

func begin(g):
	var p=g.pawn.position
	# During a cold load the new view has not yet been presented. A walk or
	# drive across a threshold is continuous and must respect that view.
	start=not last.is_finite() or p.distance_squared_to(last)>90.*90.
	last=p

func sighted(g,at):
	if start:return false
	var cam=g.cam
	if cam.position.distance_squared_to(at)>MARGIN*MARGIN:return false
	for y in [.43,1.39]:
		var p=at+Vector3.UP*y
		var ignore=[g.motor.body] if g.motor.seat>=0 and g.motor.body else []
		if cam.is_position_in_frustum(p) and g.cast(cam.position,p,ignore).is_empty():return true
	return false

func clear_of_car(g,at):
	if g.motor.position.distance_squared_to(at)>20.:return true
	var local=g.motor.matrix().affine_inverse()*at
	return absf(local.x)>1.44 or absf(local.z)>2.94 or absf(local.y)>2.5

func guarded(g,at):
	return not clear_of_car(g,at) or sighted(g,at)

func possible(e,at):
	# Do not fill a watched pavement at the player's back on a quick turn.
	var buffer=ROOM_BUFFER if start else TURN_BUFFER
	if at.distance_squared_to(last)<buffer*buffer:return false
	if guarded(e.g,at):return false
	for z in e.mob:
		if z.hp>0 and z.position.distance_squared_to(at)<1.62*1.62:return false
	return true

func loaded(g,id):
	if id in SHOWROOM:return is_instance_valid(g.motor.dealer.root)
	if id.begins_with(West.PREFIX):return is_instance_valid(g.region.west.root)
	return is_instance_valid(g.region.port.road if id in DEPOT else g.region.port.root)

func sector(id):
	if id.begins_with(West.PREFIX):return true
	var p=last-MAP.ORIGIN
	if id in DEPOT:return true
	if CITY[id][1].x>300.:return p.distance_squared_to(MAP.DOORS[MAP.HOSPITAL])<=105.*105.
	return p.distance_squared_to(Vector3.RIGHT*22.)<=220.*220.

func gather(e):
	waiting.clear()
	var rosters=[CITY,DEPOT]
	if e.g.region.west.root:rosters.append(West.build())
	for roster in rosters:
		for id in roster:
			if id in e.outposts or not loaded(e.g,id) or not sector(id):continue
			if e.saved.get("roam",{}).get(id,[1])[0]==0:continue
			var row=roster[id]
			var d=last.distance_squared_to(point(row,1))
			if d>ADD_RANGE*ADD_RANGE:continue
			waiting.append([d,id,row])
	waiting.sort_custom(func(a,b):return a[0]>b[0])

func join(e,id,row):
	var a=point(row,1)
	var b=point(row,2)
	var flip=not possible(e,a)
	if flip and not possible(e,b):return false
	var pos=b if flip else a
	var actor=Pedestrian if id.begins_with(West.PREFIX) else e.QUAY if id in DEPOT else e.PORT
	var z=e.spawn(row[0],pos,Dealer if id in SHOWROOM else actor)
	z.station=id
	if id in DEPOT and id not in SHOWROOM:z.site=e.g.region.port.shutters
	z.limits=[a,b]
	z.corner=0 if flip else 1
	var direction=z.limits[z.corner]-pos
	z.rotation.y=atan2(-direction.x,-direction.z)
	z.pause=.2+fposmod(absf(pos.x*1.854+pos.z*.45),2.1)
	e.outposts[id]=z
	live[id]=true
	e.register(z,id)
	if id in e.saved.get("roam",{}):e.restore_row(z,e.saved.roam[id])
	return true

func step(e):
	if not start and sweep>0 and waiting.is_empty():
		sweep-=1
		return
	if start or sweep<=0:
		for id in live.keys():
			var z=e.outposts[id]
			if loaded(e.g,id) and ((sector(id) and z.home.distance_squared_to(last)<SLEEP_RANGE*SLEEP_RANGE) or e.retain(z)):continue
			e.archive(id)
			live.erase(id)
		sweep=13
		gather(e)
	# A drive gives at least 33 m between activation and the sight guard.
	# Spread the rig builds over frames. A load fills the block at once.
	var cap=MAX_WEST if e.g.region.west.root else MAX_ACTIVE
	while waiting and live.size()<cap:
		var next=waiting.pop_back()
		if next[1] in e.outposts or not loaded(e.g,next[1]):continue
		if join(e,next[1],next[2]) and not start:break
	if live.size()>=cap:waiting.clear()
