extends "res://borough_plan.gd"
# All rectangles are local metres. Buildings, vegetation, save clearance
# and street surfaces consume the same plans; the only absolute Y is ground.
const Port=preload("res://port_layout.gd")
const Yards=preload("res://borough_yards.gd")
const IDS=[20,21]
const WEST=21
const COAST=20
const PROMENADE=Rect2(-214.,-286.,546.,572.)
const STRAITS=[-110.,165.]
const LOCAL=[
	# Name, centre, orientation, width, depth, inhabited-looking storeys.
	["post",-153.,-132.,2,12,11,3],["bakery",77.,-133.,2,14,10,4],
	["canteen",277.,-132.,2,16,12,2],
	["tackle",-57.,131.,0,13,10,2],["market",195.,131.,0,21,15,3]]
const RIDGE=[
	["hotel",-66.,-69.,2,23,16,5],["bar",-98.,-69.,0,15,11,3],
	["grocer",163.,22.,2,18,13,4],["hardware",204.,22.,2,15,11,3],
	["pharmacy",260.,-214.,3,12,11,3]]
static var harbour
var paths=[]
var modules={}
var blocked={}
var city_map:Texture2D
var aprons=[]
var curb=[]
var tree_grates={}
var street_counts={}
var laybys=[]

static func sea():
	if not harbour:
		harbour=new()
		harbour.waterfront()
	return harbour

# Reserve only the actual shop lot for the loot manifest. This keeps game
# startup independent of the number of skyline buildings.
static func trade(n):
	var v=new()
	v.setup_lots(n)
	return v

func setup_lots(n):
	P.setup()
	index=n
	town=true
	angle=0.
	basis=Basis.IDENTITY
	center=Vector2(P.SITES[n][2],P.SITES[n][3])
	for entry in RIDGE if n==WEST else LOCAL:
		var lot=make_lot(entry[0],Vector2(entry[1],entry[2]),entry[3],Vector2(entry[4],entry[5]),true)
		lot.storeys=entry[6]
		lot.city=true
		lot.use="trade"
		add(lot)
		stores.append(lot)
		var front_size=Vector2(entry[4]+1.46,8.6)
		if lot.q%2:front_size=Vector2(front_size.y,front_size.x)
		pave(Rect2(lot.entry+lot.front*3.61-front_size*.5,front_size))
		index_box(lot.rect.grow(2.06))
		index_box(lot.path.grow(1.64))

func pave(r:Rect2):
	paths.append(r)

func index_box(r:Rect2):
	var lo=Vector2i((r.position/24.).floor())
	var hi=Vector2i((r.end/24.).floor())
	for j in range(lo.y,hi.y+1):
		for i in range(lo.x,hi.x+1):
			var k=Vector2i(i,j)
			if not blocked.has(k):blocked[k]=[]
			blocked[k].append(r)

func vacant(r:Rect2):
	var lo=Vector2i((r.position/24.).floor())
	var hi=Vector2i((r.end/24.).floor())
	for j in range(lo.y,hi.y+1):
		for i in range(lo.x,hi.x+1):
			for other in blocked.get(Vector2i(i,j),[]):
				if r.intersects(other):return false
	return true

func protect(r:Rect2):
	index_box(r)
	restricted.append(r)

func lane(r:Rect2,w:float):
	lanes.append(r)
	index_box(r.grow(w))

func on_avenue(r:Rect2):
	var half=r.size*.5
	# A long quay-road, two diagonal highways at the west ridge and the
	# station approach are outside the rectilinear grid of the side streets.
	var world=global(r.get_center())
	if P.road_sample(world).x>=8.1+half.length():return false
	for ix in [-1.,0.,1.]:
		for iz in [-1.,0.,1.]:
			if P.road_sample(world+Vector2(ix,iz)*half).x<8.05:return true
	return false

func candidate(x:float,z:float,q:int,size:Vector2,role:String,level:int,margin:float):
	var at=Vector2(x,z).snapped(Vector2.ONE*.25)
	var s=size if q%2==0 else Vector2(size.y,size.x)
	var rect=Rect2(at-s*.5,s)
	if not outside.grow(-.28).encloses(rect) or not vacant(rect.grow(margin)):return false
	if on_avenue(rect):return false
	var fall=range_y(rect)
	if fall.y-fall.x>1.76 or (role=="depot" and fall.y-fall.x>.68):return false
	var lot=make_lot("work" if role=="depot" else "walkup",at,q,size)
	if not vacant(Rect2(lot.entry+lot.front*.471-Vector2.ONE*.44,Vector2.ONE*.88)):return false
	lot.storeys=level
	lot.use=role
	lot.floor=fall.y+.101
	lot.base=fall.x-.256
	# On steep plots only the uphill or cross-slope approach gains a stoop.
	lot.stoop=lot.floor-spot(lot.entry).y
	if lot.stoop>1.02:return false
	index_box(rect.grow(1.084))
	index_box(lot.path.grow(.251))
	front.append(lot.path)
	footprints.append(rect)
	lots.append(lot)
	pave(rect.grow(.873))
	var entry=Vector2(1.97,4.06)
	if q%2:entry=Vector2(entry.y,entry.x)
	pave(Rect2(lot.entry+lot.front*1.82-entry*.5,entry))
	modules[role]=modules.get(role,0)+1
	return true

func garage_plots(v:Vector2,dir:int,k:int):
	var wide=12. if k%2 else 9.
	if not candidate(v.x,v.y,dir,Vector2(wide,6.12),"depot",1,1.47):
		candidate(v.x,v.y,dir,Vector2(7.73,5.61),"depot",1,1.22)

func ridge(occupied,roads,public_plots,rows,zones,area):
	setup_lots(WEST)
	outside=area
	for r in occupied:protect(r.grow(1.914))
	for r in public_plots:protect(r.grow(1.412))
	for r in [Rect2(181.,-29.,35.,23.),Rect2(-187.,5.,43.,23.)]:
		protect(r)
	for r in roads:lane(r,3.961)
	# Varied side-street frontage. Keep the original slab rows and leave
	# some lawns open all the way through a block for sightlines.
	for j in zones.size()-1:
		for i in rows.size()-1:
			var k=i*23+j*31
			var mid=(zones[j]+zones[j+1])*.5
			var span=rows[i+1]-rows[i]
			var x0=rows[i]
			for sign_ in [-1.,1.]:
				var q=3 if sign_<0. else 1
				var edge=x0 if sign_<0. else x0+span
				var x=edge-sign_*15.17
				if absf(edge)<1.:continue
				var style="arcade" if (i+j+int(sign_))%3==0 else "corner"
				var level=3+posmod(k+int(sign_),3)
				for step in [.0,4.,-4.,8.,-8.]:
					if candidate(x,mid+step,q,Vector2(15.41,10.33),style,level,1.03):break
					if candidate(x,mid+step,q,Vector2(10.74,8.24),style,level-1,1.18):break
			if k%7==3:continue
			# One unbroken service footway per inner court.
			var strip=mid-2.133*signf(sin(float(k)+.4))
			var sg=1 if strip<mid else -1
			for b in range(2 if span<110 else 3):
				var x=x0+31.+b*19.65
				var pos=Vector2(x,strip)
				var q=0 if sg>0 else 2
				if (k+b)%8==3:
					garage_plots(pos,q,k)
					continue
				var chosen=false
				for trial in [.0,3.25,-3.25,7.5,-7.5]:
					if candidate(x+trial,strip,q,Vector2(14.71,8.64),"tenement",2+(b+k)%2,1.04):
						chosen=true;break
					if candidate(x+trial,mid,q,Vector2(10.285,7.61),"brick",2+(b+k)%2,1.013):
						chosen=true;break
				if not chosen and b%2==0:garage_plots(Vector2(x,mid),q,k)
			if absf(x0)>1. and absf(x0+span)>1.:
				pave(Rect2(x0+16.,strip+sg*6.41-1.,span-32.,1.81))
	# Neighbouring rear wings leave a wider gap at some corners along
	# the avenues. Use shallow units next to the original end walls.
	for x in [-287.,-182.,-78.,71.,187.,288.]:
		for y in zones:
			for side in [-1.,1.]:
				for t in [0.,-14.,14.,-28.,28.]:
					if candidate(x+t,y+side*13.62,0 if side<0 else 2,Vector2(11.648,8.798),"arcade",3,1.046):break
	for x in [-71.,-52.,-95.]:pave(Rect2(x-1.5,-87.,3.,31.))
	for x in [160.,167.,204.]:pave(Rect2(x-1.55,6.,3.1,11.))
	finish_plan()

func row_house(row):
	var rect=Flats.plates(row)[0]
	if not outside.encloses(rect) or not vacant(rect.grow(1.632)) or on_avenue(rect):return
	var fall=range_y(rect)
	if fall.y-fall.x>2.16:return
	var lot=make_lot("flat",rect.get_center(),posmod(row[3]-1,4),rect.size)
	lot.use="estate"
	add(lot)
	flats.append(row+[lot.floor,lot.floor-lot.base])
	index_box(rect.grow(1.93))
	index_box(lot.path.grow(.28))
	pave(rect.grow(1.987))

func waterfront():
	setup_lots(COAST)
	outside=PROMENADE
	for row in Flats.WINGS+[Flats.MARKET]:
		for r in Flats.plates(row):protect(r.grow(2.211))
	for r in Flats.approaches():protect(r.grow(.933))
	for i in Port.DOORS.size():
		var r=Port.floor_plan(i)
		protect(Rect2(r.position-center,r.size).grow(4.15))
	# The station plaza, clinic delivery court, market, public square and
	# emergency wing each have their own play space and pedestrian flow.
	for r in [Rect2(-216.,-22.,548.,44.),Rect2(-103.,21.,75.,42.),
			Rect2(26.,-65.,127.,45.),Rect2(-30.,-97.,67.,202.),
			Rect2(37.,18.,115.,39.),Rect2(-277.,-91.,72.,79.),
			Rect2(-224.,142.,7.,52.),Rect2(-214.,-284.,35.,71.)]:
		protect(r)
	for x in STRAITS:lane(Rect2(x-3.43,-267.,6.86,534.),3.5)
	for x in [-211.,-22.,68.,254.,327.]:
		for sign_ in [-1.,1.]:
			if x==68. and sign_<0.:continue
			var v=147. if sign_>0. else -262.
			lane(Rect2(x-2.62,v,5.24,115.),2.153)
	for side in [-1.,1.]:
		lane(Rect2(-211.,151.*side-3.351,538.,6.702),2.672)
		lane(Rect2(-211.,207.*side-2.917,538.,5.834),2.448)
		lane(Rect2(-211.,261.*side-2.642,538.,5.284),2.286)
		# Service lanes lie on the existing court paving.
		var service=Flats.SERVICE_S if side>0. else Flats.SERVICE_N
		lane(Rect2(-214.,service-2.,548.,4.),1.86)
		var inward=0 if side<0. else 2
		var outward=2-inward
		# Alternate the older concrete estate with low attached streets.
		for k in 9:
			var x=-182.+k*60.
			var depth=226. if k in [0,1,4,5,7] else 186.
			row_house([4+posmod(k*3+int(side),4),x,depth*side,3 if side>0 else 1])
		# Rebuild side streets from the destinations outwards.
		for x in STRAITS:
			for flank in [-1.,1.]:
				var px=x+flank*14.25
				for depth in [36.,57.,91.,116.,133.,167.,188.,224.,243.]:
					candidate(px,depth*side,1 if flank<0 else 3,Vector2(14.125,10.22),"corner",3+posmod(roundi(x+depth),3),1.25)
		for depth in [130.,169.,190.,224.,244.,275.]:
			var row_no=roundi(depth*.5)
			var dir=outward if depth in [130.,190.,244.] else inward
			var x=-200.+fposmod(row_no*9.,10.)
			while x<326.:
				var k=absi(hash(Vector2i(row_no,roundi(x*side))))
				var width=12.+(k%9)*.91
				var use="arcade" if depth<=169. and k%4==0 else "tenement" if k%3 else "brick"
				var level=2+k%3 if depth>=244. else 3+(k/11)%3
				var py=side*(depth+((k/127)%4-2)*.665)
				var picked=false
				for offset in [.0,-2.5,2.5]:
					if candidate(x+offset,py,dir,Vector2(width,9.46+(k%4)*.613),use,level,1.457):
						picked=true;break
				if picked:x+=width+3.17+(k%4)*.67
				else:x+=11.715
		# Retain parallel routes to the main street as well as gaps
		# between taller wings. The last buildings here are low garages.
		for line in [58.,88.,111.]:
			for col in range(25):
				var x=-202.+col*21.88+sin(line+col)*2.69
				var q=outward if line==58. else inward
				var pos=Vector2(x,side*line)
				if (col+int(line))%6==0 and line!=111.:garage_plots(pos,q,col)
				else:candidate(pos.x,pos.y,q,Vector2(14.31,9.43),"brick" if col%3 else "arcade",2+(col%2),1.182)
	finish_plan()
	plant_coast()

func lane_at(pt:Vector2)->bool:
	if super.lane_at(pt):return true
	for r in laybys:
		if r.has_point(pt):return true
	return false

func finish_plan():
	for b in preload("res://city_passage.gd").bays(self):laybys.append(b.rect)
	for lot in lots:
		if not lot.open:continue
		var start=lot.entry+lot.front*1.821
		pave(Rect2(start-Vector2.ONE*1.7,Vector2.ONE*3.4))
	# Material groups belong to the building that would use them.
	var rng=RandomNumberGenerator.new()
	rng.seed=7711141+index
	for lot in lots:
		var side=lot.front
		var x=Vector2(side.y,-side.x)
		var k=lot.seed
		var half=lot.dim.x*.5
		var alignment=1. if k%2 else -1.
		var back=lot.at-side*(lot.dim.y*.5+1.921)
		var supply=lot.use in ["trade","arcade","depot"]
		if supply or rng.randf()<.38:
			var category="returns" if supply and k%4!=1 else "bins"
			var spot_=back+x*half*.254*alignment
			Yards.mark(self,category,spot_,(lot.q+2)%4,Vector2(3.26,2.18),k)
		if lot.use=="depot":continue
		if lot.open:continue
		var where=lot.entry+x*(half*.67)*alignment+side*1.288
		if k%4==1:Yards.mark(self,"notices",where,lot.q,Vector2(1.28,.54),k)
		elif k%3==0:Yards.mark(self,"bench",where,lot.q,Vector2(2.196,1.084),k)
		if k%3==2 and supply:
			Yards.mark(self,"cage",back-x*half*.636*alignment,(lot.q+2)%4,Vector2(1.187,1.092),k)

	preload("res://city_terrace.gd").survey(self)
	for b in yard_boxes:pave(b.grow(.34))
	preload("res://city_verge.gd").new().survey(self)

func plant_coast():
	var rng=RandomNumberGenerator.new()
	rng.seed=930815
	var grid={}
	# Reuse the placement bins to keep the planting pass local. Preserve
	# circular crown clearances instead of inflating them into squares.
	var buffer=preload("res://city_verge.gd").new()
	for box in yard_boxes:buffer.put(box.grow(1.63))
	var avenue=tree_grates.keys()
	for i in 2648:
		var a=Vector2(rng.randf_range(-205.,322.),rng.randf_range(-280.,280.))
		if absf(a.y)<23. or not vacant(Rect2(a-Vector2.ONE,Vector2.ONE*2.)):continue
		if P.road_sample(global(a)).x<7.4:continue
		if not buffer.clear_rect(Rect2(a,Vector2.ZERO)):continue
		if avenue.any(func(t):return t.distance_squared_to(a)<35.):continue
		var b=Vector2i((a/8.6).floor())
		var touching=false
		for di in [-1,0,1]:
			for dj in [-1,0,1]:
				var cell=b+Vector2i(di,dj)
				if grid.has(cell) and a.distance_squared_to(grid[cell])<55.:
					touching=true;break
			if touching:break
		if touching:continue
		grid[b]=a
		trees.append(a)


func footprint(mask,r:Rect2,c:Color):
	var a=r.intersection(PROMENADE)
	if a.has_area():mask.fill_rect(Rect2i((a.position-PROMENADE.position)*2.,a.size*2.),c)

func paint_coast(mat):
	# Material stamp on the actual incline. The pre-existing flat courts
	# also sample paths in their vegetation mask, keeping both in register.
	if not city_map:
		var mask=Image.create(int(PROMENADE.size.x*2),int(PROMENADE.size.y*2),false,Image.FORMAT_R8)
		for r in paths:footprint(mask,r,Color.WHITE)
		mask.generate_mipmaps()
		city_map=ImageTexture.create_from_image(mask)
		for rect in lanes:
			if rect.size.y==4.:continue
			lane_paint.append(Vector4(rect.get_center().x,rect.get_center().y,rect.size.x*.5,rect.size.y*.5))
		assert(lane_paint.size()==17)
	mat.set_shader_parameter("service_z",Vector2(Flats.SERVICE_N,Flats.SERVICE_S))
	mat.set_shader_parameter("quay_front",true)
	mat.set_shader_parameter("quay_paths",city_map)
	mat.set_shader_parameter("quay_streets",lane_paint)
