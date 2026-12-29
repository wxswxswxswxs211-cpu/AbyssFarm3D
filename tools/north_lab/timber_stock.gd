extends "res://supply_rack.gd"
# A common shoulder line, kept independent from the receiver, magwell
# and moving parts. Local Z decreases towards the sights.
const BLUE="393e43"
const DARK="262b2e"
const LIP="4d5459"
const PAD="2c2c2b"
const BROWN="4b3226"

func cushion(y,top,bottom,width,depth=16.,solid=false):
	var color=BLUE if solid else PAD
	var cell=METAL if solid else HIDE
	var q=y+depth*.5
	var lower=bottom-3.
	var h=width*.5
	cheek([[y+2.,top+5.],[y+8.,top],[y+depth,top+1.],[y+depth+3.,top+4.],
		[y+depth+9.,bottom-8.],[y+depth+7.,bottom-1.],[y+12.,bottom],[y+8.,lower],
		[y+5.,bottom-10.],[y+2.,top+24.]],width,color,cell,.0,4.47)
	cheek([[y+depth-1.,top+1.],[y+depth+3.,top+2.],[y+depth+10.,lower],
		[y+depth+5.,lower+.47]],width+1.32,LIP if solid else DARK,METAL,.0,1.31)
	for t in [.179,.801]:
		var p=Vector3(.0,y+2.14+t*4.06,lerpf(top,bottom,t))
		coin(p,-Y,3.67,"565859",GRIP,.27 if t<.5 else -.58)
	if solid:
		for side in [-1.,1.]:pin(Vector3(side*h,q+4.,bottom-18.),side,1.56,OX,.0,false)
	else:
		for i in 14:
			var t=(i+1.)/15.
			var at=Vector3(0.,y+1.66+5.*t,lerpf(top+4.,lower-4.,t))
			block(at,Vector3(width-12.,2.73,2.31),"3b3b3b",WEB,Basis(X,-.035))

func loop_eye(center,scale_,spin=.0):
	var old=stamp
	stamp=stamp*Transform3D(Basis(X,spin).scaled(Vector3.ONE*scale_),center)
	shaft(-Z*10.,Z*4.,4.61,DARK,METAL,10)
	loop_bar([[-4.,1.],[4.,1.],[9.,6.],[13.,12.],[11.,16.],[-11.,16.],[-13.,12.],[-9.,6.],[-4.,1.]],
		3.2,3.,LIP)
	stamp=old

func oval_row(y,w,top,toe,slant=.0):
	var r=.5*w
	var h=toe-top
	return [y,[[.0,top],[r*.58,top+h*.012],[r*.86,top+h*.051],[r*.99,top+h*.127],
		[r,top+h*clampf(.35+slant,.23,.58)],[r*.961,top+h*.685],[r*.83,top+h*.869],
		[r*.61,top+h*.957],[r*.33,top+h*.99],[.0,toe]]]

func grain_stock(sports=false):
	var a=paint[0]
	var b=paint[1]
	var thin=key in ["ns_akm","ns_akdrum","ns_ak74"]
	var club=key in ["ns_rpk","ns_m249"]
	var narrow=key in ["ns_trumpet","ns_sporter","ns_sporter_s"]
	var level=-52. if key in ["ns_m16","ns_fal","ns_m249"] else -47. if not sports else -45. if Book.level(key)>0 else -36.
	var toe=62. if thin else 77. if not narrow else 73.
	var dark=material_index!=GRAIN
	var pad=11. if thin else 15.
	cushion(0.,level,toe,42. if thin else 45.,pad,thin)
	if sports:
		var crown=level-(5. if Book.level(key)>0 else 2.)
		var tip=-21. if family in ["bolt","field","single"] else -24.
		wrought([oval_row(14.,41.,level+.69,toe-6.7),oval_row(28.,44.,level+.53,toe-3.81),
			oval_row(61.,46.,crown+.53,toe-12.4),oval_row(109.,47.,crown,toe-31.24),
			oval_row(145.,44.7,crown+2.7,14.2),oval_row(168.,40.67,crown+4.41,10.5),
			oval_row(182.,36.69,-23.61,11.41),oval_row(197.,34.13,-18.86,16.73),
			oval_row(222.,33.86,-16.48,25.9),oval_row(239.,35.11,-18.,35.41),
			oval_row(265.,38.,tip,34.61),oval_row(297.,39.51,tip-4.,20.1),
			oval_row(326.,41.,-24.,16.5),oval_row(422. if family in ["bolt","field","lever"] else 347.,38.,-15.,11.21)],a,material_index,.74)
		if not narrow and Book.level(key)>0:
			wrought([oval_row(34.61,28.,crown+.87,19.2),oval_row(56.4,48.76,crown-4.76,23.11),
				oval_row(115.,50.81,crown-6.,7.12),oval_row(146.,45.73,crown-2.73,-6.63),
				oval_row(161.,32.12,crown+5.31,-13.38)],a,material_index,.73)
		if key not in ["ns_mosin","ns_sks"]:
			angle_grain=true
			palm([[.0,206.,318.,33.],[23.,226.,306.,37.],[36.,239.,295.,41.21],[51.,246.,295.41,39.41],
				[57.,240.,292.12,36.84],[61.,241.,286.,32.52]],a,material_index,.58)
			if not narrow:
				palm([[56.17,240.31,293.2,37.11],[59.68,239.,293.3,37.58],[62.8,241.2,289.5,34.]],PAD,HIDE,.68)
				for s in [-1.,1.]:
					cheek([[233.,5.],[244.,-2.34],[298.,8.],[282.,25.],[279.,47.7],[257.,43.2],[249.,22.]],
						2.54,b,WEB,s*18.09,.86)
			angle_grain=false
		else:
			# Military straight wrist and the metal slot at the heel.
			for s in [-1.,1.]:
				rail(40.,76.,4.,1.8,9.3,2.9,LIP,METAL,s*22.74)
				rail(43.,73.,4.,1.6,5.54,2.,DARK,METAL,s*23.41)
	else:
		var neck=42. if thin else 55.
		var max_=106. if club else 151.
		var rise=-38. if thin else -55.
		wrought([oval_row(pad-1.,40.,level+2.,toe-9.),oval_row(pad+14.,43.,level+1.,toe-4.14),
			oval_row(64.,46.,level-.96,toe-20.31 if not club else toe-4.16),
			oval_row(max_,44.,rise+2.,22. if not club else toe-18.),
			oval_row(178.,41.,rise+2.,6.3 if not club else 34.),
			oval_row(205.,neck-6.,rise+1.,-3.41),oval_row(241.,neck,rise-1.,-4.61),
			oval_row(256.,38.,rise+4.,-6.21)],a,material_index,.67)
		rail(219.,237.,(rise-4.)*.5,neck+2.,-rise+3.,8.73,DARK)
		if thin or club:
			for s in [-1.,1.]:
				cheek([[47.,-14.],[79.,-19.],[174.,-19.],[192.,-15.],[193.,-12.],[146.,-10.],[49.,-8.]],
					2.1,b,material_index,21.11*s,.91)
			rail(174.,236.,rise,11.,5.81,2.31,BLUE)
			coin(Vector3(0,188.,rise-2.67),-Z,3.64,LIP,DARK)
		elif dark:
			for s in [-1.,1.]:
				cheek([[43.,-27.],[57.,-31.],[158.,-34.],[173.,-29.],[167.,-22.],[102.,-16.],[48.,-13.]],
					1.71,b,HIDE,s*21.7,.46)
	if key not in ["ns_sks","ns_mosin"]:
		loop_eye(Vector3(0.,58.,toe-(9. if sports else 16. if not club else 5.)),.857,-.182)

func sawn_stock():
	var tint=paint[0]
	var wrap=paint[1]
	wrought([oval_row(46.,31.,50.,76.),oval_row(51.,42.,38.,83.),oval_row(78.,44.,23.,77.),
		oval_row(136.,41.4,4.7,55.6),oval_row(183.,38.,-17.,32.69),oval_row(217.,37.1,-27.,23.83),
		oval_row(265.,41.,-31.,20.61),oval_row(316.,39.,-17.,16.)],tint,material_index,.69)
	for s in [-1.,1.]:
		pin(Vector3(s*21.97,79.,46.2),s,4.24,LIP,.34)
		cheek([[101.,30.],[183.,-1.],[215.,-9.],[221.,1.4],[161.,20.],[112.,47.]],1.89,wrap,WEB,19.42*s,.61)
	loop_eye(Vector3(.0,74.,76.),.746,-.36)

func slab_handle(tint,kind=WEB,swell=.0):
	angle_grain=true
	var back=key in ["ns_uzi","ns_rak"]
	var foot=10. if back else .0
	var bias=4.71 if family=="bull" else .0
	palm([[-13.,264.,335.,38.42],[.0,264.,332.,39.37],[9.,273.,326.,35.14],
		[18.,278.,324.,34.28],[29.,273.,322.,35.41+swell],[53.,265.,318.,36.78+swell],
		[74.,257.+foot,313.+foot,35.8+swell],[87.,252.+foot,309.+foot,34.73],
		[94.,250.+foot,310.+foot,36.34],[98.+bias,252.+foot,308.+foot,34.78]],tint,HIDE,.558)
	palm([[93.+bias,249.+foot,311.+foot,36.86],[97.+bias,249.+foot,312.+foot,37.03],[100.+bias,251.+foot,310.+foot,34.9]],DARK,HIDE,.52)
	for s in [-1.,1.]:
		var x=(17.491+swell*.46)*s
		cheek([[288.,14.],[311.,16.13],[307.+foot*.5,53.],[298.+foot,84.],[266.+foot,83.12],[277.,41.]],
			2.13,tint,kind,x,.79)
		pin(Vector3(x+.86*s,293.,44.),s,2.83,BLUE,.26)
		if kind==HIDE:
			for j in 8:
				var t=j*6.53
				rail(286.-t*.314,310.-t*.191,32.+t,1.84,1.67,.32,DARK,HIDE,x+1.05*s)
	angle_grain=false

func skeleton_frame():
	var telescoped=key in ["ns_mp5","ns_mp5sd","ns_rak"]
	var heavy=key in ["ns_ump","ns_aks","ns_aks74","ns_falfold","ns_val"]
	var folded=key in ["ns_scorpion","ns_uzi"]
	var top=-51. if not folded else -37.
	var bottom=54. if telescoped else 72. if heavy else 62.
	var mount=234. if not folded else 259.
	var tone=paint[0] if key=="ns_ump" else BLUE
	var darker=paint[1] if key=="ns_ump" else DARK
	var caoutchouc=key=="ns_ump"
	if not folded:
		cheek([[1.,top+1.],[10.,top-4.],[18.,top],[30.,-21.],[22.,8.],[27.,bottom-11.],[21.,bottom-1.],
			[8.,bottom],[4.,bottom-5.],[3.41,bottom-26.],[4.,-13.]],38. if telescoped else 31.,darker,HIDE,.0,3.71)
		for j in 10:
			var p=Vector3(2.,6.2,lerpf(top+7.,bottom-7.,float(j)/9.))
			rail(1.,11.,p.z,32. if telescoped else 25.,1.94,.61,tone,HIDE)
	else:
		# Two narrow struts and an open heel instead of the full rifle pad.
		for s in [-1.,1.]:
			var x=s*11.
			shaft(Vector3(x,6.,top),Vector3(x,15.,bottom),4.19,tone)
			for z in [top,bottom]:
				shaft(Vector3(x,6. if z==top else 15.,z),Vector3(0.,6. if z==top else 15.,z),4.13,tone)
		rail(1.,18.,-11.,29.,34.,5.81,OX)
	if telescoped:
		for s in [-1.,1.]:
			cheek([[6.,top+11.],[26.,top+6.],[60.,-21.],[26.,-3.],[16.,44.],[10.,45.]],14.,PAD,HIDE,s*18.31,2.33)
			rail(17.,317.,-25.,6.68,12.71,1.86,SLATE,METAL,s*24.)
			rail(24.,297.,-25.,2.,5.14,.91,BLUE,METAL,s*26.91)
			for y in [20.,231.,288.]:pin(Vector3(s*27.71,y,-25.),s,3.42,LIP,-.43)
	elif heavy:
		if caoutchouc:
			cheek([[12.,-49.],[245.,-54.],[247.,-23.],[200.,-29.],[53.,-24.],[36.,-7.],[29.,43.]],
				25.,tone,HIDE,0.,4.76)
			loop_bar([[14.,52.],[76.,41.],[171.,11.],[229.,-35.]],21.,16.,tone,HIDE)
			loop_bar([[63.,42.],[76.,29.],[93.,-27.]],18.,12.,tone,HIDE)
		else:
			cheek([[8.,-48.],[210.,-43.],[236.,-45.],[236.,-26.],[21.,-28.]],
				21.,tone,METAL,.0,3.81)
			cheek([[12.,47.],[67.,35.],[190.,-4.],[217.,-29.],[234.,-25.],
				[204.,3.],[57.,55.],[17.,64.]],17.13,BLUE,METAL,0.,3.18)
			if cut=="fold" or key=="ns_falfold":
				cheek([[42.,55.],[54.,44.],[74.,-36.],[87.,-36.],[63.,42.],[56.,50.]],
					16.41,SLATE,METAL,.0,2.85)
			if key in ["ns_falfold","ns_val"]:
				rail(33.,176.,-42.,28.,22.,9.41,PAD,HIDE)
			else:
				for s in [-1.,1.]:rail(31.,194.,-37.9,2.11,5.1,.81,OX,METAL,s*10.01)
	else:
		for s in [-1.,1.]:
			var base=Vector3(s*10.,11.,-27.)
			var reach=Vector3(s*13.1,mount,-31.)
			var knee=base.lerp(reach,.47)+Z*(18. if folded else -6.)
			if key=="ns_uzi":knee+=Z*11.
			shaft(base,knee,4.64,tone)
			shaft(knee,reach,4.47,tone)
			if folded:
				coin(knee+X*s*2.64,X*s,7.31,darker,SLATE)
			else:
				shaft(Vector3(8.47*s,17.,52.),reach+Z*12.,3.57,tone)
		if not folded:rail(27.,148.,-34.,24.,18.,6.,PAD,HIDE)
	rail(mount-19.,mount+29.,-31.,45.,60.,8.,darker)
	for s in [-1.,1.]:
		shaft(Vector3(18.*s,mount,-58.),Vector3(18.*s,mount,-3.1),7.28,SLATE)
		coin(Vector3(s*23.86,mount,-32.),X*s,4.64,BLUE,LIP)

func thumb_stock():
	var tone=paint[0]
	var cell=material_index
	var heavy=key=="ns_pkm"
	var straight=key=="ns_svd" or key=="ns_sv98"
	cushion(.0,-47.,73.,40.,13.)
	wrought([oval_row(12.,37.,-45.,66.),oval_row(29.,40.,-43.,62.),oval_row(54.,42.,-43.,53.),
		oval_row(71.,40.,-41.,4.),oval_row(86.,38.,-40.,-11.),oval_row(176.,35.,-43.,-14.),
		oval_row(229.,40.,-43.,-5.),oval_row(262.,44.,-42.,3.)],tone,cell,.67)
	loop_bar([[29.,50.],[59.,58.],[111.,62.],[218.,73.],[253.,83.],[274.,89.]],27.,23.,tone,cell)
	cheek([[69.,57.],[86.,43.],[116.,-19.],[146.,-26.],[134.,-11.],[110.,58.],[117.,67.],[79.,69.]],
		23.,tone,cell,.0,3.89)
	if not heavy:
		for s in [-1.,1.]:
			rail(52.,61.,-47.,39.,29.,8.,LIP,METAL,4.41*s)
			rail(132.,141.,-47.,39.,29.,8.,LIP,METAL,4.41*s)
		wrought([oval_row(39.,48.,-65.,-35.),oval_row(49.,53.,-71.,-32.),oval_row(131.,54.,-69.,-33.),
			oval_row(159.,39.,-59.,-37.)],PAD,HIDE,.67)
	if straight:
		for s in [-1.,1.]:
			for y in [55.,136.]:pin(Vector3(s*24.17,y,-43.67),s,3.12,SLATE,-.29)
	rail(212.,236.,-28.,46.,51.,8.,DARK)
	if heavy:loop_eye(Vector3(0,41.,54.),.86)

func sliding_pad():
	var c=paint[0]
	var d=paint[1]
	var edge=key=="ns_scarh"
	var tint=c if edge else "393c3c"
	var size=204. if edge else 171.
	cushion(.0,-59.,76.,44.,22.)
	turned(Vector3(0.,0.,-34.),Y,[[36.,16.],[206.,16.81,LIP],[208.,17.33,DARK],
		[211.,18.33,SLATE],[225.,18.33,BLUE],[228.,17.1,OX],[255.,16.83,OX]],18)
	cheek([[16.,-53.],[44.,-57.],[size-23.,-49.],[size,-31.],[size-8.,-9.],[128.,-.11],[83.,35.],
		[33.,65.],[22.,46.]],39.1,tint,HIDE,0.,4.27)
	cheek([[24.,-30.],[53.,-29.],[77.,9.],[132.,-21.],[146.,-6.],[88.,39.],[53.,63.],[27.,71.]],
		26.,d,HIDE,0.,3.31)
	wrought([oval_row(23.,49.,-55.,-11.),oval_row(44.,59.,-64.,-9.),
		oval_row(size-20.,56.,-62.,-14.),oval_row(size,48.,-55.,-14.)],tint,HIDE,.47)
	for s in [-1.,1.]:
		cheek([[47.,-30.],[size-45.,-31.],[size-53.,-20.],[65.,-17.],[48.,-20.]],
			2.23,d,WEB,28.12*s,.77)
		coin(Vector3(19.91*s,67.,22.),X*s,5.36,SLATE,GRIP)
		rail(37.,58.,4.31,1.87,13.,1.59,OX,METAL,s*18.88)
	if edge:
		rail(97.,212.,-50.,61.,42.,12.,tint,HIDE)
		rail(189.,244.,-28.,54.,74.,8.,d,HIDE)
		for s in [-1.,1.]:
			pin(Vector3(s*27.6,214.,-26.),s,7.2,DARK,.45)
			rail(68.,159.,-49.,1.3,5.,.77,d,HIDE,30.16*s)
	else:
		cheek([[108.,-1.4],[116.,-5.],[161.,-12.],[169.,-8.],[162.,-3.],[143.,2.],[140.,8.],[109.,9.6]],
			34.,GRIP,HIDE,.0,2.02)
		for j in 5:rail(110.+j*6.,112.+j*6.,9.2,28.,1.78,.52,LIP,HIDE)
		rail(220.,242.,-34.,41.,41.,12.,BLUE)
		for j in 3:receiver_tube(214.+j*2.73,215.7+j*2.73,-34.,19.,SLATE)
	loop_eye(Vector3(.0,42.,55.),.807,.71)

func rear_group():
	var classic=family in ["field","single","twin","bolt","gas","pump","lever"] or key=="ns_m14"
	var separate=not classic or key in ["ns_pump_s","ns_sv98"]
	if family=="bull":
		# One-piece body continues ahead of the hand in the bullpup family.
		pass
	elif key in ["ns_svd","ns_pkm","ns_vss","ns_sv98"]:
		thumb_stock()
	elif cut in ["wire","fold","centre","rack"] or key in ["ns_ump","ns_val","ns_mp5","ns_mp5sd"]:
		skeleton_frame()
	elif key in ["ns_m4glass","ns_scarh"]:
		sliding_pad()
	elif cut=="short" and classic:
		sawn_stock()
	else:
		grain_stock(classic)
	if separate:
		var bakelite=key in ["ns_akm","ns_ak74","ns_rpk","ns_akdrum","ns_aks74"]
		var col=paint[1] if family=="bull" or key in ["ns_sv98","ns_scarh"] else "633829" if bakelite else "313434"
		if key in ["ns_scorpion","ns_svd","ns_vss"]:col=paint[0]
		var kind=HIDE if key in ["ns_scarh","ns_m4glass","ns_m249"] else GRAIN if key in ["ns_scorpion","ns_svd","ns_vss"] else WEB
		slab_handle(col,kind,1.2 if family=="smg" else .0)

func trigger_group(z,single=true,long_=false):
	var waist=337. if long_ else 330.
	if single:
		var col=DARK if material_index==HIDE else BLUE
		loop_bar([[300.,z-4.],[306.,z+4.],[312.,33.1],[322.,39.91],[344.,41.27],[362.,38.6],[370.,34.],
			[375.,25.],[378.,z+4.],[386.,z-4.]],13.42,4.38,col)
		for s in [-1.,1.]:pin(Vector3(s*7.,375.,z+.7),s,1.86,LIP,.29)
	cheek([[waist-4.,z-3.],[waist+4.,z-4.],[waist+2.,z+6.],[waist+5.,z+11.],
		[waist+13.,26.57],[waist+19.,29.],[waist+14.,30.82],[waist+7.,29.67],[waist-1.9,24.1],
		[waist-5.41,16.41]],9.04,SLATE,METAL,.0,1.36)
