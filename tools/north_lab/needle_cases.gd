extends "res://tool_surface.gd"
# The hinge, turned spool flanges, wire loop and brass ferrules cast their
# own contact shadows. One indexed surface per open case. Units here are mm.
const KEY=["sewing_case","cleaning_case"]
const OXBLOOD="793e32"
const TANNED="b17d4c"
const BOUND="552c25"
const THREAD="ebd5a7"
const BAY="33473e"
const WALNUT="965932"
const EMBER="603d26"
const FLAX="ddc7a1"
const COPPER="c29850"

func build(z,bake=true):
	var cloth_source=preload("res://field_mesh.gd").new()
	cloth_source.prepare(z)
	mount(z,cloth_source.cloth)
	if not "sewing_case" in z.cache:
		folio()
		finish(z,KEY[0],bake)
	if not "cleaning_case" in z.cache:
		chest()
		finish(z,KEY[1],bake)

# A visible waxed stitch is a card rather than a separate cylinder.
func hem(a,b,ink,width=.66,pitch=3.7):
	var v=b-a
	var count=maxi(roundi(v.length()/pitch),1)
	var cross=Vector3(-v.y,v.x,0.).normalized()
	for j in count:
		var at=a+v*((j+.5)/count)
		plane(at,v*(.628/count)+cross*(.215*width),-cross*width,ink,CORD)

func loops(middle,width,rise,body,tint):
	var k=middle
	var stations=[
		[-rise*.52,0.],[-rise*.49,body*.74],[-rise*.39,body],
		[rise*.39,body],[rise*.49,body*.74],[rise*.52,0.]]
	for j in range(1,stations.size()):
		var a=k+Y*stations[j-1][0]+Z*stations[j-1][1]
		var b=k+Y*stations[j][0]+Z*stations[j][1]
		var skew=(b-a).normalized()
		block((a+b)*.5,Vector3(width,a.distance_to(b)+.37,1.22),tint,HIDE,Basis(X,skew,X.cross(skew)))
	for side in [-1.,1.]:
		var p=k+Z*(body+.668)+side*X*(width*.5-1.25)
		hem(p-Y*(rise*.357),p+Y*(rise*.357),THREAD,.43,3.25)

func spool(x,len_,r,hue,rim,ridge):
	var y=30.-len_*.5
	var o=Vector3(x,y,1.4)
	roll(o,Y,[[-1.,0.],[-1.,r*.91,rim,SAWN],[.0,r,rim,GRAIN],
		[1.1,r,rim,GRAIN],[1.7,r-.7,rim,SAWN],[1.7,r-1.48,EMBER,SAWN],
		[2.36,r-.99,hue,CORD],[len_-2.36,r-.99,hue,CORD],
		[len_-1.7,r-1.48,hue,CORD],[len_-1.7,r-.7,rim,SAWN],
		[len_-1.1,r,rim,GRAIN],[len_,r,rim,GRAIN],[len_+1.,r*.91,rim,SAWN],
		[len_+1.,r*.28,FLAX,DULL],[len_-.5,r*.24,BOUND,HIDE],[len_-.5,.0,BOUND,HIDE]],12)
	var axis=Vector3(-.044,1.,-.033).normalized()
	for f in [.21,.26,.71,.745,.79]:
		var p=o+Y*(f*len_)
		roll(p,axis,[[-.265,r-1.16],[.0,r-.78,ridge,CORD],[.29,r-1.16,hue,CORD]],10)
	# The thread crosses beneath the elastic retaining strap.
	shaft(o+Vector3(-r*.43,3.54,r*.82),o+Vector3(r*.24,len_-4.5,r-.75),.32,ridge,CORD,5)

func button(x,y,z,r,face,twist):
	var p=Vector3(x,y,z)
	roll(p,Z,[[-1.5,.0],[-1.5,r-.55,face,PAINT],[-.81,r,face,PAINT],
		[.42,r,face],[1.04,r-.57,face],[1.04,r-1.48,face],[.42,r-1.8,face],
		[.42,0.,face]],12,PAINT)
	var dir=X.rotated(Z,twist)
	var up=Y.rotated(Z,twist)
	for i in [-1.,1.]:
		var centre=p+up*(i*r*.216)
		for j in [-1.,1.]:plane(centre+dir*(j*r*.216)+Z*.47,dir*1.37,-up*1.37,"292326",OXIDE)
		shaft(centre-dir*(r*.216)+Z*.51,centre+dir*(r*.216)+Z*.51,.366,"987555",CORD,5)

func folio():
	start(132.)
	# A single inner suede layer covers two padded leather leaves.
	round_box(Vector3(0,66,-9.65),Vector3(81,132,4.5),9.,BOUND,HIDE,.88,4,"905137")
	for side in [-1.,1.]:
		var p=Vector3(0,66.+side*32.91,-7.68)
		round_box(p,Vector3(80.,65.08,2.5),8.5,OXBLOOD,HIDE,.92,3,TANNED)
		round_box(p+Z*1.02,Vector3(74.,59.,1.9),6.99,"97643c",HIDE,.65,3,"c08257")
		for i in [-1.,1.]:
			var c=p+Vector3(i*38.35,0.,1.31)
			hem(c-Y*22.,c+Y*22.,THREAD)
			c=p+Vector3(.0,i*30.93,1.31)
			hem(c-X*30.,c+X*30.,THREAD)
	for i in 3:
		shaft(Vector3(-32,64.2+i*1.84,-4.97),Vector3(32,64.2+i*1.84,-4.97),.99,BOUND,HIDE)
	spool(-21.1,42.,10.3,"893c36","c7ad76","bf6863")
	spool(0.,43.,9.8,"e2d5b9","875338","bb9765")
	spool(20.55,40.,9.3,"32444d","b98e51","607883")
	# Strap runs across the flanges rather than penetrating the spools.
	stamp=Transform3D(Basis(Z,PI*.5),Vector3(.0,29.,-5.21))
	loops(O,11.8,68.,16.74,OXBLOOD)
	stamp=ID
	for s in [-1.,1.]:
		screw(Vector3(34.*s,29.,-2.5),Z,2.5,COPPER,.42,false)
	# Padded needle bed with three steel pins and a second leather keeper.
	round_box(Vector3(-19.,98.,-3.86),Vector3(30.,48.,4.64),4.8,"564b3a",WEB,.74,3)
	for i in 3:
		var u=Vector3(-27.2+i*7.81,76.+i*.676,-.51)
		var tip=u+Vector3(4.21-i*2.23,37.+[.0,5.6,2.3][i],-.2)
		shaft(u,tip,.455,SILVER,HONE,6,.669)
		screw(tip,Z,1.96,["b34f37","d4be8a","395b67"][i],.0,false,9)
	round_box(Vector3(-19.,95.,1.26),Vector3(32.,11.,2.54),1.9,OXBLOOD,HIDE,.42)
	for i in [-1.,1.]:
		var p=Vector3(-19.,95.+i*3.76,2.58)
		hem(p-X*14.,p+X*14.,THREAD)
	button(9.,112.,-4.15,8.54,"ded0b1",.42)
	button(24.8,117.3,-4.12,6.56,"403129",-.33)
	# The steel safety pin really has an open loop.
	stamp=Transform3D(Basis(Z,-.395),Vector3(9.8,79.,-3.98))
	bezel(O,Vector2.ONE*4.1,Vector2.ONE*2.64,1.1,"c9c5b3",HONE,12)
	shaft(X*3.68,Y*29.+X*2.34,.704,BLADE,HONE)
	shaft(-X*3.68,Y*27.-X*1.43,.564,BRIGHT,HONE)
	round_box(Y*28.1,Vector3(6.81,6.78,2.34),2.41,SILVER,PLATE,.36,2)
	stamp=ID
	# Back side seam, maker's patch and snap.
	stamp=Transform3D(Basis(Y,PI),-Z*11.93)
	round_box(Y*66.,Vector3(76.,11.,1.7),4.8,OXBLOOD,HIDE,.46,2)
	round_box(Y*106.4,Vector3(19.3,51.,2.2),5.9,"693026",HIDE,.53,2)
	for i in [-1.,1.]:hem(Vector3(i*7.51,86.,1.169),Vector3(i*7.51,128.,1.169),THREAD,.46)
	screw(Y*93.+Z*1.86,Z,4.5,COPPER,-.3,false,14)
	stamp=ID

func ferrule(p,axis,r,length_,col=COPPER):
	roll(p,axis,[[-.1,r*.84],[.54,r,col],[length_-.54,r,col],
		[length_,r*.84,col],[length_,.0,col]],10,GOLD)
	for t in [1.56,length_-1.56]:
		roll(p,axis,[[t-.19,r-.04],[t+.19,r+.036,"664128",OXIDE]],10)

func brush(p,r,shade):
	shaft(p-Y*24.,p+Y*25.,1.05,TANNED,GOLD)
	ferrule(p-Y*24.,Y,2.8,8.4)
	# Fluted bristles are turned profile rings, not hundreds of thin rods.
	var rows=[[-14.9,.82]]
	for n in 12:
		var j=-14.+n*3.13
		var rad=r*(.93 if n in [11,0] else 1.)
		rows.append([j,rad,shade])
		rows.append([j+.8,rad,"dbb16c" if shade==COPPER else "b5ac93"])
		rows.append([j+1.51,rad*.63,shade])
	rows.append([23.,.83,shade])
	roll(p,Y,rows,9,GOLD if shade==COPPER else CORD)

func chest():
	start(218.)
	# Shallow channel for a working rod, two extensions, two brushes,
	# oil and swabs. Heel and tip are turned rather than flat.
	round_box(Vector3(0,109,-10.9),Vector3(89.,218.,6.8),5.86,WALNUT,GRAIN,1.41,4,TANNED)
	round_box(Vector3(0,109,-6.85),Vector3(82.,212.,3.),3.9,BAY,WEB,.48,3,"23352a")
	for side in [-1.,1.]:
		round_box(Vector3(side*41.97,109.,-.0),Vector3(5.,214.,18.),2.4,WALNUT,GRAIN,.68,3,"c38b54")
		round_box(Vector3(.0,109.+side*106.14,.0),Vector3(85.,5.6,18.),2.1,"804324",SAWN,.49,3,"bc7d4b")
		for y in [19.64,198.36]:
			var p=Vector3(42.18*side,y,9.44)
			round_box(p,Vector3(4.62,23.7,1.4),1.67,"ae8246",GOLD,.28,2)
			for offset in [-7.8,7.8]:
				screw(p+Y*offset+Z*1.07,Z,1.54,"caa561",side*.72)
			if side<0.:shaft(p-X*2.99-Y*10.,p-X*2.99+Y*10.,1.32,COPPER,GOLD,9)
			else:
				round_box(p+X*1.87+Z*.85,Vector3(4.32,10.,1.92),1.32,COPPER,GOLD,.31,2)
	for y in [48.,158.]:
		round_box(Vector3(-11.64,y,-3.07),Vector3(55.,11.,5.4),1.99,"222b25",WEB,.55,2)
	var p=Vector3(-28.,11.,4.66)
	roll(p,Y,[[.0,.0],[.0,6.,EMBER,SAWN],[1.34,8.4,WALNUT],[3.73,8.94,TANNED],
		[6.25,8.9,WALNUT],[8.65,6.3,EMBER],[12.5,6.28,WALNUT],[22.,7.4,WALNUT],
		[36.,8.6,WALNUT],[55.,8.71,WALNUT],[61.37,7.45,WALNUT],[64.,5.9,EMBER],
		[65.,5.9,EMBER],[65.,.0,WALNUT]],14,GRAIN)
	ferrule(p+Y*64.,Y,6.,10.5)
	for j in range(4):roll(p,Y,[[39.+4.*j,8.58],[39.64+4.*j,8.839,"45281c",OXIDE],[40.24+4.*j,8.58,WALNUT,GRAIN]],14)
	for i in 3:
		var u=p+Vector3([0.,15.,26.][i],[73.,1.,1.][i],-.38)
		var end=Vector3(u.x,201.-i*2.7,u.z)
		var tone=[SILVER,"888c87","c2a36c"][i]
		shaft(u,end,2.53,tone,HONE if i!=2 else GOLD,10)
		if i:ferrule(u,Y,3.39,12.45)
		ferrule(end-Y*8.,Y,3.15,12.6)
	# Riveted straps keep each section clear of its neighbours.
	for y in [95.,155.]:
		stamp=Transform3D(Basis(Z,PI*.5),Vector3(-16.5,y,-5.79))
		loops(O,12.46,44.,13.22,"6f442b")
		stamp=ID
		for x in [-37.1,4.1]:screw(Vector3(x,y,5.36),Z,1.78,COPPER,.3,false,8)
	# Brass and linen pull-throughs in a narrow divider.
	brush(Vector3(26.,175.,1.),6.61,COPPER)
	brush(Vector3(26.,120.,.6),5.43,FLAX)
	for y in [96.,150.]:
		block(Vector3(26.,y,-.9),Vector3(23.,3.3,8.87),"72442b",SAWN)
	round_box(Vector3(11.97,111.,-.63),Vector3(2.7,205.,11.),1.28,"86512c",GRAIN,.29,2)
	# Small stamped oil flask with a fluted metal collar and tapered spout.
	p=Vector3(26.47,36.1,1.69)
	round_box(p,Vector3(21.9,42.,13.84),5.1,"3f5251",PAINT,1.26,4,"909084")
	round_box(p+Z*6.93,Vector3(18.1,23.6,.33),1.15,"d6c7a4",DULL,.092,2)
	for i in [-1.,1.]:plane(p+Vector3(0,i*9.29,7.168),X*17.,-Y*1.6,OXBLOOD,DULL)
	bezel(p+Z*7.39,Vector2.ONE*4.5,Vector2.ONE*3.4,.25,OXBLOOD,DULL,14)
	plane(p+Z*7.34,X*3.,-Y*3.,OXBLOOD,DULL)
	ferrule(p+Y*20.22,Y,7.34,7.35)
	shaft(p+Y*27.,p+Y*42.,3.78,SILVER,HONE,12,1.16)
	shaft(p+Y*41.,p+Y*46.,2.1,LACQUER,PAINT,9,1.76)
	for i in 3:
		stamp=Transform3D(Basis(Z,-.045+i*.042),Vector3(25.-i,87.+i,1.3+1.78*i))
		round_box(O,Vector3(21.,11.,1.85),1.37,FLAX,WEB,.34,2)
	stamp=ID
	# Stepped dovetails and corner plates on the back side.
	for side in [-1.,1.]:
		for y in [9.,209.]:
			p=Vector3(33.*side,y,-14.61)
			round_box(p,Vector3(20.,13.,1.51),2.4,"9c733b",GOLD,.42,2)
			screw(p-Z*1.05,-Z,2.4,COPPER,.5*side)
