extends "res://bay_profile.gd"
# Keep dedicated material boundaries under the working and removable
# parts. No proxy inventory on the lower deck.
func model(key):
	match key:
		"bay_cart":cart()
		"bay_electric":electric()
		"bay_spares":spares()
		"bay_jib":hoist()

func caster(p,turn,brake):
	var before=stamp
	stamp*=Transform3D(Basis(Y,turn),p)
	# Offset the axle behind the swivel. The tread touches the floor.
	block(Vector3(0.,163.,0.),Vector3(107.,13.,107.),ZINC,METAL)
	pin(Y*127.,Y,45.,33.,SEAT,METAL,9)
	pin(Y*145.,Y,51.,10.,BRUSH,METAL,9)
	for s in [-1.,1.]:
		var fork=Transform3D(Basis(Y,PI*.5),X*(40.*s))
		stamp*=fork
		sheet([[-43.,137.],[44.,137.],[76.,69.],[62.,48.],[23.,48.]],-5.,5.,ZINC,METAL)
		stamp=before*Transform3D(Basis(Y,turn),p)
	var axis=Vector3(.0,68.,-47.)
	roll(axis,X,[[-33.,0.],[-33.,29.,DARK],[-27.,41.,GREY],[-30.,61.,HOSE],[-23.,68.,HOSE],[23.,68.,HOSE],[30.,61.,HOSE],[27.,41.,HOSE],[33.,29.,GREY],[33.,0.,DARK]],12,RUBBER)
	pin(axis-X*52.,X,12.,104.,BRUSH,METAL)
	if brake:block(Vector3(0.,111.,-105.),Vector3(61.,8.,46.),"8a4534",PAINT,Basis(X,.16))
	stamp=before

func cart():
	start(1436.,Y*402.)
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			var p=Vector3(s*506.,0.,320.*d)
			caster(p,(-.452+.072*d if s<0. else .0),d>0.)
			angle_post(p+Y*454.,558.,66.,10.,s,d,SEA,WAGON)
			for h in [227.,655.]:bolt(p+Vector3(11.*s,h,33.*d),Z*d,9.2,ZINC,false)
		for h in [197.,680.]:
			var panel=Vector3(0.,h,357.*s)
			block(panel,Vector3(1103.,54.,10.),SEA,WAGON)
			block(panel-Y*23.-Z*17.*s,Vector3(1103.,8.,40.),FOREST,WAGON)
		block(Vector3(544.*s,437.,0.),Vector3(9.,76.,643.),SEA,WAGON)
		block(Vector3(544.*s,440.,.0),Vector3(17.,57.,497.),DARK,VENTED)
	# Two stiffeners and a removable rubber work mat under the crankcase.
	block(Vector3(0.,704.,0.),Vector3(1158.,33.,794.),BLACK,CASTING)
	pad(Y*739.,Vector3(1214.,62.,873.),FOREST,WAGON)
	pad(Y*775.,Vector3(1176.,20.,842.),"303535",MAT,2.)
	pad(Y*204.,Vector3(1128.,46.,749.),SEA,WAGON)
	block(Y*228.,Vector3(1032.,6.,679.),"374241",CASTING)
	for z in [-411.,411.]:
		block(Vector3(0.,745.,z),Vector3(1133.,36.,56.),SEA,WAGON)
	for s in [-1.,1.]:
		for x in [-517.,517.]:bolt(Vector3(x,745.,440.*s),Z*s,10.,SEAT,false)
		var grip=Vector3(603.,734.,274.*s)
		block(grip,Vector3(19.,62.,74.),ZINC,METAL)
		strap(grip,grip+Vector3(92.,125.,0.),32.,53.,BRUSH)
		# Support the plate off the side rail, not in mid-air.
		block(Vector3(s*186.,586.,367.),Vector3(34.,223.,12.),SEAT,METAL)
	pin(Vector3(696.,854.,-307.),Z,24.,614.,ZINC,METAL,10)
	pin(Vector3(696.,854.,-233.),Z,29.,466.,BLACK,RUBBER,12)
	pad(Vector3(0.,547.,377.),Vector3(499.,193.,14.),BLACK,PAINT,2.)
	plate(Vector3(0.,547.,387.),415.,168.,0,ENAMEL)
	for j in 3:
		horizontal(Vector3(-224.+j*7.,244.+j*26.,28.),Vector3(348.,26.,317.),14.,"904237" if j==2 else "9d967e",CLOTH,6.,1,.051+j*.084)
	tray(Vector3(204.,231.,0.),Vector3(359.,77.,492.),BRUSH,METAL)
	block(Vector3(204.,245.,.0),Vector3(345.,14.,478.),"272421",CASTING)
	for t in [0.,1.]:
		pin(Vector3(131.+146.*t,247.,197.),Y,25.,28.,GREY,METAL,6)

func sockets(p):
	for j in 2:
		var at=p+X*((j-.5)*83.)
		pin(at,Z,33.,6.,BLACK,RUBBER,12)
		for s in [-1.,1.]:pin(at+Vector3(s*11.,0.,5.),Z,4.,4.,FLAT,RUBBER)
	block(p-Z*6.,Vector3(189.,92.,14.),ENAMEL,PAINT)

func electric():
	start(1860.,Y*767.)
	pad(Y*64.,Vector3(1672.,108.,653.),BLACK,CASTING,5.)
	pad(Y*457.,Vector3(1731.,751.,731.),FOREST,PAINT)
	block(Vector3(0.,454.,366.),Vector3(1655.,727.,16.),BLACK,CASTING)
	for s in [-1.,1.]:
		# Rolled front stiles carry the drawer slides.
		block(Vector3(845.*s,467.,362.),Vector3(36.,791.,38.),SEA)
		block(Vector3(844.*s,1158.,-339.),Vector3(47.,531.,49.),SEA)
		block(Vector3(866.*s,508.,-9.),Vector3(12.,396.,514.),SEA,VENTED)
		for h in [161.,806.]:
			bolt(Vector3(845.*s,h,381.),Z,7.,BRUSH,false)
	for i in 4:
		var h=188.+i*181.
		var at=Vector3(.0,h,376.)
		var paint=BAKED if i==3 else SEA
		round_box(at,Vector3(1635.,167.,35.),8.,paint,PAINT,4.,1)
		# Recessed pull with angled, worn edge. Four paper legends.
		block(at+Z*17.+Y*9.,Vector3(703.,72.,8.),BLACK,CASTING)
		block(at+Z*34.+Y*44.,Vector3(749.,11.,51.),ZINC,METAL,Basis(X,.18))
		block(at+Z*59.+Y*34.,Vector3(749.,22.,7.),BRUSH,PLATING)
		block(at+Z*24.+X*581.,Vector3(247.,72.,15.),BRUSH,METAL)
		tag(at+Z*33.+X*581.,225.,55.,16-i)
		pin(at+Z*17.-X*731.,Z,13.,11.,BRUSH,PLATING,8)
		block(at+Z*29.-X*731.,Vector3(3.,14.,3.),FLAT,CASTING)
	block(Y*831.,Vector3(1754.,69.,749.),BLACK,CASTING)
	timbers(Y*893.5,Vector3(1768.,75.,756.),7,2)
	# The backing leaves a full working depth of 675 mm.
	block(Vector3(0.,1180.,-342.),Vector3(1728.,490.,35.),SEA,PANEL)
	block(Vector3(0.,1421.,-328.),Vector3(1762.,38.,92.),FOREST)
	plate(Vector3(-131.,1325.,-318.),1090.,123.,4,BRUSH)
	sockets(Vector3(532.,1086.,-311.))
	notice(Vector3(-719.,1135.,-315.),192.,Basis(Z,.026))
	tag(Vector3(719.,1241.,-319.),151.,173.,11,ID.basis,BLACK,9.)
	# Ceramic insulator and a loose black lead clipped to the backboard.
	elbow([Vector3(359.,992.,-317.),Vector3(359.,1177.,-300.),Vector3(607.,1177.,-300.),Vector3(607.,1122.,-308.)],6.,BLACK,RUBBER,7)
	for x in [-792.,792.]:
		block(Vector3(x,1444.,-267.),Vector3(32.,24.,209.),SEAT,METAL)
	block(Vector3(0.,1454.,-207.),Vector3(1634.,44.,106.),"59635e",PAINT)
	block(Vector3(0.,1430.,-207.),Vector3(1463.,18.,78.),"d4ceb2",LIGHT)

func spares():
	start(2810.,Y*705.)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var at=Vector3(1218.*s,0.,482.*t)
			angle_post(at+Y*362.,714.,97.,14.,s,t,FOREST)
			pad(at+Y*14.,Vector3(146.,24.,141.),BLACK,CASTING,2.)
			for h in [184.,672.]:bolt(at+Vector3(.0,h,49.*t),Z*t,13.,ZINC,false)
		block(Vector3(1217.*s,657.,0.),Vector3(128.,71.,885.),SEA)
		block(Vector3(0.,657.,500.*s),Vector3(2394.,83.,19.),SEA)
		strap(Vector3(1217.*s,438.,470.),Vector3(983.*s,653.,470.),42.,25.,FOREST,PAINT)
	block(Y*698.,Vector3(2647.,62.,1108.),SEAT,METAL)
	timbers(Y*779.,Vector3(2675.,100.,1130.),9)
	block(Y*188.,Vector3(2529.,61.,978.),SEA)
	block(Y*221.,Vector3(2308.,11.,921.),"35413c",CASTING)
	for t in [-1.,1.]:
		var box=Vector3(893.*t,227.,16.)
		tray(box,Vector3(454.,299.,787.),"676e65" if t<0. else REPAINT)
		block(box+Vector3(0.,266.,393.),Vector3(443.,23.,18.),GREY,METAL)
		tag(box+Vector3(-36.,149.,396.),247.,62.,18 if t<0. else 20,ID.basis,BLACK,7.)
		for i in 3:
			var rim=box+Vector3(0.,223.,-243.+238.*i)
			pin(rim-Z*28.,Z,143.,64.,BLACK,RUBBER,12)
			pin(rim-Z*39.,Z,92.,91.,SEAT,METAL,10)
	for j in 3:tin(Vector3(-368.+j*234.,227.,131.),96.,201.+32.*j,["814335","555d55","ab8747"][j])
	block(Vector3(0.,1102.,-538.),Vector3(2633.,717.,52.),FOREST,PANEL)
	for s in [-1.,1.]:
		block(Vector3(1292.*s,1142.,-512.),Vector3(53.,647.,58.),SEA)
	block(Vector3(0.,1458.,-531.),Vector3(2644.,29.,136.),SEA)
	plate(Vector3(-505.,1321.,-504.),1324.,147.,5,BLACK)
	tag(Vector3(677.,1194.,-508.),493.,331.,9,ID.basis,BLACK,7.)
	notice(Vector3(1063.,1247.,-503.),158.,Basis(Z,-.039))
	# Keep the complete working surface clear for the wheel, radiator,
	# removable engine cradle and wheel brace.
	for x in [-967.,-816.,-665.,-514.]:
		pin(Vector3(x,1107.,-507.),Z,49.,42.,GREY,METAL,8)
		pin(Vector3(x,1107.,-471.),Z,32.,16.,GRAPHITE,RUBBER,9)
		pin(Vector3(x,1107.,-458.),Z,16.,22.,BRUSH,METAL,6)

func hoist():
	start(3140.,Y*1403.)
	# Box feet on steel shoes. Gussets carry an I-section top beam.
	for s in [-1.,1.]:
		var post=Vector3(985.*s,0.,0.)
		pad(post+Y*66.,Vector3(196.,112.,1271.),"3b4241",CASTING,7.)
		for t in [-1.,1.]:
			var foot=post+Z*t*541.
			pad(foot+Y*7.,Vector3(221.,14.,182.),GREY,METAL,3.)
			strap(foot+Y*111.,post+Y*892.,54.,66.,SEAT)
			bolt(foot+Vector3(87.*s,122.,.0),Y,14.,BRUSH,false)
		block(post+Y*1317.,Vector3(137.,2465.,155.),BAKED)
		block(post+Y*463.,Vector3(147.,616.,161.),BAND_PAINT,HAZARD)
		block(post+Y*932.,Vector3(153.,76.,168.),RED_LEAD)
		block(post+Y*2492.,Vector3(209.,42.,277.),SEAT,METAL)
		for h in [211.,940.,2381.,2574.]:
			bolt(post+Vector3(0.,h,83. if h<2470. else 16.),Z,16.,ZINC)
		var before=stamp
		stamp=Transform3D(Basis(Y,0. if s<0. else PI),post)
		sheet([[-59.,2269.],[46.,2269.],[328.,2467.],[328.,2506.],[-59.,2506.]],-21.,21.,RED_LEAD,PAINT,4.)
		stamp=before
	for h in [2533.,2781.]:
		pad(Y*h,Vector3(2351.,42.,264.),RED_LEAD,PAINT)
	block(Y*2657.,Vector3(2347.,231.,42.),BAKED)
	for x in [-1136.,-862.,-511.,511.,862.,1136.]:
		block(Vector3(x,2656.,0.),Vector3(16.,208.,227.),RED_LEAD)
	for s in [-1.,1.]:
		var u=Vector3(.0,2514.,151.*s)
		for x in [-191.,191.]:
			pin(u+X*x+Y*95.-Z*90.*s,Z*s,73.,69.,DARK,CASTING,12)
		round_box(u,Vector3(563.,294.,38.),37.,BAND_PAINT,PAINT,6.,2)
		for x in [-218.,218.]:
			for y in [-92.,92.]:bolt(u+Vector3(x,y,21.*s),Z*s,16.,SEAT,false)
	tag(Vector3(0.,2514.,172.),363.,192.,3,ID.basis,SEAT,4.)
	pin(Vector3(0.,2398.,-139.),Z,104.,278.,SEAT,CASTING,14)
	for x in [-104.,104.]:strap(Vector3(x,2412.,0.),Vector3(x,1896.,0.),15.,15.,DARK,METAL)
	for s in [-1.,1.]:
		var before=stamp
		stamp=Transform3D(Basis(Y,0. if s>0. else PI),Vector3(.0,1897.,68.*s))
		sheet([[-107.,44.],[-68.,103.],[68.,103.],[107.,44.],[107.,-45.],[51.,-131.],[-51.,-131.],[-107.,-45.]],-16.,17.,BAKED,PAINT,5.)
		pin(Z*17.,Z,51.,12.,RED_LEAD,CASTING,9)
		bolt(Z*29.,Z,24.,BRUSH,true)
		stamp=before
	pin(Vector3(0.,1898.,-53.),Z,97.,106.,BLACK,CASTING,14)
	pin(Y*1704.,Y,48.,94.,GREY,CASTING,10)
	pin(Y*1715.,Y,51.,35.,SEAT,METAL,10)
	# The forged return is thickest at the shank and tapers at the lip.
	sheet([[-20.,1725.],[-23.,1706.],[-73.,1676.],[-98.,1635.],[-98.,1594.],[-81.,1558.],[-40.,1530.],[7.,1525.],[53.,1535.],[84.,1562.],[94.,1598.],[86.,1643.],[69.,1647.],[58.,1595.],[27.,1575.],[-11.,1572.],[-42.,1591.],[-47.,1614.],[-33.,1646.],[18.,1674.],[23.,1725.]],-22.,22.,BRUSH,METAL,7.)
	strap(Vector3(0.,1693.,0.),Vector3(79.,1627.,0.),9.,14.,BAND_PAINT,PAINT)
	# Pendant hangs away from both the item and the picking ray.
	elbow([Vector3(-283.,2584.,58.),Vector3(-377.,2442.,64.),Vector3(-425.,2349.,76.),Vector3(-586.,2325.,117.),Vector3(-798.,2491.,141.),Vector3(-828.,2182.,141.),Vector3(-818.,1512.,141.)],9.,HOSE,RUBBER,6)
	round_box(Vector3(-818.,1406.,141.),Vector3(96.,231.,68.),24.,BAND_PAINT,PAINT,6.,2)
	for j in 3:
		pin(Vector3(-818.,1471.-j*64.,171.),Z,24.,17.,BLACK,RUBBER,8)
		pin(Vector3(-818.,1471.-j*64.,187.),Z,18.,11.,BAKED if j==0 else ZINC,PAINT,8)
	# Guarded service lamp below the beam.
	block(Vector3(626.,2501.,112.),Vector3(378.,49.,224.),DARK,CASTING)
	block(Vector3(626.,2466.,112.),Vector3(335.,37.,188.),"e5d3a4",LIGHT)
	for j in 4:block(Vector3(496.+83.*j,2446.,112.),Vector3(8.,9.,208.),SEAT,METAL)
