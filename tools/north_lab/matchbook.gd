extends "res://tool_surface.gd"
# Brass wick lighter and moulded gas lighter. The flint, the knurl and
# the punched windscreen all surround the same live Wick anchor.
func prepare_batch(z,fallback,bake=true):
	mount(z,fallback)
	for key in ["lighter","flip","opener"]:
		if key=="opener":
			start(150.,Vector3(61.,.0,.0))
			opener()
		else:
			var cap=key=="flip"
			start(94. if cap else 82.,Vector3(-17. if cap else .0,44.,.0))
			if cap:wick_case()
			else:gas_case()
			striker(cap)
		finish(z,key,bake)

func wick_case():
	const GREEN="3f574f"
	const REED="5d7664"
	var p=Y*24.42
	round_box(p,Vector3(43.,48.84,17.19),4.14,GREEN,PAINT,1.63,5,"9b8051")
	round_box(Y*47.96,Vector3(42.83,1.49,16.77),.45,"b4a080",GOLD,.31,2)
	round_box(Y*49.24,Vector3(38.24,1.62,14.71),.54,"716b55",METAL,.45,2)
	round_box(Y*50.22,Vector3(35.4,.97,13.66),.29,SILVER,METAL,.26,2)
	for sign_ in [-1.,1.]:
		var f=Z*sign_
		var side=f*8.717
		for s in [-1.,1.]:
			plane(side+X*s*17.81+Y*24.43,X*sign_*.31,-Y*38.01,"ad9462",GOLD)
			plane(side+X*s*16.91+Y*24.43,X*sign_*.21,-Y*37.75,REED,OXIDE)
			plane(side+Y*(24.44+s*19.),X*sign_*35.8,-Y*.32,"b89c66",GOLD)
			plane(side+Y*(24.44+s*17.85),X*sign_*33.9,-Y*.29,REED,OXIDE)
		if sign_>0:
			punch(side+Y*26.72,X*34.,-Y*22.,1,"d9be81")
			punch(side+Y*11.3,X*20.,-Y*3.86,2,"cbb380")
			for s in [-1.,1.]:
				plane(side+Y*15.47+X*s*7.89,X*14.8,-Y*.32,"ad9453",GOLD)
			plane(side+Y*15.47,X*.75,-Y*.75,"c7a268",GOLD)
		else:
			punch(side+Y*30.11,-X*34.39,-Y*12.11,21,CHALK)
			punch(side+Y*20.35,-X*27.3,-Y*5.1,14,"cbaf73")
			punch(side+Y*12.6,-X*19.6,-Y*4.66,7,"93a085")
	# Barrel of the piano hinge. Five alternating knuckles.
	var pivot=Vector3(-21.5,49.,.0)
	shaft(pivot-Z*8.32,pivot+Z*8.32,1.29,OX,METAL,10)
	for j in 5:
		var b=pivot+Z*(3.24*j-8.12)
		shaft(b,b+Z*3.04,2.14,BRASS if j%2 else "887653",GOLD,10)
	for s in [-1.,1.]:
		screw(pivot+s*Z*8.17,Z*s,1.19,BRASS,.71,false)
	stamp=Transform3D(Basis(Z,1.95),pivot)
	# Open hollow cap, rolled lip and soot-darkened inner walls.
	for s in [-1.,1.]:
		round_box(Vector3(21.,12.,s*7.71),Vector3(42.,24.,1.56),2.41,GREEN,PAINT,.62,4)
		var f=Z*s*8.594
		for i in [3.24,4.65]:
			plane(f+X*21.+Y*i,X*s*39.,-Y*(.52 if i<4. else .29),"b39b69",GOLD)
		plane(f+Vector3(21.,12.6,0.),X*s*3.48,-Y*.6,REED,DULL)
		var r=Vector3(21.+s*20.06,11.6,.0)
		casework(r,Vector3(1.8,21.1,15.),.49,GREEN,PAINT)
		block(r-X*s*1.01,Vector3(.43,19.1,13.83),OX,OXIDE)
		plane(Vector3(21.,9.,s*6.84),-X*s*39.2,-Y*17.18,"433e33",METAL)
	casework(Vector3(21.,22.6,.0),Vector3(39.3,2.68,15.65),.8,GREEN,PAINT)
	plane(Vector3(21.,19.8,.0),X*39.,-Z*14.57,VOID,OXIDE)
	for f in [-1.,1.]:
		block(Vector3(21.,.61,f*7.514),Vector3(40.,1.22,1.49),BRASS,GOLD)
		block(Vector3(21.+f*20.15,.95,.0),Vector3(1.48,1.62,15.),BRASS,GOLD)
	stamp=ID

func gas_case():
	const RED="922c23"
	const CHERRY="722022"
	# Continuous soft shoulders and a recessed brass valve in the foot.
	grip([[.0,-12.,12.,-6.3,6.3],[1.14,-13.84,13.84,-7.94,7.94],
		[3.71,-14.5,14.5,-8.5,8.5,CHERRY],[4.35,-14.42,14.42,-8.42,8.42,OX,DULL],
		[5.04,-14.5,14.5,-8.5,8.5],[53.21,-14.5,14.5,-8.5,8.5],
		[56.1,-14.5,14.42,-8.51,8.51],[56.63,-14.48,14.42,-8.52,8.52,CHERRY],
		[59.9,-14.4,14.22,-8.37,8.37],[60.14,-13.12,13.9,-7.88,7.88]],RED,PAINT,.54,20)
	roll(O,-Y,[[-.3,4.41],[.06,4.,EBONY],[.06,2.7,RED],[.091,2.1,BRASS,GOLD],[.09,1.2,ANCHOR,GOLD],[.11,0.,OX,OXIDE]],12)
	round_box(Vector3(-.15,30.4,8.41),Vector3(18.66,37.4,.43),1.82,CHERRY,PAINT,.16,3)
	for y in [13.09,47.7]:
		plane(Vector3(-.15,y,8.752),X*15.94,-Y*.29,"dca16b",PAINT)
	punch(Vector3(-.15,32.53,8.771),X*19.22,-Y*19.1,0,"f0d1a0",true)
	punch(Vector3(-.15,18.85,8.771),X*12.17,-Y*3.91,19,"edb990",true)
	round_box(Vector3(.0,32.,-8.35),Vector3(14.5,26.3,.58),1.42,"d9cba8",DULL,.2)
	punch(Vector3(.0,41.,-8.764),-X*14.,-Y*4.1,20,"47261f",true)
	for i in 23:
		var x=5.62-i*.49
		plane(Vector3(x,25.62,-8.766),-X*(.347 if i%3==2 else .151),-Y*(7.66 if i%5 else 8.31),EBONY,DULL)
	for i in 4:
		plane(Vector3(.0,31.3+i*1.72,-8.766),-X*(11.-i*.45),-Y*.41,OX,DULL)
	# Split valve paddle on the thumb side.
	sheet([[5.,60.],[13.,60.],[16.88,62.1],[17.46,65.3],[15.29,66.2],[7.,64.6]],-6.72,6.72,"632523",PAINT,.67)
	for i in 4:
		block(Vector3(11.74+i*1.32,65.61+i*.22,.0),Vector3(.76,.87,10.46),"a74331",PAINT,Basis(Z,.17))
	round_box(Y*59.85,Vector3(28.15,1.62,16.7),.49,OX,OXIDE,.39)
	round_box(Vector3(-5.46,61.,0.),Vector3(18.08,2.56,16.68),.91,POLISH,METAL,.54)

# Square press around a genuinely open hole. One side of the wall is
# formed by a ring of flats. A dark bore leads into the hood cavity.
func vent(p,side,r,half):
	var z=Z*side
	var prev=Vector3.ZERO
	var tip=Vector3.ZERO
	for i in 9:
		var a=X.rotated(Z,TAU*i/8.)
		var u=a*r
		var v=a*half/maxf(absf(a.x),absf(a.y))
		if i>0:
			quad(p+prev,p+u,p+v,p+tip,z,SILVER,METAL)
			quad(p+prev,p+u,p+u-z*.491,p+prev-z*.491,-prev-u,OX,OXIDE)
		prev=u;tip=v

func striker(flip):
	var h=49. if flip else 60.
	var rise=18. if flip else 12.
	marker(Vector3(-6.,h+rise*1.11,0.),"Wick")
	stamp=Transform3D(Basis.IDENTITY,Y*h)
	var start=3.41 if flip else 2.71
	var rows=3 if flip else 2
	var pitch=4.34
	var wall=6.51
	var top=start+rows*pitch
	for s in [-1.,1.]:
		var front=Z*s*wall
		for row in rows:
			for x in 3:vent(front+Vector3(-6.+pitch*(x-1),start+pitch*(row+.5),.0),s,1.38 if flip else 1.195,pitch*.5)
		block(Vector3(-6.,(start+1.)*.5,s*(wall-.25)),Vector3(13.02,start-1.,.5),SILVER,METAL)
		block(Vector3(-6.,(top+rise)*.5,s*(wall-.25)),Vector3(13.02,rise-top,.5),SILVER,METAL)
		block(Vector3(-6.,rise-.15,s*(wall-.22)),Vector3(13.3,.61,.79),BRIGHT,HONE)
		# Folded sides of the hood, bent into the wheel-bearing ears.
		sheet([[.47,1.],[6.74,1.],[9.63,7.73],[8.64,11.1],[5.43,13.64],[1.,13.23],[.47,11.7]],s*6.33-.31,s*6.33+.31,BLADE,METAL,.21)
	block(Vector3(-12.866,(rise+1.)*.5,.0),Vector3(.74,rise-1.,13.14),BLADE,HONE)
	block(Vector3(.76,(rise+1.)*.5,.0),Vector3(.5,rise-1.,13.03),POLISH,METAL)
	# Recessed wick, dark baffle, brass jet and porous tip.
	roll(-X*6.,Y,[[1.,5.54],[rise-1.21,5.31,OX,OXIDE],[rise-.8,4.9,NAVY],
		[rise-.8,3.17,VOID,OXIDE],[rise+.26,3.,ANCHOR,GOLD],[rise+.6,2.41,BRASS,GOLD,.227],
		[rise+.61,1.87,OX,OXIDE],[rise*1.101,1.48,"896a48" if flip else BRASS,CORD if flip else GOLD],
		[rise*1.11,.0,"473831",TIRE]],16)
	var axle=Vector3(5.,10.,.0)
	var previous=X*5.
	for i in range(1,49):
		var next=X.rotated(Z,TAU*i/48.)*(5.52 if i%2 else 5.)
		quad(axle+previous-Z*5.72,axle+next-Z*5.72,axle+next+Z*5.72,axle+previous+Z*5.72,previous+next,OX if i%2 else POLISH,HONE)
		previous=next
	for s in [-1.,1.]:
		roll(axle,Z*s,[[4.68,4.89],[5.7,5.32,POLISH],[6.,4.86,BRIGHT],[6.01,3.89,OX],[6.58,3.73,POLISH],[6.91,3.42,SILVER],[6.91,2.35,OX],[7.16,2.28,BRASS,GOLD],[7.33,1.687,ANCHOR,GOLD],[7.33,.0,EBONY,OXIDE]],14)
	if flip:
		round_box(Vector3(11.,3.4,0.),Vector3(12.,5.28,9.52),1.1,"8f866e",METAL)
		roll(Vector3(11.77,5.5,.0),Y,[[.0,3.5],[1.5,3.68,STEEL],[2.,3.16,BRASS],[2.,.0,OX]],9)
	stamp=ID

# Twin pressed levers. The cutting spindle is at the original origin;
# during use the support palm holds the grips 95 mm from this bearing.
func opener():
	for s in [-1.,1.]:
		stamp=Transform3D(Basis(Z,s*.102),O)
		var skin="67322a" if s<0. else "843e2f"
		var path=[[1.,-7.8],[17.,-4.81],[32.,.62],[67.,1.75],[68.,9.39],[31.,9.77],[16.81,11.29],[4.1,12.3],[-4.92,9.12],[-7.26,3.28],[-5.74,-4.11]]
		for pair in path:pair[1]*=s
		sheet(path,s*3.47-3.18,s*3.47+3.18,SILVER,HONE,.89)
		var center=Vector3(42.,s*5.7,s*6.72)
		round_box(center,Vector3(30.,4.05,.6),1.93,POLISH,METAL,.18,2)
		punch(center+Z*s*.38,X*s*27.,-Y*3.3,14 if s>0 else 19,OX)
		# Rotate profiles along the X axis of the original handles.
		stamp=stamp*Transform3D(Basis(Z,-PI*.5),Y*(s*6.))
		grip([[53.,-5.,5.,-6.9,6.9],[55.,-6.98,6.98,-9.33,9.33],
			[59.,-7.,7.,-9.9,9.9],[61.,-6.41,6.41,-9.5,9.5,"876d47",GOLD],
			[62.,-6.65,6.65,-9.5,9.5,"c09c61",GOLD]],BLADE,METAL,.58,12)
		grip([[60.9,-6.45,6.45,-9.68,9.68],[64.,-7.16,7.16,-10.37,10.37],
			[72.,-6.63,6.63,-10.22,10.22],[88.,-5.43,5.43,-9.,9.],
			[99.,-5.45,5.45,-9.18,9.18],[113.,-6.37,6.37,-9.82,9.82],
			[122.,-7.08,7.08,-10.6,10.6],[130.,-6.33,6.33,-9.76,9.76],
			[135.,-4.74,4.74,-8.56,8.56],[137.,-2.27,2.27,-5.8,5.8]],skin,PAINT,.68,12)
		for d in [-1.,1.]:
			for y in [70.,122.]:
				var thick=10.31 if y==70. else 10.59
				var at=Y*y+Z*d*thick
				screw(at,Z*d,2.43,"aa8c61",s*1.076,false,9)
				shaft(at+Z*d*.31,at+Z*d*.52,.93,OX,OXIDE,8)
			for j in 6:
				var at=Y*(86.4+j*3.56)+X*d*(5.35+.013*pow(float(j-1),2.))
				var h=Z*3.12-Y*s*1.65
				var c=at+X*d*.42
				for side in [-1.,1.]:
					var k=at-X*d*.49+Y*side*1.14
					quad(c-h,c+h,k+h,k-h,X*d+Y*side,"532720",DULL)
	stamp=ID
	# The driven spur is a continuous cut silhouette. Its two flat faces
	# carry a darkened central step and a raised pair of thrust washers.
	var teeth=[]
	for j in 14:
		for f in [[.0,11.46],[.21,13.72],[.55,13.72],[.79,11.46]]:
			var a=TAU*(j+f[0]+.16)/14.
			teeth.append([.42+cos(a)*f[1],sin(a)*f[1]])
	sheet(teeth,7.19,10.88,"666966",METAL,.29)
	roll(X*.42,Z,[[10.5,10.27],[11.66,9.56,SILVER],[11.68,8.47,BLADE],[11.41,7.82,OX],
		[11.41,5.81,NAVY,OXIDE],[12.26,5.01,"827454",GOLD],[12.48,4.72,"be9d64",GOLD],[12.48,.0,ANCHOR,GOLD]],16)
	screw(Vector3(.42,.0,12.51),Z,3.38,SILVER,.69,true,12)
	roll(O,-Z,[[6.18,8.85],[7.4,10.21,STEEL],[9.7,9.9,POLISH],[10.,7.23,SILVER],
		[12.5,7.5,OX],[13.1,6.91,OX],[13.1,0.,BLADE]],16)
	screw(Vector3(.0,.0,-13.15),-Z,3.65,POLISH,-.68,false)
	# Cutting disc and knurled shaft. Leave a clear bearing between the
	# stub and the folded butterfly key, including a view from the rear.
	roll(-Z*8.34,Y,[[-12.7,.0],[-12.65,6.76,OX],[-10.21,7.9,BLADE],[-9.17,12.06,STEEL],
		[-8.76,12.8,BRIGHT,EDGE],[-7.4,7.93,POLISH],[-7.4,4.11,OX],[-.7,4.48,BLADE]],16)
	roll(-Z*2.6,Y,[[5.,5.17],[11.66,5.24,STEEL],[12.33,4.54,SILVER],[12.33,3.1,OX],
		[18.31,3.16,SILVER],[19.13,4.42,POLISH],[23.31,4.41,OX]],12)
	stamp=Transform3D(Basis(Z,Y,-X),O)
	sheet([[-21.99,19.],[ -18.1,16.77],[-6.44,20.24],[6.44,20.24],[18.1,16.77],[21.99,19.],
		[21.99,26.53],[18.84,29.69],[9.43,29.02],[4.55,25.32],[-4.55,25.32],[-9.43,29.02],[-18.84,29.69],[-21.99,26.53]],-5.2,5.2,BLADE,METAL,.98)
	for s in [-1.,1.]:
		for x in [-14.53,14.53]:
			round_box(Vector3(x,23.48,s*5.22),Vector3(9.9,5.35,.46),1.36,NAVY,OXIDE,.17,2)
			for j in [-1.,0.,1.]:
				plane(Vector3(x+j*2.16,23.48,s*5.51),X*s*.76,-Y*3.41,"989e99",METAL)
	stamp=ID
