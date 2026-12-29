extends "res://stamped_arm.gd"
# Distinct action envelopes. Preserve the front-hand, hinge and shoulder
# positions even on variants that do not share the front furniture.
func lower_well(center,width,deep,finish,seat=43.,cutaway=false):
	var x=width*.5
	var lo=center-seat
	var hi=center+seat
	var span=deep*.272 if cutaway else 1.21
	cheek([[lo-4.,-26.],[hi-5.,-27.31],[hi+4.,-12.],[hi,deep-span-2.41],[hi-3.,deep-span],
		[lo+2.,deep],[lo-2.,deep-3.],[lo,-5.]],width,finish,METAL,.0,2.71)
	cheek([[lo-1.,deep-4.71],[hi+1.,deep-span-4.71],[hi+2.,deep-span+1.1],[lo-2.21,deep+1.3]],
		width+2.04,finish,METAL,.0,1.07)
	for s in [-1.,1.]:
		rail(lo+4.2,lo+11.46,-5.46,2.4,21.31,.91,finish,METAL,s*x)
		if seat>32.:
			mark(Vector3(s*(x+.15),center+6.,.0),s,seat*1.19,4.3,21,finish)

func bolt_window(lo,hi,z,half,h,side=-1.):
	cheek([[lo-3.71,z-1.],[lo,z-h*.5],[hi-1.86,z-h*.5],[hi+1.9,z-h*.32],
		[hi+1.9,z+h*.31],[hi-1.86,z+h*.5],[lo,z+h*.5],[lo-3.71,z+h*.19]],2.87,
		DULL,METAL,side*half,.82)
	rail(lo+3.,hi-2.,z,1.83,h*.67,1.2,VOID,METAL,side*(half+.731))
	rail(lo+8.,hi-4.,z-1.22,1.13,h*.51,.81,LIP,METAL,side*(half+1.62))
	rail(lo+17.,lo+26.,z-1.,1.03,h*.51,.51,BLUE,METAL,side*(half+1.99))

func selector(y,z,width,side,pitch=.0,col=OX):
	var pivot=Vector3(side*width,y,z)
	var arm=Basis(X,pitch)
	block(pivot+arm*Vector3(side*1.3,8.,-.3),Vector3(3.74,21.,7.31),col,METAL,arm)
	for j in 4:
		block(pivot+arm*Vector3(side*3.37,5.+j*3.,.0),Vector3(.97,1.46,7.23),LIP,METAL,arm)
	coin(pivot+X*side*3.43,X*side,5.31,SLATE,DARK,pitch+.27)
	for j in 3:
		var at=pivot+Vector3(.0,13.,.0).rotated(X,-2.31+.9*j)
		shaft(at-X*side*2.1,at+X*side*.37,1.49,PAPER if j else "93382d",PAINT,7)

func ar_action(eyes):
	var tone="43474b" if eyes else "3d4244"
	var shade="2d3031"
	cheek([[218.,-44.],[247.,-45.],[259.,-30.],[465.,-34.],[470.,-15.],[461.,-3.],
		[401.,-4.],[389.,7.41],[325.,6.],[301.,3.],[273.,2.],[259.,-7.],[256.,-13.],
		[250.,-17.],[236.,-18.],[224.,-20.]],40.11,tone,METAL,.0,2.39)
	lower_well(421.,43.11,34.,tone,42.21,true)
	rail(213.,251.,-44.,41.1,42.51,10.13,shade)
	wrought([stamped_cover(212.,19.1,-65.,33.),stamped_cover(241.,22.84,-70.1,37.51),
		stamped_cover(401.,22.14,-69.41,38.27),stamped_cover(443.,22.11,-68.,38.27),
		stamped_cover(461.,18.,-64.,32.)],tone,METAL,.74)
	rail(240.,462.,-30.,45.54,6.81,1.31,shade)
	for s in [-1.,1.]:
		for p in [[271.,-14.,3.86],[325.,-14.,2.41],[353.,-19.,2.61],[451.,-17.,4.1]]:
			pin(Vector3(s*(20.34 if p[0]<375. else 21.74),p[0],p[1]),s,p[2],BLUE,.21,false)
		rail(374.,390.,-11.2,4.,18.1,1.41,shade,METAL,s*19.64)
		cheek([[383.,-25.],[398.,-25.3],[396.,23.],[384.,25.21]],3.,tone,METAL,21.74*s,1.)
		rail(388.,453.,-18.4,1.8,3.4,.81,DARK,METAL,s*22.14)
		type_line(key,Vector3(21.82*s,424.,12.6),s,42.73,5.7,tone)
		mark(Vector3(20.31*s,350.,-7.2),s,40.1,3.3,21,tone)
	bolt_window(320.,427.,-46.,22.1,21.)
	cheek([[300.,-49.],[315.,-56.],[323.,-39.],[317.,-32.],[304.,-36.]],
		16.73,tone,METAL,-26.83,2.33)
	rail(318.,428.,-34.35,5.81,6.,2.14,SLATE,METAL,-25.73)
	cheek([[321.,-34.],[426.,-34.],[422.,-27.],[325.,-26.]],7.7,OX,METAL,-25.84,1.1)
	shaft(Vector3(-16.,291.,-44.),Vector3(-36.,266.,-42.),7.11,SLATE,METAL,11,8.)
	shaft(Vector3(-36.,266.,-42.),Vector3(-41.,259.,-41.),8.17,DARK,METAL,11)
	rail(256.,407.,-51.57,3.62,6.31,.78,BLUE,METAL,21.11)
	rail(345.,376.,-33.51,5.,13.,1.71,DARK,METAL,23.)
	for j in 7:rail(349.+j*3.61,350.61+j*3.61,-34.51,1.55,9.33,.82,LIP,METAL,25.43)
	selector(300.,-16.31,20.,1.,.47)
	coin(Vector3(-22.77,385.,-13.),-X,5.14,DARK,BLUE)
	# Rear grip broadens in the middle. The guard has a straight underside.
	cheek([[303.,3.],[316.,3.],[320.,27.],[326.,33.],[363.,33.],[372.,27.],[376.,2.],[387.,3.],[381.,31.],
		[371.,38.],[324.,38.],[316.,33.]],14.11,BLUE,METAL,0.,1.41)
	trigger_group(2.,false,true)
	# Raised cross bar, with two asymmetric rear tabs.
	rail(209.,238.,-66.,31.,8.67,1.21,DARK)
	rail(206.,217.,-65.,59.,8.13,1.44,SLATE)
	rail(201.,224.,-62.,9.21,11.41,2.1,DARK,METAL,28.21)
	if eyes:
		notched_rail(224.,454.,-75.)
		glass(329.,-42.,.82)
	else:
		cheek([[219.,-56.],[221.,-109.],[225.,-125.],[236.,-129.7],[271.,-128.],
			[288.,-124.],[431.,-124.],[444.,-121.],[468.,-69.],[462.,-58.],
			[439.,-61.],[424.,-101.],[416.,-105.],[275.,-105.],[263.,-96.],[255.,-58.]],
			23.11,tone,METAL,0.,3.11)
		rail(224.,282.,-126.,26.31,9.41,1.6,shade)
		rail(277.,433.,-119.37,29.31,8.36,1.31,tone)
		for s in [-1.,1.]:
			rail(277.,431.,-122.51,4.72,9.76,.89,BLUE,METAL,12.19*s)
			coin(Vector3(s*14.91,241.,-115.63),s*X,7.43,SLATE,DARK,.69)
		shaft(Vector3(0.,351.,-129.),Vector3(0.,351.,-123.),4.72,DARK)

func ar_family():
	var optics=key=="ns_m4glass"
	var end=651. if optics else 751.
	var run=length_
	rear_group()
	ar_action(optics)
	banded_shaft(424.,run,-39.,14.31,9.84,BLUE,4.23)
	receiver_tube(453.,483.,-39.,29.31,BLUE,27.21,21)
	receiver_tube(end-13.,end+5.,-39.,24.71,DARK,-1.,21)
	var line=Vector3(.0,.0,-39.)
	if not optics:
		turned(line,Y,[[476.,29.23],[498.,28.76,"333638"],[end-11.,23.6,"343738"]],24)
		for i in 16:
			var a=481.+i*16.1
			var k=lerpf(29.16,23.51,(a-480.)/(end-480.))
			turned(line,Y,[[a,k-.72],[a+1.61,k+1.34,OX],[a+5.61,k+1.34,"35393b"],[a+6.71,k-.67,OX]],18)
		for i in 10:
			var y=498.+i*24.
			var r=lerpf(29.11,23.11,(y-480.)/(end-480.))
			rail(y-4.,y+11.,-39.-r,12.,3.27,1.28,VOID)
		for s in [-1.,1.]:
			bar(Vector3(28.41*s,480.,-39.),Vector3(23.41*s,end,-39.),4.71,GRIP,HIDE)
	else:
		rail(464.,end,-39.,50.,51.,12.,BLUE)
		for j in 4:
			var old=stamp
			stamp=Transform3D(Basis(Y,PI*.5*j),line)
			notched_rail(477.,end-4.,-29.,21.3)
			for i in 6:
				var y=491.+i*25.
				rail(y-8.,y+6.,-18.41,9.,6.,2.43,VOID,METAL,18.4)
			stamp=old
		rail(482.,end-8.,-34.,8.21,32.,3.,DARK,HIDE,27.)
		for j in 14:rail(484.+j*11.,489.+j*11.,-34.,3.31,29.,1.07,BLUE,HIDE,31.41)
	receiver_tube(end+18.,end+72.,-39.,13.31,DARK)
	if not optics:notch(248.,end+51.,-128.,true)
	else:
		rail(end+8.,end+31.,-50.,22.,29.,5.,DARK)
		rail(end+8.,end+66.,-63.,14.31,10.,3.,BLUE)
		stud(end+21.,-61.,27.,4.,OX)
	loop_eye(Vector3(.0,end+17.,-24.),.76)
	close_piece("Main")
	visible_bolt(350.,-45.63,"stem",SLATE)
	seated()

func wide_family():
	var run=length_
	var scar=key=="ns_scarh"
	var tint=paint[0]
	var tone=paint[0] if scar else BLUE
	var h=716. if scar else run-239. if cut=="fold" else 782.
	rear_group()
	cheek([[219.,-53.],[271.,-63.],[391.,-61.],[454.,-62.],[488.,-49.],[482.,-18.31],[466.,-3.71],
		[415.,-1.],[391.,3.11],[342.,5.],[271.,2.31],[259.,-11.],[226.,-17.]],43.11,tone,METAL,.0,3.8)
	lower_well(429.,42.,23.14,tone,47.,scar)
	trigger_group(3.)
	selector(290.,-11.,21.89,1.,.433,DARK)
	banded_shaft(459.,run,-39.,17.11,10.36,BLUE,5.38,"brake" if scar else "light")
	if scar:
		wrought([[231.,[[.0,-65.],[19.,-65.],[24.,-53.],[24.,-34.],[17.,-22.],[.0,-21.]]],
			[264.,[[.0,-71.],[20.,-71.],[25.,-57.],[25.,-34.],[18.,-18.],[.0,-17.]]],
			[h-8.,[[.0,-71.],[20.,-71.],[25.,-57.],[25.,-32.],[18.,-21.],[.0,-21.]]],
			[h,[[.0,-69.],[19.,-69.],[23.,-59.],[23.,-31.],[18.,-23.],[.0,-23.]]]],tint)
		rail(469.,h-11.,-21.,49.,30.,6.4,paint[1],HIDE)
		notched_rail(249.,h-2.,-74.31)
		notched_rail(488.,h-11.,-2.61,26.11)
		for s in [-1.,1.]:
			rail(261.,436.,-58.6,1.91,4.12,.63,paint[1],METAL,23.97*s)
			for i in 7:
				var y=496.+28.*i
				rail(y-9.,y+9.,-57.41,2.31,7.31,.82,DULL,METAL,24.31*s)
			rail(h-136.,h-3.,-37.,5.32,20.11,2.,DARK,METAL,26.26*s)
			for j in 11:
				rail(h-131.+11.94*j,h-124.+11.94*j,-37.,4.11,21.06,1.63,OX,METAL,29.61*s)
			for y in [302.,473.,h-139.,h-11.]:
				pin(Vector3(s*25.23,y,-44.),s,3.34,SLATE,.57)
			type_line(key,Vector3(25.24*s,355.,-33.84 if s>0. else -25.),s,56.,4.33,tint)
		bolt_window(327.,441.,-43.,25.,15.,-1.)
		receiver_tube(h-6.,h+29.,-39.,16.,SLATE)
	else:
		wrought([stamped_cover(221.,17.,-62.,28.),stamped_cover(236.,22.,-68.,31.),
			stamped_cover(364.,22.,-68.,31.),stamped_cover(448.,21.,-67.,24.),
			stamped_cover(477.,20.,-61.,24.)],LIP,METAL,.66)
		rail(389.,515.,-57.,27.,25.,6.,DARK)
		rail(471.,497.,-34.2,46.,64.,13.,BLUE)
		receiver_tube(485.,h+53.,-68.,9.41,DARK)
		receiver_tube(h-7.,h+32.,-39.,15.,SLATE)
		wrought([oval_row(472.,43.,-64.,-2.),
			oval_row(491.,56.,-64.,7.),oval_row(h-24.,49.,-64.,-8.31),oval_row(h,41.,-65.,-13.41)],
			tint,HIDE,.54)
		for s in [-1.,1.]:
			for i in 4:
				var y=h-28.-i*31.
				var x=lerpf(24.,27.03,(h-y)/(h-478.))
				cheek([[y-8.,-46.],[y+7.,-46.],[y+10.,-36.4],[y-6.,-36.4]],
					3.66,DULL,METAL,s*x,1.39)
			bar(Vector3(25.7*s,497.,-18.),Vector3(22.51*s,h-16.,-26.),3.41,paint[1],HIDE)
			type_line(key,Vector3(21.88*s,342.,-19.61),s,64.,5.14,BLUE)
		bolt_window(323.,407.,-43.,21.83,21.)
		cheek([[277.,-41.],[282.,-48.],[449.,-46.],[452.,-38.],[438.,-34.],[284.,-34.]],
			3.1,DARK,METAL,21.87,1.14)
		rail(282.,438.,-41.,3.48,5.18,1.28,BLUE,METAL,23.11)
		coin(Vector3(26.,306.,-41.),X,7.69,GRIP,SLATE)
		stud(474.,-34.,52.11,4.03,LIP)
		notched_rail(239.,405.,-71.)
		if cut=="fold":
			loop_bar([[459.,-51.],[458.,-64.],[516.,-70.],[618.,-70.]],9.,6.,GRIP,METAL,29.)
			rail(521.,620.,-70.,15.,16.,6.,DARK,HIDE,29.)
		else:
			loop_bar([[459.,-51.],[458.,-64.],[394.,-94.],[326.,-93.]],9.,6.,GRIP,METAL,29.)
			rail(331.,421.,-94.,16.,16.,6.,DARK,HIDE,29.)
		rail(h+4.,h+29.,-51.,22.,32.,5.9,BLUE)
		receiver_tube(h+21.,h+49.,-68.,10.61,LIP)
		shaft(Vector3(17.,465.,-49.),Vector3(32.,460.,-51.),7.,SLATE)
		loop_eye(Vector3(.0,h+11.,-25.),.84)
	if Book.level(key)>0:glass(327.,-44.,.914)
	else:notch(255.,h+23.,-70.)
	close_piece("Main")
	visible_bolt(368.,-43.71,"cross",SLATE)
	seated()

func belt_family():
	var east=key=="ns_pkm"
	var tint="3d4341" if east else "3f464c"
	var start=491.
	var end=772. if east else 713.
	var run=length_
	rear_group()
	# Deep tray, stepped lid, riveted side and feed cover over the case.
	cheek([[213.,-59.],[238.,-65.],[491.,-64.],[529.,-53.],[540.,-28.],[488.,.0],
		[397.,12.],[348.,6.],[272.,3.],[241.,-6.],[217.,-13.]],54.,tint,METAL,.0,3.11)
	wrought([stamped_cover(216.,21.,-65.,31.),stamped_cover(238.,25.,-72.,31.),
		stamped_cover(354.,26.,-74.,30.),stamped_cover(393.,29.,-80.,35.),
		stamped_cover(493.,29.,-76.,31.),stamped_cover(511.,23.,-69.,32.)],LIP,METAL,.47)
	rail(364.,488.,-47.,84.,23.91,5.,BLUE)
	rail(376.,504.,-54.,88.,8.,2.31,LIP)
	rail(388.,464.,-31.,16.3,39.71,4.71,OX,METAL,30.)
	for s in [-1.,1.]:
		rail(226.,496.,-13.,2.81,6.54,1.41,STEEL,METAL,26.51*s)
		rail(245.,351.,-58.,2.67,4.21,1.14,DARK,METAL,24.44*s)
		rail(378.,477.,-47.,2.83,10.3,1.16,DARK,METAL,41.56*s)
		type_line(key,Vector3(s*27.27,323.,-22.),s,47.71,5.11,tint)
		for y in [231.,254.,292.,381.,433.,478.]:pin(Vector3(26.96*s,y,-9.),s,2.31,LIP,.21,false)
		for y in [382.,458.]:pin(Vector3(40.44*s,y,-54.),s,3.93,STEEL,-.21)
	trigger_group(4.)
	notched_rail(226.,364.,-76.11)
	bolt_window(279.,352.,-38.,27.,17.)
	banded_shaft(451.,run,-39.,17.41,12.6,BLUE,5.37,"long" if east else "light")
	receiver_tube(start,run-166.,-6.63,11.1,DARK,-1.,16)
	receiver_tube(start-21.,end+64.,-7.,14.61,BLUE)
	var grip=paint[0] if east else "333739"
	# PKM silhouette uses an exposed tube and a laminated upper grip.
	if east:
		for y in [514.,555.,696.,end,run-201.]:
			receiver_tube(y-3.,y+6.,-39.,18.23,STEEL)
		loop_bar([[511.,-41.],[521.,-75.],[539.,-98.],[671.,-95.],[689.,-64.],[707.,-47.]],13.,10.61,BLUE,METAL,10.)
		rail(538.,669.,-97.,27.,25.,9.,paint[0],GRAIN,10.)
		rail(518.,605.,-8.,43.,31.,9.,BLUE)
		for n in 6:
			receiver_tube(518.+n*8.,520.+n*8.,-39.,20.61,BLUE,-1.,16)
		rail(513.,563.,-21.,27.,29.,6.,BLUE)
		for s in [-1.,1.]:
			pin(Vector3(s*21.31,552.,-9.),s,4.28,LIP,.2)
			for j in 7:rail(581.+j*11.,585.+j*11.,-97.4,1.93,17.,.76,paint[1],GRAIN,10.+13.*s)
	else:
		rail(start,end,-12.41,57.,41.,9.,grip,HIDE)
		wrought([stamped_cover(504.,27.,-67.,34.),stamped_cover(526.,29.31,-70.,39.),
			stamped_cover(end-17.,27.,-67.,39.),stamped_cover(end,21.,-62.,27.)],grip,HIDE,.56)
		for i in 8:
			var p=523.+i*22.7
			for s in [-1.,1.]:
				rail(p-7.,p+6.,-49.2,3.56,10.31,1.28,VOID,METAL,27.61*s)
				rail(p-3.,p+3.,-14.11,5.12,29.,2.04,BLUE,HIDE,27.*s)
			rail(p-6.,p+6.,-66.,23.,4.21,1.26,DARK)
		loop_bar([[510.,-29.],[522.,-68.],[563.,-83.],[678.,-83.]],6.,6.31,BLUE,METAL,28.4)
		rail(562.,687.,-83.,22.,21.,7.,PAD,HIDE,28.)
	var far=run-164.
	rail(far-17.,far+16.,-20.,32.,45.,6.51,SLATE)
	folding_legs(end+33.,-4.,221.,-1.)
	notch(267.,run-123.,-74.)
	close_piece("Main")
	visible_bolt(306.,-39.,"cross",SLATE)
	begin()
	magazine(Book.mag(key),true)
	# The short, exposed run belongs to the removable tray. Hiding
	# Mag1 clears the entire side on the rack and while reloading.
	for i in 6:
		var a=i*.286
		var p=Vector3(43.+19.*sin(a),0.,-3.7-38.*cos(a))
		var rot=Basis(Y,a-.43)
		shaft(p+Y*392.,p+Y*437.,4.62,"967449",METAL,9,4.)
		shaft(p+Y*437.,p+Y*456.,3.82,"866042",METAL,9,.67)
		block(p+Y*407.,Vector3(10.7,14.,9.78),BLUE,METAL,rot)
		block(p+Y*427.,Vector3(10.8,8.21,9.34),OX,METAL,rot)
	rail(386.,453.,-6.,18.,18.,3.61,DULL,METAL,55.)
	close_piece("Mag1")
