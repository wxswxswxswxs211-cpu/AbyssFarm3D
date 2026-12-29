extends RefCounted
# Only loose stock needs an inventory identity. Intact, never-removed parts
# belong to a particular vehicle and occupy no player/item slots.
const Sites=preload("res://road_sites.gd")
const FACTORY="factory"
const NAMES=["发动机","散热器","蓄电池","火花塞","冷却液","左前轮","右前轮","左后轮","右后轮","左尾轮","右尾轮"]
const ORIGINS=["motor_block","spare_rad","cell_yard","plug_tray","bottle_coolant","spare_wheel"]
const ENGINES=["motor_block","unit_six","unit_eight","unit_twelve"]
const ENG_ART=["motor_block","v6","v8","v12"]
# Spare identities circulate between a car, the player's pack, cargo and
# ground drops. A full pool must never remove a part from the donor.
const POOL={
	"i4":["motor_block",4],"v6":["unit_six",3],"v8":["unit_eight",3],"v12":["unit_twelve",2],
	"rad":["spare_rad",5],"battery":["cell_yard",5],"plugs":["plug_tray",5],
	"coolant":["bottle_coolant",5],"wheel":["spare_wheel",12]
}
const FULL=[FACTORY,FACTORY,FACTORY,FACTORY,FACTORY,FACTORY,FACTORY,FACTORY,FACTORY]
var cases=preload("res://luggage_rack.gd").new()
var installed={}
var spares={}
var aux_ids=[]

static func original(id):
	if not id is String or not id.begins_with("exchange_"):return id
	var name_=id.get_slice("_",1)
	if name_ not in POOL or id.get_slice_count("_")!=3:return id
	var number=id.get_slice("_",2)
	if not number.is_valid_int() or str(int(number))!=number or int(number)<0 or int(number)>=POOL[name_][1]:return id
	return POOL[name_][0]

static func location(id):
	var part=original(id)
	if part in ENGINES:return 0
	if part in ["spare_rad","motor_rad"]:return 1
	if part in ["motor_wheel","rim_front","rim_rear_l","rim_rear_r","spare_wheel"]:return 5
	return ORIGINS.find(part)

func setup(g,garage):
	cases.setup(g,garage)
	aux_ids=garage.EXTRAS.duplicate()
	for kind in POOL:
		var source=POOL[kind][0]
		var item=g.WORLD[source]
		for i in POOL[kind][1]:
			var id="exchange_%s_%d"%[kind,i]
			garage.places[id]=Vector3.ZERO
			spares[id]=source
			g.kit.add(id,item[0].trim_prefix("备用"),item[1],item[3])

func config(slot):
	if installed.has(slot):return installed[slot]
	var n=Sites.Extra.wheels(slot)
	if n==4:return FULL
	return FULL.slice(0,5+n) if n<4 else FULL+[FACTORY,FACTORY]

func missing(slot):
	return config(slot).find("")

func power(slot):
	var id=config(slot)[0]
	if id==FACTORY or id=="":return Sites.tuning(slot)
	return ENGINES.find(original(id))

func reserve(g,m,part):
	var taken={}
	for i in 6:
		if m.parts[i]:taken[m.garage.chosen[i]]=true
	for i in aux_ids.size():
		if m.garage.aux[i]:taken[aux_ids[i]]=true
	for slot in installed:
		for item in installed[slot]:taken[item]=true
	for id in spares:
		if spares[id]==part and not taken.has(id) and g.slots[id]=="used":return id
	return ""

func flags(row):
	var rack=config(int(row.n))
	return [row.fault!=1 and rack[0]!="" and rack[2]!="" and rack[3]!="",
			row.fault!=2 and rack[1]!="" and rack[4]!="",
			rack.size()<6 or rack[5]!="",rack.size()<7 or rack[6]!="",
			(rack.size()<8 or rack[7]!="") and (rack.size()<10 or rack[9]!=""),
			(rack.size()<9 or rack[8]!="") and (rack.size()<11 or rack[10]!="")]

func mounts(car):
	if car.has("layout"):return car.layout.bays.map(func(pair):return pair[0])
	var side=1. if car.engine_end else -1.
	var near_z=1.51 if side<0. else 1.613
	var row=preload("res://park_skin.gd").PROFILE[car.model][car.engine_end+1]
	var ext=row[0]*.68
	var end=side*(row[3]-.098)
	var y=row[6]-.17
	return [Vector3(0.,y,near_z*side),Vector3(0.,y-.066,end),
			Vector3(ext,y-.02,(near_z+.128)*side),Vector3(-.226,y+.048,(near_z-.148)*side),
			Vector3(-ext,y-.055,(near_z+.159)*side)]

func add_targets(g,car,options,eye,hood):
	var slot=car.slot
	var garage=g.motor.garage
	var wrench=garage.wrench(g)
	var held=location(g.active) if g.owns(g.active) else -1
	var rack=config(slot)
	if not wrench and held<0:return
	if hood and (car.has("layout") or eye.z*(1. if car.engine_end else -1.)>1.05):
		var sockets=mounts(car)
		var valid=false
		for i in 5:
			if (wrench and rack[i]!="") or (held==i and rack[i]==""):
				options.append(["bay"+str(i),sockets[i]])
				valid=true
		if valid:
			for j in range(options.size()-1,-1,-1):
				if options[j][0] in ["fix","fuel"]:options.remove_at(j)
	if (wrench or held==5) and absf(eye.x)>.715:
		var spec=car.detail.profile
		var bike=rack.size()==7
		for i in range(0 if bike or eye.x<0. else 1,rack.size()-5,1 if bike else 2):
			if (rack[5+i]!="")==wrench:
				var point=car.detail.wheels[i][1]+Vector3.RIGHT*.057*signf(eye.x)
				options.append(["bay"+str(i+5),point])

func hint(g,slot,index):
	var rack=config(slot)
	var label=NAMES[index] if index else ["I4","V6","V8","V12"][power(slot)]+" 发动机"
	if rack[index]!="":return "F    拆下"+label
	if location(g.active)!=mini(index,5):return "缺少"+label
	if index==0 and original(g.active)=="unit_twelve":return "V12 需要维修车的加长托架"
	return "F    装入"+g.WORLD[g.active][0]+("  ·  "+NAMES[index] if index>=5 else "")

func operate(g,m,car,i):
	var slot=car.slot
	if i<0 or i>=config(slot).size() or m.seat>=0:return
	if i<5 and (not m.fleet.opened(car,car.engine_end) or car.angles[car.engine_end]<.8):
		g.notify("等机盖升起后再操作");return
	var rack=config(slot).duplicate()
	var was=rack[i]
	var id=g.active
	var name_=NAMES[i]
	var action="装入"
	if was!="":
		if not m.garage.wrench(g):return
		var pocket=g.bag_slot()
		if not pocket:g.notify("背包已满，先腾出一个位置");return
		id=was
		if was==FACTORY:
			var stock=ENGINES[power(slot)] if i==0 else ORIGINS[mini(i,5)]
			id=reserve(g,m,stock)
		if not id or g.slots.get(id)!="used":
			g.notify("同型散件已达上限，装回一件后再拆");return
		g.slots[id]=pocket;rack[i]="";action="拆下"
	else:
		if not g.owns(id) or location(id)!=mini(i,5):return
		if i==0 and original(id)=="unit_twelve":
			g.notify("V12 需要维修车的加长托架");return
		rack[i]=id
		g.consume(id)
	installed[slot]=rack
	var shell=m.fleet.road.materialise(g,m,slot)
	m.fleet.tick(0.)
	dress(shell.entry,m.garage)
	g.burden.update(g);g.refresh()
	g.notify(action+"  "+(name_ if i>=5 else g.WORLD[id][0]))
	m.fleet.sound(shell.body.global_position,was!="",.78+i*.024)

func dress(car,garage):
	cases.fit(car)
	var rack=config(car.slot)
	if car.has("bays") and car.bays.size()>car.engine_end:
		var well=car.bays[car.engine_end]
		for part in well.get_children():
			if not part.has_meta("part_index"):continue
			var index=part.get_meta("part_index")
			if index==0:part.mesh=garage.cache[ENG_ART[power(car.slot)]]
			part.visible=rack[index]!="" and (index!=3 or rack[0]!="")
	if car.has("loose_wheels"):
		for w in car.loose_wheels:w[0].visible=rack[5+w[4]]!=""
	if car.has("layout") and car.layout.doors.is_empty():
		var pieces=["Engine","Radiator","Battery","Plug"]
		for i in pieces.size():
			if car.detail.panels.has(pieces[i]):car.detail.panels[pieces[i]].visible=rack[i]!=""
	if car.detail.loaded:
		for i in car.detail.wheels.size():
			var hub=car.detail.wheels[i]
			hub[0].visible=rack[5+i]!=""
			hub[3].visible=hub[0].visible

func record():
	var rows=[]
	for slot in installed:rows.append([slot,installed[slot].duplicate()])
	return {"rows":rows,"extras":aux_ids.duplicate(),"racks":cases.record(),"curb_racks":true}

func validate(garage,d,data,fitted):
	var table=data.get("exchange",null)
	if not data.has("exchange"):
		for id in spares:
			if d.items.has(id) or d.scene.drops.has(id):return false
			d.items[id]="used"
		table={"rows":[],"extras":garage.EXTRAS.duplicate()}
		data.exchange=table
	if not table is Dictionary or not table.get("rows") is Array or not table.get("extras") is Array:return false
	if not cases.valid(d,table,fitted):return false
	if table.extras.size()!=garage.EXTRAS.size() or table.rows.size()>Sites.capacity():return false
	for i in table.extras.size():
		var item=table.extras[i]
		if not item is String or original(item)!=garage.EXTRAS[i]:return false
		if data.extra[i]:
			if item in fitted:return false
			fitted.append(item)
		elif item!=garage.EXTRAS[i]:return false
	var seen={}
	var known={}
	for road_row in d.motor.get("road",{}).get("cars",[]):known[int(road_row.n)]=true
	for row in table.rows:
		if not row is Array or row.size()!=2:return false
		if not typeof(row[0]) in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[0]) or row[0]!=floor(row[0]):return false
		var slot=int(row[0])
		if not known.has(slot) or seen.has(slot):return false
		seen[slot]=true
		var rack=row[1]
		if not rack is Array or rack.size()!=5+Sites.Extra.wheels(slot):return false
		for i in rack.size():
			var item=rack[i]
			if not item is String:return false
			if item in ["",FACTORY]:continue
			if item in fitted or location(item)!=mini(i,5) or original(item)=="unit_twelve":return false
			fitted.append(item)
		if d.motor.road.site==slot and d.motor.road.seat==0 and "" in rack and not d.motor.road.off:return false
	return true

func restore(garage,data):
	installed.clear()
	var table=data.get("exchange",{})
	cases.restore(table)
	aux_ids=table.get("extras",garage.EXTRAS).duplicate()
	for row in table.get("rows",[]):installed[int(row[0])]=row[1].duplicate()
