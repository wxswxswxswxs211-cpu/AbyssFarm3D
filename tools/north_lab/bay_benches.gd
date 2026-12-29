extends "res://bay_profile.gd"
# Only the permanent bench fittings live in the mesh. Service stock,
# freight, the mug, and the desk lamp remain normal district props.
func model(key):
	match key:
		"bay_vice":vice()
		"bay_bench":bench(false)
		"bay_aid":bench(true)
		"bay_spanners":spanners()

func vice():
	start(690.,Y*169.)
	var oxide="3f635a"
	# Swivelling foot and slotted mounting lugs.
	roll(O,Y,[[0.,0.],[0.,148.,DARK],[17.,151.,oxide],[24.,143.,SEA],[28.,130.,SEAT,METAL],[37.,123.,oxide],[37.,0.,oxide]],16,PAINT)
	for side in [-1.,1.]:
		var at=Vector3(146.*side,8.,15.)
		pad(at,Vector3(65.,16.,79.),oxide,PAINT,3.)
		bolt(at+Y*8.,Y,14.,BRUSH)
		pin(Vector3(side*108.,42.,51.),Y,20.,14.,ZINC,METAL,8)
	# A ribbed casting in profile, looking at the side of the vice.
	stamp=Transform3D(Basis(Y,-PI*.5),O)
	sheet([[-171.,39.],[113.,39.],[146.,78.],[119.,126.],[116.,194.],[156.,253.],[156.,292.],[56.,292.],[3.,207.],[-137.,207.],[-152.,166.]],-92.,92.,oxide,PAINT,8.)
	sheet([[184.,58.],[273.,82.],[289.,189.],[286.,257.],[247.,291.],[187.,291.],[191.,235.],[210.,172.],[181.,117.]],-89.,89.,"446962",PAINT,6.)
	for s in [-1.,1.]:
		strap(Vector3(-72.,68.,93.*s),Vector3(-36.,175.,93.*s),26.,10.,SEA,PAINT)
		strap(Vector3(-.0,65.,93.*s),Vector3(84.,231.,93.*s),18.,8.,SEA,PAINT)
		pin(Vector3(228.,188.,s*84.),Z*s,16.,12.,BRUSH,CASTING,8)
	stamp=ID
	pad(Vector3(0.,212.,-93.),Vector3(201.,21.,142.),BRUSH,METAL,3.)
	# Bright guide and opposed, replaceable jaw faces.
	block(Vector3(0.,131.,136.),Vector3(89.,76.,225.),GREY,METAL)
	for s in [-1.,1.]:
		pad(Vector3(.0,282.,171.+57.*s),Vector3(259.,47.,81.),SEA,PAINT,4.)
		pad(Vector3(.0,294.,171.+21.*s),Vector3(254.,44.,16.),ZINC,PLATING,2.)
		for d in [-1.,1.]:pin(Vector3(d*94.,295.,171.+20.*s),Z*(-s),7.,8.,DARK,METAL,8)
	roll(Y*134.,Z,[[271.,0.],[271.,46.,BLACK],[296.,43.,SEAT],[305.,28.,BRUSH],[339.,27.,ZINC],[347.,34.,BRUSH],[397.,35.,ZINC],[406.,26.,BRUSH],[406.,0.,SEAT]],12,METAL)
	var a=Vector3(1.,.478,.0).normalized()
	var at=Vector3(0.,134.,373.)
	pin(at-a*186.,a,12.,411.,ZINC,PLATING,10)
	for s in [-186.,225.]:pin(at+a*(s-14.),a,21.,29.,BRUSH,METAL,10)
	# The badge is on the rear jaw, visible when walking up to the left.
	tag(Vector3(-92.7,132.,40.),92.,38.,7,Basis(Y,-PI*.5),ZINC,2.)

func spanner(at,s,angle):
	var old=stamp
	stamp*=Transform3D(Basis(Z,angle).scaled_local(Vector3.ONE*s),at)
	var metal="a1a49c"
	# Ring spanner head, flattened shank, and open jaw with tapered ends.
	roll(O,Z,[[-8.,17.],[-8.,29.,ZINC],[8.,29.,GREY],[8.,17.,BRUSH],[-8.,17.,DARK]],10,METAL)
	sheet([[-14.,-24.],[-11.,-45.],[-12.,-246.],[-21.,-268.],[20.,-268.],[13.,-241.],[11.,-49.],[14.,-24.]],-7.,7.,metal,METAL,1.9)
	block(Vector3(.0,-137.,7.),Vector3(9.,152.,2.),SEAT,METAL)
	sheet([[-15.,-249.],[-32.,-267.],[-32.,-301.],[-23.,-310.],[-16.,-279.],[12.,-274.],[22.,-303.],[32.,-295.],[39.,-264.],[14.,-247.]],-9.,9.,ZINC,PLATING,2.)
	stamp=old
	pin(at-Z*43.,Z,7.,72.,SEAT,METAL)
	pin(at+Z*22.,Z,10.,9.,ZINC,METAL,6)

func spanners():
	start(3620.,Y*632.)
	block(Vector3(0.,614.,.0),Vector3(3458.,1218.,57.),FOREST,PANEL)
	for s in [-1.,1.]:
		block(Vector3(1686.*s,602.,17.),Vector3(69.,1313.,62.),SEAT,METAL)
		for j in [168.,703.,1130.]:
			bolt(Vector3(1686.*s,j,48.),Z,14.,DARK,true)
	for h in [28.,1219.]:block(Y*h,Vector3(3425.,39.,121.),SEAT,METAL)
	plate(Vector3(-714.,1097.,41.),1320.,142.,6)
	# A few pegs are empty. Keep gaps where the missing tools used to be.
	block(Vector3(-833.,868.,41.),Vector3(1442.,81.,28.),BLACK,CASTING)
	for j in 9:
		var at=Vector3(-1444.+j*151.,858.,84.)
		if j in [1,6]:
			pin(at-Z*41.,Z,8.,72.,GREY,METAL)
		else:spanner(at,1.49-j*.091,.018+.053*sin(j*71.))
	var p=Vector3(-864.,235.,113.)
	tray(p-Y*58.,Vector3(1398.,81.,191.),"42524f")
	for j in 7:
		var r=43.-j*3.1
		var x=-1418.+j*109.
		var foot=Vector3(x,183.,123.)
		roll(foot,Y,[[0.,r*.53],[.0,r,DARK],[77.,r,SEAT],[104.,r*.82,BRUSH],[110.,r*.82,SEAT],[110.,r*.53,ZINC],[0.,r*.53,BLACK]],8,METAL)
	# Long screwdrivers and ferrules are kept in a drilled strip.
	block(Vector3(161.,542.,98.),Vector3(462.,47.,148.),BAKED)
	for j in 4:
		var o=Vector3(-3.+j*107.,554.,102.)
		var h=151.-j*13.
		roll(o,Y,[[-246.,0.],[-231.,6.,GREY],[10.,8.,ZINC],[17.,23.,DARK],[36.,23.,BAKED],[45.,24.,DARK],[h-23.,27.,BAKED if j!=2 else BLACK],[h-9.,22.,SEAT],[h,0.,DARK]],8)
	# Technical drawing, paper tag and compact coiled air line.
	tag(Vector3(1084.,932.,36.),686.,458.,9,ID.basis,DARK,11.)
	notice(Vector3(501.,939.,43.),224.,Basis(Z,-.057))
	for x in [788.,1377.]:pin(Vector3(x,1118.,37.),Z,17.,9.,BAND_PAINT,PAINT,9)
	pin(Vector3(1066.,597.,23.),Z,41.,191.,ZINC,METAL,10)
	for loop in 2:
		var path=[]
		for j in 19:
			var a=TAU*j/18.+.14
			path.append(Vector3(1066.+(205.+loop*20.)*cos(a),408.+(212.+loop*9.)*sin(a),73.+j*1.29+loop*31.))
		tubular(path,15.,"44322c" if loop else BLACK,RUBBER,6)
	elbow([Vector3(1289.,410.,139.),Vector3(1313.,298.,148.),Vector3(1386.,210.,148.),Vector3(1379.,155.,148.)],15.,BLACK,RUBBER,6)
	pin(Vector3(1378.,117.,148.),Y,22.,53.,"a08153",METAL,8)
	# Diffused tube mounted to the rail.
	for x in [-1567.,1567.]:strap(Vector3(x,1204.,33.),Vector3(x,1359.,291.),39.,44.,SEAT,METAL)
	block(Vector3(0.,1351.,246.),Vector3(3284.,55.,191.),"4e625f")
	for s in [-1.,1.]:
		pin(Vector3(1512.*s,1317.,223.),X*s,36.,57.,GREY,METAL,8)
		pin(Vector3(56.*s,1317.,223.),X*s,32.,1471.,"dfd6c7",LIGHT,8)

func bench(aid):
	# Deck height and width match the original supported pickup plane.
	var top=895. if aid else 882.
	var length=3440. if aid else 3780.
	var depth=972. if aid else 901.
	var legs=1540. if aid else 1710.
	var plank=241. if aid else 212.
	var paint=SEA if aid else REPAINT
	start(length+88.,Y*top*.5)
	timbers(Y*(top-48.),Vector3(length,96.,depth),8,1 if aid else 3)
	for x in [-legs,legs]:
		for z in [-376.,376.]:
			var foot=Vector3(x,.0,z)
			angle_post(foot+Y*400.,790.,111.,14.,signf(x),signf(z),FOREST)
			pad(foot+Y*18.,Vector3(150.,28.,141.),BLACK,CASTING,3.)
			for h in [plank,top-173.]:
				bolt(foot+Vector3(28.*signf(x),h,55.*signf(z)),Z*signf(z),13.,ZINC,false)
		block(Vector3(x,top-121.,0.),Vector3(107.,52.,832.),FOREST)
		strap(Vector3(x,plank,-363.),Vector3(x,top-165.,348.),49.,48.,FOREST,PAINT)
	for s in [-1.,1.]:
		for h in [plank,top-159.]:
			block(Vector3(.0,h,418.*s),Vector3(2.*legs-67.,73.,21.),paint)
			block(Vector3(.0,h+32.,395.*s),Vector3(2.*legs-67.,14.,72.),FOREST)
	block(Y*(plank+47.),Vector3(legs*2.+24.,22.,798.),SEAT,METAL)
	for s in [-1.,1.]:
		var pt=Vector3(1458.*s if not aid else 1293.*s,plank+58.,11.)
		tray(pt,Vector3(391.,217.,637.),"575856" if s>0. else "80503e")
		for t in [-1.,1.]:
			tag(pt+Vector3(.0,123.,t*320.),206.,51.,17 if s>0. else 19,Basis(Y,PI if t<0. else .0),GREY,6.)
			block(pt+Vector3(.0,173.,t*317.),Vector3(137.,25.,16.),BLACK,CASTING)
	if aid:
		# The medical table remains accessible from both sides.
		block(Vector3(310.,1792.,-393.),Vector3(43.,1803.,53.),SEAT,METAL)
		block(Vector3(310.,2643.,-97.),Vector3(71.,82.,691.),FOREST)
		pad(Vector3(310.,2595.,247.),Vector3(1353.,121.,277.),FOREST,PAINT)
		for z in [198.,295.]:
			pin(Vector3(-281.,2517.,z),X,31.,1181.,"e7dec9",LIGHT,10)
		for s in [-1.,1.]:
			block(Vector3(310.+595.*s,2542.,247.),Vector3(46.,95.,219.),PLASTER,CASTING)
			tag(Vector3(-723.,732.,432.*s),311.,109.,28,Basis(Y,.0 if s>0. else PI),ZINC,12.)
		notice(Vector3(1483.,top+8.,48.),197.,Basis(Y,-.146)*Basis(X,-PI*.5))
		pad(Vector3(-1506.,top+39.,-99.),Vector3(251.,77.,374.),"544d41",CASTING)
		pad(Vector3(-1506.,top+92.,-99.),Vector3(262.,34.,391.),"d2c8a8",CLOTH)
		tag(Vector3(-1506.,top+113.,-99.),172.,70.,28,Basis(X,-PI*.5),BLACK,9.)
		for i in 4:
			var at=Vector3(-421.+i*234.,plank+149.,.0)
			pad(at,Vector3(231.,171.,403.),"94876a" if i!=2 else "6c675d",CLOTH,7.)
			block(at,Vector3(29.,177.,407.),"585044",CLOTH)
		# Wear pads around the two edges, with no geometry in the pickup arc.
		for s in [-1.,1.]:block(Vector3(.0,top+1.,381.*s),Vector3(2861.,3.,148.),"515551",MAT)
	else:
		plate(Vector3(-.0,732.,433.),317.,115.,7,BLACK)
		for i in 3:tin(Vector3(-989.+i*243.,plank+58.,81.),108.,218.-i*15.,["773e34","917c55","364447"][i])
		for x in [-1457.,1461.]:
			block(Vector3(x,748.,-483.),Vector3(76.,906.,95.),SEAT,METAL)
