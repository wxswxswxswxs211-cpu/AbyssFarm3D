extends "res://coast_sites.gd"
# The electrical cabinet, not the individual bulbs, carries the state.
# Without a manual override the relay follows dusk and the pale winter day.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const A=Vector3(4670.,-15.8,1550.)
const FLOOR=Rect2(4657.,1526.,26.,46.)
const PAVED=Rect2(4656.5,1525.45,27.,47.08)
const CANOPIES=[Rect2(4661.09,1562.61,6.42,5.96),Rect2(4672.49,1562.61,6.42,5.96)]
const PANEL=A+Vector3(2.95,1.39,-3.468)
const CARD=A+Vector3(-.0,1.18,11.768)
const POST="port:greeting"
const KEY="port:fir"
const STOCK={
	"fruit2_market":["fruit20",A+Vector3(-6.463,1.068,14.651)],
	"fruit0_market":["fruit00",A+Vector3(-5.729,1.068,14.681)],
	"fruit1_market":["fruit10",A+Vector3(-4.769,1.068,14.726)],
	"pet_square":["pet",A+Vector3(6.609,1.068,14.704)],
	"can_b_square":["can_b",A+Vector3(5.872,1.068,14.756)],
	"folding_square":["folding",A+Vector3(4.638,1.068,14.707)]
}
const LETTERS=[
	"明信片上写着「河开了。我在车站种了两棵白桦，等你回来。」",
	"明信片上写着「我把草莓装进蓝搪瓷杯。今晚八点，树下见。」",
	"明信片上写着「果园送来最后一车苹果。给你留了最红的那个。」",
	"明信片上写着「雪一停就去港站。如果迷路，朝有星星的地方走。」"
]
var board
var wine
var teal
var gravel
var old
var cable
var paving
var line
var fir
var lever
var spark
var relay
var mode=0
var seats=[]
var timer=.0
var walker
var winter_shape
var festive
var last_season=-1

func attach(g,parent):
	p=Props.new();parent.add_child(p)
	p.name="LettersSquare";p.position=A-parent.global_position
	p.setup(g.zone);palette(g.zone,3)
	old=g.zone.surf("59463c","wood")
	board=g.zone.surf("a47750","wood")
	wine=g.zone.surf("803e39","enamel")
	teal=g.zone.surf("305453","enamel")
	gravel=g.zone.surf("776d5c","aggregate")
	line=g.zone.surf("ac977e","flags")
	paving=g.zone.surf("868486","flags")
	cable=g.zone.surf("302c2d","steel")
	ground()
	shop(-1.);shop(1.)
	fir=preload("res://festival_fir.gd").new()
	fir.make(g,p)
	box_switch()
	postbox()
	family(g)
	for j in [-1.,1.]:
		for k in [-1.,1.]:bench_row(Vector3(j*5.976,.04,k*7.056),-k)
		entrance(j)
	p.finish()
	plant(g)
	relay=AudioStreamPlayer3D.new()
	relay.stream=g.pocket.noises.get("snap")
	relay.bus=preload("res://north_options.gd").AUDIO.steps
	relay.position=PANEL-A;relay.unit_size=1.51;relay.max_distance=12.;relay.volume_db=-12.
	p.add_child(relay)
	tick(g,.02,true)

func detach():
	walker=null;winter_shape=null;p=null;fir=null;seats.clear();lever=null;spark=null;relay=null;festive=null
	last_season=-1;timer=.0

func family(g):
	# The sled stays behind when its passenger thaws.
	var base=Vector3(-6.388,.031,-4.957)
	var f=Basis(Y,-.691)
	for j in [-1.,1.]:
		var q=base+f.x*.246*j
		var toe=q-f.z*.556
		p.strut(q+f.z*.556+Y*.036,toe+Y*.036,.062,iron)
		var end=toe+Y*.035
		for k in 8:
			var angle=(k+1)*PI*.078
			var to=toe+Y*(.036+.182*(1.-cos(angle)))-f.z*.182*sin(angle)
			p.strut(end,to,.054,iron);end=to
		p.strut(end,q-f.z*.43+Y*.291,.055,wine)
		for k in [-1.,1.]:
			var a=q+f.z*k*.333
			p.strut(a+Y*.036,a+Y*.31,.063,wine)
			p.strut(a+Y*.243,a-f.x*j*.479+Y*.243,.054,teal)
		p.strut(end,base+f.z*-.862+Y*.045,.019,old)
	p.strut(base-f.z*.862+Y*.045,base-f.z*1.376+f.x*.286+Y*.043,.022,bark)
	for i in 5:
		var q=base+f.x*(i-2)*.122
		p.box(q+Y*.296,Vector3(.111,.061,1.092),board if i%2 else bark,"",-.691)
		p.box(q+Y*.336,Vector3(.086,.017,.982),frost,"",-.691)
	p.block(base+Y*.166,Vector3(.55,.335,1.18),"wood",f)
	walker=preload("res://snow_scout.gd").new().model("Pot")
	p.add_child(walker);walker.position=Vector3(-8.127,.04,-4.589);walker.rotation.y=2.295
	var solid=StaticBody3D.new();solid.set_meta("surface","snow")
	walker.add_child(solid)
	winter_shape=CollisionShape3D.new()
	winter_shape.shape=CapsuleShape3D.new()
	winter_shape.shape.radius=.394;winter_shape.shape.height=1.725
	winter_shape.position=Y*.842;winter_shape.disabled=true
	solid.add_child(winter_shape);walker.hide()
	var shelter=preload("res://spinney.gd").new()
	shelter.begin(g,p,772)
	for j in [-1,1]:
		for k in 3:
			var x=6.57+k*2.071+.914*sin(k*2.3)
			var z=19.714+.839*k+.715*cos(k*2.991)
			shelter.trunk(Vector3(j*x,.034,z),true,10.874+sin(x*j)*3.675,4,true)
	shelter.end()

func plant(g):
	var garden=preload("res://spinney.gd").new()
	garden.begin(g,p,463)
	for j in [-1.,1.]:
		for z in [-17.78,-6.23,2.981,18.83]:
			var pt=Vector3(j*11.687,.06,z)
			garden.trunk(pt,false,10.434+1.471*sin(z*j),4,true)
			for k in [-1.,1.]:
				garden.shrub(pt+Z*k,.978+.25*cos(k*z))
				garden.grass(pt+Z*k+X*.506,.64)
	garden.end()
	# Small flowers and drifts of leaves beneath the avenue birches.
	festive=[]
	for season in 3:
		var group=Props.new()
		p.add_child(group);group.setup(g.zone);festive.append(group)
		var flower=g.zone.surf(["e2d8c4","b06356","b48c49"][season],"cloth")
		var leaf=g.zone.surf(["83834f","556747","895432"][season],"cloth")
		var random=RandomNumberGenerator.new();random.seed=762+season*10
		for j in [-1.,1.]:
			for z in [-17.78,-6.23,2.981,18.83]:
				for i in (62 if season==2 else 18):
					var q=Vector3(j*11.687,.075,z)
					if season==2:
						q+=Vector3(random.randf_range(-2.742,-1.01)*j,-.028,random.randf_range(-2.89,2.78))
						var rot=Basis.from_euler(Vector3(.039,random.randf()*TAU,.132))
						group.bucket(flower if i%3 else leaf).append(Transform3D(rot.scaled_local(Vector3(.092,.012,.174)),q))
					else:
						q+=Vector3(random.randf_range(-.659,.659),.267,random.randf_range(-1.75,1.75))
						var tip=q+Vector3(.064*sin(i),random.randf_range(.119,.465),.041*cos(i))
						group.strut(q,tip,.024,leaf)
						group.box(tip,Vector3(.09,.073,.112),flower,"",i*.597)
		group.finish();group.set_process(false)

func ground():
	# Flush threshold for carts. All inlays share the same walkway body.
	box(.0,-.123,-1.,26.,.317,46.,paving,"concrete")
	for j in [-1.,1.]:
		box(j*10.349,.04,-1.,.221,.008,45.83,line)
		box(j*10.081,.039,-1.,.04,.008,45.83,iron)
		box(.0,.039,j*10.183,20.03,.009,.234,line)
		for z in [-17.78,-6.23,2.981,18.83]:
			box(j*11.687,.174,z,1.975,.351,4.182,slab,"stone")
			box(j*11.687,.358,z,1.707,.034,3.951,gravel)
			box(j*11.687,.379,z,1.769,.019,3.982,frost)
	for r in [3.703,3.947,8.129]:
		for k in 32:
			var a=TAU*k/32.
			box(r*cos(a),.041,r*sin(a),.102,.009,r*.196,line if r!=3.947 else iron,"",-a)
	for i in 16:
		var angle=i*TAU/16.
		var a=Vector3(cos(angle),.0,sin(angle))
		for k in [-1.,1.]:
			var end=7.45 if i%2==0 else 5.326
			var d=a*end-(a*4.+k*a.cross(Y)*.321)
			var place=a*end-d*.5+Y*.039
			p.box(place,Vector3(.061,.008,d.length()),line,"",atan2(d.x,d.z))
	box(.0,.059,-1.,25.985,.02,45.986,frost)

func bench_row(base,sign_):
	for k in range(-1,2):seats.append([A+base+Y*.465+X*(.862*k),sign_])
	for j in [-1.,1.]:
		var leg=base+X*j*1.24
		p.box(leg+Y*.212,Vector3(.094,.434,.451),teal)
		p.box(leg+Y*.568,Vector3(.071,.184,.598),teal)
		p.box(leg+Y*.661,Vector3(.096,.043,.641),board)
		p.strut(leg-Z*sign_*.185+Y*.288,leg-Z*sign_*.418+Y*1.063,.071,teal)
	for n in 5:
		p.box(base+Y*.431+Z*((n-2)*.117),Vector3(2.611,.069,.106),board if n%2 else bark)
	for n in 3:
		p.box(base+Y*(.652+n*.147)-Z*sign_*(.319+n*.036),Vector3(2.614,.13,.057),old)
	p.box(base+Y*.479,Vector3(2.609,.021,.566),frost)
	p.block(base+Y*.225,Vector3(2.623,.45,.616),"wood")
	p.block(base+Y*.776-Z*sign_*.366,Vector3(2.61,.609,.104),"wood")

func bench(g):
	if not p or g.pawn.position.distance_squared_to(A)>250.:return null
	var best=null;var score=.775
	var view=-g.cam.global_basis.z
	for seat in seats:
		var d=g.pawn.position-seat[0]
		if d.z*seat[1]<.356 or d.z*seat[1]>1.72 or absf(d.y+.5)>.236 or absf(d.x)>.926:continue
		var rating=view.dot(g.cam.position.direction_to(seat[0]+Y*.15))
		if rating>score:score=rating;best=seat
	return best

func shop(j):
	# The cupboard faces the tree. A side passage leads around each stall.
	var x=j*5.7
	var paint=wine if j<.0 else teal
	var roof1=p.zone.surf("595452" if j<.0 else "475453","steel")
	box(x,1.38,18.155,5.708,2.75,.131,old,"wood")
	for k in [-1.,1.]:
		box(x+k*2.786,1.38,16.467,.15,2.75,3.548,board,"wood")
		box(x+k*2.774,1.398,14.612,.213,2.75,.199,paint)
		box(x+k*2.774,1.461,12.862,.174,2.923,.173,paint,"wood")
		for h in [.21,1.087,2.511]:
			box(x+k*2.774,h,12.862,.202,.162,.191,trim)
		p.strut(Vector3(x+k*2.77,2.831,13.738),Vector3(x+k*2.77,2.197,12.862),.136,board)
		p.strut(Vector3(x+k*2.764,2.194,12.862),Vector3(x+k*2.135,2.817,12.862),.12,old)
		for l in 7:box(x+k*2.871,.351+.347*l,16.486,.031,.046,3.518,old)
		var axis=Basis(Z,-k*.246)
		p.bucket(roof1).append(Transform3D(axis.scaled_local(Vector3(3.352,.213,5.94)),Vector3(x+k*1.565,3.231,15.594)))
		p.bucket(frost).append(Transform3D(axis.scaled_local(Vector3(3.345,.061,5.928)),Vector3(x+k*1.565,3.367,15.594)))
		p.strut(Vector3(x,3.617,12.568),Vector3(x+k*3.225,2.807,12.568),.177,trim)
	box(x,3.198,12.721,3.18,.781,.192,paint)
	box(x,2.81,12.641,6.379,.162,.255,paint)
	box(x,2.421,14.664,5.579,.517,.106,paint)
	for n in 21:box(x-2.58+n*.258,2.348,14.598,.238,.391,.049,paint if n%2 else linen())
	p.sign_text("ФРУКТЫ" if j<.0 else "ЧАЙ",Vector3(x,3.185,12.612),.397,"e4d6ad",PI)
	box(x,.506,14.747,5.519,.963,.609,paint,"wood")
	box(x,1.023,14.726,5.632,.082,.892,board,"wood")
	for i in 14:box(x-2.51+.386*i,.544,14.421,.312,.731,.042,old)
	for y in [.192,.844]:box(x,y,14.395,5.46,.097,.065,bark)
	for i in 3:box(x,1.09+.57*i,17.794,5.609,.076,.583,old)
	for k in 4:
		p.prop("Box_wood" if j<0 else "Box",Vector3(x-1.945+1.274*k,1.129,17.781),.382,k*.033,false)
	if j<.0:
		p.prop("Box",Vector3(x-1.961,1.066,14.718),.311,.078,false)
		box(x+1.85,1.125,14.72,.578,.106,.498,tread())
		p.tube(Vector3(x+1.85,1.344,14.729),.144,.36,teal)
		p.tube(Vector3(x+1.85,1.533,14.729),.282,.069,trim)
	else:
		p.tube(Vector3(x-1.953,1.446,14.685),.254,.712,ink)
		p.tube(Vector3(x-1.953,1.837,14.685),.288,.078,tread())
		p.tube(Vector3(x-1.953,1.922,14.685),.066,.119,old)
		for h in [1.203,1.721]:p.tube(Vector3(x-1.953,h,14.685),.277,.069,trim)
		p.tube(Vector3(x-1.953,1.34,14.413),.032,.197,trim,false,Z)
	for n in [-1.,1.]:
		var q=Vector3(x+n*1.47,2.627,13.639)
		p.tube(q,.144,.126,ink)
		p.tube(q-Y*.114,.092,.11,bulb)
	p.lamp(Vector3(x,2.511,13.636),"ffe3b6",5.466,2.13,.07)
	p.block(Vector3(x,2.947,15.6),Vector3(6.422,.231,5.942),"metal")

func linen():return p.zone.surf("d7caa2","cloth")
func tread():return p.zone.surf("9b9283","steel")

func entrance(j):
	var x=j*6.92
	box(x,2.03,-15.76,.17,4.062,.189,ink,"metal")
	box(x,.471,-15.76,.263,.917,.261,teal)
	box(x,4.119,-15.76,.486,.114,.48,ink)
	box(x,4.438,-15.76,.346,.541,.351,bulb)
	box(x,4.782,-15.76,.567,.188,.572,teal)
	p.lamp(Vector3(x,4.35,-15.76),"ffdcab",8.78,3.12)
	p.strut(Vector3(x,4.,-15.76),Vector3(j*9.978,5.518,-10.835),.018,ink)
	if j<.0:return
	box(x+1.077,3.292,-15.76,2.253,.479,.117,teal)
	p.sign_text("ВОКЗАЛ   →",Vector3(x+1.071,3.302,-15.833),.258,"f4e1b9",PI)
	p.sign_text("←   ВОКЗАЛ",Vector3(x+1.071,3.302,-15.687),.258,"f4e1b9")

func box_switch():
	var q=PANEL-A
	p.box(q+Z*.247-Y*.628,Vector3(.127,1.522,.142),ink)
	p.box(q+Z*.229,Vector3(.611,.794,.39),teal)
	p.block(q+Z*.238-Y*.431,Vector3(.643,1.863,.397),"metal")
	p.box(q+Z*.012,Vector3(.465,.619,.069),iron)
	p.box(q+Z*.186+Y*.424,Vector3(.691,.067,.542),trim)
	p.sign_text("220",q+Y*.211-Z*.03,.115,"f7e0c1",PI)
	lever=Props.new();p.add_child(lever);lever.setup(p.zone)
	lever.position=q-Y*.05
	lever.tube(Vector3.ZERO,.042,.243,ink,false,X)
	lever.box(-Z*.088,Vector3(.072,.076,.184),ink)
	lever.box(-Z*.171,Vector3(.189,.085,.092),rust);lever.finish();lever.set_process(false)
	spark=MeshInstance3D.new()
	spark.mesh=BoxMesh.new();spark.mesh.size=Vector3(.065,.046,.015)
	spark.position=q-Y*.215-Z*.031;spark.material_override=bulb
	p.add_child(spark)

func postbox():
	var q=CARD-A
	p.box(q-Y*.442+Z*.234,Vector3(.139,1.435,.136),iron)
	p.box(q+Z*.229,Vector3(.808,.877,.426),wine)
	p.block(q-Y*.384+Z*.228,Vector3(.836,1.62,.433),"metal")
	p.box(q+Y*.462+Z*.247,Vector3(.914,.087,.553),iron)
	p.box(q+Y*.521+Z*.247,Vector3(.928,.05,.574),frost)
	p.box(q+Y*.18,Vector3(.49,.066,.042),ink)
	p.box(q+Y*.225,Vector3(.572,.045,.126),trim)
	p.box(q-Y*.013-Z*.046,Vector3(.282,.182,.017),pearl,"",.067)
	for i in 3:p.box(q-Y*(.013+i*.014)-Z*.061+X*.048,Vector3(.106,.005,.012),slate)
	p.box(q+Y*.035-Z*.063-X*.074,Vector3(.046,.056,.015),rust)
	p.sign_text("ПОЧТА",q-Y*.283-Z*.008,.173,"ebd7ba",PI)

func focus(g):
	if not p or g.pawn.position.distance_squared_to(A)>248.:return ""
	for target in [PANEL,CARD]:
		var at=g.eye()
		if at.z>=target.z+.036 or at.distance_squared_to(target)>5.23:continue
		if -g.cam.global_basis.z.dot(g.cam.position.direction_to(target))>.832 and g.cast(at,target-Z*.079).is_empty():return KEY if target==PANEL else POST
	return ""

func notice(key):
	if key==POST:return "F    读明信片"
	return "F    "+("熄灭" if fir and fir.full else "点亮")+"广场灯串"

func use(g,key):
	if key==POST:
		g.notify(LETTERS[g.zone.shift.season],7.)
		return
	mode=-1 if fir.full else 1
	if relay.stream:relay.pitch_scale=1.048 if mode==1 else .879;relay.play()
	g.encounter.service_noise(PANEL,3.75)
	tick(g,.0,true)
	g.notify("广场灯串亮了" if fir.full else "广场灯串已关闭",1.7)

func tick(g,dt,reset=false):
	if not p:return
	timer+=dt
	var s=g.zone.shift
	if not reset and timer<.1 and s.season==last_season:return
	if last_season!=s.season:
		last_season=s.season
		for n in festive.size():festive[n].visible=n==last_season
	var built=s.snow_depth>=.088
	if built!=walker.visible and (not built or (walker.global_position.distance_squared_to(g.pawn.position)>2. and walker.global_position.distance_squared_to(g.motor.position)>9.)):
		walker.visible=built
		winter_shape.set_deferred("disabled",not built)
	var on=mode==1 or (mode==0 and (s.season==3 or s.daylight<.436))
	fir.hour(on,s.daylight,timer)
	lever.rotation.x=.778 if on else -.778
	spark.visible=on
	timer=.0

func roofs(bounds,at):
	if p and PAVED.grow(92.).has_point(at):
		for r in CANOPIES:bounds.append(r)
