extends "res://service_profile.gd"
# Transverse four, short six, round-filter eight and a long twelve.
# The common crank datum leaves room under the stock bonnet braces.
const BANKS={"v6":[3,155.,.53,1,"345655"],"v8":[4,147.,.617,2,"843b2d"],"v12":[6,125.,.49,3,"363f4e"]}
const BURNS="674334"
const DARK_STEEL="424949"
const CAST_GREY="676f6d"
const CAP="c7a551"
const JACK="b69c59"
const VARNISH="693727"
var middle=0.
var half=0.

func model(key):
	if key=="motor_block":
		start(1000.,O)
		middle=-61.
		half=302.
		long_block(true)
		straight_head()
		transmission(true)
		return
	var spec=BANKS[key]
	half=spec[0]*spec[1]*.5
	start(half*2.+268.,O)
	long_block(false)
	for s in [-1.,1.]:slant_head(spec,s)
	intake(spec)
	transmission(false)

func long_block(straight):
	var run=2.*half
	var c=X*middle
	var width=355. if straight else 272.
	# The oil pan, rolled flange, drain, gasket, webbed iron block and
	# gearbox flange sit on the same axis for all four removable units.
	var low=-265. if straight else -259.
	horizontal(c+Y*(low+54.),Vector3(run*.849,108.,width*.835),34.,DARK_STEEL,CASTING,16.,3)
	horizontal(c+Y*(-154.),Vector3(run+22.,27.,width+42.),27.,CAST_GREY,CASTING,5.,3)
	horizontal(c-Y*139.,Vector3(run+6.,8.4,width+34.),22.,FLAT,RUBBER,3.,2)
	horizontal(c-Y*56.,Vector3(run,163.,width),31.,"565e5b",CASTING,13.,3)
	for s in [-1.,1.]:
		for j in 6:
			var x=middle+half*(j*.363-.903)
			bolt(Vector3(x,-168.,s*(width*.5+7.)),-Y,8.,BRUSH,false)
			block(Vector3(x,-62.,s*(width*.5)),Vector3(16.,143.,29.),GREY,CASTING)
		for x in [-.39,.39]:
			pin(Vector3(middle+x*half,-63.,s*(width*.5-1.)),Z*s,23.,4.,DARK_STEEL,CASTING,12)
			pin(Vector3(middle+x*half,-63.,s*(width*.5+2.)),Z*s,18.,4.,"857564",CASTING,12)
		block(c+Vector3(.0,-97.,s*width*.5),Vector3(run*.95,15.,18.),CAST_GREY,CASTING)
	pin(c+Vector3(half*.44,low+38.,width*.4),Z,22.,14.,GREY,CASTING,12)
	bolt(c+Vector3(half*.44,low+38.,width*.4+13.),Z,14.)
	plaque(c+Vector3(.0,-213.,-width*.418-1.),-X*107.,-Y*29.,10,BRUSH,3.2)
	var gear=c-X*half-Y*55.
	roll(gear,-X,[[-18.,.0],[-18.,131.,CAST_GREY],[6.,165.,CAST_GREY],[16.,165.,GREY],[19.,154.,DARK],
		[55.,147.,CAST_GREY],[62.,153.,BRUSH],[75.,153.,ZINC],[76.,132.,DARK_STEEL],
		[92.,126.,GREY],[93.,96.,GRAPHITE],[103.,91.,FLAT],[106.,68.,BRUSH],[111.,58.,DARK_STEEL],[111.,.0,DARK_STEEL]],20,CASTING)
	var extra=26. if straight else 10.5
	pin(gear-X*108.,-X,42.,extra+3.,DARK,METAL,12)
	for j in 8:
		var b=Basis(X,TAU*j/8.)
		block(gear-X*34.+b.y*153.,Vector3(36.,16.,11.),GREY,CASTING,b)
		bolt(gear-X*76.+b.y*140.,-X,8.,ZINC,false)
		if j%2==0:bolt(gear-X*112.+b.y*50.,-X,7.65,BRUSH,false)

func pulley(p,r,unit):
	# Machined step, twin belt grooves and keyed hub face out of the bay.
	var x=X
	var n=18 if r>=70. else 14
	roll(p,x,[[-32.,.0],[-32.,r*.775,DARK],[-20.,r*.899,BRUSH],[-18.,r,ZINC],
		[-13.,r,GREY],[-11.,r*.943,FLAT],[10.,r*.943,DARK],[12.,r,GREY],[18.,r,ZINC],
		[21.,r*.927,BRUSH,PLATING],[21.,r*.764,DARK_STEEL],[12.,r*.71,DARK],[12.,r*.454,DARK],
		[25.,r*.412,BRUSH],[25.,.0,CAST_GREY]],n)
	bolt(p+X*25.,X,18. if unit==0 else 12.,JACK if unit==1 else ZINC)
	if unit==0:
		for i in 5:pin(p+X*11.+Y.rotated(X,i*TAU/5.)*r*.57,X,7.,2.8,FLAT,CASTING,7)

func transmission(straight):
	var origin=X*(middle+half)
	var reach=210. if straight else 100.
	var axis=origin+X*reach
	roll(origin-Y*53.,X,[[-18.,.0],[-18.,119.,GREY],[14.,127.,CAST_GREY],[24.,127.,BRUSH],
		[reach-42.,114.,CAST_GREY],[reach-35.,119.,DARK_STEEL],[reach-28.,119.,GREY],[reach-27.,67.,DARK],[reach-25.,.0,DARK]],17,CASTING)
	var centers=[[-53.,0.,88.],[23.,183.,50.],[78.,-132.,52.]]
	if straight:centers=[[-53.,.0,88.],[-63.,-258.,54.],[115.,-91.,48.],[48.,143.,47.]]
	var contour=PackedVector2Array()
	for i in centers.size():
		var c=centers[i]
		var p=axis+Vector3(.0,c[0],c[1])
		var r=c[2]
		if i==1:
			alternator(p,straight)
		elif i>=2:
			roll(p,X,[[-reach-12.,.0],[-reach-12.,59.,DARK_STEEL],[-54.,67.,CAST_GREY],[-47.,72.,GREY],[-35.,72.,GREY],[-35.,39.,DARK],[-24.,33.,DARK],[-24.,.0,GREY]],13,CASTING)
			for j in 4:bolt(p-X*34.+Y.rotated(X,TAU*j/4.)*56.,X,6.,ZINC,false)
		pulley(p,r,i)
		for j in 24:contour.append(Vector2(p.y,p.z)+Vector2.from_angle(TAU*j/24.)*(r*.998))
	# An external tangent run around the pulleys. Broad, flat rubber belt
	# with two shoulders. The two closing edges are continuous.
	var hull=Geometry2D.convex_hull(contour)
	hull.resize(hull.size()-1)
	if Geometry2D.is_polygon_clockwise(hull):hull.reverse()
	var path=[]
	for i in hull.size():
		var at=hull[i]
		var d=(hull[(i+1)%hull.size()]-hull[i-1]).normalized()
		var outer=Vector3(.0,d.y,-d.x)
		var p=axis+Vector3(.0,at.x,at.y)
		path.append([p-X*11.,p+X*11.,p+X*11.+outer*6.4,p-X*11.+outer*6.4])
	for i in path.size():
		var a=path[i-1];var b=path[i]
		var out=X.cross(a[0]-b[0]).normalized()
		for j in 4:quad(a[j-1],a[j],b[j],b[j-1],[-X,-out,X,out][j],GRAPHITE if j in [0,2] else FLAT,RUBBER)
	if straight:
		# Accessory shaft retains the long inline unit's outer datum.
		pin(axis+Vector3(31.,-63.,-258.),X,18.,18.,JACK,PLATING,8)

func alternator(p,straight):
	var len_=186. if straight else 117.
	roll(p,X,[[-len_,.0],[-len_,56.,DARK],[-len_+8.,71.,BRUSH],[-len_+21.,76.,ZINC],[-len_+26.,70.,DARK],
		[-61.,70.,DARK],[-56.,78.,GREY],[-43.,78.,BRUSH],[-36.,68.,GREY],[-31.,42.,DARK_STEEL],[-25.,.0,DARK]],16,CASTING)
	for i in 12:
		var b=Basis(X,TAU*i/12.)
		block(p-X*(len_*.5+16.)+b.y*71.,Vector3(len_-72.,12.,12.),ZINC,METAL,b)
		if i%3==1:bolt(p-X*39.+b.y*67.,X,6.2,ZINC,false)
	if straight:
		round_box(p+Vector3(-197.,-15.,79.),Vector3(81.,68.,92.),17.,DARK_STEEL,CASTING,7.,2)
		bolt(p+Vector3(-199.,19.,75.),Y,12.)
		block(p+Vector3(-102.,-7.,114.),Vector3(114.,34.,77.),CAST_GREY,CASTING,Basis(X,-.183))
	var sign_= -1. if straight else 1.
	block(p-X*(len_*.5+24.)-Z*sign_*83.,Vector3(len_*.67,44.,84.),CAST_GREY,CASTING)
	elbow([p-X*len_,p-X*(len_+43.),p-X*(len_+77.)+Y*68.-Z*sign_*64.],5.6,VARNISH,RUBBER,7)

func screw_cap(p):
	roll(p,Y,[[-6.,.0],[-6.,40.,DARK],[3.,40.,GREY],[5.,36.,FLAT],[12.,36.,GRAPHITE],[18.,31.,DARK],[18.,.0,GRAPHITE]],16,BAKELITE)
	horizontal(p+Y*20.,Vector3(59.,10.,15.),5.,JACK,BAKELITE,2.34,2)

func straight_head():
	var color="36564e"
	var c=X*middle
	# Black head seal, cover rail, faded enamel, zinc longitudinal ribs.
	horizontal(c+Y*45.,Vector3(634.,61.,411.),27.,BRUSH,CASTING,7.,3)
	horizontal(c+Y*80.,Vector3(621.,12.,406.),26.,FLAT,RUBBER,4.,2)
	horizontal(c+Y*118.,Vector3(592.,82.,365.),31.,ZINC,CASTING,9.,3)
	horizontal(c+Y*158.,Vector3(603.,20.,331.),26.,DARK,CASTING,4.,3)
	horizontal(c+Y*170.,Vector3(601.,17.,319.),26.,CAST_GREY,METAL,4.,3)
	horizontal(c+Y*194.,Vector3(566.,60.,273.),38.,color,PAINT,16.,4)
	horizontal(c+Y*222.,Vector3(527.,12.,179.),28.,color,PAINT,4.,3)
	for side_ in [-1.,1.]:
		for i in 5:bolt(Vector3(-334.+i*136.,176.,142.*side_),Y,10.)
		for i in 2:
			var d=side_*(45.+i*15.)
			horizontal(Vector3(-6.,228.,d),Vector3(348.,8.,7.5),3.,BRUSH,METAL,1.53,1)
	plaque(Vector3(-3.,230.,.0),X*250.,Z*58.,6,BRUSH,4.)
	screw_cap(Vector3(-261.,228.,.0))
	for j in 4:
		var x=-291.+j*137.
		# Long insulated leads feed the distributor on the timing end.
		var p=Vector3(x,207.,-105.)
		pin(p,Y,16.,28.,FLAT,RUBBER,11)
		cuff(p+Y*20.,Y,17.,6.,DARK)
		elbow([p+Y*23.,Vector3(x,250.,-113.),Vector3(x+27.,243.,-165.-j*11.),
			Vector3(217.+j*8.,190.-j*8.,-190.-j*14.),Vector3(253.,128.,-176.+j*23.)],6.47,VARNISH,RUBBER,7)
		# S-bend from each exhaust port into the common collector.
		round_box(Vector3(x,108.,181.),Vector3(119.,84.,31.),21.,GREY,CASTING,6.,2)
		for side_ in [-1.,1.]:bolt(Vector3(x+side_*47.,117.,195.),Z,8.,BRUSH,false)
		tubular([Vector3(x,104.,181.),Vector3(x,103.,228.),Vector3(x,82.,278.),
			Vector3(x,46.,310.),Vector3(x,1.,323.),Vector3(x*.951,-51.,309.),Vector3(x*.874,-96.,269.)],37.,BURNS,OXIDE,10)
		cuff(Vector3(x,99.,218.),Vector3(.0,-.124,.992).normalized(),42.,12.,RUST)
		tubular([Vector3(x,95.,-159.),Vector3(x,110.,-224.),Vector3(x,78.,-258.)],29.,GREY,CASTING,9)
	var collector=Vector3(-63.,-99.,273.)
	roll(collector,X,[[-265.,.0],[-265.,35.,RUST],[-228.,52.,RUST],[213.,52.,BURNS],[234.,49.,RUST],[238.,.0,RUST]],13,OXIDE)
	for s in [-1.,1.]:
		cuff(collector+X*(s*198.),X,54.,16.,"5c493d")
		pin(collector+X*(238. if s>0. else -265.),X*s,23.,4.,"463b35",CASTING,10)
	elbow([collector-X*52.,collector-X*58.-Y*55.,collector-X*85.-Y*91.+Z*51.],40.,BURNS,OXIDE,10)
	cuff(collector-X*80.-Y*86.+Z*44.,Vector3(-.33,-.55,.767).normalized(),51.,17.,CAST_GREY)
	# Inlet box and bellows sit behind the cover in the mounted view.
	horizontal(Vector3(-107.,68.,-258.),Vector3(477.,116.,143.),29.,DARK_STEEL,CASTING,13.,3)
	horizontal(Vector3(-107.,129.,-258.),Vector3(485.,19.,146.),26.,CAST_GREY,METAL,5.,2)
	horizontal(Vector3(-107.,149.,-258.),Vector3(462.,27.,123.),18.,DARK,BAKELITE,6.,2)
	for i in 11:
		block(Vector3(-291.+i*36.,163.,-258.),Vector3(10.,12.,89.),CAST_GREY,CASTING)
	plaque(Vector3(-106.,113.,-331.6),-X*139.,-Y*36.,10,BRUSH,8.)
	tubular([Vector3(-323.,73.,-251.),Vector3(-383.,73.,-251.),Vector3(-421.,75.,-236.),
		Vector3(-439.,74.,-204.),Vector3(-439.,74.,-112.),Vector3(-407.,62.,-72.)],48.,GRAPHITE,RUBBER,12)
	for k in 5:cuff(Vector3(-439.,74.,-196.+k*17.),Z,51.,8.,DARK)
	cuff(Vector3(-439.,74.,-120.),Z,54.,13.)
	roll(Vector3(252.,117.,-142.),Y,[[-47.,.0],[-47.,62.,BRUSH],[1.,61.,GREY],[11.,63.,FLAT],[26.,60.,DARK],[32.,54.,GRAPHITE],[32.,.0,GRAPHITE]],13,BAKELITE)
	for j in 4:pin(Vector3(252.,144.,-176.+j*23.),Y,10.,18.,DARK,RUBBER,7)
	dipstick(Vector3(213.,52.,222.),131.)

func dipstick(p,length_):
	pin(p,Y,6.8,length_,BRUSH,METAL,9)
	pin(p+Y*(length_-30.),Y,10.,21.,JACK,BAKELITE,9)
	roll(p+Y*(length_+13.),X,[[-4.,12.8],[-4.,21.,CAP],[4.,21.,CAP],[4.,12.8,JACK],[-4.,12.8,JACK]],13,BAKELITE)

func slant_head(spec,s):
	var n=spec[0]
	var pitch=spec[1]
	var f=Basis(X,s*spec[2])
	var mark=spec[3]
	var color=spec[4]
	var width=half*2.
	var offset=Vector3(s*5.,-.5,s*82.)
	var p=Transform3D(f,offset)
	stamp=p
	horizontal(Y*26.,Vector3(width,155.,189.),24.,CAST_GREY,CASTING,9.,2)
	horizontal(Y*87.,Vector3(width+13.,21.,213.),16.,DARK_STEEL,CASTING,5.,2)
	horizontal(Y*112.,Vector3(width+7.,43.,211.),19.,BRUSH,CASTING,8.,2)
	horizontal(Y*137.,Vector3(width+7.,13.,198.),15.,FLAT,RUBBER,3.,2)
	horizontal(Y*147.,Vector3(width+17.,13.,203.),18.,GREY,METAL,3.,2)
	horizontal(Y*174.,Vector3(width+1.,54.,177.),26.,color,PAINT,14.,3)
	horizontal(Y*198.,Vector3(width-32.,17.,121.),18.,color,PAINT,6.,2)
	var plaque_pos=Vector3(28.*s,207.9,-4.*s)
	plaque(plaque_pos,X*s*(width*.466),Z*s*(width*.109),6+mark,BRUSH,3.34)
	for side_ in [-1.,1.]:
		for k in n+1:
			var x=lerpf(27.-half,half-27.,float(k)/n)
			bolt(Vector3(x,154.,side_*90.),Y,8.,ZINC,false)
		var rib_pos=Vector3(.0,202.,side_*58.)
		horizontal(rib_pos,Vector3(width-74.,8.3,8.),3.,BRUSH,METAL,1.21,1)
	if s>0.:screw_cap(Vector3(71.-half,205.,.0))
	else:
		for i in 3:
			horizontal(Vector3(half-54.-i*16.,207.,.0),Vector3(8.,4.,76.),3.,GREY,METAL,1.21,1)
	# Insulating comb keeps the cable ends on the timing cover.
	round_box(Vector3(half-8.,172.,s*89.),Vector3(26.,39.,26.),6.,GRAPHITE,BAKELITE,2.,2)
	bolt(Vector3(half-8.,192.,s*89.),Y,6.1,BRUSH,false)
	# Spark plug boots and separate leads run alongside the cover lip.
	for j in n:
		var x=pitch*(j+.5)-half
		var plug=Vector3(x,111.,s*100.)
		pin(plug,Z*s,10.,21.,CERAMIC,CHINA,8)
		pin(plug+Z*s*15.,Z*s,13.,18.,FLAT,RUBBER,8)
		tubular([plug+Z*s*29.,plug+Z*s*43.+Y*10.,Vector3(x,147.,120.*s),Vector3(x+17.,169.,104.*s),
			Vector3(x+27.,180.,(92.-j*1.61)*s),Vector3(half-6.,184.-j*1.21,(92.-j*1.21)*s)],5.27,VARNISH if mark==2 else GRAPHITE,RUBBER,6)
		# Runner plates below the ignition rail.
		round_box(Vector3(x,42.,100.*s),Vector3(97.,72.,17.),16.,GREY,CASTING,4.5,2)
		for side_ in [-1.,1.]:bolt(Vector3(x+39.*side_,55.,108.*s),Z*s,6.45,BRUSH,false)
	stamp=ID
	# Primary tubes curve around the cylinder banks. Small variations
	# bring the end pairs together before the collector.
	for j in n:
		var x=pitch*(j+.5)-half
		var q=p*Vector3(x,42.,100.*s)
		var target=Vector3(x*.844,-146.,s*216.)
		tubular([q,q+f.z*s*42.,Vector3(q.x,-31.,s*263.),Vector3(q.x,-68.,s*276.),
			Vector3(q.x*.961,-109.,s*266.),target],26.3,BURNS,OXIDE,9)
		cuff(q+f.z*s*24.,f.z*s,30.,9.,RUST)
		var feed=p*Vector3(x,103.,-74.*s)
		tubular([feed,Vector3(feed.x,151.,s*64.),Vector3(feed.x,168.,s*46.),Vector3(feed.x,176.,s*13.)],23.8,BRUSH,CASTING,8)
	var c=Vector3(.0,-144.,216.*s)
	roll(c,X,[[-half*.89,.0],[-half*.89,42.,RUST],[half*.81,42.,BURNS],[half*.87,33.,RUST],[half*.89,.0,RUST]],12,OXIDE)
	cuff(c-X*half*.816,X,47.,21.,GREY)
	cuff(c+X*half*.707,X,46.,14.,GREY)
	tubular([c-X*half*.56,c-X*half*.64-Y*33.,c-X*half*.83-Y*55.-Z*41.*s],32.,RUST,OXIDE,9)
	roll(Vector3(half-18.,99.,180.*s),Y,[[-26.,.0],[-26.,29.,FLAT],[8.,31.,GRAPHITE],[15.,23.,DARK],[15.,.0,FLAT]],10,BAKELITE)

func intake(spec):
	var type_=spec[3]
	var top=Vector3(.0,182.,.0)
	horizontal(Y*146.,Vector3(half*1.92,57.,98.),20.,DARK_STEEL,CASTING,11.,2)
	if type_==1:
		# Cast six-port plenum with the harness to the rear bank.
		horizontal(Vector3(-18.,205.,.0),Vector3(367.,76.,142.),28.,BRUSH,CASTING,14.,3)
		horizontal(Vector3(-18.,235.,.0),Vector3(326.,19.,136.),21.,GREY,METAL,5.,2)
		for i in 6:
			horizontal(Vector3(-148.+i*49.,238.,.0),Vector3(35.,29.,112.),13.,ZINC,CASTING,7.,2)
		for i in [-1.,1.]:
			for side_ in [-1.,1.]:bolt(Vector3(-18.+169.*i,243.,49.*side_),Y,7.16,ZINC,false)
		tubular([Vector3(124.,202.,.0),Vector3(201.,202.,.0),Vector3(231.,189.,-23.),
			Vector3(251.,162.,-65.),Vector3(258.,112.,-119.)],46.,FLAT,RUBBER,13)
		for i in 3:cuff(Vector3(162.+i*15.,202.,.0),X,49.,7.,BRUSH if i==0 else DARK)
	elif type_==2:
		# A pressed circular air cleaner, separate housing and mesh belt.
		roll(top,Y,[[-45.,.0],[-45.,69.,CAST_GREY],[-8.,69.,DARK_STEEL],[2.,103.,GREY],[18.,156.,GRAPHITE],
			[24.,166.,GREY],[28.,166.,BRUSH],[28.,154.,FLAT],[59.,154.,GREY,FIN],[59.,164.,DARK],
			[63.,168.,BRUSH],[68.,165.,ZINC],[71.,154.,BRUSH],[71.,144.,DARK],
			[78.,130.,spec[4],PAINT],[78.,106.,spec[4],PAINT],[82.,101.,spec[4],PAINT],
			[82.,45.,spec[4],PAINT],[72.,35.,DARK],[72.,.0,GREY]],32)
		bolt(top+Y*73.,Y,20.,JACK)
		roll(top+X*145.+Y*40.,X,[[-46.,.0],[-46.,34.,DARK],[51.,37.,GRAPHITE],[96.,27.,DARK],[132.,27.,DARK],
			[132.,22.,GREY],[121.,21.,FLAT],[103.,.0,VOID]],12,BAKELITE)
		cuff(top+X*215.+Y*40.,X,37.,11.)
	else:
		# Two long plenums with six visibly separate cast ribs per side.
		for s in [-1.,1.]:
			var p=top+Z*52.*s+Y*32.
			horizontal(p,Vector3(half*2.-61.,74.,89.),26.,CAST_GREY,CASTING,15.,3)
			horizontal(p+Y*32.,Vector3(half*2.-79.,21.,91.),19.,DARK_STEEL,CASTING,6.,3)
			for i in 6:
				var x=(i-2.5)*106.
				horizontal(p+Vector3(x,43.,.0),Vector3(83.,13.,81.),12.,BRUSH,METAL,3.,2)
				for side_ in [-1.,1.]:
					block(p+Vector3(x+21.*side_,49.,.0),Vector3(14.,6.,64.),ZINC,METAL)
			tubular([p+X*303.,p+X*367.,p+X*396.-Y*17.+Z*19.*s,
				p+X*414.-Y*53.+Z*57.*s,p+X*412.-Y*101.+Z*76.*s],34.,GRAPHITE,RUBBER,12)
			cuff(p+X*348.,X,38.,16.)
		for x in [-247.,247.]:
			block(Vector3(x,249.,.0),Vector3(23.,19.,116.),DARK_STEEL,CASTING)
		horizontal(Y*258.,Vector3(551.,22.,28.),9.,"997237",METAL,4.,2)
		for s in [-1.,1.]:bolt(X*s*246.+Y*269.,Y,7.,BRUSH,false)
	dipstick(Vector3(half-68.,-31.,247.),116.)
