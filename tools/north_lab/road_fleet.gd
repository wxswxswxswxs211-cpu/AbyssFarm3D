extends RefCounted
# One set of player controls, one garage wagon and multiple streamed cars.
# Share the sound player, physics controller and camera only. A car never
# borrows another car's fuel, state, damage, mileage or compartment.
const Distant=preload("res://city_traffic.gd")
const Sites=preload("res://road_sites.gd")
const Archive=preload("res://road_archive.gd")
const Shell=preload("res://street_shell.gd")
const Service=preload("res://street_service.gd")
const WATER=preload("res://motor_water.gd")
const FIELDS=["position","heading","slope","fuel","distance","lamps","parts","opened","angles",
	"inspected","driven","body","shell","lights","rack","reserve_mesh","roll","water","obstacle","passenger"]
var rows={}
var native={}
var mobile={}
var approaching=[]
var service=Service.new()

func status(slot):
	if rows.has(slot):return rows[slot]
	return Sites.fresh(slot)

func hide_original(car):
	native[car.slot]=car
	car.node.hide()
	car.body.collision_layer=0

func closed(m,slot):
	return not m.fleet.state.has(slot) and not m.fleet.doors.state.has(slot) and m.garage.yard.cases.attached(slot)

func materialise(g,m,slot,ambient=false):
	if not ambient and not rows.has(slot):rows[slot]=Sites.fresh(slot)
	if mobile.has(slot):
		if not ambient and Sites.Extra.curb(slot):Distant.release(mobile[slot].detail)
		return mobile[slot]
	var fleet=m.fleet
	if fleet.live.has(slot):hide_original(fleet.live[slot])
	var shell=preload("res://convoy_shell.gd").new() if Sites.Extra.STOPS.has(slot) else Shell.new()
	shell.build(g,m,status(slot))
	if Sites.Extra.curb(slot) and not shell.black:Distant.shade(shell)
	if ambient and Sites.Extra.curb(slot) and closed(m,slot):
		Distant.enable(shell)
	mobile[slot]=shell
	m.garage.yard.dress(shell.entry,m.garage)
	fleet.live[slot]=shell.entry
	fleet.doors.arriving(fleet,shell.entry)
	if fleet.state.has(slot):fleet.moving[slot]=fleet.RESTORE
	return shell

func unload(fleet,slot):
	var shell=mobile[slot]
	fleet.live.erase(slot)
	fleet.moving.erase(slot)
	mobile.erase(slot)
	shell.body.free()

func stream(g,m):
	var here=g.pawn.position
	approaching.clear()
	for slot in Sites.Extra.STOPS:
		if rows.has(slot):continue
		var range2=here.distance_squared_to(Sites.spawn(slot))
		if mobile.has(slot):
			if range2>520.*520.:unload(m.fleet,slot)
			elif Sites.Extra.curb(slot) and mobile[slot].detail.far and not closed(m,slot):
				Distant.release(mobile[slot].detail)
		elif range2<398.*398.:
			if not Sites.Extra.curb(slot) or range2<132.*132.:
				materialise(g,m,slot,true)
			else:approaching.append([range2,slot])
	approaching.sort_custom(func(a,b):return a[0]>b[0])
	for slot in rows:
		if m.site==slot:continue
		var d=here.distance_squared_to(Sites.origin(rows[slot]))
		if mobile.has(slot):
			if d>1030.*1030.:unload(m.fleet,slot)
		elif d<880.*880.:materialise(g,m,slot)

# On a normal approach this runs before the player reaches the first
# corner. Keep a load/teleport landing clear immediately. Never stream an
# original over a modified car or a queued car in the wrong district.
func advance(g,m):
	if approaching.is_empty():return
	var start=Time.get_ticks_usec()
	while approaching:
		var slot=approaching.pop_back()[1]
		if rows.has(slot) or mobile.has(slot):continue
		if g.pawn.position.distance_squared_to(Sites.spawn(slot))>471.*471.:continue
		materialise(g,m,slot,true)
		if Time.get_ticks_usec()-start>2375:break

func copy_to(from,to):
	for key in FIELDS:to.set(key,from.get(key))

func mount(g,m,slot,index,save=null):
	var skin=materialise(g,m,slot)
	if skin.entry.has("contact"):skin.entry.contact.hide()
	if save==null:m.fleet.doors.enter(m.fleet,slot)
	skin.interior(g.zone)
	var row=rows[slot]
	m.engine.dismount()
	m.ride.rest();m.contacts.reset()
	m.home=m.get_script().new()
	copy_to(m,m.home)
	m.home.fleet=m.fleet;m.home.base=m.base;m.home.garage=m.garage
	m.site=slot
	m.body=skin.body;m.shell=skin;m.lights=skin.lights
	m.rack="";m.reserve_mesh=null
	m.position=Sites.origin(row);m.heading=row.yaw;m.slope=Vector2(row.slope[0],row.slope[1])
	m.speed=0.;m.steer=0.;m.roll=0.;m.sound_delay=0.;m.warning=0.
	m.fuel=row.fuel;m.distance=row.metres;m.lamps=row.lights
	m.driven=row.driven;m.inspected=true
	m.parts=m.garage.yard.flags(row)
	m.opened=m.CLOSED.duplicate();m.angles=[0.,0.,0.,0.,0.,0.]
	m.water=WATER.new();m.water.restore(m,row)
	m.passenger=CapsuleShape3D.new();m.passenger.radius=.345;m.passenger.height=1.9
	m.obstacle=BoxShape3D.new();m.obstacle.size=skin.size
	if save==null:m.cabin.board(g,m,index)
	else:
		m.attach(g,index)
		m.yaw_offset=wrapf(g.yaw-m.heading,-PI,PI)
		m.engine.mounted(m,save.off)
	m.sync_body()
	skin.inside(g.first)

func park(m):
	var slot=m.site
	if slot<0:return
	rows[slot]=Archive.capture(m,rows[slot])
	m.shell.inside(false)
	if m.water.failed:m.shell.charred()
	elif m.shell.entry.has("contact"):m.shell.entry.contact.show()
	copy_to(m.home,m)
	m.home=null;m.site=-1
	m.sound_delay=0.;m.warning=0.
	m.sync_body()

func clear(fleet):
	approaching.clear()
	for slot in mobile.keys():unload(fleet,slot)
	for slot in native:
		var orig=native[slot]
		if is_instance_valid(orig.node):
			orig.node.show();orig.body.collision_layer=1
			fleet.live[slot]=orig
	native.clear()
	rows.clear()

func restore(g,m,saved):
	if not saved.has("road"):return
	var data=saved.road
	for row in data.cars:
		var slot=int(row.n)
		rows[slot]=row.duplicate(true)
		if m.fleet.live.has(slot):
			hide_original(m.fleet.live[slot])
			m.fleet.live.erase(slot)
	stream(g,m)
	m.fleet.tick(0.)
	if data.site>=0:mount(g,m,int(data.site),int(data.seat),data)
