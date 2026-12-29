extends RefCounted
const Plan=preload("res://port_layout.gd")
const Props=preload("res://coast_props.gd")
const Grove=preload("res://coast_grove.gd")
var p
var z
var iron
var rust
var stone
var dark
var metal
var wood
var red
var blue
var white
var amber
var light
var snow

static func build(g,parent):
	var street=new()
	street.setup(g,parent)

func setup(g,parent):
	z=g.zone
	iron=z.surf("505855","steel")
	rust=z.surf("834635","steel")
	stone=z.surf("a69d8f","concrete")
	dark=z.surf("222526","steel")
	metal=z.surf("929795","steel")
	wood=z.surf("977358","wood")
	red=z.surf("b65338","steel")
	blue=z.surf("315569","steel")
	white=z.surf("dbd5bc","plaster")
	amber=z.surf("d29c4a","steel")
	light=z.surf("f8c287","",true)
	snow=z.surf("cbcfcf","snow")
	for k in 5:
		p=Props.new()
		parent.add_child(p);p.setup(z)
		var begin=-220.+k*246.
		p.name="PortAvenue"+str(k)
		for i in 6:
			var x=begin+i*41.
			if absf(x)<7. or absf(x+110.)<5. or absf(x-165.)<5. or absf(x-620.)<28.:continue
			streetlight(x,-1. if i%2 else 1.,i==0 or i==3)
		if k==0:
			stop()
			booth(-56.,10.)
			p.prop("car",Vector3(-138.,.015,10.),1.55,PI*.485,true)
		if k==1:
			civic()
			market_square()
		if k>=2:
			for spot in Plan.WAREHOUSES:
				if spot.x>=begin and spot.x<begin+246.:warehouse(spot)
		if k==3:
			booth(511.,13.82)
			booth(622.,13.72)
			tank_farm()
		if k==4:
			portal(964.)
		p.finish()
	greenery(g.region.grove,parent)
	preload("res://quay_lane.gd").build(g,parent)

func box(x,y,depth,w,h,d,mat,solid:=""):
	p.box(Vector3(x,y,depth),Vector3(w,h,d),mat,solid)

func streetlight(x,s,working):
	var at=s*5.32
	box(x,3.89,at,.202,7.78,.208,stone,"stone")
	box(x,.57,at,.243,1.14,.246,iron)
	for k in 3:box(x,.41+k*.237,at,.251,.078,.252,white)
	p.strut(Vector3(x,7.65,at),Vector3(x,8.24,s*3.32),.093,iron)
	p.strut(Vector3(x,7.11,at),Vector3(x,8.03,s*3.91),.053,dark)
	p.lamp_head(Vector3(x,8.2,s*3.18),s*PI*.5,1.08,"ffd7a4",6.53 if working else 0.,15.)

func stop():
	var x=Plan.STOP.x
	var d=Plan.STOP.y
	box(x,2.84,d,8.,.229,2.96,blue,"metal")
	box(x,2.98,d,8.04,.077,2.99,snow)
	box(x,2.76,d-1.49,7.98,.316,.067,white)
	box(x,1.34,d+1.33,7.64,2.68,.184,iron,"metal")
	for i in 13:
		var px=x-3.49+i*.58
		box(px,1.57,d+1.213,.553,1.855,.062,[blue,metal,blue,white][posmod(i,4)])
	for s in [-1.,1.]:
		box(x+3.76*s,1.36,d,.169,2.72,2.64,blue,"metal")
		box(x+s*3.72,1.36,d-1.324,.222,2.72,.08,white)
	for i in 2:
		var a=x-2.+i*2.67
		for side in [-1.,1.]:box(a+side,.21,d+.48,.182,.42,.508,iron)
		box(a,.46,d+.48,2.62,.088,.52,wood,"wood")
		for y in [.722,.925]:box(a,y,d+.771,2.62,.15,.056,wood)
	box(x+2.75,1.52,d+1.14,1.03,1.34,.08,white)
	for j in 12:box(x+2.75,1.991-j*.083,d+1.088,.78 if j%4 else .45,.027,.02,ink_color(j))
	box(x,2.916,d-1.537,4.4,.671,.041,blue)
	p.sign_text("ПОРТОВАЯ",Vector3(x,2.928,d-1.57),.43,"eee8cb",PI)
	p.prop("metaltrashcan_beaten_filled",Vector3(x-5.,0.,d),1.,.5,true)
	p.lamp(Vector3(x+2.4,2.58,d),"f9ddb2",5.,2.4)

func ink_color(i):
	return red if i%4==0 else iron

func booth(x,d):
	# Open payphone kiosk with weathered enamel, handset and coiled cable.
	box(x,2.48,d,1.31,.194,1.29,red,"metal")
	box(x,2.61,d,1.344,.08,1.342,snow)
	box(x,2.23,d-.612,1.22,.328,.047,white)
	p.sign_text("ТЕЛЕФОН",Vector3(x,2.24,d-.641),.231,"47281f",PI)
	box(x,1.21,d+.59,1.25,2.42,.112,rust,"metal")
	for s in [-1.,1.]:
		box(x+.587*s,.398,d,.092,.81,1.21,red,"metal")
		for q in [-1.,1.]:box(x+.587*s,1.402,d+q*.562,.104,2.02,.086,red,"metal")
		for y in [1.16,1.83,2.31]:box(x+.587*s,y,d,.056,.059,1.16,rust)
		box(x+.588*s,1.598,d,.044,1.61,.053,red)
	box(x,1.358,d+.393,.63,.855,.239,blue,"metal")
	box(x-.072,1.526,d+.258,.322,.176,.039,dark)
	for i in 3:
		for j in 4:box(x-.188+i*.109,1.344-j*.083,d+.251,.075,.052,.039,metal)
	box(x+.197,1.396,d+.181,.085,.402,.09,dark)
	for y in [1.211,1.59]:box(x+.198,y,d+.15,.139,.106,.144,dark)
	p.strut(Vector3(x+.195,1.18,d+.15),Vector3(x+.109,.78,d+.18),.023,dark)
	p.strut(Vector3(x+.109,.78,d+.18),Vector3(x,.971,d+.313),.023,dark)

func civic():
	# Keep the short western frontage in its own batch, away from the east market.
	var east=p
	p=Props.new()
	east.get_parent().add_child(p)
	p.setup(z)
	p.name="PortDutyYard"
	service_yard()
	p.finish()
	p=east
	for x in [31.,-27.,151.]:
		box(x,1.52,5.6,.101,3.04,.102,metal,"metal")
		box(x,2.668,5.6,.105,1.12,1.17,blue)
		box(x,2.667,5.6,.123,.773,.842,white)
		for s in [-1.,1.]:
			p.sign_text("P",Vector3(x+s*.078,2.677,5.6),.664,"294759",PI*s*.5)
	for x in [43.,94.,141.]:
		box(x,.32,14.,5.1,.64,1.23,stone,"stone")
		box(x,.665,14.,4.84,.066,1.041,wood)
		p.prop("bush02",Vector3(x,.71,14.),1.46,x)
		p.prop("bush02",Vector3(x+1.36,.69,14.),1.06,-x)
		p.prop("bush02",Vector3(x-1.59,.69,14.),1.18,x*.19)
	booth(39.,-16.7)
	for x in [81.,107.]:
		for s in [-1.,1.]:box(x+s*1.186,.29,-18.7,.14,.62,.632,iron)
		box(x,.56,-18.7,2.74,.116,.65,wood,"wood")
		for y in [.87,1.12]:box(x,y,-19.,2.74,.19,.103,wood)
		p.prop("TrashCan",Vector3(85.93 if x==81. else x+2.5,.016,-18.7),.98,.017,true)
	# Four hanging wires sag between the concrete poles.
	for i in 6:
		var x=31.+i*27. if i<5 else 156.38
		box(x,4.23,18.,.224,8.46,.224,stone,"stone")
		box(x,8.17,18.,.19,.124,2.43,iron)
		for j in 4:
			var side=17.14+j*.58
			box(x,8.311,side,.137,.221,.131,dark)
			if i==5:continue
			var prev=Vector3(x,8.398,side)
			for k in range(1,9):
				var t=k/8.
				var to=Vector3(lerpf(x,156.38 if i==4 else x+27.,t),8.398-4.*t*(1.-t)*(.81+j*.058),side)
				p.strut(prev,to,.031,dark)
				prev=to
	var board=Vector3(174.,3.23,-6.73)
	box(board.x,1.97,board.z,.161,3.94,.167,metal,"metal")
	p.box(board,Vector3(.123,1.66,5.33),blue)
	p.sign_text("ПОРТ    1 км",board+Vector3(-.08,.29,0.),.537,"eae2d3",-PI*.5)
	p.sign_text("АЗС    450 м",board+Vector3(-.08,-.35,0.),.464,"eae2d3",-PI*.5)

func service_yard():
	# Leave the station apron, engine lane and both cross-block patrols open.
	for x in [-96.91,-74.54]:
		var base=Vector3(x,0.,19.76)
		p.tube(base+Vector3.UP*.503,.139,1.006,red,true)
		for h in [.104,.784,.973]:
			p.tube(base+Vector3.UP*h,.185,.077,rust if h<.5 else red)
		p.tube(base+Vector3.UP*.374,.144,.091,white)
		p.tube(base+Vector3.UP*.658,.091,.431,red,false,Vector3.RIGHT)
		for s in [-1.,1.]:
			p.tube(base+Vector3(.214*s,.658,0.),.108,.064,metal,false,Vector3.RIGHT)
		box(x,1.055,19.76,.103,.099,.103,dark)
	# A police bulletin stand with mugshots under an oxidised metal hood.
	var b=-54.12
	for s in [-1.,1.]:
		box(b+s*1.412,1.195,20.46,.093,2.39,.118,iron,"metal")
		box(b+s*1.412,.125,20.46,.274,.25,.294,stone)
	box(b,1.618,20.46,3.11,1.619,.145,blue,"metal")
	box(b,2.492,20.4,3.27,.134,.549,iron)
	box(b,2.595,20.4,3.286,.081,.56,snow)
	p.sign_text("ИХ РАЗЫСКИВАЕТ ПОЛИЦИЯ",Vector3(b,2.212,20.36),.21,"e9dfbc",PI)
	for j in 5:
		var a=b-1.154+j*.576
		var h=1.49+.048*sin(2.16*j)
		box(a,h,20.369,.503,.856,.029,white if j%2 else stone)
		box(a,h+.137,20.345,.314,.401,.027,metal)
		box(a,h+.185,20.329,.157+.035*sin(a),.206,.016,iron)
		box(a,h-.006,20.329,.285,.102,.016,iron)
		for k in 4:box(a,h-.136-.067*k,20.343,.376 if k!=3 else .228,.026,.027,rust if k==0 else dark)
	# Illuminated bus stop flag with route numbers and a recessed lamp.
	var pole=-58.88
	box(pole,2.177,11.63,.127,4.354,.127,iron,"metal")
	for y in [.56,1.09,1.62]:box(pole,y,11.63,.148,.237,.148,white)
	box(pole,3.146,11.52,.928,1.49,.132,blue)
	box(pole,3.361,11.441,.759,.9,.053,white)
	box(pole,3.362,11.407,.611,.337,.026,dark)
	for i in 4:box(pole-.218+i*.144,3.413,11.384,.111,.116,.032,white)
	for s in [-1.,1.]:box(pole+s*.19,3.172,11.401,.106,.123,.041,dark)
	p.sign_text("3   17",Vector3(pole,2.666,11.443),.272,"eee8c9",PI)
	box(pole,4.285,11.51,1.14,.161,.529,iron)
	box(pole,4.397,11.51,1.176,.072,.554,snow)
	box(pole,4.189,11.402,.966,.066,.253,light)
	p.lamp(Vector3(pole,4.036,11.177),"eecf99",6.7,2.85)
	# Short planted islands bound the gap between the two stations.
	for x in Plan.PLANTERS:
		box(x,.295,Plan.PLANTER_Z,3.129,.59,1.477,stone,"stone")
		box(x,.602,Plan.PLANTER_Z,3.198,.102,1.526,stone)
		box(x,.662,Plan.PLANTER_Z,3.022,.047,1.313,dark)
		box(x,.713,Plan.PLANTER_Z,3.047,.061,1.333,snow)
		for i in 3:p.prop("bush02",Vector3(x-1.+i,.612,Plan.PLANTER_Z),1.228+.21*sin(i+x),i+x,false)
	parked_car(-40.34,11.32,.108,"749098")
	parked_car(-73.97,11.63,-1.665,"a07055")
	parked_car(-64.14,29.45,2.938,"b8b4a2")
	# Precast wall panels with a service entrance between the two yards.
	for mid in [-89.,-73.,-52.,-36.]:
		box(mid,.898,46.,15.88,1.796,.227,stone,"stone")
		box(mid,1.827,46.,15.921,.092,.305,iron)
		box(mid,1.916,46.,15.93,.095,.317,snow)
		for j in 4:
			var a=mid-7.919+j*4.
			box(a,.991,46.,.25,1.982,.464,stone,"stone")
			box(a+1.982,.913,45.878,3.685,1.515,.038,iron)
			box(a+1.982,.913,45.855,3.548,1.389,.044,stone)

func parked_car(x:float,depth:float,angle:float,paint:String):
	var wagon=p.prop("car",Vector3(x,.016,depth),1.536,angle,true)
	# Imported surfaces are shared with repairable cars. Tint these instances only.
	for m in wagon.find_children("*","MeshInstance3D",true,false):
		for i in m.mesh.get_surface_count():
			var src=m.get_active_material(i)
			if src is StandardMaterial3D:
				var mat=src.duplicate()
				mat.albedo_color*=Color(paint)
				m.set_surface_override_material(i,mat)

func market_square():
	# Keep both zebra crossings, door swings and the patrol strip clear.
	for x in [55.1,75.08,112.3,133.9]:
		box(x,.256,-18.63,3.04,.512,1.53,stone,"stone")
		box(x,.519,-18.63,3.14,.103,1.63,stone)
		box(x,.575,-18.63,2.91,.032,1.42,dark)
		for offset in [-.92,.0,.92]:
			p.prop("bush02",Vector3(x+offset,.475,-18.63),1.06+offset*.21,x+offset)
		box(x,.595,-18.63,3.065,.053,1.56,snow)
	for x in [50.,87.,101.,139.]:
		box(x,.016,-17.,1.97,.046,1.97,dark)
		for j in 11:
			box(x-.88+j*.176,.046,-17.,.087,.031,1.97,iron)
	# A sun-bleached row of notices outside the clinic.
	var b=59.27
	for s in [-1.,1.]:
		box(b+s*1.12,1.12,-19.85,.071,2.24,.095,iron,"metal")
	box(b,1.54,-19.85,2.4,1.48,.105,blue,"wood")
	box(b,2.33,-19.85,2.54,.085,.37,metal)
	box(b,2.405,-19.85,2.55,.075,.38,snow)
	p.sign_text("ОБЪЯВЛЕНИЯ",Vector3(b,2.068,-19.777),.24,"efe7c8")
	for j in 6:
		var cx=b-.94+j*.37
		var cy=1.48+.092*sin(j*3.57)
		box(cx,cy,-19.785,.313,.42+.12*cos(j),.021,white if j%2 else stone)
		for k in 5:
			box(cx,cy+.129-.053*k,-19.767,.234 if k<4 else .163,.018,.017,red if k==0 else iron)
	# Retaining walls with a service entrance behind the shops.
	for x in [46.,67.,88.,115.,136.]:
		box(x,.81,-45.,20.78,1.62,.31,stone,"stone")
		box(x,1.665,-45.,20.99,.091,.385,iron)
		box(x,1.74,-45.,20.99,.067,.386,snow)
		for j in 5:box(x-10.5+j*4.2,.9,-45.,.25,1.8,.49,stone,"stone")
	for x in [44.,95.,144.]:
		p.prop("car",Vector3(x,.017,-30.2),1.56,-1.27+x*.003,true)
	for x in [49.,82.,106.,140.]:
		for k in 4:
			var a=x+1.32*k
			box(a,.369,-5.16,.106,.738,.106,iron,"metal")
			box(a,.657,-5.16,.121,.094,.121,white)
			if k<3:
				for y in [.32,.61]:box(a+.66,y,-5.16,1.32,.037,.04,iron)
		p.block(Vector3(x+1.98,.355,-5.16),Vector3(4.,.71,.093))

	# Signs mount to the existing rail. The gutter lips sit below boot
	# height, with no new invisible obstruction across the loading route.
	for x in [82.,109.96]:
		box(x,1.816,-5.16,.07,2.352,.072,iron)
		box(x,2.577,-5.16,.084,.808,.71,white)
		box(x,2.577,-5.16,.097,.737,.649,blue)
		for s in [-1.,1.]:
			p.sign_text("P",Vector3(x+s*.062,2.565,-5.16),.596,"eee8d4",PI*s*.5)
	for x in [69.51,80.393,91.681,98.818,115.93]:
		box(x,.009,-8.045,.76,.032,.312,iron)
		box(x,.03,-8.046,.68,.026,.284,dark)
		for i in 8:box(x-.301+.086*i,.049,-8.047,.037,.019,.259,metal)
	# High-visibility end caps face approaching traffic.
	for x in [85.96,105.98]:
		box(x,.127,-5.173,.328,.266,.318,stone)
		box(x,.296,-5.165,.256,.075,.29,amber)

func greenery(grove,parent):
	var paths=preload("res://port_blocks.gd").approaches()
	var birch=[]
	var scrub=[]
	var rng=RandomNumberGenerator.new();rng.seed=511409
	for s in [-1.,1.]:
		for i in range(-14,24):
			var x=i*14.+rng.randf_range(-3.,3.)
			var zz=s*rng.randf_range(10.4,16.4)
			if absf(x)<20. or absf(x+110.)<10. or absf(x-165.)<10.:continue
			if s<0. and x>30. and x<150.:continue
			if s>0. and (x> -100. and x< -30. or x>24. and x<172.):continue
			for walk in paths:
				var clear=walk.grow(1.79)
				if clear.has_point(Vector2(x,zz)):
					x=clear.position.x-.01 if x<walk.get_center().x else clear.end.x
			var pos=Vector3(x,-.34,zz)
			grove.add_pose(birch,pos,rng.randf_range(0.,TAU),rng.randf_range(7.,12.3))
			grove.add_pose(scrub,pos+Vector3(1.,.19,-.48),x,rng.randf_range(.81,1.77))
			z.collide(parent,pos+Vector3.UP*2.,Vector3(.34,4.,.34)).set_meta("surface","wood")
	for i in 13:
		var a=-97.+5.42*i
		if absf(a+62.5)<3.5:continue
		var pos=Vector3(a,-.31,49.+1.55*sin(i))
		grove.add_pose(birch,pos,a,10.5+2.38*cos(a))
		grove.add_pose(scrub,pos+Vector3(1.45,.17,.78),a,2.2+.66*sin(a))
		z.collide(parent,pos+Vector3.UP*2.,Vector3(.34,4.,.34)).set_meta("surface","wood")
	for x in [50.,87.,101.,139.]:
		grove.add_pose(birch,Vector3(x,-.32,-17.),x,9.+fmod(x,4.))
		z.collide(parent,Vector3(x,1.9,-17.),Vector3(.34,4.,.34)).set_meta("surface","wood")
	for i in 20:
		var x=35.+i*5.91
		var pos=Vector3(x,-.31,rng.randf_range(-54.,-47.))
		grove.add_pose(birch,pos,x,rng.randf_range(8.,17.))
		grove.add_pose(scrub,pos+Vector3(1.,.17,1.68),x,rng.randf_range(1.17,2.26))
		z.collide(parent,pos+Vector3.UP*2.,Vector3(.34,4.,.34)).set_meta("surface","wood")
	grove.batch(parent,Grove.Kind.BIRCH,birch,true)
	grove.batch(parent,Grove.Kind.BARK,birch,true)
	grove.batch(parent,Grove.Kind.SCRUB,scrub,true)

func warehouse(where):
	var x=where.x
	var d=where.y
	var s=signf(-d)
	var workshop=where==Plan.WAREHOUSES[0]
	if not workshop:box(x,3.9,d,46.,7.8,27.,stone,"stone")
	box(x,7.97,d,46.89,.34,27.63,iron)
	box(x,8.192,d,46.96,.125,27.64,snow)
	var face=d+s*13.5
	for j in 4:
		var a=x-16.5+j*11.
		if workshop and j>=2:continue
		box(a,2.47,face+s*.12,7.2,4.94,.235,iron if j%2 else blue)
		box(a,2.44,face+s*.25,.074,4.88,.051,dark)
		for k in 4:box(a,1.+k*.962,face+s*.252,7.23,.067,.076,metal)
		box(a,6.4,face+s*.061,9.,1.37,.162,dark)
		for k in 7:box(a-3.11+k*1.025,6.4,face+s*.152,.074,1.37,.065,iron)
		box(a,5.36,face+s*.584,7.94,.118,1.487,iron)
		box(a-4.9,3.98,face+s*.224,.181,7.96,.177,rust)
	box(x,8.936,face-s*.16,13.2,2.08,.24,iron)
	for post in [-5.3,5.3]:box(x+post,8.3,face-s*.48,.14,3.2,.14,metal)
	p.sign_text("СКЛАД  "+str(Plan.WAREHOUSES.find(where)+1),Vector3(x,8.936,face),1.56,"c48f62",PI if s<0. else 0.)
	for i in 3:
		var pos=Vector3(x-13.+i*8.,.012,face+s*9.)
		p.prop("Cargo_1_close",pos,2.64,0.,true)
		if i==1:p.prop("Cargo_1_close",pos+Vector3.UP*2.64,2.64,PI,true)

func tank_farm():
	for i in 4:
		var x=701.+i*32.
		p.tube(Vector3(x,6.61,-47.),11.83,13.22,metal,true)
		for y in [1.,4.,10.87,13.26]:p.tube(Vector3(x,y,-47.),11.99,.347,rust)
		p.tube(Vector3(x,13.75,-47.),.68,1.238,iron)
		p.sign_text("0"+str(i+1),Vector3(x,7.41,-35.11),3.47,"e3cf92")
		for j in range(5):box(x-5.+j*2.5,2.,-29.,.163,4.,.162,iron)
		box(x,4.13,-29.,32.07,.36,.394,rust)
		box(x,4.628,-29.,32.07,.284,.296,metal)

func portal(x):
	for s in [-1.,1.]:
		for dx in [-1.5,1.5]:
			box(x+dx,4.,s*7.4,.273,8.,.266,iron,"metal")
			box(x+dx,.625,s*7.4,.805,1.25,.791,stone,"stone")
			for i in 5:
				p.strut(Vector3(x+1.5,1.+i*1.36,s*7.4),Vector3(x-1.5,2.36+i*1.36,s*7.4),.142,iron)
	for y in [6.88,7.93]:box(x,y,.0,3.43,.251,16.2,iron)
	box(x-1.834,7.41,.0,.188,1.66,14.165,blue)
	p.sign_text("Ю Ж Н Ы Й    П О Р Т",Vector3(x-1.966,7.41,0.),1.017,"ebe2cb",-PI*.5)
	for side in [-1.,1.]:
		box(x-1.286,6.63,side*4.,.39,.159,.981,light)
		p.lamp(Vector3(x-1.32,6.38,side*4.),"e7c292",10.,5.)
