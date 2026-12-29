extends RefCounted
# Absolute coordinates in metres. The town streams separately from the eight
# roadside pumps and from the original twelve hearths in the starter district.
const LANE=preload("res://cedar_lane.gd")
const CLINIC=preload("res://cedar_clinic.gd")
const PROPS=preload("res://coast_props.gd")
const CENTER=Vector2(4180.,-2260.)
const BASE=Vector3(4180.,26.,-2260.)
const DOOR=BASE+Vector3(-46.,0.,-22.)
const FLOOR=Rect2(4125.,-2294.,18.,12.)
const PORCH=Rect2(4131.2,-2282.,5.6,1.66)
const HEARTH=DOOR+Vector3(5.,.014,-6.)
const PUMP=Vector3(3640.,26.,-2288.)
const BENCH=PUMP+Vector3(19.,0.,11.)
const OPEN=1.54
const STOCK={
	"log_cedar":["log0",BENCH+Vector3(-.86,.823,.045)],
	"pole_cedar":["pole0",BENCH+Vector3(.05,.823,.035)],
	"lighter_cedar":["flip",BENCH+Vector3(.918,.832,.217)],
	"gauze_cedar":["gauze0",DOOR+Vector3(-3.,.975,-4.85)],
	"kit_cedar":["kit",DOOR+Vector3(-3.,.975,-7.85)],
	"meds_cedar":["pills",DOOR+Vector3(0.,.975,-10.85)]
}
const TASKS=["带走站里的木材","拿长枝并折成短枝","找到翻盖打火机","进入雪松镇诊所","点燃诊所火炉","取走急救包","关门烤火回温"]
var root:Node3D
var builder
var home=preload("res://cedar_flat.gd").new()
var leaf:StaticBody3D
var opened=false
var angle=0.
var stove={"f":0.,"kind":false,"loaded":false,"on":false}
var heat=0.
var visited=false
var recovered=false

func setup(g):
	home.setup(g)
	for id in STOCK:
		var base=g.WORLD[STOCK[id][0]]
		g.kit.add(id,base[0],base[1],base[3],"world",STOCK[id][1])

func inside(at:Vector3)->bool:
	return absf(at.y-DOOR.y-1.68)<1.88 and FLOOR.has_point(Vector2(at.x,at.z))

func roofs(bounds,p):
	if not root:return
	if p.distance_squared_to(home.FLOOR.get_center())<92.*92.:
		bounds.append(home.FLOOR);bounds.append(home.CANOPY)
	if p.distance_squared_to(FLOOR.get_center())<92.*92.:
		bounds.append(FLOOR);bounds.append(PORCH)
	var r=Rect2(CENTER+LANE.BUS.position,LANE.BUS.size)
	if p.distance_squared_to(r.get_center())<92.*92.:bounds.append(r)

func stream(g,p):
	var distance=p.distance_to(CENTER)
	if not root and distance<880.:
		root=Node3D.new()
		root.name="CedarJunction";g.zone.add_child(root);root.position=BASE
		builder=LANE.begin(g,root)
	elif root and distance>1010.:
		# Only the fire's physical bindings belong to the unloaded sector.
		for key in ["light","logs","flame","p"]:stove.erase(key)
		home.detach()
		root.free();root=null;leaf=null;builder=null
	# A save / survey jump into town must have collisions before the next step.
	if distance<360.:
		while not home.leaf:warm_step(g)

func warm_step(g):
	if leaf:
		home.build(g,root)
		return
	if builder:
		if builder.step(g):builder=null
		return
	var unit=Node3D.new()
	root.add_child(unit);unit.position=DOOR-BASE
	leaf=CLINIC.construct(g,unit);leaf.rotation.y=angle
	var physical=g.life.furnace(HEARTH,-PI*.5,unit)
	stove.merge(physical,false)
	g.life.sync_stove(stove)
	g.region.port.flush_bodies(root)

func woodpile(g,parent):
	var p=PROPS.new()
	parent.add_child(p);p.setup(g.zone);p.position=BENCH-PUMP
	var wood=g.zone.surf("a38a68","wood")
	var iron=g.zone.surf("44483e","steel")
	var paint=g.zone.surf("834835","steel")
	var white=g.zone.surf("ded6bc","plaster")
	p.block(Vector3(0,.406,0),Vector3(2.866,.812,1.017),"wood")
	for x in [-1.302,1.302]:
		for z in [-.4,.4]:p.box(Vector3(x,.419,z),Vector3(.119,.819,.119),iron)
		p.box(Vector3(x,1.22,-.44),Vector3(.085,2.44,.089),iron)
		p.strut(Vector3(x,1.72,-.44),Vector3(x,2.37,.42),.07,iron)
	p.box(Vector3(0,2.424,0),Vector3(2.98,.13,1.37),paint,"metal")
	p.box(Vector3(0,2.502,0),Vector3(2.984,.042,1.376),white)
	for i in 5:p.box(Vector3(0,.761,-.41+.205*i),Vector3(2.882,.109,.2),wood)
	# A chipped enamel tray keeps the small lighter visible on dark boards.
	p.box(Vector3(.916,.82,.188),Vector3(.45,.016,.316),white)
	for dx in [-.216,.216]:p.box(Vector3(.916+dx,.843,.188),Vector3(.014,.042,.316),paint)
	for dz in [-.151,.151]:p.box(Vector3(.916,.843,.188+dz),Vector3(.431,.042,.014),paint)
	p.box(Vector3(0,1.963,-.41),Vector3(2.74,.484,.079),iron)
	p.sign_text("МЕДПУНКТ   500 м   →",Vector3(0,1.96,-.36),.185,"efe3bf")
	p.box(Vector3(0,.554,.432),Vector3(2.853,.227,.087),paint)
	p.sign_text("Д Р О В А",Vector3(.0,.553,.484),.135)
	p.sign_text("ОГОНЬ",Vector3(.92,.553,.484),.104,"ffdfa6")
	for i in 8:p.box(Vector3(i*.319-1.11,.254,.013),Vector3(.308,.38,.678),wood)
	p.box(Vector3(.26,2.322,.241),Vector3(.814,.075,.188),g.zone.surf("ffe7b9","",true))
	var bulb=OmniLight3D.new()
	bulb.position=Vector3(.26,2.16,.299)
	bulb.light_color=Color("ffdfac");bulb.omni_range=3.21;bulb.light_energy=2.52
	bulb.distance_fade_enabled=true;bulb.distance_fade_begin=16.;bulb.distance_fade_length=4.
	p.add_child(bulb)
	p.finish()

func focused(g):
	if not leaf:return false
	var target=leaf.to_global(Vector3(1.04,1.16,0.))
	return g.eye().distance_squared_to(target)<5.76 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))>.58 and g.cast(g.eye(),target,[leaf]).is_empty()

func toggle(g):
	if not focused(g):return
	opened=not opened
	g.encounter.service_noise(leaf.global_position,7.)

func tick(g,dt):
	if root and not home.leaf:warm_step(g)
	if not leaf:return
	home.tick(g,dt)
	angle=g.region.port.swing(g,leaf,angle,OPEN if opened else 0.,dt)
	if not g.cedar_test or not inside(g.pawn.position):return
	visited=true
	if angle<.02 and not opened and stove.on and heat>.2 and g.life.warm() and g.kit.temperature>=36.5:recovered=true

func goals(g):
	var split=g.slots.pole_cedar=="used" and (g.wild.twigs>=2 or stove.kind)
	return [g.slots.log_cedar!="world",split,g.owns("lighter_cedar"),visited,stove.on,g.slots.kit_cedar!="world",recovered]

func guide(g):
	var flags=goals(g)
	if not flags[0] or not flags[2]:return "8 号站东侧的红棚下有木材、\n长树枝和打火机。"
	if not flags[1]:return "在背包双击长树枝折成两段。\n朝东沿主路走约 500 米。"
	if not visited:return "朝东沿主路走约 500 米。\n诊所就在公路左侧，有绿色门廊。"
	if not stove.on:return "进门右侧有炉子。靠近后打开背包，\n放入短枝、木材，再点燃。"
	if not flags[5]:return "走廊左侧第二张桌上有急救包。"
	return "关好门，在炉前烤火，回温到 36.5 °C。" if not recovered else "诊所已回暖。出发前留意路上结冰。"

# The test wagon only exists at pump 8 in this no-save preview.
func preview(g):
	for id in ["log0","log1","flip"]:g.slots[id]="used"
	g.wild.twigs=0
	g.kit.temperature=35.6
	g.kit.next_weather=500.
	g.zone.shift.set_day(25);g.zone.shift.set_time(835.);g.zone.shift.set_weather(g,3,true)
	var m=g.motor
	m.parts.fill(true);m.fuel=2.;m.inspected=true
	for id in m.IDS:
		g.slots[id]="used";g.drops[id].hide()
	m.position=PUMP+Vector3(11.95,.008,10.);m.heading=PI
	m.distance=m.position.distance_to(m.base)+100.
	m.driven=true
	g.refresh()

func state():
	return {"open":opened,"angle":angle,"fire":[stove.f,stove.kind,stove.on,stove.loaded],"heat":heat}

static func bounded(v,max_value):
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(v) and v>=0 and v<=max_value

func adapt(d):
	if d.version==3:return not d.has("cedar")
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if d.has("cedar"):
		var c=d.cedar
		if not c is Dictionary or not c.get("open") is bool or not bounded(c.get("angle"),OPEN+.0001) or not bounded(c.get("heat"),1.):return false
		if not c.get("fire") is Array or c.fire.size()!=4:return false
		if preload("res://life.gd").normalize_stoves([c.fire],1)==null:return false
		for id in STOCK:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not preload("res://service_records.gd").finite_vector(drops[id]):return false
		return true
	for id in STOCK:
		if d.items.has(id) or drops.has(id):return false
	for id in STOCK:
		var p=STOCK[id][1]
		d.items[id]="world";drops[id]=[p.x,p.y,p.z]
	if d.has("motor"):
		var m=d.motor
		var previous=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
		var at=clear_position(previous,true)
		if previous!=at:
			if m.seat>=0:
				var basis=Basis.from_euler(Vector3(m.slope[0],m.yaw,m.slope[1]))
				var seat=basis.inverse()*(Vector3(d.p[0],d.p[1],d.p[2])-previous)
				var passenger=at+Basis(Vector3.UP,m.yaw)*seat
				d.p=[passenger.x,passenger.y,passenger.z]
			m.xyz=[at.x,at.y,at.z];m.slope=[0.,0.]
			m.metres=maxf(m.metres,at.distance_to(Vector3(5284.,-15.792,1479.)))
	return true

func clear_position(at:Vector3,car:bool):
	var p=Vector2(at.x,at.z)
	var xz=p-CENTER
	var pad=2.6 if car else .46
	if (at-BENCH).length_squared()<30. and absf(at.x-BENCH.x)<1.46+pad and absf(at.z-BENCH.z)<.52+pad:
		return PUMP+Vector3(18.98,.014,17. if car else 13.)
	if not Rect2(-165.,-108.,330.,216.).has_point(xz):return at
	var blocked=FLOOR.grow(pad+1.71).has_point(p)
	if not blocked:
		for r in LANE.plates()+LANE.obstacles():
			if r.grow(pad).has_point(xz):blocked=true;break
	if not blocked:return at
	return BASE+Vector3(xz.x,.036,7. if car else -8.)

func restore(g,d):
	home.restore(g,d)
	var c=d.get("cedar",{"open":false,"angle":0.,"fire":[0.,false,false,false],"heat":0.})
	angle=c.angle;opened=c.open;heat=c.heat
	stove.f=c.fire[0];stove.kind=c.fire[1];stove.on=c.fire[2];stove.loaded=c.fire[3]
	if leaf:
		leaf.rotation.y=angle;leaf.force_update_transform()
		g.life.sync_stove(stove)
	if d.has("cedar"):return
	if g.motor.seat<0:g.pawn.position=clear_position(g.pawn.position,false)
	g.kit.previous=g.pawn.position
	for id in g.drops:
		if g.slots[id]!="world" or g.drops[id].position.is_equal_approx(g.WORLD[id][2]):continue
		var pt=clear_position(g.drops[id].position,false)
		if g.drops[id].position==pt:continue
		g.drops[id].position=pt
		if g.street.dropped.has(id):g.street.dropped[id]=[pt.x,pt.y,pt.z]
