extends "res://coast_sites.gd"
# Small-town air terminal. Both vestibules and the air side are open.
# Only the two sets of steel posts hold the eaves over the arrival lane.
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var chairs=[]
var concrete
var line
var alloy
var smoked
var teal
var flax
var black
var down
var cord
var copper
var darkglass

func furnish(owner,seats):
	p=owner;chairs=seats
	var z=p.zone
	palette(z,2)
	concrete=z.surf("968d7d","aggregate")
	line=z.surf("6d6960","slip")
	alloy=z.surf("a0a299","zinc")
	smoked=z.surf("343534","rubber")
	teal=z.surf("37565a","enamel")
	flax=z.surf("d6cfb6","lime")
	black=z.surf("1c2325","zinc")
	down=z.surf("a99878","wood")
	cord=z.surf("6e3130","linen")
	copper=z.surf("99533c","leather")
	darkglass=z.surf("a1b2b4").duplicate()
	darkglass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	darkglass.albedo_color=Color(.46,.61,.65,.21)
	darkglass.roughness=.29
	frontage()
	departures()
	waiting()
	concourse()
	tower()

func light(pos,energy,dist,col="fff1cd"):
	var n=OmniLight3D.new()
	p.add_child(n)
	n.position=pos;n.omni_range=dist;n.light_color=Color(col);n.light_energy=energy
	n.distance_fade_enabled=true;n.distance_fade_begin=36.;n.distance_fade_length=30.

func face(t,x,y,z,h,mat="ede4be",s=1.):
	p.sign_text(t,Vector3(x,y,z),h,mat,.0 if s>0. else PI)

func piece(at,size,material,rot):
	p.bucket(material).append(Transform3D(rot.scaled_local(size),at))

func frontage():
	# A raised plinth and strips of contrasting terrazzo mark the fast route.
	box(.0,.042,0.,50.,.116,17.4,concrete,"concrete")
	for i in range(-9,10):
		if i==0:continue
		box(i*2.56,.102,.0,.033,.011,16.32,line)
	for i in range(-3,4):box(0.,.102,2.1*i,48.63,.01,.036,line)
	for s in [-1.,1.]:
		box(s*1.62,.104,0.,.28,.012,16.24,teal)
		box(s*1.394,.104,0.,.048,.013,16.24,ochre)
		box(s*24.75,2.86,0.,.47,5.58,16.92,brick,"concrete")
		box(s*24.48,2.62,0.,.11,4.96,16.28,flax)
		box(s*24.34,.59,0.,.19,.99,16.28,down)
		for j in range(-6,7):
			var x=j*3.76
			var z=8.16*s
			if j!=0:
				box(x,.36,z,3.76,.568,.38,slab,"concrete")
				box(x,2.595,z,3.72,3.916,.058,darkglass)
				p.block(Vector3(x,2.595,z),Vector3(3.759,3.963,.114))
				box(x,.681,z,3.76,.105,.476,iron)
				box(x,2.57,z,3.76,.096,.156,iron)
				box(x,2.573,z,.086,3.8,.169,iron)
				for h in [1.21,1.36]:box(x,h,z,.89,.064,.074,trim)
			else:
				# Frames and runners for the two leaves slid to the side.
				box(0.,3.579,z,3.68,1.953,.111,darkglass,"metal")
				box(.0,2.598,z,3.76,.207,.438,iron)
				box(.0,.108,z,3.727,.021,.45,smoked)
				for k in [-1.,1.]:
					box(k*2.82,1.363,z-s*.287,1.805,2.43,.056,darkglass)
					for u in [1.914,3.717]:box(k*u,1.36,z-s*.287,.068,2.481,.133,iron)
					for h in [.21,1.269,2.544]:box(k*2.816,h,z-s*.287,1.849,.103,.136,iron)
			box(x,5.052,z,3.767,1.087,.359,teal)
		for j in range(-7,7):
			var x=1.88+j*3.76
			box(x,2.47,8.16*s,.188,4.74,.243,iron,"metal")
			if j%2==0:
				var e=Vector3(x,.107,s*9.578)
				for dx in [-1.,1.]:
					p.strut(e,e+Vector3(dx*1.439,5.077,s*.573),.225,slab)
				box(x,.57,s*9.576,.763,.97,.707,line,"concrete")
				box(x,2.617,s*9.898,.23,4.815,.246,slab,"concrete")
		box(.0,5.46,s*10.16,51.7,.858,.262,alloy)
		box(.0,5.078,s*10.279,51.77,.12,.118,teal)
		for j in range(-12,13):box(j*2.08,5.494,s*10.302,.079,.722,.054,iron)
		for i in range(-6,7):
			var x=i*3.72
			p.strut(Vector3(x,5.06,s*10.12),Vector3(x,5.58,.0),.198,line)
			if i%2:box(x,5.009,s*9.11,2.06,.068,.121,bulb)
	box(0.,5.62,0.,51.62,.32,20.496,slab,"concrete")
	box(0.,5.841,0.,51.7,.166,20.554,frost)
	for x in [-25.66,25.66]:box(x,5.503,0.,.18,.799,20.32,teal)
	for s in [-1.,1.]:
		box(0.,6.719,s*8.864,23.415,1.74,.227,teal)
		box(0.,6.028,s*8.995,23.47,.097,.098,alloy)
		face("С Е В Е Р Н Ы Й    Б Е Р Е Г",.0,6.823,s*8.996,1.057,"e7ddc3",s)
		for x in [-10.7,-8.,-3.,3.,8.,10.7]:
			p.strut(Vector3(x,7.314,s*8.787),Vector3(x,5.785,s*7.03),.097,iron)
		for x in [-16.57,15.7]:
			box(x,6.04,s*5.,3.045,.668,1.57,line)
			for i in 6:box(x,5.86+i*.08,s*5.799,2.77,.045,.043,ink)
		p.lamp(Vector3(.0,4.518,s*10.39),"e7debf",11.,3.05)
		# Low eaves make the entrance distinct at street level.
		box(.0,3.093,s*9.4,7.12,.262,3.975,teal)
		box(.0,3.13,s*11.405,7.15,.78,.22,alloy)
		face("ВЫЛЕТ    /    DEPARTURES" if s>0. else "ПРИЛЕТ    /    ARRIVALS",.0,3.181,s*11.531,.363,"172123",s)
		for x in [-2.659,2.659]:
			box(x,1.532,s*11.,.163,2.91,.183,iron,"metal")
			box(x,.54,s*11.,.228,.22,.238,ochre)
			box(x,2.932,s*9.71,.477,.065,2.13,bulb)
		box(0.,3.947,s*8.172,3.73,.808,.216,teal)
		face("ПЕРРОН    01" if s<0. else "ВЫХОД",.0,3.951,s*8.043,.337,"ece0bb",-s)
	box(0.,.12,6.804,3.33,.043,1.762,smoked)
	for i in 6:box(0.,.143,6.11+i*.265,3.19,.009,.081,iron)

func departures():
	# Split-flap board behind the closed check-in desks.
	var bx=-13.71
	box(bx,2.435,-4.534,16.5,4.674,.356,teal,"metal")
	box(bx,2.87,-4.307,13.223,3.038,.19,ink)
	box(bx,4.124,-4.19,12.84,.472,.071,teal)
	face("РЕЙС             ВЫЛЕТ                НАЗНАЧЕНИЕ                     ВЫХОД            СТАТУС",bx,4.13,-4.139,.21)
	var rows=[
		["СК 147","05 40","БЕЛАЯ РЕКА","01","ОТМЕНЕН"],
		["СВ 011","06 15","КЕДРОВКА","03","ОТМЕНЕН"],
		["ПТ 706","07 05","МОРСКОЙ","02","ЗАДЕРЖАН"],
		["ГР 218","08 30","ЗАПАДНЫЙ","01","ЭВАКУАЦИЯ"],
		["СВ 312","08 45","ТИХАЯ","04",""]
	]
	for j in rows.size():
		var y=3.67-j*.434
		for k in 5:
			var x=bx+[-5.31,-3.36,-.371,2.674,4.939][k]
			box(x,y,-4.19,[1.84,1.88,3.919,1.92,2.426][k],.387,.053,black)
			face(rows[j][k],x,y,-4.15,.25,"e2b66f" if k==4 else "dfdcc8")
		box(bx,y,-4.158,12.637,.012,.014,smoked)
	for i in 4:
		var x=bx-5.305+i*3.523
		for dx in [-.96,.96]:box(x+dx,.53,-.81,.067,.93,.879,iron)
		box(x,.55,-.733,1.959,.878,.886,teal,"wood")
		box(x,.718,-.243,1.939,.427,.108,alloy)
		face("0"+str(i+1),x,.779,-.171,.284,"273436")
		box(x,1.045,-.739,2.084,.13,1.01,down,"wood")
		box(x+1.369,.266,-.88,.706,.319,1.469,smoked,"metal")
		for s in [-1.,1.]:box(x+1.369+s*.371,.316,-.879,.057,.424,1.5,alloy)
		for j in 8:box(x+1.369,.433,-1.477+j*.17,.631,.028,.025,alloy)
		if i!=2:p.prop("computer_monitor",Vector3(x-.17,1.115,-.652),.46,PI,false)
		p.prop("paper_stack",Vector3(x+.61,1.117,-.644),.046,.127*i,false)
		if i%2:p.prop("desk_phone",Vector3(x-.688,1.115,-.678),.143,-3.072,false)
		if i==0 or i==3:case_at(Vector3(x+1.368,.45,-.53),i)
	for i in 3:
		var x=-21.4+i*5.99
		for z in [2.34,5.45]:
			p.tube(Vector3(x,.655,z),.034,.977,alloy)
			p.tube(Vector3(x,.172,z),.181,.102,smoked)
			p.tube(Vector3(x,1.087,z),.061,.136,smoked)
		box(x,.967,3.885,.043,.133,3.126,cord)
		p.block(Vector3(x,.605,3.89),Vector3(.154,1.02,3.329))
	light(Vector3(bx,3.72,-2.65),1.33,7.6)

func case_at(at,i):
	p.box(at+Y*.181,Vector3(.561,.36,.311),[iron,copper,teal,cord][i%4])
	for s in [-1.,1.]:
		p.box(at+Y*.184+X*(s*.17),Vector3(.042,.377,.322),smoked)
		p.box(at+Y*.402+X*(s*.077),Vector3(.021,.076,.055),iron)
	p.box(at+Y*.444,Vector3(.182,.029,.057),black)
	p.box(at+Vector3(.03,.212,.16),Vector3(.16,.096,.019),trim)

func waiting():
	for lane in 2:
		for col in 3:
			var x=5.85+col*6.485
			var z=-3.34+4.495*lane
			box(x,.399,z,4.981,.094,.107,iron)
			p.block(Vector3(x,.333,z-.038),Vector3(4.954,.469,.628))
			p.block(Vector3(x,.897,z-.269),Vector3(4.935,.56,.139))
			for dx in [-1.728,1.728]:
				box(x+dx,.267,z,.105,.323,.195,alloy)
				box(x+dx,.136,z,.108,.088,.774,iron)
			for i in 6:
				var at=Vector3(x+(i-2.5)*.827,.592,z)
				var leather=teal if col!=1 else copper
				p.box(at-Y*.046,Vector3(.76,.116,.558),leather)
				piece(at+Vector3(0,.267,-.299),Vector3(.76,.642,.093),leather,Basis(X,-.179))
				for k in [-1.,1.]:
					p.box(at+X*(.354*k)+Z*.069+Y*.016,Vector3(.031,.305,.052),alloy)
					p.box(at+X*(.354*k)+Z*.005+Y*.182,Vector3(.046,.036,.421),smoked)
				chairs.append(p.position+at)
			if lane==0:case_at(Vector3(x-2.848,.104,z),col)
	for k in 3:
		var x=5.83+6.491*k
		box(x,3.951,-5.501,3.794,.792,.098,teal)
		for dx in [-1.404,1.404]:
			box(x+dx,4.91,-5.502,.046,1.159,.055,iron)
		face("ПОСАДКА   0"+str(k+1),x,3.977,-5.426,.303)
		box(x,3.665,-5.409,3.743,.08,.067,alloy)
		if k!=1:
			box(x,.648,-5.684,1.387,1.14,.707,alloy,"metal")
			box(x,1.181,-5.684,1.43,.104,.799,down)
			p.prop("computer_monitor",Vector3(x,.0,-5.675)+Y*1.236,.372,PI,false)
	box(20.23,.52,5.474,3.09,.88,1.574,line,"metal")
	box(20.23,.963,5.474,3.102,.046,1.56,smoked,"metal")
	for k in 12:box(18.828+k*.252,.998,5.474,.042,.035,1.54,alloy)
	case_at(Vector3(19.306,1.008,5.522),1)
	case_at(Vector3(20.,1.008,5.333),3)
	case_at(Vector3(20.,1.381,5.333),2)
	case_at(Vector3(21.279,1.008,5.637),0)
	box(20.24,2.013,4.64,3.139,3.737,.225,teal,"metal")
	face("БАГАЖ",20.24,3.161,4.772,.455)
	face("ВЫДАЧА",20.24,2.653,4.774,.267)

func concourse():
	for i in range(-4,5):
		var x=5.41*i
		var w=Vector3(x,5.086,0.)
		p.strut(w-Z*8.545,w+Z*8.545,.269,slab)
		for k in range(-8,8):
			var a=Vector3(x,4.62,1.01*k)
			p.strut(a+Y*.547,a+Z*1.,.058,iron)
		box(x,4.605,.0,.118,.131,16.335,iron)
		for s in [-1.,1.]:
			box(x,4.457,s*3.595,.571,.191,2.495,alloy)
			for dx in [-.126,.126]:box(x+dx,4.335,s*3.595,.131,.065,2.288,bulb)
			if i%2==0:light(Vector3(x,4.146,s*3.562),1.376,7.4)
	# A pair of wayfinding bands readable from the centre aisle.
	for s in [-1.,1.]:
		box(.0,3.413,1.354*s,4.439,.718,.172,teal)
		for x in [-1.578,1.578]:box(x,4.199,1.354*s,.047,.976,.051,iron)
		face("01   ПЕРРОН      /      12   СКЛАД" if s>0. else "ВЫХОД    /    АВТОБУС",0.,3.445,1.453*s,.238,"e2d5ae",s)
	for x in [22.525,-22.923]:
		p.prop("Metal_cabinet_1",Vector3(x,.107,-6.407),1.819,.22,true)
		p.prop("GarbageBag",Vector3(x-1.14,.107,-6.081),.649,.64,true)
		p.prop("Box_wood",Vector3(x+1.002,.111,-5.855),.735,.42,true)

# The tower is a real switchback stairwell. Each rendered flight has one
# matching inclined collision surface, avoiding a hop at every small tread.
const TOWER=42.
const RISE=1.96
const RUN=4.8
func tower():
	var top=RISE*8.+.1
	for dx in [-2.917,2.917]:
		box(TOWER+dx,top*.5,.0,.298,top,9.258,slab,"concrete")
		for z in [-3.76,3.76]:
			box(TOWER+dx*1.03,top*.54,z,.495,top*1.072,.64,alloy)
	for s in [-1.,1.]:
		for dx in [-2.152,2.152]:
			box(TOWER+dx,top*.5,4.641*s,1.392,top,.353,concrete,"concrete")
		box(TOWER,top*.5+1.445,s*4.672,3.018,top-2.897,.106,darkglass,"metal")
		for j in 4:
			var h=3.02+RISE*2*j
			box(TOWER,h,s*4.635,5.949,.815,.496,flax,"concrete")
			box(TOWER,h+.991,s*4.632,.117,2.974,.215,iron)
			box(TOWER,h+1.96,s*4.657,3.413,.115,.184,iron)
		box(TOWER,2.744,s*4.747,2.658,.609,.175,teal)
		face("К Д П",TOWER,2.764,s*4.854,.41,"eadfce",s)
	for j in 9:
		var s=1. if j%2==0 else -1.
		var level=.1+j*RISE
		var centre=Vector3(TOWER,level,3.491*s)
		var deck=Vector3(5.603,.162,2.187)
		p.box(centre-Y*.081,deck,slab,"concrete")
		for dx in [-1.4,1.4]:
			p.box(centre+X*dx+Y*.012,Vector3(2.45,.033,.081),ochre)
		box(TOWER+2.706*s,level+1.931,3.537*s,.11,.518,1.21,teal)
		if j<7:
			box(TOWER,level+3.608,s*3.71,1.293,.091,.179,bulb)
			light(centre+Y*2.811,1.018,5.091)
		if j==8:break
		var x=TOWER-1.386*s
		var incline=atan2(RISE,RUN)
		var mid=Vector3(x,level+RISE*.5,.0)
		var frame=Basis(X,incline*s)
		p.block(mid-frame*Y*.069,Vector3(2.682,.138,Vector2(RUN,RISE).length()),"concrete",frame)
		for i in 12:
			var at=Vector3(x,level+(i+.5)*RISE/12.,s*(RUN*.5-(i+.5)*RUN/12.))
			p.box(at-Y*.073,Vector3(2.684,.146,.401),line)
			p.box(at+Z*(s*.17)+Y*.003,Vector3(2.684,.013,.069),trim)
			if i%3==0:p.box(at+X*(1.283*s)+Y*.485,Vector3(.051,.975,.052),iron)
		var a=Vector3(TOWER-.103*s,level+.995,2.389*s)
		var b=a+Vector3(0,RISE,-4.778*s)
		for y in [0.,-.472]:p.strut(a+Y*y,b+Y*y,.078,iron)
		p.block(mid+X*1.284*s+Y*.502,Vector3(.082,1.,5.123),"metal",frame)
	# Upper deck is glazed on three sides with a safe stair opening.
	box(TOWER-1.389,top-.076,0.,2.76,.152,4.788,slab,"concrete")
	# A full slab over landing seven trapped the standing capsule where
	# the last ramp starts. Keep the walking surface at the original
	# level, with a thinner steel landing over the head of the stair.
	box(TOWER,top-.041,-3.54,5.58,.082,2.28,alloy,"metal")
	for s in [-1.,1.]:
		box(TOWER+3.544*s,top-.14,0.,1.564,.28,11.707,slab,"concrete")
		box(TOWER,top-.14,5.217*s,5.622,.28,1.248,slab,"concrete")
		for i in 2:
			var edge=X*TOWER+(Vector3(4.15*s,top,0.) if i==0 else Vector3(0.,top,5.668*s))
			var side=Z if i==0 else X
			var ortho=X if i==0 else Z
			var length=11.595 if i==0 else 8.294
			p.box(edge+Y*.468,side*length+Y*.955+ortho*.288,teal,"metal")
			p.box(edge+Y*.976,side*length+Y*.096+ortho*.4,alloy)
			p.box(edge+Y*2.098,side*length+Y*2.213+ortho*.067,darkglass,"metal")
			for j in range(-2,3):p.box(edge+Y*2.126+side*(length*.247*j),Vector3(.141,2.254,.141),iron)
		box(TOWER+3.67*s,top-1.158,0.,1.562,.219,9.218,teal)
		box(TOWER+3.918*s,top-1.09,0.,.216,1.642,9.225,teal)
		for z in [-3.84,0.,3.84]:
			p.strut(Vector3(TOWER+2.92*s,top-2.658,z),Vector3(TOWER+4.194*s,top-.236,z),.244,slab)
	box(TOWER,top+3.45,.0,9.166,.601,12.51,alloy,"metal")
	box(TOWER,top+3.829,.0,9.163,.153,12.468,frost)
	box(TOWER,top+.451,-4.268,5.705,.872,.946,ink,"metal")
	box(TOWER,top+.94,-4.313,5.841,.149,1.156,down,"wood")
	for i in range(-1,2):
		p.prop("computer_monitor",Vector3(TOWER+1.844*i,top+1.02,-4.512),.47,-.136*i,false)
		if i!=0:p.prop("desk_phone",Vector3(TOWER+1.159*i,top+1.02,-4.34),.128,-.155*i,false)
	p.prop("computer_keyboard",Vector3(TOWER,top+1.021,-3.952),.034,.0,false)
	light(Vector3(TOWER,top+2.85,-2.879),1.417,6.65)
	for dx in [-2.71,2.71]:
		p.tube(Vector3(TOWER+dx,top+6.487,1.23),.074,5.583,iron)
		p.tube(Vector3(TOWER+dx,top+9.302,1.23),.11,.208,beacon_red)
		for i in 4:box(TOWER+dx,top+8.45-i*.38,1.23,1.077+i*.439,.051,.053,ink)
	p.tube(Vector3(TOWER,top+4.537,-1.419),.194,1.857,iron)
	p.tube(Vector3(TOWER,top+5.31,-1.419),1.69,.271,teal)
