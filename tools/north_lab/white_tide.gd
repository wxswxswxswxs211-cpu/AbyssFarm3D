extends RefCounted
# White Tide, in the sea cut north of the cold harbour. All dimensions are
# scene coordinates. The only open buildings are the gate and refuge.
const A=Vector3(5720.,-5.,-3990.)
const C=Vector2(5720.,-3990.)
const LOT=Rect2(-166.,-129.,332.,258.)
const GATE=Rect2(-25.,125.,14.,10.)
const PORCH=Rect2(-13.,119.,26.,13.)
const OFFICE=Rect2(32.,75.,21.,13.)
const HALL=Rect2(-119.,-6.,100.,34.)
const FAN=Vector3(51.,19.1,-28.)
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const Cast=preload("res://works_shell.gd")
const Props=preload("res://coast_props.gd")
const Ash=preload("res://ash_fire.gd")
const Builder=preload("res://works_ground.gd")
var columns=Ash.new()
# Physical locations on the two shelter desks and their side cabinets.
const STOCK={
	"mask_gate":["mask",A+Vector3(-21.416,1.04,128.37)],
	"pet_gate":["pet",A+Vector3(-14.722,.999,130.24)],
	"mask_aid":["mask",A+Vector3(48.968,.999,81.74)],
	"kit_aid":["kit",A+Vector3(36.754,1.04,79.381)],
	"meds_aid":["pills",A+Vector3(38.102,1.04,79.381)]
}
var dust=preload("res://white_dust.gd").new()
var incident=preload("res://white_break.gd").new()
var root
var smoke=[]
var clock=.0
var iron
var lime
var stone
var dark
var oxide
var copper
var offwhite
var blue
var window
var zinc
var frame
var black
var glow
var bulb
var warm
var fracture
var p
var cost=0

static func xz(point):return Vector2(point.x,point.z)-C

static func paved(point):
	var q=xz(point)
	return LOT.has_point(q) or (absf(q.x)<46. and q.y>127. and q.y<174.)

func inside(point):
	if not root:return false
	var q=xz(point)
	return (GATE.grow(-.24).has_point(q) and point.y<A.y+3.13) or (OFFICE.grow(-.26).has_point(q) and point.y<A.y+3.754)

func shade(point):
	return inside(point) or (root and PORCH.has_point(xz(point)) and point.y<A.y+6.47)

func roofs(out,pt):
	if not root or pt.distance_squared_to(C)>370.*370.:return
	for r in [GATE,PORCH,OFFICE]:out.append(Rect2(C+r.position,r.size))

func stream(g,pt):
	var distance=pt.distance_squared_to(C)
	if root and distance>1330.*1330.:
		hush();smoke.clear();incident.unload()
		root.free();root=null;p=null;fracture=null
	elif not root and distance<1210.*1210.:make(g)

func section(label):
	if p:p.finish()
	p=Props.new()
	root.add_child(p)
	p.setup(root.get_parent())
	p.name=label

func make(g):
	var start=Time.get_ticks_usec()
	root=Node3D.new()
	root.name="WhiteTide"
	g.zone.add_child(root)
	root.position=A
	var paint=g.zone
	iron=paint.surf("494844","steel")
	lime=paint.surf("d6cebb","lime")
	stone=paint.surf("a19e94","concrete")
	dark=paint.surf("51504c","aggregate")
	oxide=paint.surf("9f4934","steel")
	copper=paint.surf("936242","brick")
	offwhite=paint.surf("d6ceba","enamel")
	blue=paint.surf("526e70","oil")
	window=paint.surf("354448","zinc")
	zinc=paint.surf("8a8881","zinc")
	frame=paint.surf("393a39","steel")
	black=paint.surf("242526","ash")
	glow=paint.surf("f35823","",true)
	bulb=paint.surf("ffce81","",true)
	warm=paint.surf("b49764","zinc")
	section("WestTowers")
	var cast=Cast.new()
	cast.drum(p,Vector3(-118.,0.,-62.),false,stone,frame)
	cast.drum(p,Vector3(-43.,0.,-78.),true,stone,frame)
	cast.stack(p,Vector3(10.,.0,-64.),iron,glow)
	p.tube(Vector3(10.,.792,-64.),6.721,2.25,dark,true)
	section("TurbineHall")
	warehouse()
	section("UnitThree")
	ruin(g,cast)
	var yard=Builder.new()
	yard.dress(self,g)
	p.finish()
	for body in root.find_children("*","StaticBody3D",true,false):body.force_update_transform()
	cost=Time.get_ticks_usec()-start

func warehouse():
	# A long northern-light shed with sawtooth monitors, brick piers,
	# metal shutters and a darker, glazed strip carried around the end.
	var a=Vector3(-69.,.0,11.)
	p.box(a+Y*8.315,Vector3(100.,17.04,34.),copper,"stone")
	p.box(a+Y*.893,Vector3(100.42,2.125,34.49),dark)
	p.box(a+Y*16.858,Vector3(100.76,.41,34.68),stone)
	p.box(a+Y*17.122,Vector3(101.129,.254,35.135),iron)
	for j in 12:
		var x=-45.8333+8.333333*j
		for side in [1.,-1.]:
			var q=a+Vector3(x,0.,17.015*side)
			p.box(q+Y*11.48,Vector3(7.741,8.26,.073),window)
			for k in 4:
				for r in 3:
					var pane=q+Vector3(-2.887+k*1.921,8.706+r*2.771,.057*side)
					var tint=(j*13+k*23+r*7)%23
					p.box(pane,Vector3(1.831,2.646,.059),black if tint<3 else warm if tint==4 else blue if tint<8 else window)
					if tint<6:p.strut(pane-Vector3(.872,1.19,-.059*side),pane+Vector3(.891,1.28,.059*side),.063,frame)
			for h in [7.25,10.08,12.856,15.73]:
				p.box(q+Vector3(.0,h,side*.096),Vector3(8.25,.15,.185),stone)
			p.box(q+Vector3(-4.09,8.839,.209*side),Vector3(.559,15.986,.551),stone)
			if j in [1,5,9]:
				p.box(q+Y*3.509,Vector3(5.941,7.019,.401),frame)
				p.box(q+Y*3.152,Vector3(5.517,6.276,.493),blue)
				for k in 12:p.box(q+Y*(.357+k*.492),Vector3(5.557,.038,.538),iron)
				p.box(q+Vector3(.0,6.903,.62*side),Vector3(6.626,.185,1.694),zinc)
				if side>0.:
					p.sign_text("0"+str(j+1),q+Vector3(.0,4.61,.29),1.551)
					p.lamp(q+Vector3(.0,6.57,1.427),"ffbb83",11.,2.26)
					p.box(q+Vector3(.0,6.719,1.214),Vector3(1.192,.183,.239),bulb)
		for s in [-1.,1.]:
			var axis=Basis(Z,.236*s)
			p.bucket(zinc).append(Transform3D(axis.scaled_local(Vector3(4.39,.253,29.426)),a+Vector3(x-2.046*s,17.596,0.)))
		p.box(a+Vector3(x,17.65,.0),Vector3(5.062,.865,29.164),window)
	for side in [-1.,1.]:
		var edge=a+X*(50.12*side)
		p.box(edge+Y*11.24,Vector3(.494,8.35,32.06),window)
		for j in 10:p.box(edge+Vector3(.0,8.637,-15.3+3.4*j),Vector3(.62,16.,.32),stone)
		for h in [7.256,10.096,12.894,15.789]:p.box(edge+Y*h,Vector3(.569,.188,31.991),offwhite)
		p.box(edge+Y*4.12,Vector3(.504,2.644,22.851),blue)
		p.sign_text("ЭНЕРГОБЛОК   03",edge+Vector3(side*.301,4.12,0.),1.572,"e9ddbd",PI*.5*side)

func ruin(g,cast):
	var dome=Vector3(54.,.0,-39.)
	fracture=cast.shell(p,dome,Cast.ROUND,43,2,"TornRotunda")
	p.drum_body(dome+Y*13.,23.842,27.44,Basis.IDENTITY)
	p.tube(dome+Y*2.62,24.152,5.702,dark)
	p.tube(dome+Y*5.313,24.62,.32,frame)
	for i in 30:
		var v=cast.radial(i,30)
		var h=20.41+cos(i*1.27)*1.42
		var here=dome+v*23.944
		p.box(here+Y*(h*.5),Vector3(.683,h,.714),stone,"",i*TAU/30.)
		p.box(here+Y*16.671,Vector3(4.436,3.846,.152),black if i%7<2 else window,"",i*TAU/30.)
		if i%3==1:p.strut(here+Y*2.,here+Y*21.427,.336,oxide)
	for i in 16:
		var base=cast.radial(i,16)
		var here=dome+base*20.551+Y*(23.+cos(i)*3.2)
		var end=dome+base*(16.4+8.494*sin(i*4.85))+Y*(36.+6.8*cos(i*1.316))+X*sin(i)*4.7
		p.strut(here,end,.641,iron)
		p.strut(here+X*.96,end+X*1.11,.181,oxide)
		p.strut(here+X*.96,end,.164,iron)
	for k in 2:
		var pad=Vector3(18.+60.*k,0.,1.68)
		p.box(pad+Y*6.,Vector3(35.,12.364,28.),stone,"stone")
		p.box(pad+Y*.82,Vector3(35.49,2.,28.613),dark)
		p.box(pad+Y*12.107,Vector3(35.612,.27,28.723),frame)
		p.box(pad+Y*7.637,Vector3(35.108,6.228,28.311),blue)
		for j in 9:
			var col=pad+Vector3(-16.15+4.*j,6.123,14.203)
			p.box(col,Vector3(.524,12.217,.499),stone)
			if j<8:
				p.box(col+X*2.+Y*1.94,Vector3(3.453,3.99,.153),black if j%4==0 else window)
				p.box(col+X*2.+Y*1.586,Vector3(3.579,.16,.245),iron)
		p.box(pad+Y*1.884+Z*14.261,Vector3(3.495,3.774,.141),blue)
		p.box(pad+Y*4.152+Z*14.734,Vector3(5.618,.211,1.92),iron)
		for j in 7:
			var joint=pad+Vector3(-17.1+j*5.667,12.132,11.228)
			var lean=joint+Vector3(sin(j)*1.82,5.+5.449*absf(sin(j+k)),cos(j*2.624)*3.)
			p.strut(joint,lean,.312,iron)
			p.strut(lean,lean-Z*15.,.23,frame)
			p.strut(joint+X*4.763,lean,.146,oxide)
	# The central breach remains open to the sky. Tumbled sheets lead
	# from the bright throat down to the spill apron, off the main road.
	var rng=RandomNumberGenerator.new();rng.seed=81243
	for i in 143:
		var span=rng.randf_range(.34,2.8)
		var t=rng.randf()
		var at=Vector3(rng.randf_range(35.64,60.265),12.86*pow(t,2.)-.3,24.02-t*41.7)
		var basis=Basis.from_euler(Vector3(rng.randf_range(-.71,.72),rng.randf_range(-2.,2.),rng.randf_range(-.59,.59)))
		p.bucket([dark,iron,black,stone,black][i%5]).append(Transform3D(basis.scaled_local(Vector3(span*1.88,span*.772,span)),at))
	p.block(Vector3(47.448,1.411,11.564),Vector3(24.683,3.581,17.746),"stone")
	p.block(Vector3(47.627,4.004,-3.682),Vector3(24.688,8.814,12.786),"stone")
	p.block(Vector3(47.734,7.006,-12.732),Vector3(24.69,14.451,6.581),"stone")
	for item in [[Vector3(51.,34.7,-31.),7.1,162.],[Vector3(58.,30.,-22.),6.99,110.],[Vector3(46.,19.3,-16.),5.974,99.],[Vector3(52.,9.335,-1.),3.8,61.],[Vector3(44.3,1.167,21.62),1.883,26.],[Vector3(51.,3.81,14.1),2.184,31.]]:
		smoke.append(columns.spawn(g,p,item[0],item[1],item[2],100+smoke.size(),item[0].y<5.))

func tick(g,dt):
	if not root:return .0
	incident.tick(g,self,dt)
	clock+=dt
	var hot=.0
	for fire in smoke:hot=maxf(hot,Ash.tick(g,fire,dt,clock))
	return hot

func hush():
	dust.hush()
	incident.clear()
	for fire in smoke:fire.audio.stop()
