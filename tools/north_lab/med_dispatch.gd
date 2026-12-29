extends RefCounted
# One sealed delivery, not a second consumable medkit. Item ownership is
# authoritative across the ground, backpack, luggage bay and receiving desk.
const P=preload("res://port_layout.gd")
const BLOCKS=preload("res://port_blocks.gd")
const ID=P.DISPATCH
const HOLD=Vector3(-.156,.548,1.772)
const TASKS=["从 11 号站取医疗箱","把箱子带进急诊","在接收台交付","找到白绷带","找到急救包","找到药瓶","关好急诊门"]
const Props=preload("res://coast_props.gd")
var cargo:Node3D
var received:Node3D
var destination:Vector3

func platform(g,station):
	var p=Props.new()
	station.add_child(p);p.setup(g.zone)
	p.position=P.DOCK-Vector3(620.,.806,-28.)
	var zinc=g.zone.surf("b9b7a1","steel")
	var paint=g.zone.surf("436e62","steel")
	var gunmetal=g.zone.surf("313933","steel")
	var worn=g.zone.surf("966e47","wood")
	p.block(Vector3(0,.4,0),Vector3(1.27,.8,.86),"wood")
	p.box(Vector3(0,.394,0),Vector3(1.224,.714,.812),worn)
	for y in [.062,.752]:
		p.box(Vector3(0,y,0),Vector3(1.27,.099,.86),gunmetal)
	for x in [-.54,.54]:
		p.box(Vector3(x,.407,0),Vector3(.085,.708,.852),paint)
		p.box(Vector3(x,1.218,-.39),Vector3(.07,1.045,.064),gunmetal)
	p.box(Vector3(0,1.524,-.385),Vector3(1.33,.389,.058),zinc)
	p.box(Vector3(0,1.524,-.352),Vector3(1.27,.339,.012),paint)
	p.sign_text("03   /   ПРИЁМ",Vector3(0,1.523,-.334),.13)
	p.box(Vector3(0,.413,.416),Vector3(.571,.378,.015),zinc)
	for size in [Vector3(.227,.074,.022),Vector3(.074,.232,.022)]:
		p.box(Vector3(0,.413,.42),size,paint)
	p.finish()

func parcel(g,parent,point,full):
	var p=g.zone.make_asset(ID)
	parent.add_child(p)
	p.position=point
	p.set_meta("placement_bounds",g.zone.bounds(p))
	if not full:p.scale=Vector3.ONE*.64
	return p

func attach(g,parent,desk):
	destination=parent.to_global(desk)
	received=parcel(g,parent,desk,true)
	received.visible=g.slots[ID]=="used"

func show_cargo(g):
	if is_instance_valid(cargo):cargo.free()
	cargo=null
	var wagon=g.motor.estate()
	if wagon.body and g.slots[ID]=="cargo":cargo=parcel(g,wagon.body,HOLD,true)

func refresh(g):
	show_cargo(g)
	if is_instance_valid(received):received.visible=g.slots[ID]=="used"
	g.drops[ID].visible=g.slots[ID]=="world"

func location(g):
	return g.slots[ID] if not g.owns(ID) else "carried"

func accessible(g):
	return g.owns(ID) or g.slots[ID]=="cargo"

func move_case(g):
	if g.motor.angles[1]<g.motor.HATCH-.1 or not accessible(g):return
	if g.slots[ID]=="cargo":
		var key=g.bag_slot()
		if not key:g.notify("需要腾出一格来取医疗箱");return
		g.slots[ID]=key
		g.notify("已取回医疗箱，送往急诊接收台")
	else:
		if g.active==ID:g.active=""
		for i in 5:
			if g.quick[i]==ID:g.quick[i]=""
		g.slots[ID]="cargo"
		g.notify("医疗箱已固定    沿港湾路向西至医院")
	refresh(g);g.burden.update(g);g.refresh()

func target(g):
	if not g.owns(ID) or not is_instance_valid(received) or P.indoor(g.pawn.position)!=P.HOSPITAL:return false
	var at=destination+Vector3.UP*.12
	return g.eye().distance_to(at)<2.19 and -g.cam.global_basis.z.dot(g.cam.position.direction_to(at))>.84 and g.cast(g.eye(),at).is_empty()

func deliver(g):
	if not target(g):return
	g.consume(ID);refresh(g)
	g.notify("医疗箱已签收    在急诊室补充药品",3.4)

func goals(g):
	var done=g.slots[ID]=="used"
	var inside=P.indoor(g.pawn.position)==P.HOSPITAL
	var flags=[accessible(g) or done,done or (inside and g.owns(ID)),done]
	for i in 3:flags.append(g.slots[P.STOCK[P.HOSPITAL][i]]!="world")
	flags.append(done and not g.region.port.opened[P.HOSPITAL] and g.region.port.angles[P.HOSPITAL]<.02)
	return flags

func guide(g):
	var loc=location(g)
	if loc=="world":
		if g.drops[ID].position.distance_to(P.ORIGIN+P.DOCK)>.1:
			var gap=g.drops[ID].position-g.pawn.position
			var delta=Vector2(gap.x,gap.z)
			if delta.length()<3.:
				if absf(gap.y)>1.9:return "医疗箱在"+("上方" if gap.y>0 else "下方")+"，请检查楼层。"
				return "医疗箱就在附近。\n对准白箱，按 F 捡起。"
			var sheet=preload("res://coast_chart.gd")
			return "医疗箱落在地上。\n%s    约 %d 米"%[sheet.bearing(delta),roundi(delta.length())]
		return "向东沿公路到 11 号站，或按 F4。\n维修台旁有白色医疗箱。"
	var site=g.motor.storage.owner_of(loc)
	if site>=0:return "医疗箱放在街车 %02d。回原车开舱，\n按 Tab 把它放回背包。"%(site+1)
	if g.motor.storage.is_bin(loc):return "医疗箱已收进车内。打开尾门或坐进车里，\n按 Tab 把它放回背包。"
	if loc=="cargo":return "医院在车站西面约 260 米。\n停车后打开尾门，瞄准左侧取箱。"
	if loc=="carried":
		if P.indoor(g.pawn.position)==P.HOSPITAL:return "对准接收台的空位按 F 交付。\n药品在中央走廊两侧。"
		return "沿公路向西到医院。可以步行，\n也可将箱子固定在旅行车后备箱。"
	return "医疗箱已签收。取完补给后关门，\n室内会比开着门时更保暖。"

func valid(d):
	var slot=d.items.get(ID)
	if not slot is String or not d.get("quick") is Array:return false
	var place=slot if slot in ["world","cargo","used"] or preload("res://car_storage.gd").is_bin(slot) else "carried"
	if place!=d.port.get("dispatch") or (place=="cargo" and not d.has("motor")):return false
	if place!="carried" and (d.get("active")==ID or ID in d.quick):return false
	return true

func new_footprint(at):
	var p=Vector2(at.x,at.z)
	var dock=Vector2(P.DOCK.x,P.DOCK.z)+P.CENTER
	return occupied_lot(p-P.CENTER) or p.distance_squared_to(dock)<2.56

func occupied_lot(p:Vector2):
	if not BLOCKS.HOSPITAL_LOTS.grow(3.).has_point(p):return false
	if P.floor_plan(P.HOSPITAL).grow(3.4).has_point(p+P.CENTER):return true
	for r in BLOCKS.footprints():
		if r.grow(3.).has_point(p):return true
	return false

func legacy_vehicle(d):
	# The old eastern lot was drivable. Keep the rider and car together
	# if a newly added wall occupies the saved wheelbase.
	if not d.has("motor"):return
	var m=d.motor
	var at=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
	var q=at-P.ORIGIN
	var safe=Vector3.ZERO
	if occupied_lot(Vector2(q.x,q.z)):
		safe=P.ORIGIN+Vector3(391.,.008,12. if q.z>0. else -11.)
	elif q.distance_to(P.DOCK)<3.4:
		safe=P.ORIGIN+Vector3(635.,.008,-18.)
	else:return
	if m.seat>=0:
		var old=Basis.from_euler(Vector3(m.slope[0],m.yaw,m.slope[1]))
		var offset=old.inverse()*(Vector3(d.p[0],d.p[1],d.p[2])-at)
		var new_pos=safe+Basis(Vector3.UP,m.yaw)*offset
		d.p=[new_pos.x,new_pos.y,new_pos.z]
	m.xyz=[safe.x,safe.y,safe.z];m.slope=[0.,0.]
