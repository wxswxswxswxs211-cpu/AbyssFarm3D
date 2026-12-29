extends Control
# The mechanic's card belongs to the open bonnet in reach, never to the
# previous driver. A visible vehicle across a wall cannot win this test.
const FontFace=preload("res://pixel.gd")
const INK=Color("111419ee")
const LIP=Color("bdc1c2")
const TEXT=Color("eeeae3")
const DIM=Color("a3a7a7")
const FAULT=Color("e59587")
const LINE=Color("a1acb230")
const TYRES=["左前","右前","左后","右后","尾左","尾右"]
const LABELS=["动力总成","散热器","蓄电池","火花塞","冷却液"]
var site=-1
var title=""
var summary=""
var motor=""
var fuel=0
var state=[]
var bad=false

func _init():
	name="RoadsideInspection"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(266,196)
	position=Vector2(1062,472)
	hide()

func read(g):
	var m=g.motor
	var yard=m.garage.yard
	var car=null
	var distance=9.1
	var eye=g.eye()
	if m.seat<0:
		for slot in m.fleet.state:
			var entry=m.fleet.live.get(slot)
			if not entry or not m.fleet.opened(entry,entry.engine_end):continue
			var where=m.fleet.matrix(entry)*yard.mounts(entry)[0]
			var d=where.distance_squared_to(eye)
			if d>distance or -g.cam.global_basis.z.dot(g.cam.position.direction_to(where))<.55:continue
			if not g.cast(eye,where,[entry.body]).is_empty():continue
			distance=d;car=entry
	visible=car!=null
	if not visible:return
	var id=car.slot
	var r=m.fleet.road.status(id)
	var components=yard.config(id)
	var broken=r.water.wreck or r.fault!=0 or "" in components
	var status="水损报废" if r.water.wreck else m.fleet.road.service.FAULT[int(r.fault)] if r.fault else ("缺少"+yard.NAMES[components.find("")] if broken else "管线正常")
	var level=roundi(10.*r.fuel)
	if id==site and state==components and summary==status and fuel==level:return
	site=id;state=components.duplicate();fuel=level
	bad=broken;summary=status
	title=m.fleet.label(car.model)
	motor=["I4","V6","V8","V12"][yard.power(site)]
	queue_redraw()

func plate(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func label(x,y,s,tint=TEXT,px=13):
	FontFace.print_line(self,s,Vector2(x,y),px,tint)

func _draw():
	if site<0 or state.is_empty():return
	plate(0,0,266,196,INK)
	plate(0,0,266,2,LIP)
	plate(0,2,266,33,Color("292e31eb"))
	plate(13,11,2,14,FAULT if bad else LIP)
	label(24,25,title,TEXT,16)
	label(197,24,"N°  %03d"%(site+1),DIM,13)
	label(14,56,summary,FAULT if bad else LIP)
	label(187,56,"%.1f  L"%(fuel*.1),TEXT if fuel>0 else FAULT)
	plate(13,66,240,1,LINE)
	plate(145,76,1,107,LINE)
	var count=0
	for i in 5:
		var good=state[i]!=""
		var y=88+21*i
		label(14,y,LABELS[i],DIM)
		label(94,y,(motor if i==0 else "在位") if good else "缺件",TEXT if good else FAULT)
	var wheels=state.size()-5
	if wheels==0:
		label(161,107,"舷外机",TEXT)
		label(161,135,"水面推进",DIM)
		return
	for i in wheels:
		var ready=state[i+5]!=""
		var x=157+(i%2)*52
		var y=74+(i/2)*29 if wheels==6 else 86+(i/2)*36
		plate(x,y,38,28,Color("282d31") if ready else Color("593230"))
		plate(x,y+26,38,2,LIP if ready else FAULT)
		label(x+7,y+18,(["前轮","后轮"][i] if wheels==2 else TYRES[i]),TEXT if ready else FAULT,12)
		if ready:count+=1
	label(159,174,"轮胎   %d / %d"%[count,wheels],TEXT if count==wheels else FAULT)
