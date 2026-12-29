extends RefCounted
# Each physical package has a stable identity. Only the artwork and the
# recipes are shared between sites. None of these are weightless counters.
const GOODS=preload("res://polar_goods.gd")
const BANK=preload("res://current_basin.gd")
const SEA=preload("res://sea_crossing.gd")
const CLINIC=preload("res://cedar_post.gd").DOOR
const AID=preload("res://first_aid_box.gd").SHELF
const AIR=preload("res://wayside.gd")
const BINDS=["nw_compass","nw_pad","nw_meter","nw_filter","nw_char"]
const FLAT=["nw_meter","nw_boost","nw_char","nw_compass","nw_pad"]
const VESSELS={"nw_filter":.75,"nw_pouch":1.0}
# title, nominal metres, kg dry/full package, charges, command, bag detail
const BOOK={
	"nw_compass":["行军罗盘",.0893,.127,0,"查看方位","红针指向北。拿在手里转身，或双击读数。"],
	"nw_pad":["暖手包",.127,.071,1,"启用暖包","撕开后持续发热三分钟。随身携带才保暖，放下也会冷却。"],
	"nw_meter":["电子体温计",.1417,.028,0,"测体温","测量当前体温和周围气温。"],
	"nw_tabs":["净水片",.0783,.031,6,"净化原水","随身带一瓶河水再用。也可把药盒拖到指定水瓶上。"],
	"nw_filter":["滤水瓶",.259,.211,6,"过滤取水","在浅河水中长按左键取水。滤芯耗尽后仍可当普通水瓶。"],
	"nw_vita":["复合维生素",.1024,.093,12,"补充维生素","两分钟内加快休息时的体力恢复。效果不能叠加。"],
	"nw_char":["活性炭片",.0947,.012,4,"缓解不适","用于饮用原水后出现的肠胃不适。"],
	"nw_iodine":["碘酊",.091,.086,4,"处理伤口","照料轻伤，少量恢复生命。刚处理过的伤口需要休息。"],
	"nw_boost":["应急注射笔",.1486,.062,1,"应急提振","耗尽体力时应急。短时减轻冲刺消耗，随后会有一阵疲乏。"],
	"nw_pouch":["帆布水袋",.224,.182,0,"取河水","可盛一升水。井水可直接喝，河水宜先用净水片处理。"]
}
# Offsets refer to the same shelf as another pickup, never to the player.
const BY_ITEM={
	"nf_pad":["nw_pad","pet",.603,-.141],
	"nf_dial":["nw_compass","pet",.841,-.09],
	"nf_pouch":["nw_pouch","pet",1.083,-.038],
	"nf_tabs":["nw_tabs","pills",.436,-.003],
	"nf_vita":["nw_vita","kit",-.330,-.244],
	"nf_filter_port":["nw_filter","pet_port",.366,.127],
	"nf_pouch_port":["nw_pouch","opener_port",.387,.061],
	"nf_pad_port":["nw_pad","can_port",-.412,.082],
	"nf_meter_port":["nw_meter","gauze_port",-.34,.135],
	"nf_vita_port":["nw_vita","meds_port",.488,.083],
	"nf_char_port":["nw_char","meds_port",-.467,-.067],
	"nf_iodine_port":["nw_iodine","kit_port",.416,.141],
	"nf_boost_ward":["nw_boost","gauze_ward",.403,.185],
	"nf_meter_ward":["nw_meter","kit_ward",-.469,.122],
	"nf_tabs_ward":["nw_tabs","meds_ward",.427,.076],
	"nf_boost_fire":["nw_boost","kit_fire",.39,-.092]
}
const LOOSE={
	"nf_meter":["nw_meter",AID+Vector3(-.195,.416,-.114)],
	"nf_iodine":["nw_iodine",AID+Vector3(.174,.416,-.117)],
	"nf_meter_cedar":["nw_meter",CLINIC+Vector3(-3.481,.975,-4.665)],
	"nf_iodine_cedar":["nw_iodine",CLINIC+Vector3(-3.52,.975,-7.972)],
	"nf_boost_cedar":["nw_boost",CLINIC+Vector3(-2.68,.975,-7.664)],
	"nf_vita_cedar":["nw_vita",CLINIC+Vector3(.531,.975,-10.86)],
	"nf_char_cedar":["nw_char",CLINIC+Vector3(-.418,.975,-10.688)],
	"nf_tabs_cedar":["nw_tabs",CLINIC+Vector3(-.655,.975,-10.935)],
	"nf_dial_tower":["nw_compass",AIR.TOWER+Vector3(-.218,0.,.097)],
	"nf_filter":["nw_filter",AIR.DESK+Vector3(.529,0.,-.04)],
	"nf_pad_tower":["nw_pad",AIR.TOWER+Vector3(.327,0.,.065)]
}
const LENGTHS={"ill":108.,"steady":120.,"wound":30.,"rush":52.}
const HOT=180.
var stock={}
var units={}
var warmth={}
var raw={}
var timers={"ill":0.,"steady":0.,"wound":0.,"rush":0.}
var warming=0.
var pending=""
var fresh={}

func add(g,id,key,point):
	var row=BOOK[key]
	g.kit.add(id,row[0],key,row[1],"world",point)
	stock[id]=key
	if row[3]>0:units[id]=row[3]
	if key in VESSELS:
		g.WATER.append(id)
		g.loads[id]=false
	if key=="nw_pad":warmth[id]=0.

func setup(g):
	GOODS.new().build(g.zone)
	for id in BY_ITEM:
		var d=BY_ITEM[id]
		add(g,id,d[0],g.WORLD[d[1]][2]+Vector3(d[2],0.,d[3]))
	for id in LOOSE:add(g,id,LOOSE[id][0],LOOSE[id][1])
	fresh=record()

func mass(g,id):
	var key=stock[id]
	var m=BOOK[key][2]
	if key in VESSELS:return m+(VESSELS[key] if g.loads.get(id,false) else 0.)
	if id in units:m*=.68+.32*units[id]/BOOK[key][3]
	return m

func heading(g):
	var a=posmod(roundi(-rad_to_deg(g.yaw)),360)
	return "%s  %03d°"%[["北","东北","东","东南","南","西南","西","西北"][int((a+22.5)/45.)%8],a]

func reading(g,id):
	match stock.get(id,""):
		"nw_compass":return -g.yaw
		"nw_meter":return g.signs.reading()
		"nw_pad":return minf(1.,warmth[id]*.06)
		"nw_filter":return units[id]/6.
		"nw_char":return float(units[id])
	return 0.

func display_on(node,id,value):
	if not is_instance_valid(node):return
	# The animation prop can be one level inside its anchor. Cache the
	# geometry once per view and skip unchanged digits on idle frames.
	if not node.has_meta("readout"):
		node.set_meta("readout",node.find_children("*","MeshInstance3D",true,false))
	if node.get_meta("last_value",-999.)==value:return
	for mesh in node.get_meta("readout"):
		mesh.set_instance_shader_parameter(&"reading",value)
		mesh.set_instance_shader_parameter(&"container_kind",1. if stock[id]=="nw_char" else 2. if stock[id]=="nw_filter" else 0.)
	node.set_meta("last_value",value)

func model(g,id,parent,p,h):
	var n=g.zone.fit(stock[id],parent,p,h,PI if parent==g.zone and id in ["nf_meter","nf_iodine","nf_boost_fire"] else 0.)
	if parent==g.zone and stock[id] in FLAT:
		# Cards, dials and pens lie on their backs. Keep the pickup root
		# on the shelf so a later transfer restores its original bottom.
		var flat=n.get_child(0)
		var turn=.21 if stock[id]=="nw_compass" else -.12 if stock[id]=="nw_pad" else 1.29 if stock[id]=="nw_boost" else -.88 if stock[id]=="nw_meter" else .17
		flat.transform=Transform3D(Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-PI*.5),Vector3.ZERO)*flat.transform
		var box=g.zone.bounds(n)
		flat.position-=Vector3(box.get_center().x,box.position.y,box.get_center().z)
		n.set_meta("pickup_height",box.size.y)
	if stock[id] in BINDS:
		var value=reading(g,id)
		if parent==g.zone and stock[id]=="nw_compass":value=0.
		display_on(n,id,value)
	return n

func dial(g,id):
	if stock.get(id,"") not in BINDS:return
	var value=reading(g,id)
	if id==g.active:
		display_on(g.hand_prop,id,value)
		display_on(g.pov_prop,id,value)
	if id==g.carry:
		display_on(g.held,id,value)
		display_on(g.view_item,id,value)

func shore(g):
	var p=g.pawn.position
	return g.motor.seat<0 and BANK.margin(p.x,p.z)<0. and SEA.depth(g)>.016 and not SEA.swimming(g)

func hand(g):
	var id=g.active
	if not g.owns(id):return false
	if id in g.WATER:return not g.loads.get(id,false) and shore(g)
	return id in stock

func label(g,id):
	var key=stock.get(id,"")
	if id in g.WATER:
		var name_=g.WORLD[id][0]
		var volume="原水" if id in raw else "净水"
		if key in VESSELS:volume+=" %.2f L"%VESSELS[key]
		var state=volume if g.loads[id] else "空"
		if key=="nw_filter":state+=" · 滤芯 %d/6"%units[id]
		return name_+" · "+state
	if id in warmth and not units[id]:return BOOK[key][0]+" · 已冷却"
	if id in warmth and warmth[id]>0.:return BOOK[key][0]+" · 发热 %d 秒"%ceili(warmth[id])
	if id in units and BOOK[key][3]>1:return BOOK[key][0]+" · %d/%d"%[units[id],BOOK[key][3]]
	return BOOK[key][0]

func hint(g,id):
	if id in raw:return "未净化的河水，直接饮用可能引起不适。可将净水片拖到这里。"
	if id in g.WATER and g.loads[id]:return "拿在手中长按左键饮用，或双击饮用。空容器可再装水。"
	if id in stock:return BOOK[stock[id]][5]
	return "靠近压井按 F，或拿在手中到浅河水中长按左键取水。"

func command(g,id):
	if id in g.WATER:
		if g.loads[id]:return "饮用原水（有风险）" if id in raw else "饮水"
		if stock.get(id)=="nw_filter" and units[id]>0:return "过滤取水"
		return "取河水"
	if id in warmth and not units[id]:return "清理废暖包"
	if id in warmth and warmth[id]>0.:return "查看余温"
	return BOOK[stock[id]][4]

func prompt(g):
	var id=g.active
	if stock.get(id)=="nw_compass":return "行军罗盘    "+heading(g)
	if id in warmth and warmth[id]>0.:return "暖手包   %d 秒"%ceili(warmth[id])
	if id in g.WATER and not g.loads.get(id,false) and not shore(g):return "空容器    压井或浅河滩可取水"
	return ""

func target(g,chosen=""):
	if chosen in raw and g.owns(chosen):return chosen
	for id in raw:
		if g.owns(id):return id
	return ""

func block(g,id,key):
	match key:
		"nw_tabs":
			if not pending:return "需要随身带一瓶未净化的河水"
		"nw_iodine":
			if g.hp>=100:return "当前无需处理伤口"
			if timers.wound>0.:return "伤口已处理，休息 %d 秒后再用"%ceili(timers.wound)
		"nw_char":
			if timers.ill<=0.:return "肠胃没有不适"
		"nw_vita":
			if timers.steady>0.:return "补给效果还剩 %d 秒"%ceili(timers.steady)
		"nw_boost":
			if timers.rush>0.:return "需要恢复后再用"
			if g.energy>45.:return "体力尚足，留到疲惫时再用"
	return ""

func combine(g,id,dest):
	if stock.get(dest)=="nw_tabs" and id in g.WATER:return combine(g,dest,id)
	if stock.get(id)!="nw_tabs" or dest not in g.WATER:return false
	if not g.owns(id) or not g.owns(dest) or dest not in raw:
		g.kit.info("请在背包里选择一瓶未净化的河水")
		return true
	return begin(g,id,dest)

func begin(g,id,choice=""):
	# Do not spend a unit at wind-up. Complete at the animation marker
	# after rechecking the same package and the same destination bottle.
	if id in g.WATER:
		if g.loads.get(id,false) or not shore(g):return false
	elif id not in stock:return false
	if g.lock!="" or not g.owns(id) or g.motor.seat>=0:return true
	pending=target(g,choice) if stock.get(id)=="nw_tabs" else ""
	var why=block(g,id,stock.get(id,""))
	if why:
		pending=""
		g.kit.info(why)
		return true
	if g.inspection:g.toggle_bag()
	if g.sequence("present",id):g.show_prop(id)
	return true

func use_one(g,id):
	units[id]-=1
	if units[id]<=0:g.consume(id)
	elif stock[id] in BINDS:
		display_on(g.drops[id],id,reading(g,id))
		dial(g,id)

func collect(g,id):
	if not shore(g) or g.loads[id]:
		g.notify("已离开浅水，取水中断")
		return
	g.loads[id]=true
	g.goals[5]=true
	if stock.get(id)=="nw_filter" and units[id]>0:
		units[id]-=1
		raw.erase(id)
		display_on(g.drops[id],id,reading(g,id))
		g.notify("已过滤河水 · 滤芯还可用 %d 次"%units[id])
	else:
		raw[id]=true
		g.notify("已装入原水，饮用前建议净化")
	g.cooler.pour(g,id)

func complete(g,id):
	if id not in stock and id not in g.WATER:return false
	if not g.owns(id) or g.motor.seat>=0:return true
	if id in g.WATER:
		collect(g,id)
		return true
	var key=stock[id]
	var why=block(g,id,key)
	if why:g.notify(why);return true
	match key:
		"nw_compass":
			g.notify("当前朝向   "+heading(g))
			return true
		"nw_meter":
			g.notify("体温 %.1f °C    周围 %.1f °C    %s"%[g.signs.reading(),g.kit.ambient(g.inside() or g.life.enclosed() or g.motor.seat>=0),g.signs.caption()])
			return true
		"nw_pad":
			if not units[id]:
				g.consume(id)
				g.notify("已清理用完的暖包")
				return true
			if warmth[id]<=0.:
				warmth[id]=HOT
				warming=1.
				display_on(g.drops[id],id,1.)
			g.notify("暖包发热中 · 剩余 %d 秒"%ceili(warmth[id]))
			return true
		"nw_tabs":
			if pending not in raw or not g.owns(pending) or not g.loads.get(pending,false):
				g.notify("目标容器已移走")
				return true
			raw.erase(pending)
			g.notify("已净化 "+g.WORLD[pending][0])
			pending=""
		"nw_iodine":
			timers.wound=LENGTHS.wound
			g.hp=mini(100,g.hp+9)
			g.notify("已处理伤口 · 生命 %d"%g.hp)
		"nw_char":
			timers.ill=0.
			g.notify("肠胃不适已缓解")
		"nw_vita":
			timers.steady=LENGTHS.steady
			g.notify("补给生效 · 体力恢复加快")
		"nw_boost":
			timers.rush=LENGTHS.rush
			g.energy=minf(100.,g.energy+46.)
			g.play.exhausted=false
			g.notify("暂时提振 · 稍后需要休息")
		_:return false
	use_one(g,id)
	return true

func drink(g,id):
	if id not in raw and stock.get(id) not in VESSELS:return false
	var dirty=raw.erase(id)
	g.loads[id]=false
	g.goals[6]=true
	g.cooler.pour(g,id)
	g.hydration=mini(100,g.hydration+(21 if dirty else 48 if stock.get(id)=="nw_pouch" else 39))
	if dirty:
		timers.ill=LENGTHS.ill
		g.notify("原水引发不适 · 恢复减慢，可使用活性炭片")
	else:g.notify("已喝完净水 · 空容器可再次装水")
	return true

func pace(run):
	if run:return .72 if timers.rush>30. else 1.
	return (1.21 if timers.steady>0. else 1.)*(.53 if timers.ill>0. else 1.)*(.56 if timers.rush>0. and timers.rush<=30. else 1.)

func tick(g,dt):
	var before=timers.rush
	for k in timers:
		if timers[k]>0.:timers[k]=maxf(0.,timers[k]-dt)
	if before>30. and timers.rush<=30.:g.notify("冲劲已过，稍作休息")
	warming=0.
	for id in warmth:
		if warmth[id]<=0.:continue
		warmth[id]=maxf(0.,warmth[id]-dt)
		if warmth[id]<=0.:
			units[id]=0
			display_on(g.drops[id],id,0.)
			if g.owns(id):g.notify("暖手包已凉")
			# A spent sachet remains in its pocket, vehicle bin, on a
			# shelf or in flight until the survivor clears it.
		else:
			var amount=minf(1.,warmth[id]*.06)
			if g.owns(id):warming=maxf(warming,amount)
			if amount<1.:display_on(g.drops[id],id,amount)
	dial(g,g.active)
	if g.carry!=g.active:dial(g,g.carry)

func record():
	return {"units":units.duplicate(),"warmth":warmth.duplicate(),"timers":timers.duplicate(),"raw":raw.duplicate()}

static func bounded(value,limit):
	return typeof(value) in [TYPE_FLOAT,TYPE_INT] and is_finite(value) and value>=0. and value<=limit

func adapt(g,d):
	if not d.get("items") is Dictionary or not d.get("loads") is Dictionary:return false
	if d.version==3:
		# The legacy slot map is rebuilt from the unplayed session by motion.
		d.polar=fresh.duplicate(true)
		for id in stock:
			if stock[id] in VESSELS:d.loads[id]=false
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("polar"):
		# A season can be added once. A partial manifest is not an old save.
		for id in stock:
			if id in drops or id in d.items or id in d.loads:return false
		d.polar=fresh.duplicate(true)
		for id in stock:
			var p=g.WORLD[id][2]
			d.items[id]="world"
			drops[id]=[p.x,p.y,p.z]
			if stock[id] in VESSELS:d.loads[id]=false
	var saved=d.polar
	if not saved is Dictionary or saved.size()!=fresh.size():return false
	for k in fresh:
		if not saved.get(k) is Dictionary:return false
		if k!="raw" and (not saved[k].has_all(fresh[k].keys()) or saved[k].size()!=fresh[k].size()):return false
	for k in LENGTHS:
		if not bounded(saved.timers[k],LENGTHS[k]):return false
	for id in saved.raw:
		if id not in g.WATER or not is_same(saved.raw[id],true) or not is_same(d.loads.get(id),true) or d.items.get(id)=="used":return false
	for id in stock:
		var key=stock[id]
		var at=d.items.get(id)
		if not at is String or (at=="world")!=drops.has(id):return false
		if key in VESSELS:
			if not d.loads.get(id) is bool or (at=="used" and d.loads[id]):return false
			if key=="nw_filter" and id in saved.raw and saved.units[id]!=0:return false
		elif id in d.loads:return false
		if id not in units:continue
		var n=saved.units[id]
		if not bounded(n,BOOK[key][3]) or floorf(n)!=n:return false
		if id in warmth:
			var j=saved.warmth[id]
			if not bounded(j,HOT) or ((at=="used" or n==0) and j>0.):return false
		elif key not in VESSELS and at!="used" and n==0:return false
	return true

func restore(g,d):
	pending=""
	raw=d.polar.raw.duplicate()
	timers=d.polar.timers.duplicate()
	for id in units:units[id]=int(d.polar.units[id])
	for id in warmth:warmth[id]=float(d.polar.warmth[id])
	for id in stock:
		if stock[id] in BINDS and stock[id]!="nw_compass":
			display_on(g.drops[id],id,reading(g,id))
	tick(g,0.)
