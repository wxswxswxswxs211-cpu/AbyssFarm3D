extends "res://port_rooms.gd"
# Both 6 m module halls face the road. The central loading bay is kept
# clear even with all four display vehicles and the service counter in use.
const X=[-11.5,-5.5,5.5,11.5]
const Motors=preload("res://motor_parts.gd")
const FRONT=7.
const SILL=3.65
var moto=false
var joint
var panel
var brass
var rubber
var cream
var stone
var zinc
var lining
var pitch

func install(g,parent,manager,origin,n):
	z=g.zone
	p=Props.new()
	p.name="TrailCycles" if n else "TideMotors"
	p.setup(z)
	parent.add_child(p)
	p.position=origin
	moto=n==1
	p.rotation.y=PI if moto else 0.
	medical=false
	palette()
	ink=z.coating("292f31","steel")
	iron=z.coating("4e585d","steel")
	joint=z.coating("848687","concrete")
	zinc=z.coating("b0aea4","zinc")
	lining=z.coating("d0cfc1","perforated")
	cream=z.coating("e0d6bc")
	panel=z.coating("964532" if moto else "365768","oil")
	pitch=z.coating("662e25" if moto else "273e4c")
	wood=z.coating("815b3e" if moto else "74543e","veneer")
	stone=z.coating("928f88" if moto else "b4b3aa","lino")
	brass=z.coating("c1a171","zinc")
	rubber=z.surf("393e3d","rubber")
	glow=z.surf("efdfbf","",true)
	paving()
	shopfront(manager,n*manager.PER_HALL)
	ribs()
	masthead()
	for i in 4:stand(X[i],i)
	sales_desk()
	if moto:riding_island()
	back_wall()
	p.finish()

func paving():
	# 40 mm from apron to floor. The pads are inset trim, so neither
	# tyre probes nor footsteps catch on a second hidden ground plane.
	box(0.,-.102,-2.,29.28,.204,18.32,stone,"stone")
	box(0.,-.148,11.556,30.73,.216,8.792,slab,"stone")
	for side in [-1.,1.]:
		box(side*15.304,-.148,-1.996,1.328,.216,18.31,slab,"stone")
		box(side*14.652,-.148,11.556,.06,.216,8.791,joint)
		box(side*2.4,.009,6.956,.045,.014,.313,ink)
	for i in range(-7,8):
		box(2.*i,.004,-2.,.012,.002,18.28,joint)
	for i in range(-2,3):
		box(0.,.0048,-2.+4.*i,29.12,.002,.012,joint)
	for i in range(-4,5):
		box(i*3.53,-.036,11.56,.018,.004,8.755,joint)
	# Slotted channel across the drive and expansion joints, flush at grade.
	box(0.,-.036,9.8,29.4,.006,.238,iron)
	for i in 5:box(0.,-.031,9.72+i*.04,29.4,.005,.018,ink)
	for i in range(-12,13):box(i*1.22,-.028,9.8,.046,.005,.221,joint)
	for s in [-1.,1.]:
		for d in [.0,.54]:
			var x=s*(2.48+d)
			p.tube(Vector3(x,.432,8.1),.072,.926,ink,true)
			p.tube(Vector3(x,.773,8.1),.074,.089,brass)
			p.tube(Vector3(x,.875,8.1),.078,.047,zinc)
			box(x,.017,8.1,.235,.088,.235,iron)

func shopfront(manager,start):
	# The sweep can touch a jamb and glass together. Every jamb remains
	# a separate solid and is never muted when a single pane collapses.
	var id=start
	for x in X:
		manager.panel(z,p,id,Vector3(x,SILL*.5,FRONT),5.83,SILL,0.)
		transom(Vector3(x,4.155,FRONT),0.)
		id+=1
	for side in [-1.,1.]:
		for x in [2.5,8.5,14.5]:
			post(side*x,FRONT)
		for d in [-8.,-2.,4.]:
			manager.panel(z,p,id,Vector3(14.5*side,SILL*.5,d),5.83,SILL,PI*.5*side)
			transom(Vector3(14.5*side,4.155,d),PI*.5*side)
			id+=1
		for d in [-11.,-5.,1.]:post(side*14.5,d)
		box(14.5*side,SILL,-2.,.18,.107,17.98,ink,"metal")
		box(14.5*side,.022,-2.,.127,.039,17.98,iron)
		box(8.5*side,.022,FRONT,11.94,.039,.127,iron)
		# Boot plates, slotted roller guides and winding chain.
		box(2.381*side,1.9,FRONT,.077,3.8,.19,iron,"metal")
		box(2.5*side,1.81,7.142,.035,3.59,.035,zinc)
		box(2.542*side,1.34,7.16,.129,.267,.051,ink)
		box(2.542*side,1.36,7.192,.061,.049,.022,rust)
		box(2.542*side,1.267,7.192,.061,.049,.022,cream)
	box(0.,SILL,FRONT,29.2,.107,.223,ink,"metal")
	box(0.,4.147,FRONT,4.924,.902,.172,iron,"metal")
	for i in 10:box(0.,3.748+i*.083,7.01,4.77,.057,.193,zinc)
	box(0.,4.51,FRONT,4.9,.35,.475,ink)
	box(0.,4.479,7.253,4.765,.247,.068,panel)
	p.sign_text("ВЪЕЗД",Vector3(0.,4.447,7.292),.223)

func post(x,d):
	box(x,2.33,d,.174,4.66,.182,ink,"metal")
	box(x,.252,d,.201,.504,.203,iron)
	box(x,.476,d,.202,.024,.213,brass)
	box(x,.036,d,.272,.072,.279,zinc)

func transom(base,yaw):
	z.windows.glass(z,p,base,5.88,.955,yaw)
	p.block(base,Vector3(5.845,.945,.071),"glass",Basis(Vector3.UP,yaw))
	for i in [-1.,0.,1.]:
		p.box(base+Basis(Vector3.UP,yaw).x*i*1.5,Vector3(.042,.987,.087),iron,"",yaw)

func ribs():
	box(0.,4.825,-1.303,29.885,.29,20.42,lining,"metal")
	box(0.,5.082,-1.303,29.994,.245,20.452,iron)
	box(0.,5.236,-1.303,29.91,.076,20.341,snow)
	for d in [-8.65,-2.5,3.21,6.85]:
		for h in [4.01,4.57]:
			box(0.,h,d,28.9,.079,.163,iron)
			box(0.,h,d,28.91,.132,.067,iron)
		for i in 42:
			var x=-14.41+i*.686
			p.strut(Vector3(x,4.005 if i%2 else 4.542,d),Vector3(x+.686,4.542 if i%2 else 4.005,d),.047,iron)
	for x in [-12.34,-7.92,-3.73,3.73,7.92,12.34]:
		box(x,4.571,-2.,.083,.118,17.88,iron)
		for d in [-6.,.18,5.211]:
			box(x,4.52,d,.546,.171,1.69,iron)
			box(x,4.418,d,.486,.052,1.618,cream)
			for i in [-1.,1.]:box(x+.114*i,4.377,d,.184,.04,1.524,glow if d!=5.211 or x<0. else zinc)
	for x in [-8.5,0.,8.5]:
		p.lamp(Vector3(x,3.55,.6),"f8e8cd",7.96,1.24,.45)
		p.lamp(Vector3(x,3.33,-7.11),"ffdfa5",6.31,1.06,.36)
	for s in [-1.,1.]:
		p.prop("Ventilation_2",Vector3(s*8.24,5.208,-6.),.874,s*.052,false)
		box(s*8.24,5.325,-8.64,.395,.29,4.34,zinc)
		box(s*14.829,5.303,-1.15,.26,.566,20.731,ink)
		box(s*14.99,5.351,-1.15,.077,.355,20.716,panel)
		box(s*14.94,5.612,-1.15,.37,.092,20.743,zinc)
		for i in 12:box(s*15.029,5.352,-10.52+i*1.723,.023,.346,.021,ink)

func masthead():
	box(0.,5.161,8.901,30.17,1.446,.547,ink)
	box(0.,5.214,9.19,30.09,1.182,.089,panel)
	for i in range(-9,10):box(i*1.56,5.198,9.245,.018,1.168,.02,pitch)
	for side in [-1.,1.]:
		box(side*9.953,5.141,9.295,9.54,.681,.157,pitch)
		if moto:
			for i in 8:
				for j in 4:
					if (i+j)%2:box(side*(5.921+i*.174),4.906+j*.158,9.381,.174,.158,.017,cream)
		else:
			for i in 3:
				var x=side*(6.06+i*.364)
				p.strut(Vector3(x-.17,4.825,9.412),Vector3(x+.17,5.467,9.412),.14,brass if i==1 else cream)
		box(side*9.24,4.596,9.256,11.28,.087,.074,zinc)
	box(0.,5.94,8.994,30.331,.11,.714,zinc)
	box(0.,5.298,9.433,9.454,1.79,.314,iron)
	box(0.,5.294,9.604,9.32,1.641,.076,ink)
	box(0.,4.636,9.653,8.952,.038,.032,brass)
	p.sign_text("МОТО • ТРЕК" if moto else "АВТО • ПОРТ",Vector3(.0,5.214,9.661),1.097,"e8e1cf")
	p.sign_text("ЭНДУРО" if moto else "АВТОСАЛОН",Vector3(-10.78,5.121,9.391),.394,"e3d8c2")
	p.sign_text("СНАРЯЖЕНИЕ" if moto else "СЕРВИС",Vector3(10.78,5.121,9.391),.394,"e3d8c2")
	for x in [-11.6,-6.,-3.31,.0,3.31,6.,11.6]:
		box(x,4.401,8.334,1.16,.065,.276,iron)
		box(x,4.364,8.334,1.078,.032,.181,glow)
		if absf(x)<5.:p.lamp(Vector3(x,4.084,8.443),"ffefce",4.94,.85,.2)

func stand(x,slot):
	# Shallow rubber strips with a silver surround, flush with the loading
	# aisle. Suspended plaques keep the full exit line and doors available.
	if moto:
		for inset in [[.001,1.743,.012,zinc],[.004,1.682,.014,pitch],[.007,1.617,.016,rubber]]:
			p.tube(Vector3(x,inset[0],0.),inset[1],inset[2],inset[3])
			p.get_child(-1).mesh.radial_segments=64
	else:
		box(x,.005,.0,3.794,.008,5.828,zinc)
		box(x,.007,.0,3.673,.013,5.735,rubber)
		for s in [-1.,1.]:
			box(x+1.717*s,.014,0.,.025,.004,5.65,brass)
			for d in [-1.,1.]:box(x+1.586*s,.014,d*2.782,.288,.004,.021,brass)
	var d=3.204
	for s in [-1.,1.]:box(x+s*.566,3.787,d,.016,.548,.018,zinc)
	box(x,3.396,d,1.44,.457,.075,pitch)
	box(x,3.188,d,1.445,.041,.082,brass)
	for s in [-1.,1.]:
		p.sign_text(("М 0" if moto else "А 0")+str(slot+1),Vector3(x,3.392,d+s*.046),.319,"f7f2e1",0. if s>0 else PI)
	var mat=panel if slot%2==0 else iron
	var a=x-.2
	box(a,.038,-4.883,1.502,.076,.43,ink,"metal")
	for s in [-1.,1.]:
		box(a+s*.594,.684,-4.883,.055,1.24,.091,iron)
	box(a,1.171,-4.883,1.426,.98,.087,mat,"metal")
	var model=(["SCOUT","ROADSTER","ROADSTER","SCOUT"] if moto else ["RIVA","LINEN","RIDGE","WARD"])[slot]
	var style=(["ЭНДУРО","ДОРОЖНЫЙ","ДОРОЖНЫЙ","ЭНДУРО"] if moto else ["СЕДАН","ХЭТЧБЕК","ВНЕДОРОЖНИК","ВЕЗДЕХОД"])[slot]
	box(a,1.17,-4.833,1.214,.021,.024,brass)
	p.sign_text(model,Vector3(a,1.364,-4.826),.195)
	p.sign_text(style,Vector3(a,1.017,-4.826),.104)
	p.sign_text("0"+str(slot+1),Vector3(a,.813,-4.826),.115,"d0b07f")

func sales_desk():
	# A stepped walnut counter with a recessed kick plate and two staffed
	# places. Phone, monitor and receipt roll have separate silhouettes.
	box(0.,.075,-7.38,6.917,.15,.65,ink)
	box(0.,.554,-7.38,7.08,.883,.77,wood,"wood")
	for i in 49:box((i-24)*.143,.544,-6.97,.051,.819,.081,wood)
	box(0.,.796,-6.932,7.134,.055,.077,brass)
	box(0.,1.03,-7.38,7.242,.09,.94,cream,"stone")
	box(0.,.553,-6.9,2.181,.517,.094,pitch)
	p.sign_text("МОТО • ТРЕК" if moto else "АВТО • ПОРТ",Vector3(0.,.528,-6.839),.227)
	for s in [-1.,1.]:
		p.prop("conference_chair",Vector3(s*1.84,.0,-8.462),.903,s*.13)
		p.prop("computer_monitor",Vector3(s*1.767,1.076,-7.312),.453,PI+s*.14,false)
		p.prop("computer_keyboard",Vector3(s*1.77,1.076,-7.656),.042,PI+s*.037,false)
		p.prop("paper_stack",Vector3(s*2.619,1.076,-7.329),.042,s*.106,false)
		p.prop("desk_phone",Vector3(s*.946,1.076,-7.271),.127,.314*s,false)
	p.prop("mug",Vector3(.258,1.076,-7.647),.098,.2,false)

func back_wall():
	box(0.,2.327,-11.,28.96,4.67,.251,siding,"stone")
	box(0.,2.648,-10.834,28.9,3.99,.068,plaster)
	box(0.,.667,-10.826,28.89,1.334,.103,panel)
	box(0.,1.367,-10.79,28.891,.071,.105,cream)
	box(0.,.106,-10.763,28.899,.204,.093,ink)
	for i in 32:box((i-15.5)*.216,2.308,-10.734,.172,4.541,.175,wood)
	box(0.,2.563,-10.563,6.621,1.53,.189,pitch)
	box(0.,1.807,-10.46,6.63,.077,.08,brass)
	p.sign_text("СЕРВИС" if moto else "ОТДЕЛ ПРОДАЖ",Vector3(0.,2.526,-10.451),.548)
	p.prop("wall_clock",Vector3(0.,3.781,-10.531),.517,.0,false)
	# Waiting area and parts wall trade sides in the second hall.
	var s=-1. if moto else 1.
	parts_wall(8.826*s)
	waiting_area(-8.746*s,s)

func parts_wall(x):
	box(x,1.472,-10.456,6.919,2.916,.466,iron,"metal")
	box(x,1.705,-10.213,6.725,2.227,.062,ink)
	box(x,2.719,-10.163,6.843,.337,.103,panel)
	p.sign_text("КОЛЁСА",Vector3(x,2.702,-10.092),.257)
	for i in 6:
		var at=x+(i-2.5)*1.083
		box(at,.392,-10.232,1.059,.74,.814,wood,"wood")
		box(at,.61,-9.782,.31,.039,.077,zinc)
		box(at,.793,-10.212,1.081,.066,.813,cream)
		box(at,1.561,-10.017,.04,1.384,.057,zinc)
		for j in 2:
			if (i==1 and j==0) or (moto and i==4 and j==1):continue
			var wheel=Motors.model(z,2)
			p.add_child(wheel)
			wheel.rotation.y=-PI*.5
			wheel.position=Vector3(at,1.228+j*.794,-9.946)
			wheel.visibility_range_end=58.
			if moto:wheel.scale=Vector3(.986,.986,.64)

func riding_island():
	# Leave the centre aisle and the wheel display accessible from both ends.
	var x=-8.826
	var d=-7.156
	box(x,.079,d,3.943,.158,.792,ink)
	box(x,.429,d,4.04,.589,.921,wood,"wood")
	box(x,.73,d,4.06,.059,.955,rubber)
	box(x,.804,d,4.225,.10,1.041,cream,"wood")
	for s in [-1.,1.]:
		box(x,.475,d+s*.473,3.94,.43,.034,pitch)
		box(x,.299,d+s*.496,3.94,.022,.018,brass)
		p.sign_text("ЭКИПИРОВКА",Vector3(x,.496,d+s*.497),.21,"ede3cd",0. if s>0 else PI)
		for ix in [-1.,1.]:
			box(x+ix*1.536,.503,d+s*.493,.671,.044,.019,zinc)
	# A suspended two-piece light over the island. Its short local falloff
	# keeps the street dark and does not depend on exterior lighting.
	var felt=z.coating("8f8c82","perforated")
	var card_frame=Basis(Vector3.RIGHT,-.913)
	var names=["КОСУХА","КОЖА","ТРЕК","ЭНДУРО","ПЕРЧАТКИ"]
	for s in [-1.,1.]:
		box(x+s*1.453,4.028,d-.733,.074,.056,1.557,iron)
		box(x+s*1.453,3.41,d,.017,1.224,.017,ink)
	box(x,2.782,d,3.637,.078,.264,iron)
	for s in [-1.,1.]:
		box(x+s*.918,2.735,d,1.751,.018,.208,glow)
		p.lamp(Vector3(x+s*.918,2.524,d+.038),"fff2db",2.958,1.693,.76)
	for i in 5:
		var at=x+(i-2)*.772
		box(at,.855,d,.654,.002,.609,felt)
		for s in [-1.,1.]:
			box(at,.856,d+s*.306,.656,.004,.009,pitch)
		box(at,.864,d+.416,.251,.017,.102,ink)
		var c=Vector3(at,.889,d+.408)
		p.bucket(iron).append(Transform3D(card_frame.scaled_local(Vector3(.256,.067,.012)),c))
		p.bucket(cream).append(Transform3D(card_frame.scaled_local(Vector3(.245,.058,.002)),c+card_frame.z*.0067))
		p.sign_text(names[i],c+card_frame.z*.0089,.027,"47231b")
		p.get_child(-1).basis=card_frame

func waiting_area(x,dir):
	p.prop("couch_green",Vector3(x,.0,-9.854),.929,.0,true)
	p.prop("armchair_red",Vector3(x+2.39*dir,.0,-8.391),.904,-dir*1.22)
	box(x,.404,-8.26,1.664,.077,.806,wood,"wood")
	for s in [-1.,1.]:
		for d in [-1.,1.]:box(x+s*.714,.201,-8.26+d*.301,.057,.403,.057,iron,"metal")
	p.prop("books",Vector3(x-.392,.444,-8.211),.212,.0,false)
	p.prop("mug",Vector3(x+.484,.444,-8.187),.123,.152,false)
	z.windows.picture(z,p,"lightkeeper",Vector3(x,2.244,-10.726),1.496,1.995)
	p.prop("book_case",Vector3(x-dir*2.916,.0,-10.081),2.174,.0,true)
	p.prop("Box_wood",Vector3(x-dir*3.964,.0,-9.641),.524,.17,true)
	p.prop("Box_wood",Vector3(x-dir*3.924,.525,-9.644),.361,-.071,true)
	p.prop("Conditioner",Vector3(x+1.765*dir,3.849,-10.499),.442,.0,false)
