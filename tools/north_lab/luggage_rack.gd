extends RefCounted
const Book=preload("res://convoy_catalog.gd")
const Coach=preload("res://coach_detail.gd")
const KEY="bike_case"
var racks={}

static func bike(slot):
	return Book.STOPS.has(slot) and Book.layout(slot).category=="bike"

static func stock(slot):return KEY+"_"+str(slot)

static func known(id):
	if not id is String or not id.begins_with(KEY+"_"):return false
	var slot=int(id.get_slice("_",2))
	return bike(slot) and id==stock(slot)

func setup(g,garage):
	for slot in Book.STOPS:
		if not bike(slot):continue
		var id=stock(slot)
		g.kit.add(id,"摩托尾箱",KEY,.324)
		garage.places[id]=Vector3.ZERO
		garage.yard.spares[id]=KEY
		racks[slot]=id

func attached(slot):return not bike(slot) or racks.get(slot,"")!=""

func fit(car):
	if not bike(car.slot):return
	var on=attached(car.slot)
	car.detail.panels.Case.visible=on
	car.detail.panels.Hatch.visible=on

func action(g,slot):
	if not bike(slot):return ""
	if not attached(slot):return "install" if known(g.active) and g.owns(g.active) else "bare"
	if g.motor.garage.wrench(g):return "release"
	return ""

func label(g,slot):
	match action(g,slot):
		"bare":return "尾架空置    手持摩托尾箱可安装"
		"release":return "F    拆下空尾箱"
		"install":return "F    扣上摩托尾箱"
	return ""

func operate(g,car):
	var slot=car.slot
	var mode=action(g,slot)
	if not mode:return false
	if mode=="bare":g.notify(label(g,slot));return true
	var m=g.motor
	if m.fleet.opened(car,1) or car.angles[1]>.01:
		g.notify("先收起工具并关上箱盖");return true
	if mode=="release":
		for i in m.storage.capacity(slot):
			if m.storage.cell(slot,i) in g.slots.values():
				g.notify("先取空这个尾箱");return true
		var where=g.bag_slot()
		if not where:g.notify("背包已满");return true
		g.slots[racks[slot]]=where
		racks[slot]=""
		g.notify("拆下摩托尾箱")
	else:
		racks[slot]=g.active
		g.consume(g.active)
		g.notify("尾箱已扣紧    容量 6 格")
	fit(car)
	m.fleet.sound(car.node.position,mode=="release")
	g.burden.update(g);g.refresh()
	return true

func record():
	var rows=[]
	for slot in racks:rows.append([slot,racks[slot]])
	return rows

func valid(d,table,fitted):
	var list=table.get("racks",null)
	if not table.has("racks"):
		list=[]
		for slot in racks:
			var id=stock(slot)
			if d.items.has(id) and d.items[id]!="used":return false
			d.items[id]="used"
			list.append([slot,id])
		table.racks=list
	elif list is Array and list.size()<racks.size() and not table.has("curb_racks"):
		# Only a complete pre-street inventory may gain the new tail cases.
		var added=[]
		for slot in racks:
			if not Book.curb(slot):continue
			if d.items.has(stock(slot)) or d.scene.drops.has(stock(slot)):return false
			added.append([slot,stock(slot)])
		if list.size()+added.size()!=racks.size():return false
		for row in added:
			d.items[row[1]]="used"
			list.append(row)
	if not list is Array or list.size()!=racks.size() or not is_same(table.get("curb_racks",true),true):return false
	var seen={}
	for row in list:
		if not row is Array or row.size()!=2 or not row[1] is String:return false
		if typeof(row[0]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(row[0]) or row[0]!=floor(row[0]):return false
		var slot=int(row[0])
		if not bike(slot) or seen.has(slot):return false
		seen[slot]=true
		var id=row[1]
		if id=="":
			for j in 6:
				if "boot%d_%d"%[slot,j] in d.items.values():return false
			for pair in d.motor.get("street_cars",[]):
				if int(pair[0])==slot and int(pair[1])&2:return false
		else:
			if not known(id) or id in fitted or d.items.get(id)!="used":return false
			fitted.append(id)
	for slot in racks:
		var id=stock(slot)
		if (id in fitted)!=(d.items.get(id)=="used"):return false
	return true

func restore(table):
	for slot in racks:racks[slot]=stock(slot)
	for pair in table.get("racks",[]):racks[int(pair[0])]=pair[1]

static func loose(id,parent,p,world):
	var rack=Coach.new()
	parent.add_child(rack)
	rack.position=p
	rack.set_process(false)
	Coach.inks()
	var meshes=Coach.shapes(Book.model(int(id.get_slice("_",2))))
	rack.dye=Vector4(.29,.31,.35,.24)
	for k in ["Case","Hatch"]:
		var block=rack.add_piece(meshes[k],k)
		block.position-=meshes.Case[1]
		block.position.y+=.054
	if world:rack.set_meta("pickup_height",.315)
	# The hand solver measures this local box before the preview clone.
	# Preserve the mounted dimensions through pickup and inspection.
	return rack
