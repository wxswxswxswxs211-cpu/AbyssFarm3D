extends "res://port_rooms.gd"
# Ground level of the 12 x 7 m forecourt shop. The inside edge of the
# forecourt faces +Z; the open loading door is on the service yard side.
const FLOOR=.103
const FRONT=-8.08
const REAR=-14.90
# x, depth, length. The pickups and physical shelving share these centres.
const ISLANDS=[Vector3(2.24,-10.89,2.27),Vector3(2.65,-11.94,1.92),Vector3(2.02,-10.28,1.53)]
const SHELF_Y=1.141
var ochre
var china
var canopy
var lath
var roof
var floor_tile
var stripe
var side=1.
var variant=0
var number=0

static func scheme(index):return posmod(index*7+1,3)
static func hand(index):return 1. if index%2 else -1.
static func desk_depth(style):return -10.91 if style==0 else -10.695 if style==1 else -11.31

func furnish(props,index):
	p=props;z=p.zone
	number=index
	side=hand(index)
	variant=scheme(index)
	medical=false
	palette()
	fascia=z.coating(["34615e","883f32","42576a"][variant])
	paint=z.coating(["8aa59b","b58664","7d9090"][variant],"oil")
	ochre=z.coating("c59949")
	china=z.coating("e6dfca")
	canopy=z.coating(["c5b88e","dbc59a","bdc4b5"][variant])
	lath=z.coating("895b40","veneer")
	roof=z.coating("dad3bd","perforated")
	floor_tile=z.coating(["b7b3a2","c4b89c","b1b9b3"][variant],"lino")
	stripe=z.coating("c29350")
	shell()
	shopfront()
	checkout()
	fittings()
	var shelf=ISLANDS[variant]
	island(shelf.x*side,shelf.y,shelf.z)
	if variant==2:
		p.prop("Box_wood",Vector3(2.67*side,FLOOR,-12.05),.50,.13)
	backroom()
	wear()

func shell():
	box(0.,.057,-11.51,11.81,.092,6.83,floor_tile,"stone")
	box(0.,3.101,-10.85,12.54,.236,9.02,roof,"metal")
	box(0.,3.27,-10.85,12.63,.11,9.15,iron)
	box(0.,3.366,-10.85,12.66,.098,9.18,snow)
	for s in [-1.,1.]:
		var x=5.904*s
		box(x,1.513,-11.484,.192,3.024,6.651,slab,"stone")
		box(x-s*.115,1.51,-11.49,.048,2.94,6.601,plaster)
		box(x-s*.143,.571,-11.49,.041,.941,6.57,paint)
		box(x-s*.17,1.046,-11.49,.047,.056,6.571,fascia)
		box(x-s*.17,.174,-11.49,.052,.145,6.57,iron)
	# Rear door is cut from the wall, not painted on top of a collider.
	var rear=3.51*side
	for seg in [[-5.81,-4.27],[-2.75,5.81]]:
		var x=-(seg[0]+seg[1])*.5*side
		var width=seg[1]-seg[0]
		box(x,1.505,REAR,width,3.01,.2,slab,"stone")
		box(x,1.573,-14.78,width,2.95,.049,plaster)
		box(x,.573,-14.745,width,.948,.033,paint)
		box(x,1.05,-14.721,width,.049,.043,fascia)
	box(rear,2.69,REAR,1.52,.69,.202,slab,"stone")
	for s in [-1.,1.]:box(rear+.72*s,1.17,REAR,.08,2.35,.253,iron,"metal")
	box(rear,2.316,REAR,1.404,.072,.255,iron)
	box(rear,.036,-15.16,1.77,.087,.57,slab,"stone")
	box(rear,2.54,-14.742,1.07,.26,.072,fascia)
	p.sign_text("ВЫХОД",Vector3(rear,2.533,-14.694),.167)
	# Open steel door leaves an unobstructed 1.36 m unloading path.
	var edge=rear+.739*side
	box(edge,1.177,-15.623,.104,2.276,1.342,fascia,"metal")
	for y in [.56,1.616]:
		box(edge-.066*side,y,-15.617,.044,.862,1.121,paint)
	box(edge-.119*side,1.122,-16.157,.156,.081,.166,trim)
	box(rear,2.62,-15.42,2.368,.11,1.101,iron)
	for i in [-1.,1.]:
		p.strut(Vector3(rear+i*.976,2.152,-15.024),Vector3(rear+i*.976,2.61,-15.83),.054,iron)

func shopfront():
	# Sheet metal wraps the eave, caps and column shoes. Window mullions
	# coincide with real glazed openings and the exterior drip ledge.
	for s in [-1.,1.]:
		var x=s*3.429
		box(x,.5,FRONT,5.142,1.,.18,plaster,"stone")
		box(x,2.733,FRONT,5.142,.535,.18,plaster,"stone")
		for strip in [[1.151,.588],[5.438,1.12]]:
			box(strip[0]*s,1.732,FRONT,strip[1],1.465,.181,plaster,"stone")
		box(x,.513,-7.95,5.146,.858,.101,fascia)
		box(x,.159,-7.889,5.154,.315,.061,iron)
		box(x,.786,-7.896,5.138,.038,.017,stripe)
		for i in 5:box(s*(1.692+.85*i),.534,-7.883,.022,.414,.037,paint)
		var mid=3.161*s
		box(mid,1.727,FRONT,3.444,1.486,.022,window,"glass")
		for y in [1.008,2.122,2.46]:
			box(mid,y,-8.028,3.499,.075,.182,iron)
			box(mid,y+.012,-7.932,3.479,.032,.027,trim)
		for j in 5:
			var mull=mid+.85*(j-2)
			box(mull,1.732,-8.034,.078,1.418,.162,iron)
			box(mull,1.748,-7.947,.039,1.406,.029,trim)
		box(mid,.976,-7.918,3.621,.089,.413,slab)
		box(mid,.939,-7.713,3.641,.049,.058,iron)
		box(mid,1.239,-7.983,3.44,.088,.028,fascia)
		box(mid,1.297,-7.983,3.44,.018,.028,ochre)
		box(s*.815,1.211,FRONT,.113,2.432,.329,iron,"metal")
		box(s*.878,1.246,-7.898,.043,2.27,.062,trim)
		box(s*5.857,1.468,-6.713,.122,2.936,.131,iron,"metal")
		box(s*5.857,.341,-6.713,.224,.68,.236,ochre)
		for y in [.18,.432]:box(s*5.857,y,-6.713,.228,.093,.24,ink)
		p.strut(Vector3(5.857*s,2.514,-6.713),Vector3(5.857*s,2.981,-7.499),.07,iron)
		box(s*6.267,3.053,-10.857,.127,.363,9.062,canopy)
	box(.0,2.664,FRONT,1.716,.681,.188,plaster,"stone")
	box(.0,2.358,FRONT,1.756,.121,.32,iron)
	box(.0,.12,-8.976,1.55,.034,1.222,ink)
	for i in 6:box(0.,.139,-9.394+i*.166,1.479,.006,.024,iron)
	box(0.,3.061,-6.276,12.724,.421,.163,canopy)
	box(0.,2.856,-6.237,12.747,.062,.187,fascia)
	box(0.,3.286,-6.298,12.784,.064,.196,iron)
	for i in [-2,-1,1,2]:box(i*2.53,3.065,-6.173,.047,.363,.095,trim)
	box(0.,3.293,-6.103,4.338,.761,.214,ink)
	box(0.,3.318,-5.984,4.234,.67,.052,fascia)
	for y in [3.004,3.645]:box(0.,y,-5.945,4.227,.039,.055,trim)
	p.sign_text("МАГАЗИН",Vector3(0.,3.309,-5.934),.514,"f2e5c2")
	box(0.,2.935,-7.19,1.576,.113,.258,iron)
	for x in [-.752,.752]:box(x,2.86,-7.19,.074,.099,.263,trim)
	box(0.,2.867,-7.164,1.451,.079,.142,glow)
	p.lamp(Vector3(0,2.58,-7.03),"f6d8a9",4.18,1.52)
	for s in [-1.,1.]:
		var x=s*5.432
		box(x,1.782,-7.963,.652,.786,.121,iron)
		box(x,1.782,-7.886,.593,.713,.053,fascia if s<0. else ochre)
		p.sign_text("АЗС" if s<0. else "24",Vector3(x,1.918,-7.845),.181)
		p.sign_text("%02d"%number if s<0. else "ЧАСА",Vector3(x,1.651,-7.845),.215 if s<0. else .123)

func checkout():
	# Till operator faces both the door and the centre shelves. Staff pass
	# between the far side and the backroom without using the customer lane.
	var x=-2.38*side
	var d=desk_depth(variant)
	box(x,.54,d,2.62,.872,.79,fascia,"wood")
	box(x,.998,d,2.712,.085,.881,lath,"wood")
	box(x,.973,d+.447,2.735,.052,.041,china)
	box(x,.201,d+.404,2.563,.161,.061,iron)
	for j in 5:
		var a=x+(j-2)*.495
		box(a,.604,d+.405,.451,.55,.028,paint)
		box(a,.624,d+.427,.408,.052,.023,fascia)
	box(x-1.164*side,.497,d-.891,.465,.786,1.056,paint,"wood")
	box(x-1.164*side,.923,d-.928,.561,.085,1.187,lath,"wood")
	var reg=x+.44*side
	box(reg,1.137,d,.594,.192,.445,iron)
	box(reg,1.251,d-.088,.543,.105,.277,trim)
	box(reg,1.371,d-.159,.507,.193,.148,china)
	box(reg,1.379,d-.076,.39,.101,.032,ink)
	for i in 5:box(reg-.193+.098*i,1.241,d+.126,.066,.026,.088,ink)
	p.prop("desk_phone",Vector3(x-.765*side,1.042,d-.063),.134,.21*side,false)
	p.prop("paper_stack",Vector3(x+.971*side,1.044,d-.081),.057,-.122,false)
	p.prop("conference_chair",Vector3(x-.11*side,FLOOR,d-1.032),.908,PI+.19*side,false)
	box(x,2.344,d,1.429,.351,.079,fascia)
	box(x,2.151,d,1.446,.036,.107,ochre)
	p.sign_text("КАССА",Vector3(x,2.346,d+.051),.22)
	for s in [-1.,1.]:box(x+s*.566,2.745,d,.024,.478,.027,iron)
	box(-4.219*side,.434,-8.671,1.062,.669,.77,lath,"wood")
	for s in [-1.,1.]:box((-4.219+s*.403)*side,.748,-8.671,.049,.132,.81,iron)
	p.prop("Box",Vector3(-4.273*side,.771,-8.703),.262,-.26,false)

func island(x,d,length):
	# One collision hull behind the lips. The recessed centre panel leaves
	# two real shelves, each 38 cm deep, underneath the top display.
	p.block(Vector3(x,(SHELF_Y+FLOOR)*.5,d),Vector3(.955,SHELF_Y-FLOOR,length+.091))
	box(x,.663,d,.102,.994,length,paint)
	box(x,.197,d,.857,.188,length+.018,iron)
	for s in [-1.,1.]:
		for k in [-1.,0.,1.]:
			box(x+s*.074,.692,d+k*(length*.5-.116),.058,.867,.054,iron)
	for j in 3:
		var y=.365+j*.372
		box(x,y,d,.934,.064,length+.064,china)
		for s in [-1.,1.]:
			box(x+s*.457,y-.013,d,.042,.073,length+.067,fascia)
			for l in 3:
				var z0=d+length*(l-1)*.28
				box(x+s*.486,y,z0,.016,.046,.129,trim)
				if j==2:continue
				var code=posmod(l*3+number+j*2+int(s),7)
				if code<2:continue
				for item in 1+code%2:
					var h=.16+.021*posmod(code+item,5)
					var dz=z0+(.09-item*.176 if code%2 else .0)
					var wrap=[lath,ochre,canopy,fascia,paint][(code+item)%5]
					var center=x+s*(.255+.028*(code%3))
					box(center,y+.032+h*.5,dz,.194,h,.151,wrap)
					box(center+s*.098,y+.032+h*.52,dz,.011,h*.36,.113,china)
					box(center+s*.051,y+.034+h,dz,.035,.012,.154,iron)
	for sign_side in [-1.,1.]:
		var beyond=d+(length*.5+.036)*sign_side
		box(x,.711,beyond,.877,.954,.047,fascia)
		box(x,.862,beyond+.032*sign_side,.641,.298,.023,ochre)
		box(x,.551,beyond+.029*sign_side,.785,.034,.026,trim)
	p.sign_text("В ДОРОГУ",Vector3(x,.863,d+length*.5+.087),.089)
	bundles(Vector3(x,SHELF_Y,d-length*.19),0,6)
	bundles(Vector3(x,SHELF_Y,d+length*.213),1,4)

func bundles(at,style,n):
	# Bound paper, returnable cartons and sealed packets, not fake bottles.
	for i in n:
		var x=at.x+.215*(i%3-1)+.019*(i/3)
		var d=at.z-.21*(i/3)
		var h=.129+.043*((i+number+style)%3)
		var base=[canopy,lath,paint,wood][(style*3+i/3)%4]
		box(x,at.y+h*.5,d,.196,h,.182,base)
		box(x,at.y+h*.55,d+.091,.148,h*.465,.012,china)
		box(x,at.y+h*.55,d+.102,.095,.016,.008,fascia)
		box(x,at.y+h+.004,d,.041,.011,.187,ochre)

func fittings():
	# Lit drinks case on the long wall, repaired kick panels and prices.
	var x=5.363*side
	var d=-10.071 if variant!=1 else -11.396
	box(x,1.147,d,.808,2.086,2.262,iron,"metal")
	box(x-.41*side,1.214,d,.046,1.584,2.174,ink)
	for i in 3:
		var pos=d+(i-1)*.704
		box(x-.451*side,1.183,pos,.053,1.519,.673,trim)
		box(x-.484*side,1.183,pos,.022,1.429,.593,fascia)
		for j in 4:
			box(x-.501*side,.638+j*.304,pos,.022,.04,.595,paint)
		box(x-.525*side,1.188,pos+.223,.053,.376,.044,china)
	box(x-.441*side,2.08,d,.168,.209,2.198,fascia)
	p.sign_text("НАПИТКИ",Vector3(x-.541*side,2.073,d),.17,"ece0bb",-side*PI*.5)
	for j in 3:box(x-.423*side,.209+j*.057,d,.049,.021,1.907,ink)
	var x2=-5.421*side
	for j in 2:
		var z0=-10.091-j*2.306
		p.block(Vector3(x2+side*.165,1.078,z0),Vector3(.813,1.944,2.23))
		box(x2-side*.146,1.078,z0,.056,1.944,2.23,iron)
		box(x2+side*.172,.215,z0,.694,.21,2.218,ink)
		for rim in [-1.,1.]:
			box(x2+side*.171,1.078,z0+rim*1.096,.754,1.943,.051,iron)
		box(x2+side*.164,2.046,z0,.803,.076,2.255,fascia)
		for i in 4:
			var y=.33+i*.443
			box(x2+side*.197,y,z0,.716,.051,2.219,wood)
			box(x2+side*.559,y-.011,z0,.03,.054,2.213,trim)
			for k in 3:
				if (j+i+k+number)%4==0:continue
				var at=z0+.612*(k-1)
				box(x2+side*.358,y+.159,at,.355,.267,.499,canopy if (i+j+k)%2 else lath)
				box(x2+side*.546,y+.165,at,.026,.149,.306,paint)
	for s in [-1.,1.]:
		var xlight=s*2.591
		box(xlight,2.917,-10.894,2.141,.125,.371,iron)
		for t in [-1.,1.]:box(xlight,2.845,-10.894+t*.1,1.986,.051,.081,glow)
		task_light(Vector3(xlight,2.55,-10.945))
	p.prop("Conditioner",Vector3(6.248,2.41,-11.1),.483,PI*.5,false)

func backroom():
	var x=-2.354*side
	box(x,1.354,-13.152,3.036,2.552,.128,paint,"stone")
	box(x,1.062,-13.064,3.063,.067,.076,fascia)
	box(x,2.359,-13.059,2.194,.391,.073,fascia)
	p.sign_text("СМЕНА  %02d"%[1+posmod(number,29)],Vector3(x,2.368,-13.012),.22)
	box(x,1.644,-13.051,2.052,.821,.059,wood)
	for i in 4:
		var nx=x+(i-1.5)*.453
		box(nx,1.654+i*.015,-13.007,.371,.592,.033,china if i!=2 else canopy)
		for k in 4:box(nx,1.842-.083*k,-12.981,.238 if k!=3 else .131,.022,.026,iron)
	p.prop("Metal_cabinet_1",Vector3(-5.04*side,FLOOR,-14.318),1.837)
	p.prop("Box_wood",Vector3(-3.617*side,FLOOR,-14.087),.599,-.145)
	p.prop("Bags_1",Vector3(-3.627*side,.709,-14.086),.354,.321,false)
	box(.673*side,.559,-14.263,2.312,.909,.824,paint,"metal")
	box(.673*side,1.048,-14.263,2.367,.07,.94,lath)
	p.prop("Box",Vector3(1.221*side,1.085,-14.252),.361,.169,false)
	p.prop("paper_stack",Vector3(-.178*side,1.084,-14.121),.073,-.123,false)
	box(.618*side,1.698,-14.569,2.26,.059,.371,wood)
	bundles(Vector3(.555*side,1.73,-14.486),1,3)
	for i in 2:
		p.prop("Box_wood",Vector3(5.142*side,FLOOR,-14.142+1.139*i),.586+.071*i,-.114+.217*i)
	box(5.211*side,.52,-16.419,1.609,1.041,1.594,lath,"wood")
	for i in 3:box(5.211*side,.104+i*.422,-16.415,1.661,.086,1.629,iron)
	box(-2.315*side,2.722,-14.686,1.626,.166,.178,glow)
	p.lamp(Vector3(.43,2.62,-13.99),"f6cc93",4.14,.78)

func wear():
	# Narrow runoff paths and a few chipped panel joints. The wall is intact.
	for s in [-1.,1.]:
		var x=s*6.039
		box(x,1.435,-8.761,.121,2.871,.125,iron)
		for y in [.454,1.646,2.648]:box(x,y,-8.761,.162,.064,.17,trim)
		p.strut(Vector3(x,2.81,-8.761),Vector3(x+.183*s,3.225,-8.815),.108,iron)
		for j in 4+variant:
			var px=s*(1.285+fposmod(j*1.435+number*.413,4.558))
			var d=.056+.031*((number+j)%5)
			box(px,.77-d*.5,-7.892,.019+.012*(j%3),d,.023,rust if j%3==1 else paint)
		for i in 3:
			var pos=s*(4.892+i*.056)
			var h=.117+.077*posmod(i+number,3)
			box(pos,2.837-h*.5,-7.981,.039,h,.026,slab)
