extends "res://marsh_arm.gd"
# Heavy rifles share no scaled stock or receiver mesh. This frame also
# fixes the folded feet and bolt head relative to the existing hand track.

func long_heel(heavy,tint):
	var dark="414646" if heavy else "3d463a"
	cushion(0.,-56.,74.,52.71,19.)
	for i in 3:
		var y=18.+9.*i
		casing([[y,-1.14,47.,113.,8.],[y+3.,-1.,50.,119.,8.],[y+10.,-1.,50.,119.,8.]],OX if i%2==0 else dark)
		rail(y+8.,y+10.3,-1.,51.,121.,9.,BLUE)
	if heavy:
		casing([[44.,-21.,46.84,71.,9.],[61.,-28.,47.41,68.,8.],[119.,-35.,48.,59.,7.],
			[222.,-36.,50.,57.42,7.31],[280.,-35.,55.,59.,8.74]],tint)
		cheek([[41.,48.],[86.,30.],[199.,-9.],[237.,-14.],[224.,.0],[61.,64.],[44.,66.]],30.,BLUE,METAL,.0,4.)
		rail(128.,142.,1.71,24.82,45.1,4.31,GUNMETAL)
		rail(62.,192.,-63.,50.,14.,5.6,GRIP,HIDE)
		loop_eye(Vector3(0,63.,55.),.96,-.26)
		for s in [-1.,1.]:
			rail(55.,206.,-37.,3.4,23.18,1.44,GUNMETAL,METAL,24.*s)
			pin(Vector3(25.4*s,71.,-36.3),s,4.6,SLATE,.44)
			pin(Vector3(25.4*s,181.,-36.3),s,4.6,OX,.11)
	else:
		# A curved thumbhole and continuous cheek swell are readable in
		# silhouette even at the last two distances.
		wrought([oval_row(44.,45.,-55.,51.),oval_row(64.,53.,-56.,17.),
			oval_row(132.,52.,-58.,-1.),oval_row(195.,49.,-51.,-11.),
			oval_row(236.,47.,-49.,-8.),oval_row(278.,54.,-47.,11.)],tint,HIDE,.727)
		wrought([oval_row(49.,46.,-61.,-17.),oval_row(66.,56.,-68.,-25.),
			oval_row(145.,58.,-72.,-32.),oval_row(181.,53.,-69.,-35.),
			oval_row(201.,42.,-56.,-35.)],"3a413a",HIDE,.63)
		cheek([[42.,7.],[54.,.0],[79.,36.],[111.,33.],[163.,-11.],[235.,-15.],
			[211.,2.],[189.,29.],[218.,43.],[271.,77.],[286.,92.],
			[277.,107.],[245.,94.],[165.,57.],[96.,61.],[57.,66.],[42.,53.]],
			39.7,tint,HIDE,0.,6.61)
		cheek([[44.,26.],[59.,18.],[93.,25.],[156.,-12.],[190.,-18.],
			[181.,27.],[140.,49.],[56.,61.]],43.1,tint,HIDE,0.,4.72)
		rail(57.,79.,47.,47.,36.,7.21,dark,HIDE)
		for s in [-1.,1.]:
			rail(87.,119.,36.,4.61,10.,1.7,paint[1],HIDE,21.*s)
			for p in [[77.,-43.],[157.,-46.],[223.,-19.],[131.,24.]]:
				var x=27.2 if p[1]<-35. else 21.81 if p[1]>.0 else 23.87
				coin(Vector3(s*x,p[0],p[1]),X*s,3.86,SLATE,DARK,.31)
		loop_eye(Vector3(0,64.,56.),.88,.15)
	slab_handle("302f2d" if heavy else dark,WEB,3.9)
	rail(244.,303.,102.,43.21,13.62,5.,PAD,HIDE)

func spade(end):
	# Genuine lateral openings. Only the narrow core crosses the gaps.
	var y=end-119.
	var z=-39.
	var tint="3d4144"
	var endplate="4a4e51"
	turned(Vector3(0,y,z),Y,[[-33.,17.],[.0,19.,LIP],[6.,21.,BLUE],[10.,22.46,GRIP],[112.,19.,DULL]],22)
	for side in [-1.,1.]:
		var a=z+side*21.31
		cheek([[y-1.,a-4.6],[y+16.,a-5.5],[end-5.,a-5.5],[end,a-2.],
			[end-3.,a+5.6],[y+11.,a+5.61],[y-1.,a+4.]],94.,tint,METAL,.0,2.1)
	for j in 3:
		var at=y+j*44.
		var w=105.73 if j>0 else 98.
		var shift=8.31 if j!=2 else 1.61
		casing([[at,z,w-11.,45.,7.16],[at+3.8,z,w,51.,9.74],[at+19.,z,w,52.,9.31],
			[at+22.,z,w-2.5,50.,8.4]],endplate if j>0 else tint)
		for s in [-1.,1.]:
			cheek([[at-2.,z-18.],[at+17.,z-18.],[at+17.+shift,z+15.],[at+shift,z+17.]],
				10.31,tint,METAL,s*(w*.46),2.41)
	crown(Vector3(0,end,z),20.11,8.71,OX,LIP,12.3)

func jacket(heavy):
	if heavy:
		banded_shaft(581.,1254.,-39.,20.51,16.6,"45484a",7.74,"plain")
		# Folded upper jacket with real negative space in the side cuts.
		rail(544.,1033.,-66.,61.84,14.57,4.72,GUNMETAL)
		rail(556.,1031.,-15.12,60.,18.,4.76,BLUE)
		for s in [-1.,1.]:
			var x=28.12*s
			rail(565.,1011.,-60.,6.9,14.,2.11,GUNMETAL,METAL,x)
			rail(561.,1011.,-24.,6.99,12.62,2.31,GUNMETAL,METAL,x)
			for j in 11:
				var y=565.+j*41.
				cheek([[y-1.,-57.],[y+25.,-57.],[y+22.,-50.],[y+22.,-34.],[y+26.,-28.],
					[y-1.,-28.],[y+2.,-34.],[y+2.,-50.]],7.,GUNMETAL,METAL,x,1.14)
				rail(y+6.,y+31.,-72.78,11.,2.77,.86,DULL,METAL,15.6*s)
			shaft(Vector3(x,584.,-64.),Vector3(x,998.,-64.),4.52,BLUE)
			for y in [578.,1014.]:pin(Vector3(x+s*3.,y,-60.),s,3.6,LIP,.37)
		rail(999.,1041.,-39.,65.3,61.41,9.,OX)
		for y in [1018.,1029.]:rail(y,y+4.71,-39.,68.,63.,8.3,BLUE)
		receiver_tube(1041.,1059.,-39.,23.,DULL)
		for j in 10:
			var rot=Basis(Y,j*TAU/10.)
			block(Vector3(0,1146.,-39.)+rot.x*17.61,Vector3(2.04,154.,5.41),BLUE,METAL,rot)
		spade(1366.)
		folding_legs(722.,7.,279.)
	else:
		banded_shaft(534.,1185.,-39.,18.1,13.41,"393e40",5.18,"brake")
		wrought([oval_row(473.,59.,-35.,21.),oval_row(512.,61.41,-43.,17.71),
			oval_row(555.,64.,-47.,11.41),oval_row(685.,60.,-44.,6.21),
			oval_row(748.,59.,-42.,4.61),oval_row(780.,53.,-40.,-4.31)],
			paint[0],HIDE,.69)
		rail(523.,767.,-23.,42.,41.,9.,paint[0],HIDE)
		for s in [-1.,1.]:
			for j in 7:
				var y=563.+j*27.
				rail(y-6.,y+11.81,-26.,6.44,9.42,2.11,paint[1],HIDE,s*28.03)
				rail(y-4.,y+10.,-26.,6.01,6.24,1.63,OX,METAL,s*28.8)
			for y in [523.,658.,741.]:
				pin(Vector3(30.33*s,y,-10.6),s,4.02,BLUE,.27)
		rail(749.,792.,-18.6,54.81,31.51,8.1,paint[1],HIDE)
		folding_legs(736.,6.61,231.)

func precision(heavy):
	family="marks" if heavy else "bolt"
	cut="heavy" if heavy else "scout"
	length_=1366. if heavy else 1185.
	material_index=METAL if heavy else HIDE
	paint=["44494b","363c40","585e61"] if heavy else ["62694f","3e4636","888d75"]
	var metal="414648" if heavy else "313637"
	var tint=paint[0]
	long_heel(heavy,tint)
	# Chamfered backbone and stepped bed. Stop the feed box below the
	# receiver so it travels alone when the off hand draws it away.
	var half=28.43 if heavy else 26.71
	casing([[213.,-27.,47.,43.14,8.7],[241.,-30.,half*2.,67.,8.],
		[304.,-29.41,half*2.,76.,8.],[516.,-30.,half*2.,73.61,9.74],
		[568.,-29.,half*2.,64.,9.31],[607.,-34.,half*2.-3.,58.,11.13]],metal)
	rail(324.,551.,-17.,half*2.31,29.41,5.17,tint,material_index)
	rail(250.,569.,-55.,half*1.89,24.34,7.4,metal)
	if not heavy:
		turned(Vector3(0,0,-46.),Y,[[202.,.0],[202.,13.,LIP],[207.,17.,BLUE],[262.,17.11,OX],
			[266.,18.73,DARK],[343.,18.73,LIP],[386.,18.73,BLUE],[560.,18.73,OX],
			[566.,19.61,LIP],[575.,19.61,OX],[580.,18.71,LIP],[597.,18.71,BLUE]],22)
		cheek([[229.,-32.],[301.,-32.],[335.,-25.],[352.,-12.],
			[352.,-4.],[252.,1.],[239.,-3.]],57.21,tint,HIDE,.0,3.27)
	else:
		cheek([[271.,-11.],[548.,-16.],[546.,2.],[514.,17.],[366.,13.],[347.,3.],[277.,2.]],
			54.,BLUE,METAL,.0,2.36)
		selector(312.,-19.,28.43,1.,-.18,SLATE)
	lower_well(431.,71. if heavy else 57.,22.,paint[1] if not heavy else BLUE,61. if heavy else 49.)
	bolt_window(350.,496.,-45.,half-.18,19.51)
	rail(269.,391.,-43.,3.41,11.71,1.61,DARK,METAL,-half)
	for side in [-1.,1.]:
		var x=side*half
		for slot in [[261.,-34.],[312.,-46.],[346.,-19.],[516.,-18.],[534.,-43.]]:
			var fit=x if slot[1]<-21. else side*half*1.15
			pin(Vector3(fit,slot[0],slot[1]),side,4.11,OX,.8)
		if side>0.:
			rail(349.,507.,-45.,2.31,24.71,1.4,BLUE,METAL,x)
			type_line(key,Vector3(x+1.39,422.,-47.),side,115.,11.72,"abaeaa")
			mark(Vector3(x+1.48,419.,-37.57),side,79.,6.11,21,"9da295")
		else:
			type_line(key,Vector3(-half*1.156-.21,455.,-19.48),side,81.,7.91,"888d82")
		coin(Vector3(side*(35.88 if heavy else 28.2),419.,14.),X*side,3.44,LIP,DARK,.274)
	notched_rail(237. if heavy else 246.,831. if heavy else 554.,-77.,31.)
	rail(232.,568.,-66.3,34.,12.,3.,DULL)
	trigger_group(4.)
	jacket(heavy)
	close_piece("Main")
	begin()
	magazine("b_mag" if heavy else "a_mag",true)
	close_piece("Mag1")
	begin()
	# This corner is also the target followed by the wrist.
	var grip=Vector3(-54.,326.,-11.)
	receiver_tube(296.,458.,-43.,16.57,STEEL)
	rail(327.,462.,-43.,14.18,15.,3.81,SLATE,METAL,-23.)
	shaft(Vector3(-24.,348.,-43.),Vector3(-39.,342.,-35.),7.34,LIP)
	shaft(Vector3(-37.,343.,-36.),grip,6.81,SLATE,METAL,13,5.71)
	var r=12.61 if heavy else 15.81
	turned(grip,-X,[[-14.,.0],[-14.,9.31,LIP],[-11.,r*.87,DULL],[-6.,r,BLUE],[4.,r,DULL],
		[8.,r*.87,BLUE],[11.,r*.67,LIP],[12.,r*.33,DARK],[12.,.0,OX]],18)
	for j in 3:turned(grip,-X,[[-5.+4.*j,r-.41],[-4.+4.*j,r+.54,LIP],[-3.+4.*j,r,DULL]],17)
	close_piece("Bolt")
	begin()
	glass(369.,-4.3 if heavy else -9.4,1.38 if heavy else 1.27)
	close_piece("Scope")
