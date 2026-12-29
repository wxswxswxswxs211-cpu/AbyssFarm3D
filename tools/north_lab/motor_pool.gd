extends "res://motor_travel.gd"
const IDS=["motor_block","motor_rad","motor_wheel"]
const LABELS=preload("res://garage_spares.gd").LABEL
const NAMES=["发动机盖","后备箱","左前门","右前门","左后门","右后门"]
const CHECKLIST=["掀开机盖检查","装上发动机","装上散热器","装好左前轮","给油箱加油","从左前门上车","行驶 100 米"]
const SIZES=[.53,.46,.66]
var dealer=preload("res://showroom.gd").new()
var storage=preload("res://car_storage.gd").new()
var base:Vector3
var bench=[]

func setup(g):
	fleet.listeners=g.encounter
	engine.setup(g.zone)
	ride.setup(g)
	base=Vector3(5270.,PLAN.height(5270.,1472.),1472.)
	position=base+Vector3(14.,.008,7.)
	for i in 3:
		var p=base+Vector3(19.6,.805,5.2+i*1.8)
		bench.append(p)
		g.kit.add(IDS[i],"直列四缸 I4" if i==0 else LABELS[i],IDS[i],SIZES[i],"world",p)
	garage.setup(g,self)

func goals():
	if site>=0:return home.goals()
	return [inspected,parts[0],parts[1],not false in parts.slice(2),fuel>0. or distance>0.,driven,distance>=100.]

func guide(g):
	if site>=0:return home.guide(g)
	if not inspected:return "站在灰车车头，按 F 掀开机盖。\n右下方会显示车况。"
	for i in 6:
		if parts[i]:continue
		if not garage.pick(g,i):return "去车旁黄色维修台拿取"+LABELS[i]+"。\n每次搬一件更轻松。"
		if i>=2:return "按驾驶员的左右方向找轮位。\n对准空轮拱按 F 安装"+LABELS[i]+"。"
		return "靠近车头，瞄准打开的机舱按 F。\n装好后抬头关上机盖。"
	if fuel<=0.:return "在油泵底座取壶，再对泵按 F。\n到车身左后轮上方按 F 加油。"
	if distance<100.:return "左前门上车，E 关门，I 点火。\n向前驶出，沿海岸公路行驶。"
	return "检修完成。沿公路向西到滨海市，\n向东可到南岸船厂。"

func jug(g,litres=-1.):
	var store=g.region.stations
	if (fuel if litres<0. else litres)>=12.:return ""
	if g.active in store.litres and g.owns(g.active):
		return g.active if store.litres[g.active]>0. else ""
	for id in store.litres:
		if g.owns(id) and store.litres[id]>0.:return id
	return ""

func storable(g):
	if g.active in g.region.stations.litres and g.owns(g.active):return g.active
	for id in g.region.stations.litres:
		if g.owns(id):return id
	return ""

func transfer(g):
	if angles[1]<HATCH-.1:return
	if rack:
		var free=g.bag_slot()
		if not free:g.notify("先在背包里腾出一格");return
		g.slots[rack]=free;g.notify("取回 "+g.label(rack))
		rack=""
	else:
		var id=storable(g)
		if not id:g.notify("油壶架空着，站内泵座上有油壶");return
		rack=id
		if g.active==id:g.active=""
		for i in 5:
			if g.quick[i]==id:g.quick[i]=""
		g.slots[id]="rack"
		g.notify("已固定 "+g.label(id))
	load_rack(g)
	g.burden.update(g);g.refresh()

func focus(g):
	if seat>=0:return ""
	var eye=g.eye()
	var burned=base+Vector3(-14.,.84,4.)
	if eye.distance_squared_to(burned)<14. and -g.cam.global_basis.z.dot(g.cam.position.direction_to(burned))>.63:
		return "motor:wreck"
	var husk=g.region.ash.focus(g)
	if husk:return husk
	if not body or eye.distance_squared_to(position)>20.:return fleet.focus(g)
	var local=body.to_local(eye)
	var candidates=[]
	if local.z< -1.1 and absf(local.x)<1.62:
		if opened[0]:garage.add_bay(g,self,candidates)
		candidates.append(["0",Vector3(0,1.86,-1.29) if opened[0] else Vector3(0,.87,-2.11)])
	if local.z>1.36 and absf(local.x)<1.6:
		if opened[1]:
			var box=g.region.port.dispatch
			if box.accessible(g):candidates.append(["package",box.HOLD+Vector3.UP*.135])
			candidates.append(["rack",Vector3(.226,.68,1.795)])
		candidates.append(["1",Vector3(0,1.898,2.756) if opened[1] else Vector3(0,.91,2.13)])
	if absf(local.x)>.82 and absf(local.z)<2.47:
		var side=signf(local.x)
		if side<0. and local.z>.46:candidates.append(["fuel",Vector3(-.945,.792,1.574)])
		if absf(local.z)>.38:garage.add_wheels(g,self,candidates,side,local.z)
		for i in [2,4]:
			var index=i+(1 if side>0. else 0)
			var z=-.367 if i==2 else .741
			if opened[index]:
				candidates.append([str(index),Vector3(side*1.84,.878,z-.32)])
				candidates.append(["seat"+str(index-2),Vector3(side*.69,.796,z)])
			else:candidates.append([str(index),Vector3(side*.915,.88,z)])
	var best=""
	var score=.69 if g.first else .89
	for pair in candidates:
		var point=body.to_global(pair[1])
		if eye.distance_to(point)>2.61:continue
		var aim=-g.cam.global_basis.z.dot(g.cam.position.direction_to(point))
		if aim<=score or not g.cast(eye,point,[body]).is_empty():continue
		best="motor:"+pair[0];score=aim
	return best if best else fleet.focus(g)

func hint(g,token):
	if token.begins_with(fleet.road.service.PREFIX):return fleet.road.service.hint(g,token)
	if token.begins_with(fleet.PREFIX):return fleet.hint(token)
	if seat>=0:
		if water.stopped:
			if absf(speed)>.08:return "进水熄火    空格 刹车"
			return ("车辆已报废" if water.failed else "车厢进水")+"    F 脱离    Tab 取物"
		var hint_cabin=cabin.cue(self)
		if hint_cabin:return hint_cabin
		if seat!=0:return "乘客座    Tab 车内空间    F 下车"
		if site>=0 and parts.has(false):
			var miss=garage.yard.missing(site)
			if miss>=0:return "缺少"+garage.yard.NAMES[miss]+"    F 下车检修"
			return fleet.road.service.FAULT[int(fleet.road.rows[site].fault)]+"    F 下车检修"+("后机舱" if fleet.live[site].engine_end else "前机舱")
		if parts.has(false):return "缺少"+LABELS[parts.find(false)]+"    F 下车检修"
		if fuel<=0.:return "已熄火    空格 刹车" if absf(speed)>.08 else "油箱已空    F 下车加油"
		if opened.has(true):return NAMES[opened.find(true)]+"未关    F 下车"
		if open_craft():
			if absf(speed)>.2:return ""
			var off="下艇" if ride.axles.type=="boat" else "下车"
			var box_hint="    Tab  储物" if garage.yard.cases.attached(site) else "    空尾架"
			return ("I  点火" if engine.cut else "W / S  前进倒退    A / D  转向    I  熄火")+box_hint+"    F  "+off
		if engine.cut:return "I  点火     E  开门     C  换座     Tab  储物     F  下车"
		return "W / S 前进倒车    A / D 转向    空格 刹车    I 熄火    Tab 存取    F 下车" if absf(speed)<.2 else ""
	var key=token.get_slice(":",1)
	if key=="package":return "F    从后备箱取回医疗箱" if g.slots[g.region.port.MAP.DISPATCH]=="cargo" else "F    将医疗箱固定在左侧"
	if key=="ash":return "车体仍在燃烧    无法修复，请远离"
	if key=="wreck":return "烧毁的车架    无法修复"
	if water.failed and (key=="fuel" or key=="install" or key.begins_with("seat")):return "泡水报废    可从后备箱取物"
	if key=="rack":
		if rack:return "F    取出 "+g.label(rack)
		var spare=storable(g)
		return "F    固定 "+g.label(spare) if spare else "备用油壶架    空"
	var work=garage.hint(g,self,key)
	if work:return work
	if key=="fuel":
		var id=jug(g)
		var store=g.region.stations
		if fuel>=12.:return "油箱已满    12 L"
		if not id:return "油箱 "+store.volume(fuel)+"    需要有油的汽油壶"
		var qty=store.measure(store.litres[id],12.-fuel,false)
		return "F  倒入 "+store.volume(qty)+("    Ctrl+F  半升" if qty>.5 else "")+"    油箱 "+store.volume(fuel)
	if key.begins_with("seat"):return "F    坐进驾驶位" if key=="seat0" else "F    坐进乘客座"
	var i=int(key)
	return "F    "+("关闭" if opened[i] else "打开")+NAMES[i]

func operate(g,token):
	if token!=focus(g):return
	if token.begins_with(fleet.road.service.PREFIX):fleet.road.service.operate(g,token);return
	if token.begins_with(fleet.PREFIX):fleet.operate(g,token);return
	var key=token.get_slice(":",1)
	if key=="package":g.region.port.dispatch.move_case(g);return
	if key=="rack":transfer(g);return
	if key=="ash":g.notify("燃烧中的车架    后退避开热浪");return
	if key=="wreck":g.notify("只剩烧毁的车架");return
	if water.failed and (key=="fuel" or key=="install" or key.begins_with("seat")):g.notify(hint(g,token));return
	if key=="fuel":
		var id=jug(g)
		var store=g.region.stations
		if g.lock=="reach" and id!=store.vessel:return
		if not id:g.notify(hint(g,token));return
		var qty=store.measure(store.litres[id],12.-fuel,store.portion)
		fuel+=qty;store.litres[id]-=qty;g.burden.update(g)
		g.notify("油箱 "+store.volume(fuel)+"    壶内剩 "+store.volume(store.litres[id]));return
	if garage.operate(g,self,key):return
	if key.begins_with("seat"):
		var index=int(key.right(1))
		if angles[index+2]<.9:g.notify("等车门打开");return
		cabin.board(g,self,index);return
	var n=int(key)
	opened[n]=not opened[n]
	if opened[n]:panel_sound(n,true)
	if n==0 and opened[n]:
		inspected=true
		if water.failed:g.notify("水损报废    更换部件无法恢复驾驶")
		else:g.notify("检查右下角车况，零件在东侧维修台" if parts.has(false) else "机舱完整，抬头对准机盖关闭")
	if n==1 and opened[n]:
		if g.region.port.freight.carrying or g.region.port.freight.loaded:g.notify("G 搬运木箱    F 存取下层物品    抬头关尾门")
		else:g.notify("左侧存取医疗箱，右侧放油壶，抬头关尾门" if g.region.port.dispatch.accessible(g) else "瞄准行李舱存取油壶，抬头关尾门")
	if n>=2 and opened[n]:g.notify("对准座位上车，对准门板关门")

func record():
	var data=estate().legacy_record()
	data.road=fleet.road.Archive.record(self,fleet.road.rows)
	data.side_doors=fleet.doors.record()
	data.panes=dealer.record()
	return data

func legacy_record():
	return {"xyz":[position.x,position.y,position.z],"yaw":heading,"slope":[slope.x,slope.y],
		"parts":parts.duplicate(),"doors":opened.duplicate(),"fuel":fuel,"lights":lamps,
		"seat":seat,"off":engine.cut and seat==0,"rack":rack,"metres":distance,"inspected":inspected,"driven":driven,"garage":garage.record(),"water":water.record(),"street_cars":fleet.record()}

static func number(x,lo,hi):
	return typeof(x) in [TYPE_FLOAT,TYPE_INT] and is_finite(x) and x>=lo and x<=hi

func clear_legacy_spawn(d):
	# The previous apron was empty. Resolve an existing spawn inside a new
	# collider on the parsed copy only. Do not move a valid roadside save.
	if not d.get("p") is Array or d.p.size()!=3:return
	for v in d.p:
		if not number(v,-10000.,10000.):return
	var p=Vector3(d.p[0],d.p[1],d.p[2])-base
	if absf(p.y)>2.2:return
	if Rect2(12.61,4.35,2.78,5.3).has_point(Vector2(p.x,p.z)) or Rect2(18.6,3.85,2.8,6.3).has_point(Vector2(p.x,p.z)):
		d.p=[base.x+16.4,base.y+.03,base.z+10.6]
	elif Rect2(-15.7,1.2,3.4,5.6).has_point(Vector2(p.x,p.z)):
		d.p=[base.x-14.,base.y+.03,base.z+7.25]

func adapt(d):
	if d.version==3:
		if d.has("motor"):return false
		clear_legacy_spawn(d)
		return true
	if not d.get("scene") is Dictionary or not d.scene.get("drops") is Dictionary:return false
	var drops=d.scene.drops
	if not d.has("motor"):
		if "rack" in d.items.values():return false
		clear_legacy_spawn(d)
		for id in IDS:
			if id in d.items or id in drops:return false
		for i in 3:
			var p=bench[i]
			d.items[IDS[i]]="world";drops[IDS[i]]=[p.x,p.y,p.z]
		return garage.adapt(d)
	var m=d.motor
	if not m is Dictionary or not m.has_all(["xyz","yaw","slope","parts","doors","fuel","lights","seat","metres","inspected","driven"]):return false
	if not dealer.valid(m.get("panes",[])):return false
	if not m.get("rack") is String:return false
	if m.rack:
		if not m.rack.begins_with("petrol_") or d.items.get(m.rack)!="rack":return false
	if d.items.values().count("rack")!=int(m.rack!=""):return false
	if not m.xyz is Array or m.xyz.size()!=3 or not m.slope is Array or m.slope.size()!=2:return false
	if not number(m.xyz[0],-8000.,8000.) or not number(m.xyz[1],PLAN.SEA-4.2,2500.) or not number(m.xyz[2],-7000.,6750.):return false
	if not number(m.slope[0],-.445,.445) or not number(m.slope[1],-.365,.365) or not number(m.yaw,-3.142,3.142):return false
	if not number(m.fuel,0.,12.) or not number(m.metres,0.,1.e8) or not number(m.seat,-1,3) or m.seat!=int(m.seat):return false
	if not m.inspected is bool or not m.driven is bool or not m.lights is bool:return false
	if not m.parts is Array or m.parts.size()!=6 or not m.doors is Array or m.doors.size()!=6:return false
	for value in m.parts+m.doors:
		if not value is bool:return false
	if not water.valid(m,not d.has("river_valley")) or not fleet.valid(m.get("street_cars",[])):return false
	if not fleet.road.Archive.valid(self,d) or not fleet.doors.valid(m):return false
	if not m.get("off",false) is bool or (m.get("off",false) and m.seat!=0):return false
	var legacy=not m.has("garage")
	if not garage.adapt(d):return false
	var pos=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
	if m.metres>0. and not m.driven:return false
	if pos.distance_to(base+Vector3(14.,.008,7.))>m.metres+.2:return false
	if m.seat>=0:
		if not d.get("p") is Array or d.p.size()!=3 or d.get("active")!="" or d.get("stance")!=0:return false
		var tr=Transform3D(Basis.from_euler(Vector3(m.slope[0],m.yaw,m.slope[1])),pos)
		if (tr*SEATS[int(m.seat)]).distance_to(Vector3(d.p[0],d.p[1],d.p[2]))>.15:return false
	if legacy:garage.make_room(d)
	return true

func restore(g,d):
	cabin.clear(g)
	engine.reset()
	ride.rest();ride.marks.reset()
	contacts.reset()
	fleet.road.clear(fleet)
	dealer.restore(d.get("motor",{}).get("panes",[]))
	garage.restore(d)
	fleet.restore(d.get("motor",{}))
	position=base+Vector3(14.,.008,7.)
	heading=PI;slope=Vector2.ZERO;steer=0.;roll=0.;speed=0.;fuel=0.;distance=0.
	opened=CLOSED.duplicate();parts=START_PARTS.duplicate()
	inspected=false;driven=false;lamps=false;seat=-1;yaw_offset=0.;rack=""
	if d.has("motor"):
		var m=d.motor
		position=Vector3(m.xyz[0],m.xyz[1],m.xyz[2]);heading=m.yaw;slope=Vector2(m.slope[0],m.slope[1])
		parts=m.parts.duplicate();opened=m.doors.duplicate();fuel=m.fuel;distance=m.metres
		inspected=m.inspected;driven=m.driven;lamps=m.lights;rack=m.rack
		if m.seat>=0:
			attach(g,int(m.seat));yaw_offset=wrapf(g.yaw-heading,-PI,PI)
			engine.mounted(self,m.get("off",false))
	water.restore(self,d.get("motor",{}))
	load_rack(g)
	garage.redraw(self)
	for i in 6:angles[i]=panel_limit(i)
	sync_body()
	fleet.road.restore(g,self,d.get("motor",{}))
