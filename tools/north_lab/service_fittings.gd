extends "res://service_profile.gd"

func model(key):
	match key:
		"jug_1","jug_2":petrol(key=="jug_2")
		"battery":cell()
		"reservoir":surge()
		"plugs":tray()
		"carrier":beam()
		"motor_rad":cooler()
		"motor_wheel":road()
		"hoses":lines()
		_:assert(false,"Unknown service part "+key)

func petrol(tall):
	var scale_=.317/.245 if tall else 1.
	start(245.*scale_)
	stamp=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_),O)
	var base=stamp
	var tone="656942" if tall else "983e2d"
	var lip="75794b" if tall else "a84a36"
	var tin="4d523c" if tall else "6e3025"
	# The folded seam follows the rise from the filler to the rear heel.
	var side=[[-90.,12.],[-88.,7.],[-80.,4.],[79.,4.],[87.,7.],[90.,14.],[90.,181.],[87.,192.],[80.,198.],[65.,202.],[15.,197.],[-10.,193.],[-71.,177.],[-85.,170.],[-90.,162.]]
	lip_body(side,47.,5.7,tone)
	horizontal(Y*6.,Vector3(182.,12.,96.),14.,tin,PAINT,3.8,3)
	horizontal(Y*10.,Vector3(183.,5.,97.),15.,lip,PAINT,2.,3)
	horizontal(Y*25.,Vector3(181.7,5.,95.4),15.,tone,PAINT,1.61,3)
	# Shallow stamped panels, crossed swages and raised outer border.
	for s in [-1.,1.]:
		stamp=base*Transform3D(Basis(Y,PI if s<.0 else .0),O)
		round_box(Z*46.7+Y*95.,Vector3(144.,137.,3.8),14.,tin,PAINT,1.7,3)
		round_box(Z*48.+Y*95.,Vector3(139.,132.,3.9),12.,tone,PAINT,1.8,3)
		for a in [-1.,1.]:
			for b in [-1.,1.]:
				rib(Vector3(26.*a,95.+21.*b,50.),Vector3(62.*a,95.+57.*b,50.),11.,6.1,lip)
		round_box(Vector3(0.,95.,51.6),Vector3(87.,61.,6.7),7.,tone,PAINT,3.,2)
		if s>.0:plaque(Vector3(.0,95.,55.61),X*77.,-Y*49.,1 if tall else 0,PALE_TIN)
		else:plaque(Vector3(.0,95.,55.61),X*60.,-Y*50.,2,PALE_TIN)
	# Three pressed handrails with a palm-width opening. Both feet enter
	# the raised shoulder, leaving continuous metal at the inside corners.
	stamp=base
	for z0 in [-21.,.0,21.]:
		var path=[[-15.,190.],[-10.,222.],[-5.,236.],[3.,242.],[11.,245.],[65.,245.],[74.,241.],[81.,231.],[86.,192.],[72.,192.],[68.,221.],[65.,226.],[60.,228.],[12.,228.],[6.,225.],[3.,218.],[.0,193.]]
		stamp=base*Transform3D(Basis.IDENTITY,Z*z0)
		lip_body(path,6.1,2.64,tone)
	stamp=base*Transform3D(Basis(Z,.258),Vector3(-54.,180.,0.))
	roll(O,Y,[[-6.,.0],[-6.,31.,tin],[.0,30.,tone],[3.,25.,lip],[10.,24.,tin],[10.,21.3,BRUSH],[15.,21.3,DARK],[15.,.0,FLAT]],20,PAINT)
	roll(O,Y,[[11.,.0],[11.,26.,DARK],[15.,26.,FLAT],[16.,23.8,BRUSH,METAL],[24.,23.8,BRUSH,METAL],[27.,21.2,ZINC,PLATING],[27.,13.,GREY,METAL],[25.6,10.,DARK],[25.6,.0,GRAPHITE]],20,BAKELITE)
	# Hinged cam latch and wire bail above the filler.
	for side_ in [-1.,1.]:
		round_box(Vector3(-21.,18.,side_*14.5),Vector3(15.,22.,4.8),3.3,GREY,METAL,1.41,2)
	roll(Vector3(-23.,23.,.0),Z,[[-20.,.0],[-20.,4.,ZINC],[20.,4.,ZINC],[20.,.0,ZINC]],10)
	elbow([Vector3(-24.,23.,-10.),Vector3(-14.,32.,-10.),Vector3(29.,32.,-10.),Vector3(33.,29.,.0),Vector3(29.,32.,10.),Vector3(-14.,32.,10.),Vector3(-24.,23.,10.)],2.37,ZINC,METAL,7)
	round_box(Vector3(3.,29.,.0),Vector3(25.,5.,22.),2.26,tin,PAINT,1.24,2)
	stamp=ID

const PALE_TIN="b5ab89"

func cell():
	start(270.,O)
	# Recessed FLA case and a clamping foot. Both faces have different
	# insets; the vented channel under the fold-out bail stays open.
	var black="292d30"
	var brown="413e38"
	horizontal(-Y*13.,Vector3(258.,174.,174.),9.,black,BAKELITE,4.,3)
	horizontal(-Y*95.,Vector3(267.,14.,183.),8.1,DARK,BAKELITE,4.1,2)
	horizontal(Y*63.,Vector3(261.,12.,178.),6.,GRAPHITE,BAKELITE,2.4,2)
	horizontal(Y*75.,Vector3(270.,17.,184.),8.,FLAT,BAKELITE,2.42,2)
	horizontal(Y*85.,Vector3(267.,9.,181.),7.1,"323c40",BAKELITE,2.3,2)
	for s in [-1.,1.]:
		for i in 6:
			block(Vector3(129.*s,-12.,i*27.-67.5),Vector3(5.,147.,4.8),"3a3d3f",BAKELITE)
			block(Vector3(i*39.-97.5,-15.,-87.7),Vector3(4.,138.,4.),GRAPHITE,BAKELITE)
		# Tapered lead post within a coloured polarity well.
		var p=Vector3(103.*s,88.,54.)
		var tint="9e2921" if s>.0 else GRAPHITE
		roll(p,Y,[[.0,.0],[.0,21.,tint],[6.1,21.,tint],[7.6,19.,tint],[7.6,14.,tint],[5.,13.,FLAT],[5.,10.5,FLAT],[24.,9.6,BRUSH,METAL],[25.,8.5,ZINC,PLATING],[25.,.0,GREY,METAL]],16,BAKELITE)
		block(p-X*s*30.+Y*2.,Vector3(13.,2.,3.),tint,BAKELITE)
		if s>.0:block(p-X*s*30.+Y*2.,Vector3(3.,1.9,13.),tint,BAKELITE)
		block(Vector3(79.*s,98.,.0),Vector3(16.,18.,28.),black,BAKELITE)
		pin(Vector3(78.*s,100.,.0),X*s,6.,14.,GREY,CASTING,9)
		round_box(Vector3(79.*s,113.,.0),Vector3(10.,34.,16.),3.,FLAT,BAKELITE,1.57,1)
		for x in [-119.,119.]:block(Vector3(x,-63.,s*86.91),Vector3(4.6,47.,5.6),DARK,BAKELITE)
	horizontal(Vector3(.0,93.,-48.),Vector3(244.,12.,49.),7.,DARK,BAKELITE,2.,2)
	for j in 6:
		var p=Vector3(j*39.2-98.,98.,-48.)
		roll(p,Y,[[.0,.0],[.0,15.1,GRAPHITE],[4.,15.1,brown],[5.3,12.,DARK],[5.3,.0,black]],12,BAKELITE)
		block(p+Y*5.3,Vector3(17.,.88,3.2),"151718",BAKELITE,Basis(Y,.76))
	# Stirrup handle, unbroken over the top.
	horizontal(Y*128.,Vector3(167.,15.,19.),6.,DARK,BAKELITE,3.,2)
	horizontal(Y*126.6,Vector3(116.,16.,23.),4.,black,BAKELITE,2.,2)
	round_box(Vector3(.0,-11.,87.1),Vector3(241.,109.,4.7),5.,DARK,BAKELITE,1.54,2)
	plaque(Vector3(.0,-11.,90.),X*228.,-Y*92.,3,NAVAL_PLATE)
	plaque(Vector3(.0,90.,58.),X*127.,Z*34.,4,PALE_TIN)
	plaque(Vector3(75.,-25.,-90.21),-X*86.,-Y*24.,10,GREY,4.1)
const NAVAL_PLATE="303e4a"

func surge():
	start(269.,O)
	var ivory="d6caa9"
	var warm="c4bc9f"
	var pearly="e4d8bc"
	horizontal(Vector3(.0,-47.,.0),Vector3(181.,122.,166.),24.,ivory,POT,11.,4)
	horizontal(Vector3(.0,36.,.0),Vector3(186.,65.,168.),23.,ivory,POT,12.,4)
	horizontal(Vector3(.0,8.,.0),Vector3(200.,14.,180.),23.,warm,POT,4.,4)
	horizontal(Vector3(.0,11.,.0),Vector3(201.,6.,181.),24.,pearly,POT,2.,3)
	horizontal(Vector3(19.,70.,.0),Vector3(136.,44.,146.),26.,ivory,POT,12.,3)
	var fill=Vector3(39.,91.,.0)
	roll(fill,Y,[[-4.,.0],[-4.,44.,warm],[2.,43.,ivory],[6.,36.,pearly],[16.,36.,warm],[16.,.0,warm]],19,POT)
	roll(fill,Y,[[11.,.0],[11.,43.,FLAT],[15.,43.,DARK],[17.,40.4,GRAPHITE],[35.,40.4,GRAPHITE],[40.,36.,DARK],[40.,29.,FLAT],[39.,28.,FLAT],[39.,.0,GRAPHITE]],24,BAKELITE)
	for i in 16:
		var angle=TAU*i/16.
		var f=Basis(Y,angle)
		block(fill+Y*26.+f.z*40.,Vector3(5.8,18.,6.2),DARK,BAKELITE,f)
	plaque(fill+Y*40.,X*48.,Z*14.,11,INK)
	var neck=Vector3(-66.,64.,.0)
	roll(neck,Y,[[-7.,.0],[-7.,22.,warm],[5.,21.,pearly],[14.,16.,ivory],[22.,16.,warm],[22.,.0,warm]],15,POT)
	elbow([neck+Y*9.,neck+Y*37.,Vector3(-107.,109.,0.),Vector3(-160.,96.,-16.)],13.7,GRAPHITE)
	cuff(neck+Y*27.,Y,16.1,9.3)
	cuff(Vector3(-141.,101.,-10.),Vector3(.941,.227,.251).normalized(),15.,6.)
	for i in 7:
		var p=Vector3(-26.,-9.-i*10.67,83.)
		var w=62. if i in [0,6] else 41. if i==3 else 24.
		block(p,Vector3(w,3.12,3.1),"998a6f",POT)
	for i in [-1.,1.]:
		horizontal(Vector3(86.*i,-87.,12.),Vector3(26.,11.,40.),5.,warm,POT,2.,2)
		bolt(Vector3(91.*i,-81.,12.),Y,8.)
	plaque(Vector3(13.,39.,84.9),X*86.,-Y*24.,10,ZINC)
	plaque(Vector3(12.,39.,-84.9),-X*87.,-Y*26.,11,PALE_TIN)

func tray():
	start(190.,O)
	var bottle="28443f"
	horizontal(Vector3(.0,-31.,.0),Vector3(190.,13.,106.),3.2,bottle,PAINT,1.2,2)
	for s in [-1.,1.]:
		block(Vector3(s*93.,-17.,.0),Vector3(4.,33.,105.),bottle,PAINT)
		block(Vector3(.0,-17.,s*51.),Vector3(185.,34.,4.),bottle,PAINT)
		block(Vector3(.0,-9.,s*48.8),Vector3(187.,4.2,8.),"3d635c",PAINT)
		plaque(Vector3(.0,-18.,s*53.61),X*111.*s,-Y*31.,5,CEIL)
	for i in 5:
		block(Vector3((i-2)*44.,-13.,0.),Vector3(3.,26.,97.),MILK,BAKELITE)
	for i in 4:
		var p=Vector3(i*44.-66.,4.,-.5)
		for s in [-1.,1.]:block(p+Vector3(.0,-20.,s*22.),Vector3(26.,21.,13.),"b7b1a1",BAKELITE)
		# Four ceramic insulators, milled hexes and a short ground strap.
		roll(p,Z,[[-42.,.0],[-42.,9.,DARK],[-25.,9.,BRUSH],[-25.,14.,ZINC],[-22.,14.,ZINC],[-22.,.0,GREY]],10)
		for j in 4:pin(p-Z*(41.-j*3.76),Z,10.1,1.89,BRUSH,PLATING,9)
		roll(p,Z,[[-23.,.0],[-23.,14.,GREY],[-21.,16.1,BRUSH],[-8.,16.1,ZINC],[-6.,13.8,BRUSH],[-6.,.0,GREY]],6)
		roll(p,Z,[[-7.,.0],[-7.,10.,GREY,PLATING],[-1.,10.,ZINC,METAL],[.0,8.3,CERAMIC],[11.,8.3,CERAMIC],[12.,8.3,"325781"],[14.,8.3,CERAMIC],[33.,7.1,CERAMIC],[34.,5.1,CERAMIC],[40.,4.73,ZINC,PLATING],[42.,6.1,ZINC,PLATING],[46.,5.3,GREY,METAL],[46.,.0,ZINC,PLATING]],10,CHINA)
		for j in 4:pin(p+Z*(15.+j*4.3),Z,9.08,2.37,CERAMIC,CHINA,10)
		tubular([p+Vector3(.0,6.,-41.),p+Vector3(.0,6.,-46.),p-Z*46.],1.63,GREY,METAL,6)
const CEIL="d5cfba"

func beam():
	start(962.,O)
	for s in [-1.,1.]:
		var p=X*(419.*s)+Y*.7
		# End channels curve up to meet the four isolators.
		stamp=Transform3D(Basis(Y,PI*.5),p)
		lip_body([[-272.,-24.],[-272.,24.],[-244.,37.],[-166.,37.],[-128.,22.],[128.,22.],[166.,37.],[244.,37.],[272.,24.],[272.,-24.],[235.,-34.],[-235.,-34.]],36.,5.2,"47514d")
		stamp=ID
		for side_ in [-1.,1.]:
			var q=p+Z*217.*side_
			horizontal(q+Y*23.,Vector3(124.,21.,110.),15.,"92744a",PAINT,4.3,2)
			roll(q,Y,[[31.,.0],[31.,47.,GREY],[40.,47.,BRUSH],[40.,41.,DARK,RUBBER],[57.,39.,FLAT,RUBBER],[57.,43.,GREY],[62.,43.,ZINC],[63.,28.,DARK],[63.,.0,DARK]],14)
			bolt(q+Y*63.,Y,22.)
			pin(q+Y*75.,Y,12.,10.1,ZINC,PLATING,8)
			for x in [-47.,47.]:bolt(q+Y*34.+X*x-Z*side_*39.,Y,7.,GREY,false)
		var cross=Z*(171.*s)
		stamp=Transform3D(Basis(Y,-PI*.5),cross-Y*36.)
		round_box(O,Vector3(54.,53.,914.),8.,DARK,PAINT,2.,2)
		stamp=ID
		horizontal(cross-Y*6.,Vector3(571.,20.,54.1),9.,GRAPHITE,RUBBER,5.,2)
		for sign_ in [-1.,1.]:
			var q=cross+X*368.*sign_
			block(q-Y*34.,Vector3(33.,55.,58.),GREY,CASTING)
			bolt(q-Y*5.,Y,8.)
	plaque(Vector3(163.,-35.,199.),X*103.,-Y*29.,10,ZINC,2.5)
	# Paired tie straps at the side of the frame.
	for s in [-1.,1.]:
		block(X*303.*s-Y*41.,Vector3(51.,17.,301.),GREY,CASTING)
		for k in [-1.,1.]:bolt(Vector3(303.*s,-32.,123.*k),Y,10.,BRUSH)

func cooler():
	start(1080.,O)
	var shade="383f3c"
	var chest="303634"
	block(O,Vector3(846.,375.,61.),"434949",FIN)
	for s in [-1.,1.]:
		# Folded channels, crimped header tank, isolating gasket and lugs.
		horizontal(Y*195.*s,Vector3(972.,22.,88.),12.,ZINC,METAL,4.,2)
		horizontal(Y*207.*s,Vector3(908.,5.,58.),8.,GREY,METAL,.0,2)
		for side_ in [-1.,1.]:
			var p=Vector3(523.*s,150.*side_,.0)
			round_box(p,Vector3(34.,58.,19.),7.,BRUSH,METAL,2.3,2)
			pin(p-Z*12.6,Z,11.,25.2,GRAPHITE,RUBBER,10)
			bolt(p+Z*12.6,Z,7.,ZINC,false)
		horizontal(X*464.*s,Vector3(91.,389.,93.),21.,chest,BAKELITE,10.,3)
		block(X*422.*s,Vector3(12.,387.,100.),GRAPHITE,RUBBER)
		block(X*415.*s,Vector3(14.,383.,97.),BRUSH,METAL)
		for i in 10:
			var h=-166.5+37.*i
			horizontal(Vector3(467.*s,h,.0),Vector3(84.,10.,99.),18.,shade,BAKELITE,.0,2)
			for edge in [-1.,1.]:block(Vector3(420.*s,h,49.*edge),Vector3(23.,16.,5.),ZINC,METAL)
		for i in 6:
			block(Vector3(.0,i*61.-152.5,34.*s),Vector3(829.,5.,8.),"656a63",CASTING)
		for i in 7:
			block(Vector3(124.*i-372.,.0,31.*s),Vector3(4.5,375.,5.),DARK,METAL)
		var p=Vector3(279.*s,-117.*s,29.)
		roll(p,Z,[[.0,.0],[.0,42.,DARK],[11.,42.,GREY],[14.,38.,BRUSH],[21.,38.,DARK,RUBBER],[21.,28.,DARK,RUBBER],[20.,.0,FLAT,RUBBER]],15)
	# Off-centre cap with grips and embossed heat warning.
	var fill=X*453.+Y*204.
	roll(fill,Y,[[-7.,.0],[-7.,37.,GRAPHITE],[8.,36.,FLAT],[8.,43.,GREY],[11.,44.,BRUSH],[20.,44.,ZINC],[24.,37.,ZINC],[24.,.0,GREY]],18)
	horizontal(fill+Y*14.,Vector3(115.,11.,26.),7.,ZINC,METAL,2.,2)
	roll(fill,Y,[[23.,.0],[23.,29.,"996438"],[26.,29.,"bd9450"],[26.,.0,"d7ae66"]],14)
	pin(-X*461.-Y*190.,-Y,19.,25.,DARK,BAKELITE,10)
	bolt(Vector3(-461.,-214.,.0),-Y,19.,RUST,false)
	plaque(Vector3(173.,210.6,.0),X*153.,Z*43.,11,PALE_TIN,2.1)
	plaque(Vector3(-273.,210.7,.0),X*139.,Z*39.,10,ZINC,2.)

func lines():
	start(962.,Vector3(138.,633.,-1681.))
	for s in [-1.,1.]:
		var h=727. if s<.0 else 488.
		var p=Vector3(279.*s,h,-1992.)
		elbow([p-Z*11.,p+Z*129.,p+Z*213.+Y*48.,p+Z*248.+Y*53.-X*s*125.,p+Z*319.-X*s*142.],28.,GRAPHITE,RUBBER,12)
		for d in [22.,98.]:
			cuff(p+Z*d,Z,31.,13.)
			bolt(p+Z*d+Y*30.,Y,6.,BRUSH,false)
		roll(p,Z,[[-20.,.0],[-20.,41.,DARK],[-7.,41.,GREY],[6.,36.,BRUSH],[10.,34.,DARK],[10.,.0,DARK]],15)
		cuff(p+Z*298.+Y*17.-X*s*137.,Vector3(-.193*s,-.542,.818).normalized(),32.,16.)
	elbow([Vector3(377.,726.,-2017.),Vector3(409.,734.,-1980.),Vector3(489.,756.,-1981.),Vector3(612.,760.,-1945.),Vector3(617.,789.,-1633.),Vector3(620.,560.,-1288.)],10.5,"65483a",RUBBER)
	for d in [-1840.,-1701.]:cuff(Vector3(616.,776.+(d+1840.)*.071,d),Z,14.,13.)

# Tyre, dish, stamped lightening holes and bead share one draw.
# The sidewall lettering is unwrapped onto the tyre itself.
func road():
	start(660.,O)
	var tire="28292a"
	var buff="353635"
	var skin="2d2f30"
	var points=[[-86.,189.,tire],[-93.,204.,tire],[-96.,218.,skin],[-99.,221.,tire],[-102.5,268.,buff],
		[-100.,272.,skin],[-99.,285.,tire],[-87.,309.,buff],[-75.,319.,tire],[-49.,322.,skin],
		[49.,322.,tire],[75.,319.,skin],[87.,309.,tire],[99.,285.,buff],[100.,272.,tire],
		[102.5,268.,skin],[99.,221.,buff],[96.,218.,tire],[93.,204.,skin],[86.,189.,tire]]
	var sectors=40
	for k in points.size():
		var a=points[k-1]
		var b=points[k]
		var run=b[0]-a[0]
		var slope=a[1]-b[1]
		for j in range(-5,sectors-5):
			var u=Y.rotated(X,TAU*posmod(j,sectors)/sectors)
			var v=Y.rotated(X,TAU*posmod(j+1,sectors)/sectors)
			var p=X*a[0]+u*a[1];var q=X*a[0]+v*a[1]
			var r=X*b[0]+v*b[1];var h=X*b[0]+u*b[1]
			var na=(X*slope+u*run).normalized()
			var nb=(X*slope+v*run).normalized()
			if k in [4,16] and (j<5 or (j>=15 and j<25)):
				var top=j<5
				var uv=area(12 if top else 13)
				var du=uv.size.x/10.
				var column=j+5 if top else j-15
				# On the opposite face change column order as well as winding.
				var left=uv.position.x+du*(column if (k==4)==top else 9-column)
				var right=left+du
				var lo=uv.position.y;var hi=uv.end.y
				if (k==4)==top:quad(p,q,r,h,na+nb,b[2],SIDE,left,hi,right,lo)
				else:quad(p,q,r,h,na+nb,b[2],SIDE,right,lo,left,hi)
			else:smooth_panel(p,q,r,h,na,nb,nb,na,b[2],RUBBER)
	# Diagonal shoulder blocks, a narrower middle row and two grooves.
	for j in 42:
		var turn=TAU*j/42.
		for s in [-1.,1.]:tread(turn+s*.008,s,j%2)
		var f=Basis(X,turn)
		var mid=Vector3(41.,9.42,40.1)
		block(f.y*325.2,mid,buff,RUBBER,f*Basis(Y,.123 if j%2 else -.123))
	# Deep reverse barrel and the rolled edge of a pressed steel rim.
	var pale="a6a395"
	var shade="474943"
	roll(O,X,[[-91.,185.],[-95.,198.,shade],[-88.,203.,GREY],[-79.,192.,ZINC],
		[77.,192.,GREY],[83.,201.,pale],[94.,199.,BRUSH],[96.,192.,ZINC,PLATING],
		[91.,182.,pale],[74.,176.,pale],[57.,159.,GREY],[43.,159.,shade],
		[31.,173.,DARK],[-73.,176.,shade],[-91.,185.,BRUSH]],40)
	for j in 10:window(j*TAU/10.,pale)
	roll(O,X,[[-57.,.0],[-57.,53.,DARK],[14.,66.,shade],[39.,100.,shade],
		[57.,100.,GREY],[65.,91.,pale],[72.,88.,ZINC],[72.,46.,pale],[77.,42.,GREY],
		[84.,39.,BRUSH],[87.,34.,ZINC,PLATING],[87.,.0,shade]],22)
	for i in 5:
		var p=X*72.+Y.rotated(X,TAU*(i+.19)/5.)*66.
		pin(p-X*2.,X,17.,5.,shade,CASTING,10)
		bolt(p+X*2.,X,12.6,ZINC)
	plaque(X*87.8,-Z*51.,-Y*14.,10,BRUSH)
	var rubber=Y.rotated(X,TAU*.217)
	pin(rubber*170.+X*48.,X,6.,47.,FLAT,RUBBER,8)
	cuff(rubber*170.+X*89.,X,6.5,7.)

func tread(turn,s,odd):
	var row=[]
	# Follow the convex section, including the rounded shoulder. The
	# transverse cuts run progressively off the side rather than floating.
	for part in [[27.,329.,.0,19.],[69.,327.,13.,20.1],[89.,311.3,22.,17.]]:
		var points_=[]
		for j in 4:
			var delta=part[2]+(2.38 if odd else -.91)
			var v=Y.rotated(X,turn+(delta+(-part[3] if j in [0,3] else part[3]))/part[1])
			points_.append(X*s*part[0]+v*(part[1]-(.0 if j<2 else 10.74)))
		row.append(points_)
	var n=Y.rotated(X,turn)
	var right=Z.rotated(X,turn)
	for j in 2:
		var a=row[j];var b=row[j+1]
		for k in 4:
			var dir=[-right,n+X*.76*s*j,right,-n][k]
			quad(a[k-1],b[k-1],b[k],a[k],dir,"343637" if k==1 else "232528",RUBBER)
	for k in [0,2]:
		var a=row[k]
		quad(a[0],a[1],a[2],a[3],X*(s if k else -s),"26282a",RUBBER)

func window(angle,pale):
	# Four edge intervals per sector meet the 40-sided rim. Each sector
	# is a through hole. Only the inner and outer arcs need radial walls.
	var path=[[-2.,96.],[-1.,96.],[.0,96.],[1.,96.],[2.,96.],[2.,130.],
		[2.,164.],[1.,164.],[.0,164.],[-1.,164.],[-2.,164.],[-2.,130.]]
	var rings=[]
	var center=Y.rotated(X,angle)*130.
	for j in 12:
		var r=path[j][1]
		var rim=Y.rotated(X,angle+TAU*path[j][0]/40.)*r
		var theta=TAU*(j-2)/12.
		var hole=Y.rotated(X,angle+.181*sin(theta))*(130.-22.8*cos(theta))
		var ridge=center+(hole-center)*1.169
		var y=57.-.085*(r-96.)
		rings.append([rim+X*y,ridge+X*53.,hole+X*47.,hole+X*37.,rim+X*(y-10.)])
	for j in 12:
		var a=rings[j-1];var b=rings[j]
		quad(a[0],b[0],b[1],a[1],X,pale,METAL)
		quad(a[1],b[1],b[2],a[2],X,GREY,METAL)
		quad(a[2],b[2],b[3],a[3],center+X*47.-a[2],DARK,CASTING)
		quad(a[3],b[3],b[4],a[4],-X,GREY,CASTING)
		if j in [1,2,3,4,7,8,9,10]:
			quad(a[0],a[4],b[4],b[0],center if j>5 else -center,DARK,CASTING)
