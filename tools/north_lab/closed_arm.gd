extends "res://compact_arm.gd"

func closed_stock(c,d):
	var arch=cut in ["arch","handle"]
	var pad="34373a"
	var base=19. if arch else 31.
	var high=-71. if arch else -65.
	var low=68. if arch else 72.
	cushion(.0,high,low,47.,base-3.)
	if arch:
		cheek([[17.,-64.],[112.,-68.],[192.,-64.],[315.,-53.],[379.,-29.],
			[358.,-5.],[226.,-7.],[187.,1.],[143.,-4.],[89.,4.],[59.,34.],[33.,62.],[21.,54.]],
			48.,c,HIDE,.0,6.04)
	else:
		cheek([[22.,-62.],[113.,-69.],[186.,-73.],[254.,-68.],[317.,-63.],[411.,-51.],[456.,-48.],
			[442.,-9.],[363.,7.],[302.,-3.],[239.,-8.],[201.,-6.],[119.,-7.],[69.,26.],
			[54.,53.],[30.,68.]],50.91,c,HIDE,.0,7.8)
	var finish=238. if arch else 274.
	# Rounded comb with a recessed port on the non-cheek side.
	wrought([oval_row(base,-.01+45.,high+4.,-18.),oval_row(base+24.,54.61,high-6.,-16.),
		oval_row(143.,57.,high-9.,-18.),oval_row(finish-41.,54.,high-8.,-19.),oval_row(finish,46.,high+9.,-21.)],c,HIDE,.69)
	bolt_window(115.,221.,-47.,27.61,20.)
	rail(89.,231.,-45.,3.67,22.1,1.47,d,HIDE,26.4)
	for s in [-1.,1.]:
		cheek([[35.,-36.],[50.,-43.],[107.,-32.],[126.,-24.],[78.,-9.],[51.,19.],
			[42.,21.],[38.,14.]],2.47,d,HIDE,s*24.23,.75)
		for y in [62.,236.]:pin(Vector3(25.76*s,y,-23.13),s,3.74,LIP,.38)
		pin(Vector3((24.11 if arch else 25.39)*s,268.,-39.43),s,5.11,BLUE,.81)
		type_line(key,Vector3((24.15 if arch else 25.66)*s,291.,-17.73),s,61.,5.34,c)
	lower_well(172.,46.41,18.2,d,42.)
	# Separate magazine catch behind the grip.
	rail(219.,235.,1.41,17.,25.,3.41,DARK)
	rail(215.,233.,13.4,25.,6.61,1.38,SLATE)
	loop_eye(Vector3(0,48.,38.),.931,-.379)

func swept_handle(end,col):
	var high=-Book.sight_mm(key)+18.
	cheek([[181.,-53.],[197.,-75.],[214.,high+13.],[224.,high+4.],[240.,high],
		[end-37.,high],[end-4.,high+6.],[end,-49.],[end-31.,-52.],[end-43.,high+32.],
		[end-53.,high+24.],[261.,high+21.],[249.,high+24.],[234.,-61.],[208.,-51.]],
		32.43,col,HIDE,.0,4.1)
	rail(215.,end-12.,high+7.64,37.,13.61,2.37,col,HIDE)
	rail(243.,end-34.,high+15.3,38.11,4.23,.81,"484c4c",HIDE)
	for s in [-1.,1.]:
		rail(284.,end-56.,high+9.71,1.33,3.41,.62,PAD,HIDE,18.34*s)
		pin(Vector3(16.33*s,222.,high+27.),s,3.3,LIP,.21)
		pin(Vector3(16.28*s,end-21.,high+24.),s,3.91,DARK,.63)
	rail(318.,341.,high+27.61,12.,23.,2.74,DULL)
	rail(312.,346.,high+39.,21.,7.84,1.77,SLATE)
	notch(239.,end-27.,high)

func closed_family():
	var run=length_
	var arch=cut=="arch"
	var ots=cut=="handle"
	var color=paint[0] if not ots else "393c40"
	var trim=paint[1] if not ots else DARK
	var end=run-134. if not arch else run-156.
	var front=end-21.
	var rear=251.
	rear_group()
	closed_stock(color,trim)
	trigger_group(1.,arch or ots,true)
	banded_shaft(323.,run,-39.,14.33,10.43,BLUE,5.31)
	if arch:
		end=maxf(end,521.)
		var y=end
		wrought([oval_row(220.,43.,-64.,-4.),oval_row(263.,55.,-68.,-2.),
			oval_row(y-22.,52.,-63.,-.41),oval_row(y,43.,-59.,-11.)],color,HIDE,.51)
		swept_handle(y-1.,color)
		for s in [-1.,1.]:
			var span=y-381.
			for i in 6:
				var p=361.+i*span/6.
				rail(p,p+8.,-37.,2.54,14.,.89,trim,HIDE,26.36*s)
			rail(272.,y-23.,-48.,2.47,4.,1.24,trim,HIDE,s*26.58)
			shaft(Vector3(26.97*s,y-33.,-71.),Vector3(30.46*s,265.,-64.),4.17,SLATE)
			shaft(Vector3(28.*s,271.,-64.),Vector3(30.*s,311.,-65.14),5.61,DARK)
			pin(Vector3(29.21*s,y-34.,-70.),s,6.31,BLUE,.43)
		rail(y-47.,y-24.,-60.,58.83,29.61,8.,DARK)
		receiver_tube(y-13.,y+31.,-39.,15.64,LIP)
		for j in 4:receiver_tube(y+17.+j*6.,y+21.+j*6.,-39.,17.,BLUE)
		selector(379.,-18.,26.,1.,-.1)
	elif ots:
		east_timber(414.,584.,paint[0],paint[1],GRAIN,3)
		wrought([stamped_cover(233.,21.,-72.,33.),stamped_cover(339.,22.,-74.,37.),
			stamped_cover(456.,19.,-67.,28.)],SLATE,METAL,.62)
		rail(233.,437.,-37.,47.,57.,7.82,BLUE)
		swept_handle(444.,BLUE)
		cheek([[228.,-38.],[253.,-41.],[305.,-32.],[392.,-22.],[385.,-17.],[236.,-27.]],
			2.7,LIP,METAL,-25.2,.67)
		receiver_tube(493.,628.,-59.,10.73,DARK)
		rail(607.,624.,-45.,28.,42.,7.,BLUE)
		rail(373.,410.,-47.,56.,79.,9.73,BLUE)
		stub_handle(527.,-5.,37.,79.31,paint[1])
	else:
		var bridge=key=="ns_aug"
		var hinge=472. if cut=="short" else 504.
		wrought([oval_row(241.,40.,-51.,-11.),oval_row(280.,51.,-71.,2.61),
			oval_row(365.,56.,-71.,5.),oval_row(402.,54.,-68.,4.),oval_row(441.,51.,-64.,-3.),
			oval_row(hinge,39.,-61.,-11.)],color,HIDE,.533)
		loop_bar([[286.,86.],[314.,91.],[332.,87.],[367.,54.],[393.,21.],[422.,-6.],[432.,-19.]],
			19.11,14.42,color,HIDE)
		for side in [-1.,1.]:
			rail(264.,460.,-52.31,3.2,9.34,1.84,trim,HIDE,24.77*side)
			rail(267.,423.,-52.,1.61,4.2,.84,DARK,METAL,26.61*side)
			cheek([[347.,-23.],[411.,-28.],[440.,-19.4],[411.,-14.],[373.,-12.]],
				4.36,trim,HIDE,25.31*side,1.51)
		selector(345.,-18.,26.,1.,-.511)
		receiver_tube(hinge-22.,hinge+64.,-39.,19.78,BLUE,16.71,16)
		receiver_tube(hinge+37.,hinge+53.,-39.,24.51,SLATE)
		rail(hinge-14.,hinge+48.,-18.,36.,38.,6.,BLUE)
		stub_handle(hinge+13.,-1.71,38.,84.,color)
		stud(hinge+9.,-12.,46.,4.87)
		for j in 3:
			var at=hinge+76.+j*7.91
			receiver_tube(at,at+3.84,-39.,15.37,SLATE)
		if bridge:
			cheek([[246.,-41.],[283.,-94.],[302.,-100.],[426.,-101.],[439.,-89.],[448.,-55.],
				[422.,-51.],[407.,-75.],[317.,-79.],[277.,-49.]],24.48,trim,HIDE,.0,3.23)
			glass(354.,-49.,.82)
		else:
			rail(242.,hinge,-67.,31.,17.,4.,BLUE)
			notched_rail(246.,hinge-4.,-76.)
			notch(rear,hinge-23.,-73.)
	close_piece("Main")
	visible_bolt(159.,-46.13,"cross",STEEL)
	seated()

func long_mark():
	var run=length_
	var rail_style=key=="ns_svd"
	var m14=key=="ns_m14"
	var tube=key in ["ns_val","ns_vss"]
	var shade=paint[0]
	var dark=paint[1]
	var end=786. if rail_style else 817. if m14 else 578.
	var start=465.
	rear_group()
	if m14:
		wrought([oval_row(260.,34.71,-36.,3.1),oval_row(276.,41.,-38.,12.),oval_row(337.,43.,-38.,19.),
			oval_row(448.,47.,-32.,17.),oval_row(487.,52.,-33.,13.),oval_row(546.,53.,-33.,8.6),
			oval_row(end-21.,43.01,-37.,-1.),oval_row(end,35.,-34.,-5.)],shade,GRAIN,.72)
		rail(246.,479.,-43.,42.,48.,11.,BLUE)
		receiver_tube(249.,456.,-51.,18.,LIP)
		receiver_tube(491.,run-119.,-11.4,9.36,BLUE)
		receiver_tube(run-146.,run-121.,-11.4,11.47,DARK)
		rail(run-163.,run-141.,-24.,24.,38.61,6.66,BLUE)
		wrought([stamped_cover(476.,18.4,-58.,30.),stamped_cover(501.,21.73,-60.,30.),
			stamped_cover(end-25.,19.34,-58.,30.),stamped_cover(end,14.,-58.,29.)],dark,GRAIN,.73)
		for y in [479.,end-6.]:
			rail(y-7.,y+7.,-32.,48.,63.,14.17,BLUE)
		loop_eye(Vector3(0.,end,1.),.94,-.12)
		rail(267.,322.,-66.,47.,19.,4.,BLUE)
		for s in [-1.,1.]:coin(Vector3(23.3*s,297.,-68.),X*s,12.21,SLATE,DULL,.34)
		rail(457.,end-11.,-28.,3.31,11.1,1.14,LIP,METAL,-24.)
		bolt_window(331.,437.,-48.,21.,18.)
		trigger_group(12.91)
		banded_shaft(443.,run,-39.,13.31,10.14,BLUE,5.62,"brake")
		for s in [-1.,1.]:
			for j in 7:
				var y=518.+j*35.
				rail(y-8.,y+13.,-43.,2.93,3.67,.67,DARK,METAL,s*lerpf(20.41,19.63,j/6.))
			for y in [329.,426.]:
				pin(Vector3(21.61*s,y,-21.),s,3.41,LIP,.27)
			type_line(key,Vector3(s*21.26,291.,-44.),s,47.74,4.61,BLUE)
			rail(355.,468.,-15.,2.41,4.89,.91,dark,GRAIN,s*22.77)
		rail(284.,313.,-74.,19.,11.,1.21,OX)
		ring_sight(295.,-83.,8.24,7.31,DARK)
		for s in [-1.,1.]:
			cheek([[273.,-61.],[278.,-91.],[299.,-92.],[318.,-68.]],4.46,SLATE,METAL,19.63*s,1.04)
			cheek([[run-127.,-48.],[run-124.,-86.],[run-112.,-91.],[run-109.,-44.]],3.,SLATE,METAL,10.1*s,.93)
		rail(run-131.,run-105.,-56.,25.,14.,1.34,DARK)
		rail(run-121.,run-117.,-69.,3.91,28.,.81,BLUE)
	else:
		eastern_body()
		var front=run-103.
		if tube:
			var tint=paint[0] if key=="ns_vss" else "383c3c"
			banded_shaft(472.,run,-39.,16.2,11.24,BLUE,6.47,"quiet")
			receiver_tube(522.,run-138.,-39.,21.91,DARK,-1.,20)
			receiver_tube(603.,643.,-39.,24.41,LIP,-1.,22)
			front=run-62.
			start=459.
			rail(start-17.,end+29.,-25.,52.,43.31,10.32,tint,material_index)
			wrought([oval_row(start-4.,42.,-59.,-1.),oval_row(start+13.,54.,-68.41,5.71),
				oval_row(end-8.,54.,-68.,-.34),oval_row(end+22.,47.,-65.,-8.)],tint,material_index,.47)
			for s in [-1.,1.]:
				for j in 4:
					rail(491.+j*19.,500.+j*19.,-32.,2.66,31.21,.87,dark,material_index,26.44*s)
			receiver_tube(front-9.,front+7.,-39.,24.57,OX)
			if key=="ns_val":
				notch(394.,front,-68.)
			else:
				rail(front-7.,front+6.,-68.,15.,24.,3.,BLUE)
				ring_sight(front,-89.,12.,7.,DARK)
				rail(front-2.,front+2.,-84.,2.41,13.,.57,LIP)
				glass(325.,-42.,1.01)
		else:
			banded_shaft(442.,run,-39.,14.64,9.84,BLUE,5.93,"brake")
			receiver_tube(423.,end+76.,-61.,9.84,SLATE)
			wrought([oval_row(start-2.,38.,-65.,-2.),oval_row(start+11.,53.,-73.,6.),
				oval_row(start+52.,55.,-72.,1.36),oval_row(end-12.,48.,-68.,-6.71),
				oval_row(end,41.,-65.,-8.51)],shade,GRAIN,.68)
			for s in [-1.,1.]:
				var tail=Vector3(23.6*s,end-7.,-34.)
				var fore=Vector3(27.1*s,start+24.,-38.)
				bar(fore,tail,2.73,dark,GRAIN)
				for j in 6:
					var p=fore.lerp(tail,.076+.157*j)
					cheek([[p.y-11.,-47.],[p.y-10.,-55.],[p.y+8.,-56.],[p.y+11.,-49.],[p.y+6.,-45.],
						[p.y-6.,-44.]],5.21,BROWN,GRAIN,p.x*.934,1.11)
					rail(p.y-8.3,p.y+7.64,-50.,4.49,7.14,1.27,VOID,METAL,p.x*.978)
			for y in [start+1.,end-7.]:
				rail(y-5.,y+7.,-35.,47.,73.,13.,BLUE)
			rail(end+41.,end+66.,-49.,27.,37.,4.,OX)
			receiver_tube(end+29.,end+66.,-39.,14.1,LIP)
			rail(front-11.,front+7.,-60.,15.,47.,3.15,BLUE)
			receiver_tube(front-11.,front+16.,-39.,16.71,BLUE)
			ring_sight(front,-91.,12.47,8.,DARK)
			rail(front-2.,front+2.,-84.,2.61,13.7,.67,STEEL)
			cheek([[258.,-22.],[256.,-71.34],[268.,-89.1],[374.,-86.],[386.,-47.],
				[358.,-45.],[348.,-65.],[288.,-65.],[282.,-22.]],10.81,SLATE,METAL,23.,2.34)
			rail(262.,378.,-78.,40.,16.61,2.71,BLUE)
			glass(321.,-44.,1.14)
	close_piece("Main")
	visible_bolt(349.,-46.,"stem",LIP)
	seated()
