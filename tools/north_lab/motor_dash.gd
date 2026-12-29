extends RefCounted
# Compact instrument cluster. All positions use the journal's 1366 x 768 plane.
# The vehicle plan always points up, so near/far tyres never swap with yaw.
var panel:Control
var dials=preload("res://motor_dials.gd").new()

var sheet=preload("res://bay_card.gd").new()

func setup(j):
	j.hud.add_child(sheet)
	panel=Cluster.new()
	panel.name="VehicleCondition"
	panel.size=Vector2(254,112)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	j.hud.add_child(panel)
	j.hud.add_child(dials)
	dials.hide()
	panel.hide()

func tick(j):
	var g=j.game
	var car=g.motor
	if j.hud.visible:sheet.read(g)
	else:sheet.hide()
	dials.visible=j.hud.visible and car.seat>=0
	panel.visible=j.hud.visible and not sheet.visible and car.seat<0 and (
		is_instance_valid(car.body) and car.opened[0]
		and g.pawn.position.distance_squared_to(car.position)<=4.4*4.4)
	if not panel.visible and not dials.visible:return
	if dials.visible:
		dials.position=Vector2(1005,521)
		dials.read(car)
		return
	panel.position=Vector2(1074,560)
	panel.read(car)

class Cluster extends Control:
	const Pixel=preload("res://pixel.gd")
	const INK=Color("11161bea")
	const PAPER=Color("efeeeb")
	const FADE=Color("abaeb5")
	const GOOD=Color("c7ccd3")
	const LIT=Color("e2dcd3")
	const BAD=Color("da7979")
	const TYRES=["左前","右前","左后","右后"]
	var model=""
	var wrecked=false
	var litres=-1
	var parts=0
	var open=0
	var lamps=false

	func mask(flags):
		var value=0
		for i in 6:
			if flags[i]:value|=1<<i
		return value

	func read(car):
		var amount=clampi(ceili(car.fuel*10.),0,120)
		var fitted=mask(car.parts)
		var leaves=mask(car.opened)
		var engine=car.garage.code(car)
		if model==engine and litres==amount and parts==fitted and open==leaves and lamps==car.lamps and wrecked==car.water.failed:return
		wrecked=car.water.failed
		model=engine
		litres=amount
		parts=fitted;open=leaves;lamps=car.lamps
		queue_redraw()

	func text(s,x,y,col:=PAPER,px:=12):
		Pixel.print_line(self,s,Vector2(x,y),px,col)

	func box(x,y,w,h,tint):
		draw_rect(Rect2(x,y,w,h),tint)

	func has(i):
		return (parts & (1<<i))!=0

	func ajar(i):
		return (open & (1<<i))!=0

	func plan():
		# Cut corners and dark glass break up the wagon's roof and bonnet.
		var body=Color("70757b")
		var glass=Color("292d35")
		box(20,18,32,76,body)
		box(23,15,26,82,body)
		box(22,19,28,12,LIT if ajar(0) else Color("858d95"))
		box(23,33,26,10,glass)
		box(26,45,20,26,Color("9097a0"))
		box(23,73,26,13,glass)
		box(22,89,28,4,LIT if ajar(1) else FADE)
		for i in 4:
			var right=i%2
			var x=53 if right else 12
			var y=24 if i<2 else 75
			var d=1 if right else -1
			box(x,y,7,14,GOOD if has(i+2) else BAD)
			if not has(i+2):box(x+2,y+2,3,10,INK)
			var a=Vector2(51 if right else 21,41 if i<2 else 58)
			var b=a+Vector2(9*d if ajar(i+2) else 0,13)
			draw_line(a,b,LIT if ajar(i+2) else glass,3.)
		for x in [22,43]:
			box(x,14,7,3,LIT if lamps else FADE)
			box(x,94,7,3,Color("854e43"))

	func _draw():
		box(0,0,254,112,INK)
		box(0,0,254,1,Color("c6cbd37a"))
		box(71,10,1,92,Color("a8b1bd4d"))
		box(0,0,3,112,BAD if wrecked else PAPER)
		plan()
		var count=0
		var missing=[]
		for i in 4:
			if has(2+i):count+=1
			else:missing.append(TYRES[i])
		text("机舱",82,30,PAPER,24)
		text("水损报废" if wrecked else "检修",132,29,BAD if wrecked else FADE,12)
		var n=count+int(has(0))+int(has(1))
		text("%d / 6 件"%n,184,28,GOOD if n==6 else LIT)
		var fuel_color=BAD if litres<=10 else LIT if litres<=30 else GOOD
		text("汽油",82,50,FADE)
		text("%.1f / 12 L"%(litres*.1),121,50,fuel_color)
		for j in 12:
			var x=82+13*j
			box(x,57,11,5,Color("43484e"))
			var level=clampi(litres-j*10,0,10)
			if level:box(x,57,ceili(1.1*level),5,fuel_color)
		text(model if model else "发动机",82,80,GOOD if has(0) else BAD)
		text("散热器",133,80,GOOD if has(1) else BAD)
		text("轮胎 %d/4"%count,184,80,GOOD if count==4 else BAD)
		if count<4:text("缺轮  "+" ".join(missing),82,100,BAD)
		elif not has(0) or not has(1):
			text("缺少  "+("发动机  " if not has(0) else "")+("散热器" if not has(1) else ""),82,100,BAD)
		elif litres==0:text("缺油，请补充汽油",82,100,BAD)
		else:text("部件齐全",82,100,GOOD)
