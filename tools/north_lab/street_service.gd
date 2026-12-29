extends RefCounted
const Sites=preload("res://road_sites.gd")
const PREFIX="motor:street:"
const FIX=["检查点火和水管","接回点火线","紧固水管卡扣"]
const FAULT=["管线正常","点火线脱落","冷却水管松动"]

func key(slot,action):return PREFIX+str(slot)+":"+action

func points(car,eye,opened,doors):
	var options=[]
	if car.has("layout"):
		var d=car.layout
		if opened:options.append(["fix",d.bays[0][0]])
		if eye.x<.0:options.append(["fuel",d.fuel])
		if absf(eye.x)>=d.size.x*.42 or d.doors.is_empty():doors.choices(car,eye,options)
		return options
	if opened:
		var end=-1. if not car.engine_end else 1.
		if eye.z*end>1.26 and absf(eye.x)<1.57:
			options.append(["fix",Vector3(0.,.69,1.65*end)])
	if absf(eye.x)>=.86 and absf(eye.z)<2.18:
		var width=.96 if car.model=="car" else .82
		if eye.x<0. and eye.z>.38:options.append(["fuel",Vector3(-width,.754,1.41)])
		if absf(eye.z)<=1.76:doors.choices(car,eye,options)
	return options

func focus(g,fleet,car,score):
	var tr=fleet.matrix(car)
	var local=tr.affine_inverse()*g.eye()
	var result=[]
	if local.y<.096 or local.y>2.76:return result
	var hood=fleet.opened(car,car.engine_end)
	var options=points(car,local,hood,fleet.doors)
	g.motor.garage.yard.add_targets(g,car,options,local,hood)
	for choice in options:
		var to=tr*choice[1]
		if g.eye().distance_squared_to(to)>6.662:continue
		var aim=-g.cam.global_basis.z.dot(g.cam.position.direction_to(to))
		# Screen-space aperture on the handle. Looking level over the roof
		# must leave F available for item inspection, even on a view switch.
		var offset=to-g.cam.position
		if aim<=score or offset.cross(g.cam.global_basis.z).length()>(.316 if g.first else .472):continue
		if g.first and -g.cam.global_basis.z.dot(g.eye().direction_to(to))<.893:continue
		if g.cast(g.eye(),to,[car.body]):continue
		result=[key(car.slot,choice[0]),aim]
		score=aim
	return result

func stamp(type,row):
	return type+"    "+FAULT[int(row.fault)]+"    %.1f L"%row.fuel

func problem(m,slot):
	if m.fleet.road.status(slot).water.wreck:return "进水报废    仅能取物"
	return ""

func hint(g,token):
	var m=g.motor
	var fleet=m.fleet
	var slot=int(token.get_slice(":",2))
	if not fleet.live.has(slot):return ""
	var dead=problem(m,slot)
	if dead:return dead
	var action=token.get_slice(":",3)
	var car=fleet.live[slot]
	var row=fleet.road.status(slot)
	var model=fleet.label(car.model)
	if action.begins_with("bay"):return m.garage.yard.hint(g,slot,int(action.substr(3)))
	var missing=m.garage.yard.missing(slot)
	if missing>=0 and action=="fix":return "缺少"+m.garage.yard.NAMES[missing]+"    手持对应零件，瞄准安装位按 F"
	if missing>=0:model+="    缺"+m.garage.yard.NAMES[missing]
	if action=="fix":return "F    "+FIX[int(row.fault)]+"    "+stamp(model,row)
	if action=="fuel":
		if row.fuel>=12.:return "油箱已满    12 L"
		return ("F    加油    Ctrl+F 半升" if m.jug(g,row.fuel) else "需要装有汽油的油壶")+"    %.2f L / 12 L"%row.fuel
	if action.begins_with("door"):
		var index=int(action.right(1))
		var side=["左前门","右前门","左后门","右后门"][index]
		if Sites.seats(slot)==2:side="左门" if index==0 else "右门"
		return "F    "+("关闭" if fleet.doors.has(slot,index) else "打开")+model+" · "+side+"    "+FAULT[int(row.fault)]
	if Sites.seats(slot)==1:return "F    "+("登艇" if car.layout.category=="boat" else "骑上")+"  "+stamp(model,row)
	var seat="驾驶位" if action=="seat0" else ("副驾" if action=="seat1" else "后排")
	return "F    坐进"+seat+"    "+stamp(model,row)

func operate(g,token):
	var m=g.motor
	var fleet=m.fleet
	var slot=int(token.get_slice(":",2))
	var action=token.get_slice(":",3)
	if not fleet.live.has(slot):return
	var car=fleet.live[slot]
	var dead=problem(m,slot)
	if dead:g.notify(dead);return
	var row=fleet.road.status(slot)
	if action.begins_with("bay"):
		m.garage.yard.operate(g,m,car,int(action.substr(3)));return
	if action=="fuel":
		var id=m.jug(g,row.fuel)
		var store=g.region.stations
		if g.lock=="reach" and id!=store.vessel:return
		if not id:g.notify(hint(g,token));return
		var qty=store.measure(store.litres[id],12.-row.fuel,store.portion)
		row.fuel+=qty;store.litres[id]-=qty
		fleet.road.rows[slot]=row;g.burden.update(g)
		g.notify("油箱 "+store.volume(row.fuel)+"    壶内剩 "+store.volume(store.litres[id]));return
	if action=="fix":
		if not fleet.opened(car,car.engine_end) or car.angles[car.engine_end]<.8:g.notify("稍等机盖升起");return
		var missing=m.garage.yard.missing(slot)
		if missing>=0 and not row.fault:
			g.notify("缺少"+m.garage.yard.NAMES[missing]+"    手持零件对准安装位按 F");return
		if not row.fault:g.notify("点火正常，冷却水管牢固    油箱 %.2f L"%row.fuel);return
		var action_name=FIX[int(row.fault)]
		row.fault=0;fleet.road.rows[slot]=row
		fleet.sound(fleet.center(car,car.engine_end),false,.74)
		g.notify("已"+action_name+"    关好舱盖后从左侧上车");return
	if action.begins_with("door"):
		var i=int(action.right(1))
		fleet.doors.toggle(fleet,car,i)
		if fleet.doors.has(slot,i):g.notify("对准座位上车，对准门把手关门")
		return
	if action.begins_with("seat"):
		if Sites.seats(slot)>1 and fleet.doors.angle(car,int(action.right(1)))<.853:g.notify("等车门打开");return
		if fleet.state.has(slot) or car.angles.max()>.015:
			g.notify("先关好前后舱盖");return
		fleet.road.mount(g,m,slot,int(action.right(1)))

func damage(m,speed):
	if m.site<0 or speed<8.2 or m.water.failed or m.parts.has(false):return false
	var index=1 if speed>12. else 0
	m.parts[index]=false
	m.fleet.road.rows[m.site].fault=index+1
	return true
