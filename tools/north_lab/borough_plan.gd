extends RefCounted

# Local east follows the through street. Lots face their nearest lane.
# No building coordinates or meshes are imported from any other game.
const P=preload("res://coast_plan.gd")
const Flats=preload("res://port_blocks.gd")
const DISTRICTS=[23,24,25,26,27,28,29,30]
const TITLES={
	23:"椴木老街   ·   糕点铺 / 药房 / 旅社",
	24:"雪松南街   ·   诊所 / 五金店 / 小食堂",
	25:"松溪汽修街   ·   商店 / 警务室 / 修车行",
	26:"灰岩工棚   ·   工具房 / 医务点",
	27:"石桥农贸街   ·   农产品店 / 面包房",
	28:"榆林北巷   ·   果品店 / 村医",
	29:"高岭林场   ·   林务站 / 炉边食堂",
	30:"渔火渡口   ·   渔具铺 / 鲜鱼馆"
}
# Key, street seat, quarter turn, frontage and depth. Shop doors are
# inset into actual openings. The setback leaves room for a loading apron.
const SHOPS={
	23:[["bakery",-62,-17,0,14,10],["pharmacy",28,-18,0,12,11],["hotel",63,20,2,23,16],["market",-154,20,2,21,15],["post",-29,18,2,12,11]],
	24:[["hardware",-91,72,2,15,11],["canteen",55,72,2,16,12]],
	25:[["grocer",28,19,2,18,13],["watch",-118,-18,0,16,12],["workshop",142,-21,0,23,15],["bar",-32,-17,0,15,11],["aid",-116,17,2,12,10]],
	26:[["quarry",-38,-19,0,18,12],["aid",28,17,2,12,11]],
	27:[["farm",-21,17,2,17,11],["bakery",48,-18,0,14,10]],
	28:[["fruit",13,-17,0,15,10],["medic",-54,18,2,12,11]],
	29:[["ranger",43,-19,0,16,12],["canteen",54,18,2,16,11]],
	30:[["tackle",-57,-17,0,13,10],["fish",-27,18,2,16,11]]
}
# A longitudinal service street, courts and alleys. Each pair of ends is
# in the local map's X/Z basis, half-width in metres. Roads remain clear.
const ROADS={
	23:[[-202,-73,190,-73,3.4],[-206,67,199,67,3.1],[-119,-134,-119,128,3.4],[0,-113,0,77,3.5],[114,-126,114,132,3.4],[-192,-120,161,-120,2.27],[114,116,194,116,2.57]],
	24:[[-185,-101,187,-101,2.88],[-193,56,173,56,3.32],[-167,-131,-167,98,3.3],[167,-108,167,108,3.2],[-109,113,138,113,2.48],[97,56,97,113,2.8]],
	25:[[-193,-55,204,-55,2.8],[-186,80,198,80,3.16],[-68,-134,-68,129,3.18],[92,-124,92,133,3.38],[-178,-120,-178,17,3.2],[-175,-114,153,-114,2.77],[186,-55,186,86,3.39],[-180,116,93,116,2.67]],
	26:[[-101,-60,98,-60,2.49],[-74,-65,-74,60,2.81],[65,-62,65,45,2.86],[-100,56,100,56,2.61]],
	27:[[-113,-54,101,-54,2.28],[-79,-57,-79,72,2.59],[16,-57,16,64,2.33],[-76,53,108,53,2.29]],
	28:[[-96,-53,67,-53,2.33],[-23,-79,-23,52,2.47],[-98,55,73,55,2.19],[57,-54,57,68,2.21]],
	29:[[11,-59,106,-59,2.51],[85,-62,85,69,2.65],[-38,55,106,55,2.53],[-95,-65,-95,74,2.36]],
	30:[[-103,-52,44,-52,2.37],[-78,-55,-78,53,2.56],[10,-56,10,46,2.78],[-76,46,58,46,2.46],[0,0,77,0,3.46]]
}
# Current through roads at 24 keep their clinic, flats, playground and
# two bus stops. New rows step back from those existing yards.
const TERRACES={
	23:[[4,-92,-42,1],[6,-62,-44,1],[7,-30,-45,1],[1,42,-44,1],[5,79,-44,1],[0,148,-27,1],[4,184,-29,1],
		[5,-85,35,3],[6,-58,34,3],[7,21,38,3],[4,148,32,3],[6,183,33,3],[5,48,-98,1],[4,-46,-96,1]],
	24:[[5,-94,-129,1],[7,-60,-128,1],[6,35,-124,1],[4,68,-126,1],[5,121,85,3],[6,-136,84,3]],
	25:[[1,-151,36,3],[5,-112,45,3],[7,-86,45,3],[4,-29,27,3],[6,2,33,3],[5,31,48,3],[7,64,36,3],
		[4,-138,-86,1],[6,-112,-88,1],[7,-88,-85,1],[6,6,-87,1],[5,36,-88,1],[4,69,-88,1],[5,112,28,3],[7,145,29,3]]
}
const CLEAR=Rect2(-155,-90,311,144)
const U=Vector3.UP
static var plans={}
var index:int
var center:Vector2
var angle:float
var town:bool
var lanes=[]
var lots=[]
var stores=[]
var flats=[]
var footprints=[]
var trees=[]
var front=[]
var basis:Basis
var title:String
var restricted=[]
var reserves=[]
var outside=Rect2()
var heights={}
var verge=[]
var rows=[]
var yard_boxes=[]
var yards=[]
var stops=[]
var parking=[]
var plan_map:Texture2D
var lane_paint=PackedVector4Array()
var apron_paint=PackedVector4Array()

static func fetch(n:int):
	if not plans.has(n):
		var plan=new()
		plan.work(n)
		plans[n]=plan
	return plans[n]

func work(n:int):
	P.setup()
	index=n
	center=Vector2(P.SITES[n][2],P.SITES[n][3])
	angle=atan(3./7.) if n==30 else .0
	town=n<=25
	basis=Basis(U,-angle)
	title=TITLES[n]
	outside=Rect2(-214.,-154.,428.,308.) if town else Rect2(-115.,-84.,230.,168.)
	if n==30:outside=Rect2(-109.,-68.,202.,136.)
	if n==24:restricted.append(CLEAR)
	# Leave arrival points and the front of each house open.
	for row in ROADS[n]:
		var lo=Vector2(row[0],row[1])
		var span=Vector2(row[2],row[3])-lo
		var rect=Rect2(lo,span).abs().grow(row[4])
		lanes.append(rect)
		lane_paint.append(Vector4(rect.get_center().x,rect.get_center().y,rect.size.x*.5,rect.size.y*.5))
		reserves.append(rect.grow(2.37))
	for row in SHOPS[n]:
		var p=Vector2(row[1],row[2])
		var lot=make_lot(row[0],p,row[3],Vector2(row[4],row[5]),true)
		assert(allowed(lot,1.21),"Service frontage obstructed: "+str(n)+" "+row[0])
		add(lot)
		stores.append(lot)
		var c=lot.entry+lot.front*3.28
		apron_paint.append(Vector4(c.x,c.y,lot.dim.x*.485,4.526))
	assert(lanes.size()<=8 and stores.size()<=5)
	lane_paint.resize(8)
	apron_paint.resize(5)
	for row in TERRACES.get(n,[]):
		apartment(row)
	if n==23:reserves.append(Rect2(-50.,-32.,68.,17.))
	if n==25:reserves.append(Rect2(-51.,55.,72.,20.))
	if n==27:reserves.append(Rect2(-63.,-32.,70.,20.))
	if n==29:reserves.append(Rect2(15.,-39.,47.,12.))
	if n==30:reserves.append(Rect2(21.,10.,55.,20.))
	frontages()
	courtyards()
	lay_verges()
	preload("res://borough_yards.gd").draw_plan(self)
	heights.clear()

func global(at:Vector2)->Vector2:
	return center+at.rotated(angle)

func here(p:Vector3)->Vector2:
	return (Vector2(p.x,p.z)-center).rotated(-angle)

# Identical to the survey diagonal. Share grid elevations only while laying
# out one district. Runtime visits use the actual loaded collider heights.
func point(x:float,z:float)->float:
	var key=Vector2(x,z)
	if not heights.has(key):heights[key]=P.height(x,z)
	return heights[key]

func spot(pt:Vector2)->Vector3:
	var p=global(pt)
	var a=floorf(p.x/P.STEP)*P.STEP
	var b=floorf(p.y/P.STEP)*P.STEP
	var u=(p.x-a)/P.STEP
	var v=(p.y-b)/P.STEP
	var h=point(a,b)*(1.-maxf(u,v))
	h+=point(a+P.STEP,b+P.STEP)*minf(u,v)
	h+=(point(a+P.STEP,b) if u>v else point(a,b+P.STEP))*absf(u-v)
	return Vector3(p.x,h,p.y)

func pose(lot):
	return Transform3D(Basis(U,lot.q*PI*.5),Vector3(lot.at.x,lot.floor,lot.at.y))

func origin_pose():
	return Transform3D(basis,Vector3(center.x,0.,center.y))

func lane_at(p:Vector2)->bool:
	for rect in lanes:
		if rect.has_point(p):return true
	return false

func sheltered(p:Vector3)->bool:
	var q=here(p)
	for lot in stores:
		if lot.rect.has_point(q) and p.y<lot.floor+3.652:return true
	return false

func box_at(q,pad):
	for r in yard_boxes:
		if r.grow(pad).has_point(q):return true
	for r in stops:
		if r.grow(pad).has_point(q):return true
	for span in verge:
		if span.grow(pad).has_point(q):return true
	for old in footprints:
		if old.grow(pad).has_point(q):return true
	for pt in trees:
		if pt.distance_squared_to(q)<(pad+.257)*(pad+.257):return true
	return false

static func turn(q:int)->Vector2:
	return [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][q]

func make_lot(kind:String,at:Vector2,q:int,dim:Vector2,open=false):
	var face=turn(q)
	var rect_size=dim if not q%2 else Vector2(dim.y,dim.x)
	var rect=Rect2(at-rect_size*.5,rect_size)
	var to=at+face*(dim.y*.5)
	var seed_id=absi(hash(Vector3i(index,roundi(at.x),roundi(at.y))))
	return {"type":kind,"at":at,"rect":rect,"front":face,"entry":to,"q":q,"dim":dim,"seed":seed_id,"open":open,
		"path":Rect2(to+face*1.6-Vector2.ONE*1.45,Vector2.ONE*2.9),"floor":.0,"base":.0}

func allowed(lot,spacing:float):
	var r=lot.rect
	if not outside.encloses(r):return false
	for old in restricted:
		if r.grow(.71).intersects(old):return false
	for old in reserves:
		if r.grow(.2).intersects(old):return false
	var bubble=r.grow(spacing)
	for old in footprints:
		if bubble.intersects(old) or lot.path.intersects(old):return false
	for old in front:
		if bubble.intersects(old):return false
	# Check near corners and side midpoints as well as the address. The
	# branch roads in High Ridge and the beach turn cut across the grid.
	for fx in [0.,.5,1.]:
		for fz in [0.,.5,1.]:
			var pt=global(r.position+r.size*Vector2(fx,fz))
			if P.road_sample(pt).x<8.51 or P.RAIL.reserve(pt):return false
			if not town and (absf(pt.x-center.x)>123. or absf(pt.y-center.y)>91.):return false
	return true

func range_y(r:Rect2):
	var low=INF
	var high=-INF
	for fx in [0.,.5,1.]:
		for fz in [0.,.5,1.]:
			var h=spot(r.position+r.size*Vector2(fx,fz)).y
			high=maxf(h,high)
			low=minf(h,low)
	return Vector2(low,high)

func add(lot):
	var bounds=range_y(lot.rect)
	var top=bounds.y
	lot.floor=top+.143
	if lot.open:lot.floor=maxf(top+.063,spot(lot.entry).y+.156)
	lot.base=bounds.x-.23
	lots.append(lot)
	footprints.append(lot.rect)
	front.append(lot.path)

func apartment(row):
	var plates=Flats.plates(row)
	var total=plates[0]
	for r in plates:total=total.merge(r)
	var center_at=Vector2(row[1],row[2])
	var inward=turn(posmod(row[3]-1,4))
	var lot=make_lot("flat",total.get_center(),posmod(row[3]-1,4),total.size)
	lot.rect=total
	lot.entry=center_at+8.5*inward
	lot.path=Rect2(lot.entry+inward*2.-Vector2.ONE*1.52,Vector2.ONE*3.04)
	if not allowed(lot,2.):return
	var bounds=range_y(total)
	if bounds.y-bounds.x>2.48:return
	add(lot)
	flats.append(row+[lot.floor,lot.floor-lot.base])

func frontages():
	var dice=RandomNumberGenerator.new()
	dice.seed=91713+index*643
	# Vary frontage, plot width and facing. Try the busiest road first.
	var aisles=[Rect2(-202. if town else -108.,-5.,404. if town else 216.,10.)]
	if index==29:aisles[0]=Rect2(0.,-5.,109.,10.)
	if index==30:aisles[0]=Rect2(-101.,-5.,168.,10.)
	aisles.append_array(lanes)
	for i in aisles.size():
		var r:Rect2=aisles[i]
		var along_x=r.size.x>r.size.y
		var along=Vector2.RIGHT if along_x else Vector2.DOWN
		var limit=maxf(r.size.x,r.size.y)*.5
		for side in [-1,1]:
			var pos=-limit+7.+dice.randf_range(0.,8.)
			while pos<limit-2.:
				var q=(0 if side<0 else 2) if along_x else (1 if side<0 else 3)
				var turnin=turn(q)
				if (not town and dice.randf()<.36) or (town and dice.randf()<.11):
					pos+=dice.randf_range(13.,27.)
					continue
				var width=dice.randf_range(9.8,16.) if town else dice.randf_range(8.,13.)
				var depth=dice.randf_range(8.3,12.1)
				var kind="cottage"
				var coin=dice.randf()
				if town and coin<.065:
					kind="work";width+=2.
				elif town and coin<.43:
					kind="walkup";width+=3.;depth+=1.
				elif coin<.18 or (index in [26,29] and coin<.32):
					kind="work";width+=2.;depth+=2.2
				elif coin>.72:kind="hip"
				var offset=(11. if i==0 else 7.3)+depth*.5+dice.randf_range(.0,3.86)
				var at=(r.get_center()+along*pos-turnin*offset).snapped(Vector2(.5,.5))
				var lot=make_lot(kind,at,q,Vector2(snappedf(width,.5),snappedf(depth,.5)))
				if allowed(lot,3.36 if town else 8.95):
					var span=range_y(lot.rect)
					if span.y-span.x<1.69:
						add(lot)
						pos+=width+dice.randf_range(6.3 if town else 12.,13. if town else 29.)
						continue
				pos+=3.5+dice.randf_range(1.,3.)

func free_at(p:Vector2,gap:float):
	if not outside.has_point(p):return false
	var test=Rect2(p-Vector2.ONE*gap,Vector2.ONE*gap*2.)
	for r in restricted:
		if test.intersects(r):return false
	for r in reserves:
		if test.intersects(r):return false
	for r in footprints:
		if test.intersects(r):return false
	for r in front:
		if test.intersects(r):return false
	var world=global(p)
	if P.road_sample(world).x<7.5+gap or P.RAIL.reserve(world):return false
	return true

func courtyards():
	# Break up long blank rear walls with service buildings, orchard rows
	# and detached garden plots. Vehicle and pedestrian routes stay open.
	var rng=RandomNumberGenerator.new()
	rng.seed=4311001+index*71
	var extras=[]
	for lot in lots:
		if lot.open or lot.type=="flat":continue
		var dim=Vector2(rng.randf_range(4.1,6.8),rng.randf_range(4.,6.8))
		var offset=lot.at-lot.front*(lot.dim.y*.5+dim.y*.5+rng.randf_range(4.2,9.))
		offset+=Vector2(lot.front.y,-lot.front.x)*rng.randf_range(-6.,6.)
		var lean=make_lot("shed",offset,lot.q,dim)
		if allowed(lean,2.7):
			extras.append(lean)
			footprints.append(lean.rect)
			front.append(lean.path)
	for lean in extras:
		var levels=range_y(lean.rect)
		lean.base=levels.x-.25
		lean.floor=levels.y+.08
		lots.append(lean)
	# Service bays and the main road are kept clear of new planting.
	lay_bays()
	for n in (694 if town else 287):
		var p=outside.position+outside.size*Vector2(rng.randf(),rng.randf())
		if not free_at(p,2.37) or not usable(p,2.36):continue
		var clear=true
		for pt in trees:
			if p.distance_squared_to(pt)<5.71*5.71:clear=false;break
		if clear:trees.append(p)

func usable(p:Vector2,gap:float,strict=true):
	var test=Rect2(p-Vector2.ONE*gap,Vector2.ONE*gap*2.)
	for r in parking:
		if r.grow(.26).intersects(test):return false
	for r in stops:
		if r.grow(.29).intersects(test):return false
	if index==24 and CLEAR.grow(.37).intersects(test):return false
	if not strict:return true
	for r in footprints:
		if r.intersects(test):return false
	for r in lanes:
		if r.grow(.82).intersects(test):return false
	for r in front:
		if r.intersects(test):return false
	return true

func frontage_at(x:float,s:float,wide:float,deep:float):
	var c=Vector2(x,s*(5.277+deep*.5))
	var box=Rect2(c-Vector2(wide,deep)*.5,Vector2(wide,deep))
	if not outside.encloses(box) or (index==24 and CLEAR.intersects(box)):return Rect2()
	for r in lanes:
		if box.grow(2.258).intersects(r):return Rect2()
	for r in stops+parking:
		if box.grow(1.56).intersects(r):return Rect2()
	for r in footprints:
		if box.grow(1.427).intersects(r):return Rect2()
	for lot in stores:
		if absf(lot.at.x-x)<wide*.5+3.182 and s*lot.at.y>.0:return Rect2()
	for offset in [-wide*.5,.0,wide*.5]:
		var p=global(c+Vector2(offset,-s*deep*.5))
		var gap=P.road_sample(p).x
		if gap<5.1 or gap>5.48:return Rect2()
	return box

func lay_bays():
	var radius=200 if town else 94
	var kind=2.704 if town else 2.86
	if index!=24:
		for side in [-1.,1.]:
			for k in 17:
				var offset=floorf(.5*(k+1))*8.39*(1. if k%2 else -1.)
				var site=frontage_at((22.+offset)*side if index!=29 else 16.+absf(offset),side,5.375,3.222)
				if site.size.x>.01:
					stops.append(site)
					break
	for side in [-1.,1.]:
		var capacity=6 if town else 2
		var n=0
		var available=range(-radius+4,radius,11)
		# Distribute spaces among approaches, the centre, and the far
		# exit. A service door always keeps an uninterrupted footpath.
		var pick=RandomNumberGenerator.new()
		pick.seed=214593+index*934+int(side)*212207
		while not available.is_empty():
			var i=available.pop_at(pick.randi_range(0,available.size()-1))
			var x=float(i)+(1.67 if side>0. else .0)
			var cell=frontage_at(x,side,6.314,kind)
			if cell.size.x==.0:continue
			if not town and absf(x)>91.:continue
			parking.append(cell)
			n+=1
			if n>=capacity:break

func lay_verges():
	# Keep planted verges along the main road and at the corners.
	var radius=201 if town else 101
	var dice=RandomNumberGenerator.new()
	dice.seed=439*index+77831
	for side in [-1.,1.]:
		for i in range(-radius,radius,9 if town else 13):
			var pos=Vector2(i+dice.randf_range(-1.472,1.41),side*dice.randf_range(6.339,7.211))
			if not town:pos.y+=side*1.151
			if not usable(pos,.87) or not outside.has_point(pos):continue
			var dist=P.road_sample(global(pos)).x
			if dist<5.667 or dist>8.54:continue
			var skip=false
			for pt in trees:
				if pt.distance_squared_to(pos)<21.:skip=true;break
			for lot in stores:
				if pos.y*lot.at.y>0 and absf(lot.at.x-pos.x)<3.406:skip=true;break
			if not skip:trees.append(pos)
	for lot in lots:
		if lot.open or lot.type in ["walkup","work","shed","flat"]:continue
		if town and lot.seed%4==0:continue
		var crest=lot.entry+lot.front*(2.376 if town else 3.519)
		var u=Vector2(lot.front.y,-lot.front.x)
		var count=clampi(floori(lot.dim.x/3.23),2,8)
		var centre=count/2
		if count>3 and lot.seed%2:centre-=1
		var entrance=(centre+.5)*lot.dim.x/count-lot.dim.x*.5
		var kind=0 if town and lot.seed%3 else 1+lot.seed%3
		for sign_ in [-1.,1.]:
			var a=crest+u*(entrance+sign_*1.34)
			var b=crest+u*(lot.dim.x*.5+(1.31 if town else 2.39))*sign_
			if add_row(a,b,kind) and (not town or lot.seed%2==0):
				var c=b-lot.front*(lot.dim.y+dice.randf_range(1.44,4.226))
				add_row(b,c,kind)

func add_row(a:Vector2,b:Vector2,kind):
	if (a-b).length()<1.67:return false
	var box=Rect2(a,b-a).abs().grow(.118)
	if not outside.encloses(box):return false
	for r in lanes:
		if box.grow(.971).intersects(r):return false
	for r in front+footprints+stops+parking+restricted:
		if box.grow(.231).intersects(r):return false
	for old in verge:
		if box.grow(.162).intersects(old) and not old.grow(.16).has_point(a):return false
	for pt in trees:
		if box.grow(.372).has_point(pt):return false
	for sample in [a,(a+b)*.5,b]:
		if P.road_sample(global(sample)).x<5.669:return false
	verge.append(box)
	rows.append([a,b,kind])
	return true
