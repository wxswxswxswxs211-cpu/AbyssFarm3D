extends "res://bay_profile.gd"
# The back wall holds three copies of the steelwork. Load modules and
# the shipping cases are separate meshes, with their own distance steps.
const DECK=[278.,1308.,2378.,3508.]
const COLUMNS=[-1845.,-615.,615.,1845.]
const RAIL="9f5834"
const COLUMN="345458"
const LIFT="8f4032"
const PUTTY="c5b89d"
const RIM="2a3230"

func model(key):
	match key:
		"bay_rack":rack()
		"bay_cases":consignment()
		"bay_chests":chests()
		"bay_barrel":drum()
		"bay_coils":coils()
		"bay_lift":lift()

func rack():
	start(5360.,Y*1812.)
	# Six C-section posts on steel feet, low impact guards and diagonal
	# ties in both directions. Clear deck at the original crate heights.
	for x in [-2590.,0.,2590.]:
		for s in [-1.,1.]:
			var foot=Vector3(x,0.,s*619.)
			block(foot+Y*12.,Vector3(173.,24.,175.),SEAT,METAL)
			block(foot+Y*1800.,Vector3(102.,3576.,102.),COLUMN)
			for sign_ in [-1.,1.]:
				block(foot+Vector3(43.*sign_,1800.,s*58.),Vector3(17.,3576.,16.),SEA)
			block(foot+Y*154.+Z*s*72.,Vector3(124.,264.,11.),BAND_PAINT,HAZARD)
			for h in DECK:
				pin(foot+Vector3(0.,h-50.,s*51.),Z*s,13.,9.,ZINC,METAL)
		for i in 3:
			var t=1.-float(i%2)*2.
			strap(Vector3(x,DECK[i],t*578.),Vector3(x,DECK[i+1]-55.,-t*578.),38.,38.,SEAT)
	for s in [-1.,1.]:
		strap(Vector3(s*2547.,242.,-649.),Vector3(39.*s,3458.,-649.),51.,17.,SEAT)
		strap(Vector3(s*2547.,3458.,-672.),Vector3(39.*s,242.,-672.),51.,17.,GREY)
		for i in 4:
			var h=DECK[i]
			var p=Vector3(1295.*s,h,0.)
			block(p-Y*16.,Vector3(2498.,32.,1130.),"967758",GRAIN)
			for t in [-1.,1.]:
				var edge=p+Vector3(0.,-57.,t*608.)
				block(edge,Vector3(2492.,114.,91.),RAIL)
				block(edge+Z*t*47.+Y*42.,Vector3(2492.,12.,6.),"b06b40")
				for x in [-1192.,1192.]:
					block(edge+Vector3(x,.0,55.*t),Vector3(107.,114.,19.),SEAT,METAL)
			if (s>0 and i<2) or (s<0 and i>=2):
				tag(p+Vector3(622.*s,-59.,659.),210.,89.,21+i,ID.basis,SEAT,8.)
			for x in [-584.,584.]:
				block(p+Vector3(x,-54.,.0),Vector3(43.,42.,1130.),SEAT,METAL)

func parcel(at,dim,tint,idx,turn):
	var prev=stamp
	stamp*=Transform3D(Basis(Y,turn),at)
	var c=Y*dim.y*.5
	block(c,dim,tint,CLOTH)
	var seam=Vector3(dim.x*.047,dim.y,.0)
	block(seam,Vector3(53.,4.,dim.z+1.),"a78659",CLOTH)
	block(seam+Vector3(0.,-43.,dim.z*.5),Vector3(53.,85.,4.),"987049",CLOTH)
	for j in [-1.,1.]:
		var band=Color("393a30") if idx<0 else Color("66644d")
		var end=X*dim.x*.331*j
		block(c+end+Vector3(0.,dim.y*.313,dim.z*.5+3.),Vector3(23.,43.,5.),SEAT,METAL)
		block(end+Y*(dim.y+2.),Vector3(17.,3.,dim.z+3.),band,RUBBER)
		for s in [-1.,1.]:
			block(c+end+Z*s*dim.z*.5,Vector3(17.,dim.y,4.),band,RUBBER)
	if idx>=0:tag(c+Vector3(-dim.x*.101,dim.y*.041,dim.z*.5+3.),minf(178.,dim.x*.421),minf(77.,dim.x*.187),idx,ID.basis,PLASTER,4.)
	stamp=prev

func consignment():
	start(1024.,Y*356.)
	parcel(Vector3(-261.,0.,13.),Vector3(474.,387.,684.),"a17f5b",22,.039)
	parcel(Vector3(236.,0.,-36.),Vector3(448.,387.,712.),"886745",24,-.018)
	parcel(Vector3(-88.,390.,-78.),Vector3(689.,233.,509.),"a68d69",21,.084)

func trunk(p,dim,tint,idx,turn):
	var prev=stamp
	stamp*=Transform3D(Basis(Y,turn),p)
	var face=dim.z*.5
	var width=dim.x*.5
	var h=dim.y
	block(Y*h*.5,dim,tint)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var post=Vector3(x*(width-29.),h*.5,z*(face-6.))
			block(post,Vector3(56.,h,23.),SEAT,METAL)
	block(Y*(h-72.),Vector3(dim.x+12.,19.,dim.z+15.),RIM,METAL)
	block(Y*(h-15.),Vector3(dim.x+14.,30.,dim.z+17.),tint)
	for x in [-1.,1.]:
		var latch=Vector3(width*.65*x,h-85.,face+13.)
		block(latch,Vector3(49.,112.,16.),GREY,METAL)
		block(latch+Z*14.-Y*24.,Vector3(38.,69.,23.),BRUSH,METAL)
		pin(latch-X*31.+Y*10.+Z*17.,X,9.,62.,SEAT,METAL)
		var side=Vector3(width*x,h*.502,.0)
		block(side,Vector3(38.,99.,195.),DARK,METAL)
		block(side+X*x*25.,Vector3(25.,30.,155.),GREY,METAL)
	tag(Vector3(.0,h*.417,face+4.),247.,99.,idx,ID.basis,SEAT,6.)
	stamp=prev

func chests():
	start(1050.,Y*336.)
	trunk(Vector3(.0,.0,-12.),Vector3(985.,387.,691.),"5b6250",27,.0)
	trunk(Vector3(-48.,387.,-41.),Vector3(746.,273.,577.),"615b43",25,-.056)

func drum():
	start(884.,Y*438.)
	var paint="374f60"
	# Folded seams, rolled ribs, inset head and two screw bungs.
	roll(O,Y,[[0.,0.],[0.,281.,DARK],[11.,293.,SEAT],[22.,293.,SEAT],[31.,284.,paint],[272.,284.,paint],[284.,295.,paint],[298.,295.,paint],[311.,284.,paint],[572.,284.,PUTTY],[584.,295.,paint],[598.,295.,paint],[610.,284.,paint],[841.,284.,paint],[852.,293.,GREY],[868.,293.,SEAT],[875.,285.,paint],[875.,275.,paint],[853.,270.,paint],[853.,0.,paint]],20,PAINT)
	tag(Vector3(0.,443.,286.),281.,118.,26,ID.basis,PUTTY,44.)
	for s in [-1.,1.]:
		var bung=Vector3(162.*s,853.,-67.*s)
		var r=32. if s>0. else 21.
		pin(bung,Y,r,12.,GREY,METAL,10)
		pin(bung+Y*12.,Y,r*.72,6.,BAKED,PAINT)

func coils():
	start(1120.,Y*364.)
	# Bound lengths of steel tube in a low timber cradle.
	for s in [-1.,1.]:
		var p=Z*s*337.
		block(p+Y*38.,Vector3(1021.,76.,69.),PLANED,GRAIN)
		for t in [-1.,1.]:block(p+Vector3(472.*t,160.,0.),Vector3(69.,304.,72.),"967253",SAWN)
	for i in 6:
		var p=Vector3((i%3-1)*246.+(i/3)*66.,198.+(i/3)*236.,(i%3-1)*20.)
		roll(p,Z,[[-476.,.0],[-476.,119.,DARK],[468.,119.,GREY],[481.,116.,BRUSH],[481.,98.,ZINC],[347.,98.,DARK],[321.,.0,FLAT]],10)
	for s in [-1.,1.]:
		var x=411.*s+32.
		strap(Vector3(x,42.,-371.),Vector3(x,436.,-371.),33.,6.,HOSE,RUBBER)
		strap(Vector3(x,42.,371.),Vector3(x,436.,371.),33.,6.,HOSE,RUBBER)
		for z in [-371.,371.]:
			strap(Vector3(x,436.,z),Vector3(x*.787,556.,z),34.,6.,HOSE,RUBBER)
		strap(Vector3(x*.787,556.,-371.),Vector3(x*.787,556.,371.),6.,34.,HOSE,RUBBER)

func arm(base,stop):
	# A level, telescoping arm. This is the lowered position, with both
	# the pad and the inner tube below the underside of the parked car.
	var delta=stop-base
	var turn=Basis(Quaternion(X,delta.normalized()))
	var mid=base+delta*.348
	block(mid,Vector3(delta.length()*.674,91.,117.),"b48735",PAINT,turn)
	block(base+delta*.811,Vector3(delta.length()*.398,66.,86.),SEAT,METAL,turn)
	block(base+delta*.676,Vector3(52.,102.,127.),DARK,METAL,turn)
	roll(stop,Y,[[-34.,.0],[-34.,72.,SEAT],[29.,72.,RAIL],[31.,57.,SEAT],[42.,57.,GREY],[43.,86.,DARK],[57.,86.,BLACK,RUBBER],[57.,.0,BLACK,RUBBER]],10)
	pin(base-Y*49.,Y,82.,103.,RAIL,PAINT,10)
	bolt(base+Y*53.,Y,28.,DARK,false)

func lift():
	start(5060.,Y*1580.)
	# Overhead balance beam, clearance trip wire and return pipes.
	for h in [2968.,3162.]:
		block(Y*h,Vector3(4550.,32.,348.),LIFT)
	block(Y*3064.,Vector3(4470.,175.,231.),RED_LEAD)
	block(Vector3(0.,3082.,123.),Vector3(2784.,130.,24.),PUTTY)
	tag(Vector3(0.,3082.,139.),300.,126.,27,ID.basis,GREY,6.)
	for s in [-1.,1.]:
		var p=X*s*2100.
		pad(p+Y*17.,Vector3(421.,34.,522.),SEAT,METAL,5.)
		for x in [-161.,161.]:
			for z in [-204.,204.]:bolt(p+Vector3(x,34.,z),Y,23.,ZINC,false)
		# Folded C channel, ram and guide bars between the flanges.
		block(p+Vector3(s*103.,1502.,.0),Vector3(51.,2958.,312.),RED_LEAD)
		for z in [-1.,1.]:
			block(p+Vector3(.0,1507.,z*143.),Vector3(241.,2956.,49.),LIFT)
			block(p+Vector3(-s*113.,1507.,z*121.),Vector3(32.,2932.,53.),"71362b")
			block(p+Vector3(-s*132.,1500.,z*105.),Vector3(9.,2900.,27.),BRUSH,PLATING)
			for y in [2894.,729.]:bolt(p+Vector3(-s*82.,y,z*167.),Z*z,17.,GREY,false)
			block(p+Vector3(.0,501.,z*172.),Vector3(226.,762.,12.),BAND_PAINT,HAZARD)
			block(p+Vector3(.0,2060.,z*169.),Vector3(214.,1464.,11.),REPAINT)
		pin(p+Y*31.,Y,68.,1679.,GREY,METAL,10)
		pin(p+Y*1681.,Y,73.,81.,SEAT,METAL,10)
		pin(p+Y*1762.,Y,38.,1225.,BRUSH,PLATING,10)
		pad(p+Y*99.-X*s*169.,Vector3(97.,166.,444.),LIFT,PAINT,5.)
		block(p+Vector3(-s*165.,386.,.0),Vector3(74.,472.,294.),SEAT,METAL)
		pin(p+Vector3(-s*142.,106.,.0),X*s,58.,141.,ZINC,METAL)
		# In local coordinates of the same rotated chassis as quay_lane.
		for t in [-1.,1.]:
			var pad_at=Vector3(s*635.,81.,t*566.).rotated(Y,-.31)
			arm(Vector3(s*1862.,81.,t*129.),pad_at)
		for t in [-1.,1.]:
			var wall=p+Vector3(0.,2817.,t*171.)
			var prev=stamp
			stamp*=Transform3D(Basis(Y,PI if s<0 else 0.),wall)
			sheet([[-423.,143.],[-115.,-233.],[-38.,-233.],[-38.,157.]],-11.,11.,LIFT,PAINT,4.)
			stamp=prev
		strap(Vector3(s*1680.,2964.,57.),Vector3(s*1680.,2738.,57.),42.,16.,GREY)
		pin(Vector3(s*1672.,2744.,57.),X*s,29.,22.,SEAT,METAL)
		block(p+Vector3(.0,2699.,179.),Vector3(198.,212.,16.),RIM)
		for y in [2653.,2750.]:bolt(p+Vector3(54.*s,y,189.),Z,15.,GREY,false)
		body_hose(s)
	pin(Vector3(-1675.,2744.,57.),X,16.,3350.,BAND_PAINT,PAINT,8)
	elbow([Vector3(-2149.,2651.,-161.),Vector3(-2131.,3191.,-100.),Vector3(2359.,3194.,-112.),Vector3(2371.,2117.,-136.)],12.,BLACK,RUBBER,7)
	lift_motor(X*2100.)
	tag(Vector3(-2100.,1377.,184.),189.,216.,12,ID.basis,SEAT,16.)
	tag(Vector3(-2100.,2458.,186.),192.,96.,3,ID.basis,SEAT,16.)

func body_hose(s):
	var prev=stamp
	stamp*=Transform3D(Basis(Y,PI if s<0. else .0),X*s*2100.)
	elbow([Vector3(137.,242.,103.),Vector3(203.,307.,109.),Vector3(211.,782.,94.),Vector3(151.,883.,37.),Vector3(146.,1395.,-51.)],13.,BLACK,RUBBER,7)
	for y in [314.,755.]:block(Vector3(161.,y,106.),Vector3(101.,31.,46.),LIFT)
	stamp=prev

func lift_motor(p):
	var prev=stamp
	stamp*=Transform3D(ID.basis,p)
	# Reservoir, filler cap, pump and motor housing on the end post.
	block(Vector3(228.,1663.,.0),Vector3(262.,63.,316.),LIFT)
	roll(Vector3(256.,1057.,.0),Y,[[.0,.0],[.0,82.,SEAT],[28.,108.,DARK],[564.,108.,"534f3c"],[593.,111.,SEAT],[626.,111.,DARK],[626.,.0,SEAT]],12)
	block(Vector3(256.,1338.,104.),Vector3(26.,283.,17.),PUTTY,CLOTH)
	pin(Vector3(327.,1696.,86.),Y,31.,47.,BAKED,PAINT,8)
	roll(Vector3(223.,1691.,.0),Y,[[.0,.0],[.0,136.,SEAT],[42.,136.,BLACK],[55.,104.,SEAT],[304.,104.,DARK],[326.,114.,GREY],[385.,114.,DARK],[411.,87.,DARK],[411.,.0,SEAT]],12)
	for i in 8:
		var turn=Basis(Y,i*PI*.25)
		block(Vector3(223.,1861.,.0)+turn*X*105.,Vector3(24.,225.,14.),GREY,METAL,turn)
	elbow([Vector3(302.,1811.,54.),Vector3(381.,1739.,53.),Vector3(389.,1547.,.0),Vector3(333.,1482.,-19.)],13.,HOSE,RUBBER,7)
	# Down/up pendant, tell-tale and an emergency push button.
	round_box(Vector3(31.,1429.,214.),Vector3(251.,506.,117.),20.,RIM,PAINT,4.,2)
	block(Vector3(31.,1434.,275.),Vector3(217.,451.,11.),"b49a54")
	for i in 2:
		var center=Vector3(31.,1566.-108.*i,282.)
		pin(center,Z,45.,15.,SEAT,METAL,10)
		pin(center+Z*15.,Z,35.,15.,"272827",RUBBER,10)
		for s in [-1.,1.]:
			strap(center+Z*31.+Y*(11.-22.*i),center+Z*31.+Vector3(s*18.,-11.+22.*i,0.),6.,3.,ENAMEL)
	pin(Vector3(31.,1300.,281.),Z,61.,17.,RIM,METAL,12)
	pin(Vector3(31.,1300.,298.),Z,46.,28.,"ad3025",PAINT,12)
	tag(Vector3(0.,1924.,183.),174.,192.,11,ID.basis,SEAT,11.)
	elbow([Vector3(64.,1665.,201.),Vector3(72.,1744.,196.),Vector3(189.,1781.,145.),Vector3(196.,1795.,78.)],12.,HOSE,RUBBER,6)
	stamp=prev
