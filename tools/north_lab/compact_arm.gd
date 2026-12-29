extends "res://western_arm.gd"
# Compact receivers use a shorter grip reach. A shared magwell cannot
# match centre-fed, helical and forward-loading silhouettes.
func stub_handle(y,z,thick,drop,finish):
	var h=thick*.5
	palm([[z-19.,y-h*1.04,y+h*1.33,32.],[z+1.,y-h,y+h,36.4],
		[z+14.11,y-h-3.,y+h-4.67,32.3],[drop-12.,y-h-14.,y+h-13.,32.83],
		[drop-4.,y-h-17.,y+h-11.,35.2],[drop,y-h-14.,y+h-13.,32.11]],finish,HIDE,.47)
	for j in 5:
		var t=(j+.71)/5.
		var u=lerpf(y-2.,y-14.,t)
		rail(u-h*.711,u+h*.71,lerpf(z+8.,drop-12.,t),34.11,2.87,1.38,BLUE,HIDE)

func small_action():
	var run=length_
	var short=key in ["ns_scorpion","ns_rak","ns_uzi"]
	var scorpion=key=="ns_scorpion"
	var hush=key=="ns_mp5sd"
	var ump=key=="ns_ump"
	var cylinder=key=="ns_bizon"
	var east=key=="ns_vikhr" or cylinder
	var style="quiet" if hush else "plain" if key in ["ns_scorpion","ns_rak"] else "light"
	var rear=254.
	var to=run-74.
	var front=run-67.
	var w=18.61 if short else 22.
	var c="353b3e" if scorpion else "40454a" if short else "353b3c" if not ump else "2c3033"
	rear_group()
	if east:
		wrought([stamped_cover(222.,19.,-56.,32.),stamped_cover(237.,22.,-69.,35.),
			stamped_cover(281.,21.34,-72.51,37.),stamped_cover(415.,20.5,-68.,32.),
			stamped_cover(463.,18.87,-64.,31.)],c,METAL,.66)
		rail(229.,472.,-25.,41.11,49.,3.1,BLUE)
		rail(229.,474.,-37.,44.,6.53,1.21,DARK)
		rear=386.
		if cylinder:
			to=584.
			front=606.
			rail(392.,462.,-4.,46.16,14.,2.71,OX)
			wrought([oval_row(439.,42.,-61.,-13.),oval_row(466.,46.,-67.,-13.),
				oval_row(561.,48.,-64.,-12.),oval_row(to,43.,-59.,-14.)],SLATE,METAL,.34)
			for s in [-1.,1.]:
				for i in 5:
					var y=465.+22.*i
					rail(y,y+14.,-38.,2.47,9.27,.86,VOID,METAL,s*23.04)
			rail(650.,668.,-21.,25.,24.,5.61,OX)
		else:
			to=548.
			front=562.
			lower_well(426.,41.,12.,OX,39.)
			wrought([oval_row(443.,42.,-63.,-1.),oval_row(465.,54.,-69.,9.),
				oval_row(531.,52.,-61.,4.),oval_row(to,46.,-52.,3.)],paint[0],HIDE,.58)
			for s in [-1.,1.]:
				rail(482.,509.,-12.,2.61,13.,1.14,paint[1],HIDE,s*24.89)
				for i in 4:rail(462.+i*19.,470.+i*19.,-41.,3.11,14.43,1.21,OX,HIDE,s*25.27)
			stud(531.,-27.,51.,4.11)
			receiver_tube(to-13.,to+19.,-39.,18.64,DARK)
		rail(412.,450.,-65.,28.31,18.,5.,SLATE)
		cheek([[252.,-33.],[271.,-35.],[312.,-31.],[395.,-22.],[406.,-16.],[393.,-15.],[276.,-20.],[254.,-24.]],
			3.,BLUE,METAL,-22.46,1.)
		pin(Vector3(-23.1,270.,-28.),-1.,5.17,SLATE,.21)
		trigger_group(-2.)
	elif short:
		if scorpion:
			rear=285.
			front=run-55.
			to=443.
			rail(236.,431.,-24.,37.,47.,3.41,BLUE)
			receiver_tube(231.,447.,-51.,18.3,SLATE)
			receiver_tube(439.,455.,-49.,19.31,OX)
			rail(257.,420.,-33.,40.,7.,1.,DARK)
			lower_well(380.,39.,24.67,BLUE,24.)
			rail(410.,436.,-22.,42.11,37.,4.,paint[0],GRAIN)
			for s in [-1.,1.]:
				rail(257.,344.,-51.,4.,8.3,1.31,VOID,METAL,s*17.3)
				shaft(Vector3(15.*s,306.,-53.83),Vector3(22.7*s,306.,-53.83),6.31,BLUE)
				coin(Vector3(23.*s,306.,-53.83),X*s,7.74,LIP,DARK)
			cheek([[306.,-3.],[317.,11.],[319.,27.],[339.,29.],[359.,22.],[368.,-.7],[374.,-.7],
				[365.,24.],[345.,35.],[326.,36.],[312.,30.],[299.,-4.]],12.,DARK,METAL,.0,1.42)
			trigger_group(1.,false)
		else:
			rear=261.
			to=run-62.
			front=run-91.
			var rak=key=="ns_rak"
			rail(223.,413.,-25.,38.,53.9,4.6,BLUE)
			rail(229.,to,-48.,41.41,45.,5.36,c)
			rail(240.,to-19.,-71.,29.,6.,1.,DARK)
			rail(271.,432.,-75.,17.,2.23,1.,VOID)
			rail(272.,421.,-39.,45.,4.67,1.17,OX)
			rail(352.,385.,-79.,17.,12.,3.,SLATE)
			rail(357.,378.,-86.,37.,5.63,1.64,LIP)
			for i in 5:rail(357.+4.*i,358.+4.*i,-88.7,37.,1.11,.41,STEEL)
			for s in [-1.,1.]:
				for j in 3:
					rail(249.+64.*j,299.+64.*j,-55.,3.07,8.43,1.19,DARK,METAL,s*19.61)
				coin(Vector3(s*20.78,278.,-18.81),X*s,3.41,STEEL,DARK)
			if rak:
				cheek([[406.,-27.],[to,-28.],[to+22.,-4.],[to+11.,15.],[427.,4.],[404.,-8.]],
					41.81,PAD,HIDE,.0,3.93)
				stub_handle(to-11.,-3.,34.,63.,PAD)
				stud(to-2.,-.9,46.,4.21)
			else:
				rail(389.,to,-23.,47.,46.,9.83,PAD,HIDE)
				for j in 7:
					var y=397.+15.*j
					rail(y,y+4.81,-21.,49.,45.,7.91,BLUE,HIDE)
			trigger_group(-4.)
		receiver_tube(to-7.,to+9.,-39.,18.,SLATE)
		for j in 3:receiver_tube(to+2.+j*4.,to+4.+j*4.,-39.,18.46,OX)
		bolt_window(327.,387.,-45.,18.5,14.)
		selector(289.,-13.,19.,1.,-.61)
	else:
		rear=244.
		to=run*.664 if hush else run-87.
		front=to+11.
		var dye=paint[0] if ump else "303331"
		cheek([[225.,-35.],[429.,-42.],[477.,-29.],[463.,-.1],[386.,6.],[367.,.0],[279.,5.],[248.,1.]],
			42.,dye,HIDE,.0,4.)
		lower_well(425.,38.,56. if not ump else 35.,dye,24.)
		rail(384.,406.,-2.,21.,34.,3.,DARK)
		rail(394.,401.,14.,15.,17.,1.,SLATE)
		trigger_group(1.)
		selector(305.,-14.,21.,1.,.79)
		selector(302.,-14.,21.,-1.,-.44,SLATE)
		if ump:
			rail(223.,to,-45.,47.,52.,11.,c,HIDE)
			rail(464.,to,-24.,49.,48.,7.1,c,HIDE)
			notched_rail(231.,449.,-75.51)
			notched_rail(475.,to,-1.61)
			for s in [-1.,1.]:
				for i in 4:
					var p=479.+31.*i
					rail(p,p+16.,-32.,3.21,14.81,1.81,VOID,METAL,s*23.41)
				rail(312.,to-22.,-56.,2.,4.43,1.41,DULL,METAL,s*23.)
				rail(471.,to-13.,-14.71,4.31,5.84,1.91,SLATE,METAL,s*24.)
			stud(to-11.,-44.,51.,3.1)
		else:
			receiver_tube(226.,to,-47.,20.71,c,-1.,21)
			receiver_tube(236.,to+5.,-67.61,9.41,SLATE,-1.,16)
			rail(222.,440.,-55.,37.,31.,11.,c)
			rail(235.,424.,-34.,43.,8.,1.,BLUE)
			rail(285.,412.,-65.,21.,12.,3.31,DARK)
			rail(243.,270.,-72.,33.,11.41,3.31,LIP)
			rail(433.,to+21.,-67.,19.,16.41,6.,DARK)
			if hush:
				receiver_tube(433.,to+27.,-33.,30.,PAD,-1.,22)
				for i in 8:receiver_tube(439.+i*11.,442.+i*11.,-33.,32.,BLUE,-1.,19)
			else:
				stub_handle(to-24.,-4.,41.,71.,PAD)
				rail(453.,to,-28.,45.,61.,11.,PAD,HIDE)
				rail(to-2.,to+17.,-17.,41.,54.,7.,DARK,HIDE)
			rail(to-17.,to+11.,-53.,26.,26.,6.,BLUE)
			receiver_tube(to-9.,to+18.,-67.,12.6,OX)
			coin(Vector3(-27.,to-8.,-41.),-X,4.11,BLUE,DARK)
			stud(to-8.,-41.,54.,3.86,SLATE)
			shaft(Vector3(8.,to-23.,-67.),Vector3(31.,to-26.,-71.),5.41,LIP)
			rail(to-42.,to-22.,-71.,11.,12.,4.,DARK,HIDE,31.)
		bolt_window(328.,409.,-48.,21.19,15.)
		stud(267.,-25.,46.,3.94)
	for s in [-1.,1.]:
		var x=20.71 if east else 19.19 if short else 21.11
		if not scorpion:
			type_line(key,Vector3(x*s,347.,-15.),s,50.,4.73,c)
		else:type_line(key,Vector3(18.71*s,285.,-26.71),s,43.41,4.36,c)
		for y in [251.,319.,361.]:
			pin(Vector3((w-.3)*s,y,-7.19),s,2.13,SLATE,.33,false)
	banded_shaft(364.,run,-39.,13.41,9.69,BLUE,5.39,style)
	if key in ["ns_mp5","ns_mp5sd"]:
		var middle=Vector3(0.,rear,-66.)
		turned(middle,-Z,[[6.,14.],[8.,17.,DARK],[15.,17.,BLUE],[15.,12.,SLATE],[21.,13.,BLUE],
			[27.,15.,DARK],[31.,15.,SLATE],[31.,.0,DULL]],18)
		for i in 12:
			var rot=Basis(Z,i*TAU/12.)
			block(middle+rot*Vector3(14.,0.,-27.),Vector3(3.17,2.61,7.1),OX,METAL,rot)
		ring_sight(rear,-104.,9.1,6.8,DARK)
		rail(front-11.,front+9.,-79.,14.,28.,4.,BLUE)
		ring_sight(front,-105.,14.31,8.,OX)
		rail(front-2.,front+2.,-98.,3.14,14.,.84,BLUE)
	else:notch(rear,front,-68.)
	close_piece("Main")
	visible_bolt(322.,-46.67,"cross",BLUE)
	seated()
