extends RefCounted
# Each mounting is a reference to one physical item. A detached unit goes
# back to a pocket, where it can be stored in the car, dropped or refitted.
const Art=preload("res://engine_models.gd")
const QUAY=preload("res://port_layout.gd").ORIGIN
const KEYS=["motor_block","motor_rad","motor_wheel","rim_front","rim_rear_l","rim_rear_r"]
const LABEL=["发动机","散热器","左前轮","右前轮","左后轮","右后轮"]
const EXTRAS=["long_cradle","cell_yard","bottle_coolant","plug_tray"]
const ENGINES=["motor_block","unit_six","unit_eight","unit_twelve"]
const DEFAULT_AUX=[false,false,false,false]
const AUX_AT=[Vector3(0,.376,-1.4),Vector3(.493,.626,-1.83),Vector3(-.526,.622,-1.695),Vector3(-.383,.607,-1.895)]
const WRENCHES=["lug_service","lug_11","lug_quay"]
const DATA={
	"unit_six":["V6 发动机","v6",.508,44.,Vector3(-140.673,.785,-199.69)],
	"unit_eight":["V8 发动机","v8",.536,49.,QUAY+Vector3(416.54,.785,-40.513)],
	"unit_twelve":["V12 发动机","v12",.530,57.,QUAY+Vector3(407.06,.785,-53.42)],
	"long_cradle":["V12 专用托架","carrier",.149,6.,QUAY+Vector3(408.872,.841,-53.419)],
	"cell_yard":["备用蓄电池","battery",.238,7.,Vector3(-130.206,.944,-200.111)],
	"bottle_coolant":["冷却液储罐","reservoir",.241,1.37,Vector3(-130.196,.944,-199.57)],
	"plug_tray":["火花塞盒","plugs",.06,.42,Vector3(-130.206,.944,-200.627)],
	"spare_rad":["备用散热器","motor_rad",.46,5.6,QUAY+Vector3(410.354,.841,-53.419)],
	"spare_wheel":["备用车轮","motor_wheel",.66,12.5,QUAY+Vector3(409.54,.841,-53.396)],
	"lug_11":["拆轮扳手","lug",.517,1.32,Vector3(19.359,.806,8.032)],
	"lug_quay":["拆轮扳手","lug",.517,1.32,QUAY+Vector3(408.855,.841,-53.016)]
}
const SIZE={"motor_block":39.,"motor_rad":5.6,"motor_wheel":12.5}
const STANDS=[Vector3(-140.673,.785,-199.69),Vector3(416.54,.785,-40.513),Vector3(407.06,.785,-53.42)]
const FLOOR_SPACE=[Rect2(415.93,-40.957,1.22,.888),Rect2(405.96,-54.085,2.2,1.33),Rect2(408.20,-53.988,2.68,1.136)]
const WEST_SPACE=[Rect2(-141.282,-200.135,1.218,.89),Rect2(-130.6,-201.,.79,1.78)]
# Game balance, in order I4 / V6 / V8 / V12. No vehicle simulation or
# economy calibration outside this world is implied by these values.
const TORQUE=[5.45,6.21,7.08,7.68]
const LIMIT=[17.8,19.6,20.8,22.6]
const BURN=[.00112,.00136,.00165,.00204]
const IDLE=[820.,775.,710.,685.]
const DRIVE=[1.,.944,.89,.846]
const Exchange=preload("res://bay_exchange.gd")
var yard=Exchange.new()
var places={}
var chosen=KEYS.duplicate()
var aux=DEFAULT_AUX.duplicate()
var cache={}

func setup(g,m):
	for id in DATA:
		var row=DATA[id]
		var pos=row[4]+(m.base if id=="lug_11" else Vector3.ZERO)
		g.kit.add(id,row[0],row[1],row[2],"world",pos)
		places[id]=pos
	# The three originally fitted wheels now also have detachable identities.
	for i in range(3,6):
		var id=KEYS[i]
		g.kit.add(id,"车轮 · "+LABEL[i],"motor_wheel",.66,"used")
		places[id]=Vector3.ZERO
	yard.setup(g,self)
	m.fleet.garage=self
	for key in ["motor_block","v6","v8","v12","hoses","carrier","battery","reservoir","plugs"]:
		var unit=Art.piece(g.zone,key)
		cache[key]=unit.mesh;unit.free()

const Cases=preload("res://luggage_rack.gd")
static func is_part(id):
	if Cases.known(id):return true
	id=Exchange.original(id)
	return id in KEYS or id in DATA and id not in WRENCHES

func mass(id):
	if Cases.known(id):return 3.85
	id=Exchange.original(id)
	return DATA[id][3] if id in DATA else SIZE.get(id,12.5)

func item(g,id,parent,p,h):
	if Cases.known(id):return Cases.loose(id,parent,p,parent==g.zone)
	var root=Node3D.new()
	parent.add_child(root);root.position=p
	var key=g.WORLD[id][1]
	var unit=Art.piece(g.zone,key)
	root.add_child(unit)
	var b=unit.get_aabb()
	var factor=1. if parent==g.zone else minf(1.,.292/maxf(b.size.x,maxf(b.size.y,b.size.z)))
	if id=="motor_rad":unit.rotation.y=PI*.5
	# Present the maker's marks towards the aisle. This changes only the
	# loose object; grip sockets, mounted axes and old saves stay intact.
	if parent==g.zone:
		match id:
			"cell_yard","plug_tray":unit.rotation.y=-PI*.5
			"bottle_coolant":unit.rotation.y=-1.374
			"spare_wheel":unit.rotation.y+=.214
	unit.scale=Vector3.ONE*factor
	unit.position.y=-b.position.y*factor
	if parent==g.zone:root.set_meta("pickup_height",b.size.y)
	return root

func code(m):
	if not m.parts[0]:return ""
	if m.site>=0:return ["I4","V6","V8","V12"][tune(m)]
	return ["I4","V6","V8","V12"][ENGINES.find(Exchange.original(chosen[0]))]

func tune(m):
	if m.site>=0:return yard.power(m.site)
	return ENGINES.find(Exchange.original(chosen[0])) if m.parts[0] else 0

func redraw(m):
	if not m.body or not m.shell:return
	var joint=m.shell.mounts[0]
	var engine=joint.get_child(0)
	var key=["motor_block","v6","v8","v12"][tune(m)]
	if engine.mesh!=cache[key]:engine.mesh=cache[key]
	# Hoses are present only while both ends are installed.
	var hose=m.body.get_node_or_null("EngineHoses")
	if not hose:
		hose=MeshInstance3D.new();hose.name="EngineHoses"
		hose.mesh=cache.hoses;m.body.add_child(hose)
	hose.visible=m.parts[0] and m.parts[1]
	for i in EXTRAS.size():
		var name_="Fitted_"+EXTRAS[i]
		var extra=m.body.get_node_or_null(name_)
		if not extra and aux[i]:
			extra=MeshInstance3D.new();extra.name=name_
			extra.mesh=cache[DATA[EXTRAS[i]][1]]
			m.body.add_child(extra);extra.position=AUX_AT[i]
		if extra:extra.visible=aux[i]

func wrench(g):
	return g.active in WRENCHES and g.owns(g.active)

func info(id):
	if Cases.known(id):return "摩托车通用六格尾箱。对准车尾按 F 扣上，用扳手拆下空箱。"
	id=Exchange.original(id)
	if id in WRENCHES:return "手持对准轮胎或敞开的机舱，按 F 拆件。也可用来格挡和攻击。"
	if id=="unit_twelve":return "在一号仓找专用托架。空舱先装托架，再装 V12。"
	if id=="long_cradle":return "仅供 V12 使用，先清空发动机位。"
	if id in ENGINES:return "适配标准机位。手持对准已打开的空机舱，按 F 装入。"
	if id in EXTRAS:return "备用件。手持后对准打开的机舱，按 F 放入。"
	if id in KEYS.slice(2) or id=="spare_wheel":return "对准空轮位，按 F 装上。手持拆轮扳手可以卸轮。"
	if id in ["motor_rad","spare_rad"]:return "对准敞开的机舱，按 F 安装。"
	return ""

func matches(id,i):
	id=Exchange.original(id)
	if i==0:return id in ENGINES
	if i==1:return id in ["motor_rad","spare_rad"]
	return id in ["motor_wheel","rim_front","rim_rear_l","rim_rear_r","spare_wheel"]

func pick(g,i):
	if matches(g.active,i) and g.owns(g.active):return g.active
	if g.owns(KEYS[i]):return KEYS[i]
	for id in KEYS+DATA.keys()+yard.spares.keys():
		if matches(id,i) and g.owns(id):return id
	return ""

func needed(g,m):
	for i in 2:
		if not m.parts[i] and matches(g.active,i) and g.owns(g.active):return i
	for i in 2:
		if not m.parts[i] and pick(g,i):return i
	return -1

func add_bay(g,m,targets):
	if wrench(g):
		if m.parts[0]:targets.append(["undo0",Vector3(0,.796,-1.45)])
		if m.parts[1]:targets.append(["undo1",Vector3(0,.755,-2.04)])
		for i in EXTRAS.size():
			if aux[i] and (i!=0 or not m.parts[0]):targets.append(["undo"+str(6+i),AUX_AT[i]])
	if Exchange.original(g.active) in EXTRAS and g.owns(g.active):
		targets.append(["aux",Vector3(0,.66,-1.85)])
	elif needed(g,m)>=0:targets.append(["install",Vector3(0,.66,-1.85)])

func add_wheels(g,m,targets,side,z):
	var i=(2 if z<0. else 4)+int(side>0)
	var pt=Vector3(.89*side,.344,-1.39 if z<0. else 1.39)
	if not m.parts[i]:targets.append(["wheel" if i==2 else "wheel"+str(i),pt])
	elif wrench(g):targets.append(["undo"+str(i),pt])

func choice(key,g,m):
	if key=="install":return needed(g,m)
	if key=="wheel":return 2
	if key.begins_with("wheel"):return int(key.right(1))
	if key.begins_with("undo"):return int(key.right(1))
	if key=="aux":return 6+EXTRAS.find(Exchange.original(g.active))
	return -1

func hint(g,m,key):
	var i=choice(key,g,m)
	if i<0:return ""
	if key.begins_with("undo"):
		return "F    拆下"+(LABEL[i] if i<6 else g.WORLD[EXTRAS[i-6]][0])
	if i>=6:
		return "已备好"+g.WORLD[g.active][0] if aux[i-6] else "F    装入"+g.WORLD[g.active][0]
	var id=pick(g,i)
	if not id:return "缺少"+LABEL[i]+"    请检查维修台"
	return "F    安装"+(LABEL[i] if i>=2 else g.WORLD[id][0])

func operate(g,m,key):
	var i=choice(key,g,m)
	if i<0:return false
	if (i<2 or i>=6) and m.angles[0]<1.:
		g.notify("等机盖完全打开");return true
	var spare=i>=6
	if key.begins_with("undo"):
		if not wrench(g) or not (aux[i-6] if spare else m.parts[i]):return true
		if i==6 and m.parts[0]:g.notify("先卸下发动机");return true
		var slot=g.bag_slot()
		if not slot:g.notify("背包已满，先腾出一个位置");return true
		var id=yard.aux_ids[i-6] if spare else chosen[i]
		if g.slots.get(id)!="used":return true
		if spare:aux[i-6]=false;yard.aux_ids[i-6]=EXTRAS[i-6]
		else:m.parts[i]=false;chosen[i]=KEYS[i]
		g.slots[id]=slot
		g.notify("拆下了 "+g.WORLD[id][0])
		g.refresh()
	else:
		if spare:
			if aux[i-6] or not g.owns(g.active):g.notify("已有这件备用件");return true
			if i==6 and m.parts[0]:g.notify("安装托架前先卸下发动机");return true
			aux[i-6]=true;yard.aux_ids[i-6]=g.active;g.consume(g.active)
		else:
			if m.parts[i]:return true
			var id=pick(g,i)
			if not id:g.notify("缺少"+LABEL[i]+"，请检查维修台");return true
			if i==0 and (Exchange.original(id)=="unit_twelve")!=aux[0]:
				g.notify("V12 需要一号仓的专用托架" if not aux[0] else "先用拆轮扳手卸下 V12 托架");return true
			m.parts[i]=true;chosen[i]=id;g.consume(id)
		g.notify("已安装 "+(g.WORLD[EXTRAS[i-6]][0] if spare else LABEL[i]))
	redraw(m);m.sync_body();g.burden.update(g)
	if g.encounter.active:g.encounter.service_noise(m.position,10.,"service")
	return true

func record():
	return {"assigned":chosen.duplicate(),"extra":aux.duplicate(),"exchange":yard.record()}

func adapt(d):
	if d.version==3:return true
	var motor=d.get("motor",{})
	if not motor is Dictionary:return false
	var drops=d.scene.drops
	var has_car=d.has("motor")
	var old=not motor.has("garage")
	if old:
		for id in places:
			if id in d.items or id in drops:return false
		for id in places:
			if id in yard.spares:continue
			if id in KEYS:d.items[id]="used"
			else:
				d.items[id]="world"
				var p=places[id];drops[id]=[p.x,p.y,p.z]
		if not has_car:
			for id in yard.spares:d.items[id]="used"
			return true
		if not motor.parts[3] or not motor.parts[4] or not motor.parts[5] or (motor.metres>0 and false in motor.parts):return false
		motor.garage={"assigned":KEYS.duplicate(),"extra":DEFAULT_AUX.duplicate()}
	var data=motor.garage
	if not data is Dictionary or not data.get("assigned") is Array or not data.get("extra") is Array:return false
	if data.assigned.size()!=6 or data.extra.size()!=EXTRAS.size():return false
	var fitted=[]
	for i in 6:
		var id=data.assigned[i]
		if not id is String or not matches(id,i):return false
		if not motor.parts[i]:
			if id!=KEYS[i]:return false
			continue
		if id in fitted:return false
		fitted.append(id)
	for i in EXTRAS.size():
		if not data.extra[i] is bool:return false

	if not yard.validate(self,d,data,fitted):return false
	if motor.parts[0] and (Exchange.original(data.assigned[0])=="unit_twelve")!=data.extra[0]:return false
	for id in KEYS.slice(0,3)+places.keys():
		var loc=d.items.get(id)
		if not loc is String or (loc=="world")!=drops.has(id):return false
		if id in fitted and loc!="used":return false
		if id not in yard.spares and loc=="used" and id not in fitted:return false
	return true

func restore(d):
	var data=d.get("motor",{}).get("garage",{})
	chosen=data.get("assigned",KEYS).duplicate()
	aux=data.get("extra",DEFAULT_AUX).duplicate()
	yard.restore(self,data)

# A prior save can already contain a parked car or supplies where a stand
# now lives. Only adjust overlapping footprints on the parsed legacy copy.
static func parking_blocked(pos,yaw):
	if absf(pos.y-QUAY.y)>1.75:return false
	var pt=Vector2(pos.x-QUAY.x,pos.z-QUAY.z)
	var side=Vector2.from_angle(-yaw)
	var along=side.orthogonal()
	for lot in FLOOR_SPACE:
		var delta=pt-lot.get_center()
		var clear=false
		for axis in [Vector2.RIGHT,Vector2.DOWN,side,along]:
			var span=lot.size.dot(axis.abs())*.5+.993*absf(side.dot(axis))+2.303*absf(along.dot(axis))
			if absf(delta.dot(axis))>span:clear=true;break
		if not clear:return true
	return false

static func avoid(row,pad):
	if not preload("res://service_records.gd").finite_vector(row):return
	var at=Vector2(row[0]-QUAY.x,row[2]-QUAY.z)
	if absf(row[1]-QUAY.y)<1.55:
		for lot in FLOOR_SPACE:
			if lot.grow(pad).has_point(at):
				row[1]=QUAY.y+.029;row[2]=QUAY.z+lot.end.y+pad+.32
				return
	if absf(row[1])>1.35:return
	at=Vector2(row[0],row[2])
	if WEST_SPACE[0].grow(pad).has_point(at):row[1]=.026;row[2]=-200.39-pad
	elif WEST_SPACE[1].grow(pad).has_point(at):row[0]=-130.82-pad;row[1]=.026

func make_room(d):
	var car=d.motor
	if parking_blocked(Vector3(car.xyz[0],car.xyz[1],car.xyz[2]),car.yaw):preload("res://quay_lane.gd").move_wagon(d)
	if car.seat<0:avoid(d.get("p"),.376)
	for id in d.scene.drops:
		if id not in places:avoid(d.scene.drops[id],.16)
	var loose=d.get("street",{}).get("dropped",{})
	if loose is Dictionary:
		for row in loose.values():avoid(row,.16)
