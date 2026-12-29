extends "res://forge_form.gd"
# Four linked pieces on the same weapon rig. The sleeve, rear and
# knurled hammer have their own profiles in the inspection camera.
func shroud(y,flare,rise):
	return [y,[[0.,-74.3+rise],[8.2,-74.+rise],[10.6,-72.9+rise],[11.9,-70.4+rise],
		[16.9+flare,-62.+rise],[17.63+flare,-59.4],[17.68+flare,-45.4],[16.56+flare,-42.7],
		[13.21+flare,-38.79],[10.73+flare,-37.6],[6.,-36.7],[0.,-36.7]]]

func collar(y,w,top):
	return [y,[[0.,top],[9.53,top+.52],[13.38,top+2.64],[w-.89,-61.73],[w,-59.39],[w,-41.75],
		[w-.77,-39.09],[w-2.83,-36.61],[10.14,-35.6],[0.,-35.6]]]

func desert(style):
	var gold=style=="ns_gold"
	var chrome=style=="ns_silver"
	polish_now=gold or chrome
	var body="cd9751" if gold else "a2a4a1" if chrome else "474e51"
	var frame="ae803c" if gold else "8d9296" if chrome else "393e41"
	var band="89622f" if gold else "5a6266" if chrome else "303437"
	var bevel="dcb16e" if gold else "acb1b4" if chrome else "656f73"
	var deep="594128" if gold else "3a4146" if chrome else "202426"
	var guard="ad7b39" if gold else "878e93" if chrome else "3d4145"
	var grip="262627" if gold else "212326" if chrome else "222323"
	var rim="343638" if chrome else "302e2c"
	var checkering="323232" if gold else "323336"
	var throat="1b2123"
	var dark="131718"
	var accent="be9753" if gold else "858685" if chrome else "5c5e5f"
	# Raked web and scalloped strap. The rear curve flows down into the
	# palm instead of ending in a flat rectangle below the slide.
	cheek([[5,-35],[112,-35],[125,-27],[113,-20],[91,-16],[78,-9],[73,-4],
		[70,6],[67,17],[64,31],[55,57],[53,71],[10,68],[8,64],[19,19],
		[21,4],[20,-6],[17,-13],[12,-17],[4,-19],[.7,-22],[1,-26],[6,-29]],
		30.8,frame,METAL,.0,2.11)
	cheek([[90,-34],[242,-34],[240,-31.4],[231,-28],[209,-26],[166,-25.3],[131,-23],
		[111,-18],[96,-16.1],[77,-23],[78,-30]],30.9,frame,METAL,.0,1.42)
	cheek([[73,-34.6],[249,-34.56],[241,-32],[204,-31.6],[181,-30.3],[100,-30.3],[91,-29.3],[83,-28]],32.,guard,METAL,.0,.81)
	rail(10,244,-35.2,33.2,1.23,.49,deep)
	rail(121,206,-24.71,15.4,1.86,.73,band)
	loop_bar([[64.,5.],[69.,10.],[76.,12.6],[86.,13.1],[99.,12.7],[106.7,11.5],
		[112.3,8.8],[115.2,4.8],[116.9,-2.],[118.1,-10.2],[121.,-16.3],[128.7,-21.6],[137.,-24.3]],
		12.83,4.31,guard)
	for j in 5:
		rail(118.12-j*.44,119.34-j*.44,-8.62+2.3*j,9.8,.83,.18,band)
	loop_bar([[85.,-19.],[82.,-15.],[80.6,-10.1],[80.48,-6.7],[81.6,-2.6],[84.2,1.5],[87.64,3.78]],
		8.4,4.67,bevel if gold else "414748")
	for s in [-1.,1.]:
		inlay([Vector3(4.24*s,82,-16),Vector3(4.24*s,79.6,-10),Vector3(4.24*s,79.86,-4),
			Vector3(4.24*s,82.,.1),Vector3(4.24*s,85.,2.9)],.63,deep)
	# The grip swells at the heel. A central shield and rounded panels sit
	# on top of the wrap, with metal pins seated into moulded rings.
	palm([[-16.,18.,55.,29.],[-12.,16.1,61.,34.],[-8.,16.,63.,37.],[0.,16.3,67.42,38.4],
		[12.,12.3,65.8,39.7],[26.,8.4,62.5,40.5],[42.,4.3,58.4,40.14],
		[55.,1.86,53.,39.31],[63.,.41,52.1,38.75],[67.,.5,51.85,38.41],[70.,4.2,51.46,35.44]],grip,HIDE,.471,20)
	angle_grain=true
	for s in [-1.,1.]:
		cheek([[22,-9],[38,-11.7],[51,-11.],[57,-8.],[59,-3.],[59.,6.],[56.,22.],[49.,55.],[48.,64.],[44.,69.],
			[10.,65.],[6.5,61.],[7.,53.],[12.,33.],[18.9,6.]],5.2,rim,HIDE,17.44*s,1.88)
		cheek([[24,-4],[38,-7.2],[48,-7.],[53,-4.],[55,-.5],[55.6,5.],[53.,19.5],[46.3,54.75],[44.,62.],
			[40.,64.],[13.,61.],[11.,58.],[12.,51.],[17.,31.],[21.,11.]],2.61,checkering,WEB,s*19.67,1.06)
		cheek([[3,62],[16,65],[28,67],[53,69],[53.7,75],[51.,76.2],[6,70.9],[2,67.]],5.,grip,HIDE,16.3*s,1.11)
		inlay([Vector3(s*20.11,57.3,-1),Vector3(s*20.11,57.9,5),Vector3(s*20.11,55.4,19.),Vector3(s*20.11,49.,49.)],.83,dark)
		var coin_=Vector3(s*21.03,28.27,50.8)
		coin(coin_,X*s,5.29,dark,throat)
		coin(coin_+X*s*.42,X*s,3.98,"484b4b",grip,.62*s)
		var crest=Vector3(s*20.96,37.5,14.57)
		coin(crest,X*s,9.21,grip,dark)
		turned(crest,X*s,[[.41,8.08],[.81,7.84,accent,.08],[.81,7.36,accent,.18],[.46,7.1,frame]],24)
		# Northern tern emblem.
		for wing in [-1.,1.]:
			for j in 3:
				var a=crest+Vector3(s*.59,wing*.52,-.46+j*1.24)
				var b=crest+Vector3(s*.59,wing*(6.44-j*1.24),-3.16+j*1.67)
				inlay([a,b],.82,accent)
		inlay([crest+Vector3(s*.61,0.,-.47),crest+Vector3(s*.61,-.76,4.18)],1.51,accent)
		for j in 8:
			var r=52.1-1.35*j
			inlay([Vector3(s*20.8,r,64.-.15*j),Vector3(s*20.4,r-2.7,65.4-.15*j)],.67,grip)
	angle_grain=false
	for j in 12:
		var z=16.3+j*4.252
		var y=67.2-(z-16.3)*.224 if z<31. else 64.-(z-31.)*.346 if z<57. else 55.-(z-57.)*.141
		var a=Vector3(0.,y+.21,z)
		bar(a-X*10.6,a+X*10.6,1.18,band,METAL)
		rail(y+.02,y+.41,z-.72,20.84,.31,.101,deep)
	# Clear raised backstrap for the over-shoulder view.
	for j in 4:
		var dx=(j-1.5)*4.16
		var pts=[[16.23,-5.],[16.5,.0],[12.45,12.],[8.53,26.],[4.48,42.],[2.04,55.],[.63,63.]]
		loop_bar(pts,1.28,1.53,rim,HIDE,dx)
	for s in [-1.,1.]:
		coin(Vector3(s*17.3,63.2,-10.1),X*s,5.47,band,deep)
		gripper(60.5,-10.1,4,s,17.73,1.86,.13,frame,band,deep,5.64)
		coin(Vector3(s*15.42,86.84,-24.3),X*s,2.08,band,deep,.47)
		coin(Vector3(s*15.5,113.2,-27.46),X*s,4.06,band,deep)
		cheek([[110.,-28.8],[133.7,-30.3],[139.,-29.2],[139.2,-26.8],[136.,-24.8],[115,-23.],[110.,-25.]],
			3.38,frame,METAL,16.62*s,.69)
		gripper(125.,-27.4,6,s,18.21,1.9,-.1,frame,bevel,deep,3.38)
		cheek([[15,-26.],[36,-27.3],[45.2,-26.],[68.,-27.2],[87.3,-26.7],[87.6,-22.3],[48.,-20.4],
			[41.7,-17.4],[26.2,-17.],[18.,-19.]],4.1,band,METAL,16.74*s,.92)
		for j in 4:rail(21.,43.-j*1.52,-24.9+j*1.68,1.,.97,.32,frame,METAL,s*18.91)
		coin(Vector3(18.77*s,73.,-24.52),X*s,2.33,frame,deep)
		mark(Vector3(15.52*s,169.,-28.3),s,29.84,2.67,21,frame)
	# High rib, lower bevels, separating notch and a recessed mouth.
	var end=shroud(269.2,-.24,1.08)
	var crown_end=shroud(270.36,-1.18,2.14)
	wrought([shroud(110.74,-1.05,1.36),shroud(112.88,.89,.05),shroud(117.12,.79,.0),
		shroud(164.33,.0,.17),shroud(197.2,-.06,.18),end,crown_end],body,METAL,.31,false)
	hollow_face(crown_end[1],270.36,-54.9,11.46,body)
	crown(Vector3(0.,271.6,-54.9),11.57,7.32,band,accent,13.2)
	rail(119,265,-74.38,19.9,3.33,.98,band)
	for j in 6:
		var y=119.76+j*18.44
		var tooth=[[0.,-78.46],[8.12,-78.46],[10.41,-76.72],[10.41,-75.86],[8.12,-74.91],[0.,-74.91]]
		wrought([[y,tooth],[y+13.71,tooth]],body,METAL,.246)
		rail(y+13.81,y+18.1,-75.81,15.1,.67,.28,band)
	rail(230.,266.,-76.72,19.3,3.58,.71,body)
	rail(237.86,262.,-78.68,14.75,1.84,.59,OX)
	cheek([[241,-78],[245.7,-84.96],[254,-85.62],[259,-78]],5.07,"212427",METAL,0.,.58)
	block(Vector3(.0,245.22,-82.97),Vector3(1.68,1.22,3.24),"e5dbaf")
	for s in [-1.,1.]:
		cheek([[123,-42.8],[260,-42.82],[255.,-39.42],[139.,-38.93],[124.,-39.]],2.94,band,METAL,15.45*s,.52)
		mark(Vector3(18.32*s,182.8,-53.3),s,75.,5.63,0,body)
		coin(Vector3(17.59*s,248.81,-46.14),X*s,1.07,band,deep)
	close_piece("Main")
	begin()
	# Chamfered, shouldered rear sleeve. The guard at the rear is split;
	# the darker central recess shows the hammer throughout cycling.
	wrought([collar(10.4,15.6,-66.2),collar(13.27,18.64,-69.38),collar(17.65,19.66,-70.1),
		collar(83.78,19.59,-70.2),collar(102.,19.3,-69.9),collar(110.38,18.56,-69.76)],frame)
	rail(17.,68.,-69.54,21.8,7.8,2.35,body)
	rail(61.,112.,-71.1,18.6,6.93,2.07,band)
	rail(65.,109.,-73.,16.7,5.28,1.9,body)
	rail(16.,108.,-35.52,34.27,1.66,.64,deep)
	for s in [-1.,1.]:
		gripper(28.68,-50.22,10,s,19.61,3.36,-.285,frame,body,deep,19.64)
		coin(Vector3(19.42*s,23.73,-54.82),X*s,6.84,deep,throat)
		cheek([[19.6,-55.],[24.4,-57.51],[47.9,-63.8],[52.69,-62.],[52.6,-59.1],[32.8,-50.],[25.36,-49.1],[21.39,-50.]],
			3.91,band,METAL,20.93*s,.91)
		for j in 6:
			block(Vector3(s*22.81,34.46+2.54*j,-56.36-j*.916),Vector3(.77,.97,4.85),body,METAL,Basis(X,-.31))
		coin(Vector3(22.93*s,24.,-53.78),X*s,3.35,frame,deep)
		shaft(Vector3(18.85*s,33.,-61.4),Vector3(20.06*s,33.,-61.4),1.45,"a83220",PAINT,12)
		if s>0:
			cheek([[69,-63],[74,-65],[110,-65],[110,-52],[105,-48],[81,-48],[69,-51]],1.13,throat,METAL,19.32*s,.34)
			cheek([[75,-61],[79,-63],[109,-63],[109,-54],[102,-51],[79,-51],[75,-53]],.96,"6f7371",METAL,20.03*s,.25)
			pin(Vector3(19.74*s,65.,-42.),s,2.57,band,-.46)
		else:
			mark(Vector3(19.79*s,82.,-54.69),s,37.,4.4,1,frame)
			mark(Vector3(19.78*s,81.,-47.69),s,38.,2.47,2,frame)
	# Viewed from just behind the notch in first person.
	rail(12.,32.,-73.42,32.45,9.54,2.56,"1e2226")
	rail(10.5,27.,-76.65,29.44,4.9,1.09,"33393b")
	for s in [-1.,1.]:
		cheek([[10.71,-78.],[11.71,-85.5],[16.8,-85.5],[26.,-76.9]],10.04,"202427",METAL,s*8.53,.47)
		for j in 3:block(Vector3(s*8.5,11.058+j*.21,-79.4-j*1.98),Vector3(9.,.34,.7),"121518",METAL)
		shaft(Vector3(7.94*s,10.6,-81.66),Vector3(7.94*s,12.51,-81.66),1.37,"e1d7b5",PAINT,13)
		rail(4.71,15.6,-47.76,7.02,26.63,1.96,band,METAL,s*10.37)
		rail(3.94,5.1,-48.,5.37,18.8,.94,deep,METAL,s*10.44)
		for j in 8:block(Vector3(10.44*s,3.84,-55.4+2.03*j),Vector3(4.78,.42,.65),body,METAL)
	coin(Vector3(0,45.,-73.5),-Z,2.62,band,deep,.74)
	close_piece("Slide")
	begin()
	cheek([[6,-25],[5,-42],[6.5,-47],[1.8,-53],[.1,-58],[1.65,-62],[6,-64.7],
		[10.,-64.3],[14.,-61.],[17.94,-55.82],[18.,-34.],[13.,-28.]],10.61,band,METAL,.0,.89)
	for s in [-1.,1.]:coin(Vector3(5.32*s,7.81,-57.7),X*s,3.91,deep,throat)
	for j in 6:bar(Vector3(-4.82,1.43+j*1.65,-60.2-.73*j),Vector3(4.82,1.43+j*1.65,-60.2-.73*j),.91,body)
	close_piece("Spur")
	begin()
	eagle_clip()
	close_piece("Mag1")

func eagle_clip():
	cheek([[32.,-23.],[62.,-20.],[48.,75.],[8.,70.]],24.4,"363b40",METAL,.0,2.41)
	for s in [-1.,1.]:
		for j in 6:shaft(Vector3(s*12.,40.-j*2.13,-10.+j*12.8),Vector3(s*12.44,40.-j*2.13,-10.+j*12.8),2.18,"121414",METAL,10)
	cheek([[3.,67.],[54.,72.],[55.,78.45],[53.,82.46],[4.,75.91],[2.,73.]],36.76,"282929",HIDE,.0,1.)
	cheek([[4.,73.],[54.,79.],[54.,81.9],[4.,75.]],37.14,GRIP,HIDE,.0,.65)
	for j in 4:bar(Vector3(-13.,7.+j*2.31,75.9+.29*j),Vector3(13.,7.+j*2.31,75.9+.29*j),.89,OX,HIDE)
