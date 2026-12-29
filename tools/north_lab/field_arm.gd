extends "res://closed_arm.gd"
# Fore-ends are continuous rounded lofts. Split the optic and moving pieces
# only at named sockets used by the existing animation rig.

func timber_band(y,z,w,h,t,c):
	casing([[y-t*.5,z,w-2.,h-2.,w*.347],[y-t*.5+1.7,z,w,h,w*.38],
		[y+t*.5-1.7,z,w,h,w*.38],[y+t*.5,z,w-2.,h-2.,w*.347]],c)
	for side in [-1.,1.]:pin(Vector3(side*w*.493,y,z+1.),side,2.4,SLATE,.58)

func antique_fore(end,short,loader):
	var a=paint[0]
	var b=paint[1]
	var metal=GUNMETAL if loader else OX
	var start=302. if short else 375.
	var cap=503. if short else 556. if loader else 611.
	wrought([oval_row(start-26.,37.,-24.,14.8),oval_row(start+31.,42.53,-29.2,15.6),
		oval_row(441.,45.32,-33.7,16.63),oval_row(491.,42.06,-35.,15.04),
		oval_row(cap,39.74,-34.36,11.18),oval_row(end-31.,34.95,-35.,1.1),
		oval_row(end-5.,34.,-35.,-1.92),oval_row(end,31.,-34.,-3.)],a,GRAIN,.69)
	if not short:
		wrought([oval_row(cap+1.,33.,-48.21,-32.),oval_row(cap+11.,37.83,-54.4,-32.71),
			oval_row(end-36.,33.67,-50.46,-32.41),oval_row(end-21.,31.,-46.,-32.64)],a,GRAIN,.69)
		for side in [-1.,1.]:
			cheek([[cap-48.,-16.],[cap-26.,-18.4],[cap+88.,-18.66],[cap+119.,-16.],
				[cap+104.,-11.2],[cap-19.,-9.37]],3.42,b,GRAIN,19.22*side,.88)
		timber_band(cap+18.,-21.,42.72,67.19,14.,metal)
		timber_band(end-31.,-26.,37.,53.65,17.,metal)
		shaft(Vector3(0,cap+19.,2.),Vector3(0,end+88.,-9.),3.31,SLATE)
		receiver_tube(end+84.,end+94.,-9.,4.27,BLUE)
	else:timber_band(end-10.,-17.,37.41,39.6,14.,BLUE)
	if loader:
		# Lower fore-end has its own folding trench and gas collar.
		receiver_tube(538.,end+24.,-54.13,8.17,SLATE)
		cheek([[end-21.,-59.],[end+24.,-60.],[end+51.,-44.],[end+23.,-33.],[end-17.,-40.]],
			23.2,metal,METAL,.0,2.)
		cheek([[end-107.,3.],[end-76.,-2.],[end+58.,-10.],[end+65.,-15.],
			[end+78.,-12.],[end+68.,-2.],[end+63.,2.],[end-57.,10.],[end-76.,9.]],8.31,SLATE)
		pin(Vector3(4.31,end+61.4,-5.94),1.,3.7,STEEL,.37)

func game_fore(end,thin,match_stock):
	var a=paint[0]
	var b=paint[1]
	var swell=49. if match_stock else 41.7 if thin else 46.28
	var cap=end-27.
	var toe=-2.44 if thin else 1.31
	wrought([oval_row(364.,40.74,-26.,12.81),oval_row(392.,44.7,-29.11,16.32),
		oval_row(443.,swell,-32.42,15.41),oval_row(488.,swell,-32.,13.17),
		oval_row(536.,swell*.98,-32.61,8.31),oval_row(cap-32.,swell*.94,-32.84,toe+2.64),
		oval_row(cap,swell*.89,-32.,toe),oval_row(end-6.,swell*.71,-30.42,toe-2.79),
		oval_row(end,swell*.52,-29.3,toe-9.66)],a,material_index,.64)
	var w=swell*.467
	if match_stock:
		rail(441.,end-45.,-38.,46.,22.,4.7,b,HIDE)
		for side in [-1.,1.]:
			rail(483.,end-35.,-22.,3.71,15.61,1.22,b,HIDE,side*w)
			for j in 6:
				var y=497.+j*32.
				rail(y,y+21.8,-23.,2.63,8.15,2.,DULL,METAL,(w+1.56)*side)
		folding_legs(end-38.,-11.,219.,-1.)
	else:
		for side in [-1.,1.]:
			if key=="ns_pioneer":
				for k in 5:
					var y=503.+k*28.
					cheek([[y,-26.],[y+16.,-26.],[y+7.,-11.],[y-8.,-11.]],3.71,b,HIDE,side*w,.82)
			else:
				cheek([[461.,-13.],[476.,-18.],[cap-65.,-21.],[cap-42.,-17.],[cap-34.,-13.],
					[cap-64.,-9.5],[533.,-5.],[489.,-4.2]],4.41,b,WEB,side*(w-.22),1.34)
			pin(Vector3(side*(w+.17),466.,-21.84),side,2.96,OX,.79)
		if key in ["ns_cr550","ns_ssg","ns_tundra"]:
			wrought([oval_row(cap-6.,swell*.913,-32.44,toe+1.),oval_row(cap+13.,swell*.83,-32.41,toe-1.12),
				oval_row(end-4.,swell*.69,-30.98,toe-3.),oval_row(end+2.42,swell*.39,-28.61,toe-10.16)],"372a27",GRAIN,.68)
		loop_eye(Vector3(0,cap-18.,toe-.11),.77,-.07)

func lever_frame():
	var c="47494b"
	var end=711.
	casing([[248.,-21.,26.,34.,4.],[261.,-23.,39.51,56.,7.],[291.,-21.,41.,72.,5.41],
		[314.,-20.36,42.1,76.,6.32],[459.,-23.,42.,71.,5.6],[468.,-27.,38.,59.,5.9]],c)
	receiver_tube(276.,469.,-40.,15.,BLUE)
	for side in [-1.,1.]:
		cheek([[275.,-32.7],[294.,-47.],[409.,-47.],[431.,-42.],[448.,-36.],[448.,2.],
			[429.,7.],[313.,9.],[296.,.0],[289.,-17.]],2.51,"545658",METAL,side*20.42,.69)
		for pt in [[305.,-21.1],[327.,2.],[376.,4.],[432.,-34.]]:
			pin(Vector3(side*21.56,pt[0],pt[1]),side,3.65,OX,.007*pt[0])
	rail(334.,421.,-21.,2.7,14.11,1.68,DULL,METAL,-21.7)
	rail(349.,416.,-21.,1.98,10.12,1.,BLUE,METAL,-22.51)
	type_line(key,Vector3(21.88,379.,-22.),1.,94.,10.5,STEEL)
	cheek([[247.,-49.],[251.,-56.],[273.,-49.],[292.,-39.],[288.,-26.],[268.,-33.],[265.,-43.]],14.37,SLATE)
	for j in 4:rail(249.+3.*j,250.77+3.*j,-54.+1.06*j,15.72,4.,.62,OX)
	banded_shaft(456.,length_,-39.,14.14,10.73,OX,4.3,"plain")
	turned(Vector3(0,0,-13.4),Y,[[449.,12.4],[461.,12.72,OX],[length_-18.,10.93,BLUE],
		[length_-17.,11.32,LIP],[length_-8.1,11.36,OX],[length_-6.,9.89,SLATE],
		[length_-6.,.0,BLUE]],16)
	wrought([oval_row(464.,36.,-31.,6.),oval_row(477.,45.4,-34.,11.),
		oval_row(541.,48.4,-34.,11.41),oval_row(end-23.,43.,-33.,6.74),
		oval_row(end,37.76,-31.,3.81)],paint[0],GRAIN,.66)
	timber_band(end-32.,-22.4,46.1,62.21,14.,OX)
	timber_band(length_-56.,-26.2,25.84,51.12,16.,OX)
	notch(488.,length_-29.,-48.)
	trigger_group(15.,false)
	close_piece("Main")
	begin()
	receiver_tube(269.,401.,-46.2,11.95,SLATE)
	rail(286.,381.,-54.3,17.87,6.,2.21,LIP)
	close_piece("Bolt")
	begin()
	loop_bar([[247.,56.],[249.,62.],[268.,70.],[296.,71.],[328.,66.],[362.,52.],[377.,41.],
		[383.,28.],[382.,11.],[375.,4.]],15.61,6.2,BLUE)
	loop_bar([[247.,56.],[251.,50.],[273.,43.],[300.,37.],[325.,38.],[354.,37.],[377.,30.]],14.65,5.69,BLUE)
	loop_bar([[302.,37.],[311.,31.],[309.,20.],[300.,10.]],12.,5.14,BLUE)
	stud(375.,13.,41.,5.31,SLATE)
	close_piece("Lever")

func hunter():
	rear_group()
	if family=="lever":
		lever_frame()
		return
	var antique=key in ["ns_mosin","ns_obrez","ns_sks"]
	var match_stock=key=="ns_sv98"
	var short=cut=="short"
	var thin=key in ["ns_sporter","ns_sporter_s"]
	var loader=key=="ns_sks"
	var l=length_
	var col=SLATE if antique else BLUE if thin else "3a413f" if match_stock else "34393c"
	var start=242. if match_stock else 281. if thin else 264.
	var end=535. if loader else 498. if match_stock else 454. if thin else 473.
	var cap=563. if short else 831. if loader else 948. if antique else 748. if match_stock else 621. if thin else 659. if key=="ns_pioneer" else 702. if key=="ns_cr550" else 681.
	var half=16.41 if thin else 21.31 if match_stock else 18.17
	var r=8.68 if thin else 13.54 if match_stock else 10.32 if antique else 10.11
	var hot=Book.level(key)>0
	if antique:antique_fore(cap,short,loader)
	else:game_fore(cap,thin,match_stock)
	casing([[start,-28.,half*1.51,33.,11.],[start+19.,-29.,half*2.,46.51,10.],
		[331.,-30.,half*2.,48.,9.],[end-11.,-32.,half*2.,47.3,9.],
		[end,-35.,half*1.77,36.21,9.31]],col)
	if match_stock:
		rail(258.,477.,-11.3,43.11,52.,8.72,paint[0],HIDE)
		notched_rail(275.,494.,-64.)
		rail(377.,461.,11.17,45.21,12.83,3.91,paint[1],HIDE)
	if loader:
		casing([[245.,-40.,31.,14.,6.],[267.,-44.,41.,33.,13.],[355.,-43.,41.,34.,11.],[382.,-39.,37.,29.,9.]],BLUE)
		cheek([[377.,2.],[402.,7.],[466.,-9.],[461.,11.],[426.,29.],[389.,35.],[373.,32.]],
			28.74,col,METAL,.0,3.21)
		loop_bar([[375.,31.],[393.,34.],[425.,29.],[461.,10.],[470.,6.]],31.87,4.89,BLUE)
		stud(453.,12.,32.,3.97,SLATE)
	elif key in ["ns_mosin","ns_obrez","ns_tundra"]:
		cheek([[368.,-17.],[467.,-13.],[463.,13.],[441.,23.],[386.,32.],[376.,30.]],
			26.5,col,METAL,.0,2.46)
		loop_bar([[374.,31.],[389.,33.],[446.,24.],[465.,12.]],28.,4.51,BLUE)
	else:
		rail(372.,456.,10.21,32.,14.53,4.7,DULL)
		rail(370.,452.,15.31,34.42,5.31,1.74,OX)
	var bolt=family=="bolt"
	if bolt:
		turned(Vector3(0,0,-43.),Y,[[start-17.,.0],[start-17.,8.12,LIP],[start-14.,11.68,SLATE],
			[start-4.,11.68,BLUE],[start-1.,13.22,LIP],[start+14.,13.22,col],[start+16.,16.74,BLUE],
			[start+46.,16.74,col],[start+48.,13.77,SLATE],[end-51.,14.54,SLATE],[end-49.,17.38,LIP],
			[end+4.,17.38,col],[end+5.,16.37,BLUE]],18)
		if antique:
			for j in 4:receiver_tube(start-14.+j*2.,start-12.71+j*2.,-43.,12.4,LIP)
	else:receiver_tube(start+2.,end,-42.,16.61,BLUE)
	bolt_window(346.,end-52.,-40.,half-.44,14.)
	for s in [-1.,1.]:
		pin(Vector3(half*s,310.,-31.),s,3.91,OX,.68)
		pin(Vector3(half*s,441.,-36.),s,2.84,SLATE,.89)
		if s>0.:
			type_line(key,Vector3((half+.27)*s,376.,-40.),s,91.41,9.4,"8e918a")
			mark(Vector3((half+.29)*s,370.,-31.),s,49.,4.01,21,"888783")
	banded_shaft(end-4.,l,-39.,16.12 if not thin else 12.81,r,OX,3.1 if thin else 4.36,"brake" if match_stock else "plain")
	trigger_group(13.)
	if hot:
		if key=="ns_pioneer":notched_rail(286.,548.,-63.7)
		rail(276.,444.,-56.,21.3,10.41,3.17,OX)
		glass(341. if key=="ns_pioneer" else 314.,-21.7 if thin else -14.6 if match_stock else -11.2,.89 if thin else 1.19 if match_stock else 1.084)
	else:
		var front=l-31.
		var rear=493. if not short else 451.
		receiver_tube(front-11.,front+14.,-39.,maxf(13.72,r+1.84),BLUE)
		rail(rear-6.,rear+64.,-53.,19.,14.2,4.,BLUE)
		notch(rear,front,-55.67)
		if antique:ring_sight(front,-81.21,11.31,10.44,BLUE)
	close_piece("Main")
	visible_bolt(338.,-43.,"ball" if bolt else "cross",STEEL if antique else LIP)
	seated()
