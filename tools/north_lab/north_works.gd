extends RefCounted

# The old workers' bus stop faces west. The bench has three slats, with
# the middle one directly under the pickup so small items don't float.
const LOOT=Vector3(13.85,.503,-67.85)
const SHELTER=Rect2(11.25,-71.09,3.6,6.48)
const STACK=Vector3(-96,0,-208)

static func indoor(p:Vector3):
	return p.y<2.72 and SHELTER.has_point(Vector2(p.x,p.z))

static func build(line):
	halt(line)
	boiler(line)
	crossing(line)

static func halt(line):
	var z=line.z
	var mid=LOOT.z
	var enamel=z.surf("305a61","steel")
	var ivory=z.surf("e4d4ac","plaster")
	var timber=z.surf("996447","wood")
	line.piece(Vector3(13.05,-.048,mid),Vector3(3.66,.138,6.56),z.surf("989080","concrete"))
	z.box(Vector3(14.59,1.36,mid),Vector3(.2,2.72,6.04),"6c665b","concrete",true)
	for side in [-1.,1.]:
		var edge=mid+side*2.935
		z.box(Vector3(13.52,1.36,edge),Vector3(2.12,2.72,.17),"918c7a","concrete",true)
		line.piece(Vector3(13.52,.32,edge),Vector3(2.143,.62,.19),enamel)
		line.piece(Vector3(13.52,1.8,edge),Vector3(1.8,1.225,.194),enamel)
		line.lettering("14",Vector3(13.52,1.81,edge+side*.103),.95,"efdaaa",0. if side>0 else PI)
		line.rod(Vector3(12.46,2.03,edge),Vector3(11.49,2.71,edge),.116,line.iron)
	z.box(Vector3(13.05,2.8,mid),Vector3(3.6,.16,6.48),"948a74","concrete",true)
	line.piece(Vector3(13.05,2.945,mid),Vector3(3.587,.136,6.46),line.frost)
	line.piece(Vector3(11.29,2.725,mid),Vector3(.12,.398,6.48),enamel)
	line.piece(Vector3(11.216,2.887,mid),Vector3(.022,.035,6.47),ivory)
	line.lettering("С Е В Е Р Н Ы Й    Б О Р",Vector3(11.218,2.714,mid),.279,"f2e7bf",-PI*.5)
	mural(line)
	for side in [-1.,1.]:
		var at=mid+side*1.45
		line.piece(Vector3(13.85,.211,at),Vector3(.44,.42,.163),line.iron)
		line.piece(Vector3(14.143,.624,at),Vector3(.079,.795,.069),line.iron)
	for i in 3:
		line.piece(Vector3(13.68+.17*i,.459,mid),Vector3(.155,.082,3.67),timber)
	for h in [.745,.93]:
		line.piece(Vector3(14.086,h,mid),Vector3(.045,.155,3.65),timber)
	z.collide(z,Vector3(13.85,.251,mid),Vector3(.497,.5,3.67)).set_meta("surface","wood")
	z.collide(z,Vector3(14.1,.797,mid),Vector3(.07,.43,3.65)).set_meta("surface","wood")
	z.put("metaltrashcan_beaten_filled",13.53,mid-2.364,.714,.021,.14,true)
	line.piece(Vector3(13.03,2.653,mid),Vector3(.345,.136,1.39),line.dark)
	line.piece(Vector3(13.03,2.575,mid),Vector3(.212,.056,1.224),z.glass)
	z.streetlights.append(z.light(Vector3(12.96,2.39,mid),0.,5.5,"ffc27d"))
	# Enamel bus pictogram seen on approach from the shop.
	var pole=Vector3(11.64,0.,mid+3.333)
	line.piece(pole+Vector3.UP*1.494,Vector3(.076,2.99,.072),line.iron)
	z.collide(z,pole+Vector3.UP*1.49,Vector3(.079,2.98,.074)).set_meta("surface","metal")
	var board=pole+Vector3(0,2.735,.073)
	line.piece(board,Vector3(.698,.837,.071),z.surf("2d5573","steel"))
	line.piece(board,Vector3(.571,.592,.087),ivory)
	line.piece(board,Vector3(.449,.25,.115),line.dark)
	for i in [-1,0,1]:
		line.piece(board+Vector3(.14*i,.041,0),Vector3(.104,.091,.128),ivory)
		if i:line.piece(board+Vector3(.14*i,-.151,0),Vector3(.069,.075,.116),line.dark)

static func mural(line):
	# Hand-set ceramic tiles: sunset reflected on a river between firs.
	# Keep every colour in the same instanced batch as the street details.
	var palette=[]
	for tint in ["254749","47767b","7aaba4","d4c89a","c97438","a0422e"]:
		palette.append(line.z.surf(tint,"plaster"))
	var pines=[Vector2i(4,12),Vector2i(9,9),Vector2i(15,14),Vector2i(20,7),Vector2i(40,9),Vector2i(46,13),Vector2i(50,7)]
	for col in 53:
		for row in 20:
			if (col*79+row*139)%137==5:continue
			var swatch=2 if row<16 else 1
			var r=Vector2(col-32,row-11).length()
			if r<8.:swatch=3
			if r<6.:swatch=4 if row>10 else 5
			if row<7+2.*cos(col*.24):swatch=1
			if row<5:
				swatch=3 if (row+col)%5 else 2
				if abs(col-32)<5-row%2:swatch=4
			if row<3.+.006*(col-26)*(col-26):swatch=0
			for tree in pines:
				var dy=tree.y+4-row
				if dy>=0 and row>=4 and abs(col-tree.x)<=dy*.27-(dy%4)*.14:swatch=0
			line.piece(Vector3(14.474,.401+.11*row,LOOT.z+(col-26)*.105),Vector3(.04,.104,.099),palette[swatch])

static func boiler(line):
	var z=line.z
	var soot=z.surf("343c3b","steel")
	var frame=z.surf("7e7766","concrete")
	var oxide=z.surf("8a3b2b","brick")
	var chalk=z.surf("d9c6a4","brick")
	var lamp=z.surf("ff4c21","",true)
	z.box(Vector3(-96,3.43,-201),Vector3(22,6.86,10),"9b604c","brick",true)
	line.piece(Vector3(-96,.46,-201),Vector3(22.14,.96,10.14),frame)
	line.piece(Vector3(-96,6.78,-201),Vector3(22.4,.26,10.4),line.dark)
	line.piece(Vector3(-96,6.979,-201),Vector3(22.38,.18,10.37),line.frost)
	# Glazed bays on the long wall and both gables. One furnace window
	# still catches the yard light, the rest are dark.
	for face in [-1.,1.]:
		for i in 8:
			var x=-105.45+i*2.7
			var edge=-201.+face*5.05
			line.piece(Vector3(x-1.365,3.442,edge),Vector3(.233,6.57,.214),frame)
			if i in [3,4]:continue
			line.piece(Vector3(x,3.617,edge),Vector3(1.926,3.42,.153),soot)
			for h in [1.88,2.736,3.61,4.476,5.34]:
				line.piece(Vector3(x,h,edge+face*.092),Vector3(2.02,.072,.144),line.iron)
			for dx in [-.964,0.,.964]:
				line.piece(Vector3(x+dx,3.61,edge+face*.12),Vector3(.075,3.48,.107),line.iron)
			line.piece(Vector3(x,1.919,edge+face*.157),Vector3(2.06,.067,.26),line.frost)
		var end=-96.+11.04*face
		for i in 3:
			var depth=-204.+3.*i
			line.piece(Vector3(end,3.08,depth),Vector3(.136,3.89,2.15),soot)
			for h in [1.136,2.1,3.08,4.05,5.026]:
				line.piece(Vector3(end+.097*face,h,depth),Vector3(.109,.085,2.28),line.iron)
			for dz in [-1.073,0.,1.073]:
				line.piece(Vector3(end+.076*face,3.08,depth+dz),Vector3(.106,3.88,.085),frame)
		line.piece(Vector3(end,5.919,-201),Vector3(.133,1.12,8.6),line.iron)
		line.lettering("КОТЕЛЬНАЯ   № 3",Vector3(end+.083*face,5.946,-201),.698,"efdbab",face*PI*.5)
	line.piece(Vector3(-102.75,3.175,-206.138),Vector3(1.83,.755,.047),z.glass)
	z.put("Palet_stack",-106.71,-207.62,.841,.014,.092,true)
	z.put("Barrel_1",-106.19,-208.84,1.014,.012,-.21,true)
	z.put("Barrel_1",-105.42,-208.74,.992,.012,.41,true)
	line.drum(STACK+Vector3.UP*.49,1.634,1.87,1.,frame,true)
	line.drum(STACK+Vector3.UP*6.5,1.18,1.48,11.,oxide,true)
	for i in 6:
		var top=1.18-(i+1)*.071
		line.drum(STACK+Vector3.UP*(13.5+i*3.),top,top+.071,3.,chalk if i%2==0 else oxide)
	line.drum(STACK+Vector3.UP*29.928,.854,.854,.379,line.dark)
	line.drum(STACK+Vector3.UP*30.20,.137,.137,.256,lamp)
	for h in [11.88,26.82]:
		var base=STACK+Vector3.UP*h
		line.drum(base,1.769,1.769,.158,line.iron)
		for j in 12:
			var a=Vector3.FORWARD.rotated(Vector3.UP,j*TAU/12.)*1.69
			var b=a.rotated(Vector3.UP,TAU/12.)
			line.rod(base+a,base+a+Vector3.UP,.058,line.iron)
			for rail in [.54,1.]:
				line.rod(base+a+Vector3.UP*rail,base+b+Vector3.UP*rail,.052,line.iron)
	for dx in [-.26,.26]:
		line.rod(STACK+Vector3(dx,2.6,-1.6),STACK+Vector3(dx,27.7,-1.6),.066,line.iron)
	for i in 74:
		line.piece(STACK+Vector3(0.,2.76+i*.336,-1.6),Vector3(.55,.043,.055),line.metal)

static func crossing(line):
	var z=line.z
	var yellow=z.surf("db9d49","steel")
	var grey=z.surf("988d74","steel")
	# Pair of insulated heating mains on a welded truss. Leave a clear
	# span across both shoulders, with the lower chord at 5.15 m.
	for depth in [-227.15,-212.85]:
		for x in [-97.52,-94.48]:
			z.box(Vector3(x,2.6,depth),Vector3(.33,5.2,.41),"644539","steel",true)
			line.piece(Vector3(x,.48,depth),Vector3(.542,.963,.61),grey)
			for i in 4:
				line.piece(Vector3(x,1.17+.405*i,depth),Vector3(.34,.194,.427),yellow)
		line.piece(Vector3(-96,5.17,depth),Vector3(3.66,.272,.411),line.metal)
	for side in [-1.,1.]:
		var x=-96.+side*1.52
		line.piece(Vector3(x+.12*side,5.89,-220),Vector3(.091,.797,2.074),yellow)
		line.piece(Vector3(x+.14*side,5.89,-220),Vector3(.102,.709,1.973),line.dark)
		line.lettering("4,5 м",Vector3(x+.204*side,5.89,-220),.473,"f2d28a",side*PI*.5)
		z.collide(z,Vector3(x,5.86,-220),Vector3(.13,1.53,14.3)).set_meta("surface","metal")
		for h in [5.214,6.575]:
			line.piece(Vector3(x,h,-220),Vector3(.17,.134,14.39),line.metal)
		for i in 10:
			var p=Vector3(x,5.214 if i%2==0 else 6.575,-227.15+i*1.43)
			line.rod(p,Vector3(x,6.575 if i%2==0 else 5.214,p.z+1.43),.101,line.iron)
		var axis=-96.+side*.575
		var main=CylinderMesh.new()
		main.top_radius=.394;main.bottom_radius=.394;main.height=18.2
		main.radial_segments=10;main.rings=1
		var pipe=MeshInstance3D.new()
		pipe.mesh=main;pipe.material_override=grey
		pipe.position=Vector3(axis,5.87,-219.96)
		pipe.rotation.x=PI*.5
		z.add_child(pipe)
		z.collide(pipe,Vector3.ZERO,Vector3(.79,18.2,.79)).set_meta("surface","metal")
		line.piece(Vector3(axis,6.27,-219.96),Vector3(.437,.071,18.2),line.frost)
		for i in 8:
			line.piece(Vector3(axis,5.87,-228.855+2.54*i),Vector3(.825,.822,.114),line.iron)
		# Feed bends go around the stack to enter the plant at the rear.
		line.rod(Vector3(axis,5.87,-210.99),Vector3(-96.+3.*side,5.87,-210.99),.72,grey)
		line.rod(Vector3(-96.+3.*side,5.87,-210.99),Vector3(-96.+3.*side,5.87,-206.),.72,grey)
		line.drum(Vector3(axis,2.97,-228.74),.389,.389,6.,grey,true)
		line.piece(Vector3(-96+side*1.812,5.13,-220),Vector3(.523,.183,.827),line.iron)
		line.piece(Vector3(-96+side*1.812,5.026,-220),Vector3(.41,.104,.732),z.glass)
	z.streetlights.append(z.light(Vector3(-96,4.739,-220),0.,10.4,"ffad61"))
