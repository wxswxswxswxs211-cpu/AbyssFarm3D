extends Control

# Two analog instruments. Cache both cast faces in a separate canvas item.
const Pixel=preload("res://pixel.gd")
const PAPER=Color("f2efe8")
const DIM=Color("aab0b8")
const SILVER=Color("e5e6e4")
const SPEED_END=100.
const RPM_END=8000.
const RED=Color("df7064")
const AXLES=[Vector2(72,73),Vector2(252,73)]
var kmh=0
var rev=0
var gear="N"
var litres=0
var lamps=false
var issue=""
var trip=0

func _init():
	name="DrivingInstruments"
	size=Vector2(324,152)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var face=Node2D.new()
	face.show_behind_parent=true
	add_child(face)
	face.draw.connect(engrave.bind(face))

func read(car):
	var k=roundi(absf(car.speed)*3.6)
	var r=roundi(car.rpm/10.)*10
	var g="R" if car.gear<0 else "D"+str(car.gear) if car.gear else "N"
	var f=clampi(ceili(car.fuel*10.),0,120)
	var msg=["","副驾","后左","后右"][car.seat] if car.seat>0 else ""
	if false in car.parts:msg="检修"
	elif car.opened.has(true):msg="舱盖"
	elif car.cabin.open_index(car)>=0:msg="车门"
	elif f==0:msg="缺油"
	elif car.engine.cut:msg="熄火"
	if car.water.stage()>=2 or (not msg and car.water.stage()):msg=car.water.instrument()
	var dist=floori(car.distance*.01)
	if k==kmh and rev==r and gear==g and litres==f and lamps==car.lamps and issue==msg and trip==dist:return
	kmh=k;rev=r;gear=g;litres=f;lamps=car.lamps;issue=msg;trip=dist
	queue_redraw()

static func legend(c,point,s,tint,px=12):
	Pixel.print_line(c,s,(point+Vector2(-40,px*.33)).round(),px,tint,80,HORIZONTAL_ALIGNMENT_CENTER)

static func ray(f:float):
	return Vector2.from_angle(deg_to_rad(140.+260.*clampf(f,0.,1.)))

static func plate(c,x,y,w,h,tint):
	c.draw_rect(Rect2(x,y,w,h),tint)

static func engrave(c):
	# Bridge behind the two dials, with one inset gearbox window.
	plate(c,72,34,180,100,Color("0c0d0f"))
	plate(c,72,35,180,1,Color("aaadb2"))
	plate(c,72,36,180,96,Color("3c4045"))
	plate(c,72,39,180,90,Color("23262b"))
	plate(c,146,57,32,32,Color("606469"))
	plate(c,146,56,32,32,Color("111316"))
	plate(c,90,111,140,30,Color("131419"))
	var rng=RandomNumberGenerator.new()
	rng.seed=598
	for index in 2:
		var p=AXLES[index]
		c.draw_circle(p+Vector2(0,4),71,Color("070908ce"))
		c.draw_circle(p,71,Color("101216"))
		c.draw_circle(p,69,Color("596066"))
		c.draw_arc(p,69.,PI*1.06,PI*1.81,51,Color("b6bec3"),1.5,true)
		c.draw_arc(p,68,PI*.92,PI*1.84,64,Color("d3d5d9"),1.5)
		c.draw_arc(p,66,PI*.2,PI*.9,64,Color("97999e"),1.5)
		for i in 125:
			var a=rng.randf()*TAU
			c.draw_arc(p,rng.randf_range(65.,68.),a,a+rng.randf_range(.01,.09),3,Color("e3e1d933") if i%3 else Color("10131b62"),.85)
		c.draw_circle(p,65,Color("0a0b0c"))
		c.draw_circle(p,63,Color("34373d"))
		c.draw_circle(p,62,Color("13171b"))
		c.draw_arc(p,60,PI*.9,PI*1.92,60,Color("111317"),4.)
		c.draw_circle(p,35,Color("1e2125"))
		c.draw_arc(p,61,PI*1.17,PI*1.75,38,Color("b6c4d01c"),1.)
		if index==1:c.draw_arc(p,57,deg_to_rad(348.),deg_to_rad(400.),26,Color("913932"),4.)
		var steps=40 if index else 50
		for i in steps+1:
			var dir=ray(float(i)/steps)
			var major=i%5==0
			var col=RED if index and i>=32 else PAPER if major else DIM
			c.draw_line(p+dir*56.5,p+dir*(49. if major else 53.),col,2. if major else 1.,true)
			if major:legend(c,p+dir*39.,str(i/5 if index else i*2),col)
		plate(c,p.x-23,p.y+17,46,24,Color("52565e"))
		plate(c,p.x-23,p.y+16,46,24,Color("101216"))
		legend(c,p+Vector2(0,49),"RPM ×1k" if index else "km/h",DIM)
		for x in [-1,1]:
			var b=p+Vector2(x*28,51)
			c.draw_circle(b,2.7,Color("070907"))
			c.draw_circle(b,1.8,Color("706c5f"))
			c.draw_line(b-Vector2(1,1),b+Vector2(1,1),Color("22201e"),1.)

func hand(p,ratio):
	var d=ray(ratio)
	var n=d.orthogonal()
	draw_line(p+Vector2(0,2),p+d*49.+Vector2(0,2),Color("0b0f0dbe"),3.)
	draw_colored_polygon(PackedVector2Array([p-d*10.+n*2.,p+d*49.+n*.6,p+d*49.-n*.6,p-d*10.-n*2.]),RED)
	draw_line(p,p+d*48.,SILVER,.82,true)
	draw_circle(p,7,Color("0a0c0e"))
	draw_circle(p,5,Color("8f949a"))
	draw_circle(p,4,Color("262a30"))
	draw_circle(p+Vector2(-1,-1),1.4,Color("afb4ba"))

func _draw():
	hand(AXLES[0],kmh/SPEED_END)
	hand(AXLES[1],rev/RPM_END)
	legend(self,AXLES[0]+Vector2(0,28),str(kmh),PAPER,24)
	legend(self,AXLES[1]+Vector2(0,28),str(rev),SILVER,12)
	legend(self,Vector2(162,72),gear,SILVER,24)
	var ink=Color("bfd2ea") if lamps else Color("50545c")
	draw_arc(Vector2(163,47),4,-PI*.5,PI*.5,9,ink,1.6)
	draw_line(Vector2(163,43),Vector2(163,51),ink,1.5)
	for y in [44,47,50]:draw_line(Vector2(160,y),Vector2(155,y+1),ink,1.2)
	var distance="%.1fkm"%(trip*.1) if trip<1000 else "%dkm"%(trip/10)
	legend(self,Vector2(162,99),issue if issue else distance,RED if issue else DIM)
	var tone=RED if litres<=10 else SILVER if litres<=30 else PAPER
	# Fuel pump with hose, partial marks and tenths of a litre.
	plate(self,122,121,8,11,tone)
	plate(self,123,122,6,4,Color("101310"))
	plate(self,121,132,10,1,tone)
	draw_polyline(PackedVector2Array([Vector2(129,128),Vector2(133,130),Vector2(133,123),Vector2(131,121)]),tone,1.)
	for i in 10:
		plate(self,138+i*3,123,2,8,Color("46474e"))
		var level=ceili(clampf((litres-i*12)/12.,0.,1.)*8.)
		if level:plate(self,138+i*3,131-level,2,level,tone)
	legend(self,Vector2(187,127),"%.1fL"%(litres*.1),tone)
