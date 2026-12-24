extends RefCounted
# Road-facing entrance is east of the stack, on the north wall.
const BOUNDS=Rect2(-107,-206,22,10)
const GATE=Vector3(-91.95,0.,-206.)
const HEARTH=Vector3(-88.37,.003,-196.98)
const BENCH=Vector3(-89.28,.884,-202.84)

static func shell(line,frame):
	var z=line.z
	var ochre=z.surf("bd8234","steel")
	var green=z.surf("39605c","steel")
	var grey=z.surf("635b50","concrete")
	# Separate walls, navigable threshold, no collision spanning the doorway.
	for x in [-106.87,-85.13]:
		z.box(Vector3(x,3.43,-201),Vector3(.26,6.86,10),"905c49","brick",true)
	z.box(Vector3(-96,3.43,-196.13),Vector3(21.48,6.86,.26),"9b604c","brick",true)
	for span in [Vector2(-106.74,GATE.x-.86),Vector2(GATE.x+.86,-85.26)]:
		var p=Vector3((span.x+span.y)*.5,3.43,-205.87)
		var w=span.y-span.x
		z.box(p,Vector3(w,6.86,.26),"9b604c","brick",true)
		line.piece(Vector3(p.x,.46,-206.025),Vector3(w,.96,.082),frame)
	z.box(GATE+Vector3(0.,4.66,.13),Vector3(1.72,4.4,.26),"965844","brick",true)
	z.box(Vector3(-96,6.62,-201),Vector3(22,.22,10),"423d38","steel",true)
	z.box(Vector3(-96,-.048,-201),Vector3(21.65,.104,9.76),"6d6b60","concrete",true)
	for x in [-.89,.89]:
		line.piece(GATE+Vector3(x,1.28,.03),Vector3(.105,2.6,.56),green)
		for i in 5:line.piece(GATE+Vector3(x,.21+.22*i,-.26),Vector3(.109,.114,.044),ochre)
	line.piece(GATE+Vector3(0,2.92,-.1),Vector3(3.73,.74,.16),green)
	line.lettering("КОТЕЛЬНАЯ  № 3",GATE+Vector3(0,2.94,-.195),.402,"f4dfaa",PI)
	line.piece(GATE+Vector3(0.,3.46,-.65),Vector3(4.12,.13,1.48),line.iron)
	line.piece(GATE+Vector3(0.,3.57,-.65),Vector3(4.13,.116,1.48),line.frost)
	line.piece(GATE+Vector3(0.,3.32,-.85),Vector3(.72,.1,.19),z.surf("ffcc81","",true))
	z.light(GATE+Vector3(0,3.07,-.86),1.72,5.2,"ffb768",true)
	for x in [-105.,-100.,-95.,-90.,-86.]:
		line.piece(Vector3(x,6.12,-201),Vector3(.32,.51,9.7),line.iron)
		for side in [-1.,1.]:
			line.rod(Vector3(x,5.,-201.+4.7*side),Vector3(x,5.97,-201.+3.57*side),.125,line.metal)
	for y in [3.57,4.2]:
		line.rod(Vector3(-106.65,y,-196.68),Vector3(-86.,y,-196.68),.27,ochre)
		line.rod(Vector3(-86.,y,-196.68),Vector3(-86.,y,-204.8),.27,ochre)
	for i in 3:
		var p=Vector3(-104.56+i*3.56,0,-198.7)
		line.drum(p+Vector3.UP*2.16,1.14,1.14,4.24,green,true)
		for y in [.22,1.17,3.33,4.19]:
			line.drum(p+Vector3.UP*y,1.186,1.186,.135,line.metal)
		line.drum(p+Vector3.UP*4.55,.61,1.13,.59,grey)
		line.drum(p+Vector3.UP*5.68,.41,.41,1.73,line.iron)
		line.piece(p+Vector3(0,1.65,-1.14),Vector3(1.04,1.3,.15),line.dark)
		line.lettering("0"+str(i+1),p+Vector3(0,1.76,-1.24),.63,"cfb984",PI)
		# Red hand wheels and radial spokes on the service line.
		var axle=p+Vector3(0,1.18,-1.44)
		line.rod(axle,axle+Vector3.BACK*.38,.075,line.metal)
		var red=z.surf("973b2d","steel")
		for j in 12:
			var a=Vector3.UP.rotated(Vector3.BACK,j*TAU/12.)*.226
			line.rod(axle+a,axle+a.rotated(Vector3.BACK,TAU/12.),.042,red)
			if j%3==0:line.rod(axle,axle+a,.033,red)
	for x in [-100.,-91.9]:
		for dx in [-.67,.67]:line.rod(Vector3(x+dx,6.51,-201.21),Vector3(x+dx,4.71,-201.21),.025,line.iron)
		line.piece(Vector3(x,4.71,-201.21),Vector3(1.74,.19,.49),green)
		line.piece(Vector3(x,4.61,-201.21),Vector3(1.62,.075,.346),z.glass)
		z.light(Vector3(x,4.4,-201.21),1.95,8.,"9dbccd" if x< -95. else "ffda9a")
	for side in [-1.,1.]:
		for j in 21:line.piece(Vector3(-105.+j*.94,.011,-202.5+side*1.11),Vector3(.67,.008,.069),ochre)
	z.box(BENCH-Vector3.UP*.062,Vector3(2.31,.12,.95),"966749","wood",true)
	for dx in [-.99,.99]:
		z.box(BENCH+Vector3(dx,-.495,0),Vector3(.128,.779,.805),"466760","steel",true)
	z.put("Barrel_1",-86.63,-204.53,.993,.01,-.21,true)
	z.put("Palet_stack",-104.,-204.97,.79,.01,.022,true)
	z.put("armchair_red",-94.4,-197.64,1.,.012,2.64,true)
	line.piece(HEARTH+Vector3(0,4.57,.154),Vector3(.23,3.91,.23),line.iron)
	z.light(HEARTH+Vector3(0,2.21,-.87),.65,3.4,"ffaf65")
	# Return line, pressure bank, breaker indicators and repair notes.
	for j in 3:
		var p=Vector3(-92.53+j*1.09,0,-196.52)
		z.box(p+Vector3.UP*1.112,Vector3(1.064,2.22,.536),"495952","steel",true)
		line.piece(p+Vector3(0,1.119,-.276),Vector3(.974,2.08,.052),green)
		line.piece(p+Vector3(0,1.597,-.31),Vector3(.839,.423,.033),line.dark)
		for sign_ in [-1,1]:
			var meter=p+Vector3(sign_*.194,1.625,-.339)
			line.piece(meter,Vector3(.34,.247,.034),z.surf("cdc28e","plaster"))
			line.rod(meter+Vector3(0,-.091,-.021),meter+Vector3(.094*sin(j+sign_*1.6),.094,-.021),.024,line.dark)
		for k in 5:
			line.piece(p+Vector3(-.32+k*.16,1.22,-.33),Vector3(.079,.082,.069),z.surf("ff9829","",true) if (k+j)%4==0 else line.iron)
			line.piece(p+Vector3(0,.27+k*.067,-.322),Vector3(.582,.029,.047),line.dark)
		line.rod(p+Vector3.UP*2.19,p+Vector3.UP*3.59,.091,line.iron)
		line.lettering("Т-"+str(j+1),p+Vector3(0,.874,-.326),.192,"d9ccb4",PI)
	line.lettering("ОБРАТКА    ←     03",Vector3(-91.43,2.921,-196.286),.374,"e2cd98",PI)
	for zed in [-203.5,-202.81,-202.12]:
		line.rod(Vector3(-85.69,.014,zed),Vector3(-85.69,3.53,zed),.144,ochre)
		for h in [.82,1.03,3.12]:line.piece(Vector3(-85.69,h,zed),Vector3(.259,.076,.23),line.iron)
	for h in [.76,1.43]:
		line.piece(Vector3(-85.44,h,-199.92),Vector3(.323,.058,2.78),grey)
		for j in 4:line.piece(Vector3(-85.55,h+.184,-201.+j*.29),Vector3(.21,.338,.244),green if j%2 else line.dark)
	z.collide(z,Vector3(-85.55,1.,-201.39),Vector3(.58,2.2,5.72)).set_meta("surface","metal")
	for j in 4:
		line.piece(BENCH+Vector3(-.24+j*.031,.005+.002*j,-.142),Vector3(.228,.003,.31),z.surf("cab68c","plaster"),-.24+.1*j)

static func entrance(g):
	var room=Node3D.new()
	g.zone.add_child(room)
	room.position=GATE+Vector3.BACK*3.5
	room.rotation.y=PI
	return g.street.build_panel(room,1.72,2.46)
