extends RefCounted
# Local coordinates on the plateau. The old through route remains at Z=0
# and forks NW / SE. Keep a turning loop clear in front of each estate.
const A=Vector3(-5070.,24.,150.)
const C=Vector2(-5070.,150.)
const OUT=Rect2(-344.,-274.,688.,458.)
const X=[-336.,-238.,-132.,132.,238.,336.]
const Z=[-266.,-178.,-93.,0.,89.,176.]
const SQUARE=Rect2(19.,-86.,103.,78.)
const CIVIC=Rect2(26.,-83.,89.,19.)
const STORE=Rect2(144.,14.,77.,28.)
const HOTEL=Rect2(-110.,-85.,78.,31.)
const WARD=Rect2(245.,-248.,83.,60.)
const PUBLIC=[SQUARE,STORE,HOTEL,WARD]
const FLATS=preload("res://port_blocks.gd")
const PLAN=preload("res://coast_plan.gd")
const ROWS=[-336.,-238.,-132.,0.,132.,238.,336.]
static var stack=[]
static var pads=[]
static var hard=[]
static var floors={}
static var busy=[]
static var roads=[]
static var aperture
static var poles=[]
static var trees=[]
static var neighbourhood

static func here(xz):
	return Vector2(xz.x-C.x,xz.z-C.y)

static func along(p):
	var side=p.x-p.y*(.2 if p.y<0. else .3125)
	return absf(side)*(.980581 if p.y<0. else .95448)

static func gap(p):
	var dist=minf(absf(p.y),along(p))
	for x in X:dist=minf(dist,absf(p.x-x))
	for z in Z:dist=minf(dist,absf(p.y-z))
	return dist

static func paved(at):
	var p=here(at)
	if not OUT.has_point(p):return false
	if gap(p)<6.94:return true
	if aperture and hard_at(p):return true
	return false

# Sample the exact NW-SE triangle even before streaming a far cell.
static func mark(v):
	if not floors.has(v):floors[v]=PLAN.height(C.x+v.x,C.y+v.y)-A.y
	return floors[v]

static func elevation(at):
	var f=at*0.1
	var k=f.floor()*10.
	f-=f.floor()
	var h=mark(k)*(1.-maxf(f.x,f.y))+mark(k+Vector2(10.,10.))*minf(f.x,f.y)
	if f.x>f.y:return h+mark(k+Vector2(10.,0.))*(f.x-f.y)
	return h+mark(k+Vector2(0.,10.))*(f.y-f.x)

static func height_span(rect):
	var lo=100.;var hi=-100.
	for t in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y),rect.get_center()]:
		var h=elevation(t)
		lo=minf(lo,h);hi=maxf(hi,h)
	return Vector2(lo,hi)

static func clear(plot,row):
	if not plot.grow(-.26).encloses(row):return false
	var dx=row.size.x*.5
	var dz=row.size.y*.5
	var side=absf(row.get_center().x-row.get_center().y*(.2 if row.end.y<0. else .3125))
	if side-dx-dz*(.2 if row.end.y<0. else .3125)<10.:return false
	for plan in PUBLIC:
		if plan.grow(3.).intersects(row):return false
	for burn in [Rect2(188.,-22.,20.,15.),Rect2(-174.,8.,20.,15.)]:
		if row.grow(2.).intersects(burn):return false
	for other in busy:
		if row.grow(2.97).intersects(other):return false
	return true

static func populate(plot,i,j):
	var span=plot.size.x
	var units=floori(span/23.7)
	var rng=RandomNumberGenerator.new()
	rng.seed=64361+i*953+j*733
	var preferred=(3*i+j*5+2)%8
	for k in 2:
		var align=1 if k==1 else -1
		for a in units:
			var x=roundf(plot.position.x+(a+.5)*span/units)
			var z=roundf(plot.position.y+15.9 if not k else plot.end.y-15.9)
			var tall=absf(x)>127. and absf(x)<303. and (j==1 or j==4 or (j==2 and i>=3))
			var kind=2+rng.randi_range(0,1) if tall and rng.randf()>.18 else preferred if rng.randf()>.52 else rng.randi_range(0,7)
			# Pair buildings along the public street. End units can turn
			# towards a cross street, mid-block units address the garden.
			var turn=align
			if a==0 and rng.randf()>.51:turn=0
			elif a==units-1 and rng.randf()>.53:turn=2
			for attempt in 3:
				var b=kind if not attempt else 4+rng.randi_range(0,3)
				var r=turn if attempt!=2 else align
				var row=[b,x,z,r]
				if b>=4:
					row[2]=roundf(plot.position.y+10.1 if not k else plot.end.y-10.1)
					if rng.randf()>.69:row[2]-=align*2.5
				var plates=FLATS.plates(row)
				var box=plates[0]
				for wall in plates:box=box.merge(wall)
				if not clear(plot,box):continue
				var ys=height_span(box)
				if ys.y-ys.x>1.47:continue
				# Keep foundations under every corner on the rolling slope.
				var sill=ys.y+.063
				row.append(sill)
				row.append(ys.y-ys.x+.27)
				stack.append(row);busy.append(box)
				pads.append_array(plates)
				hard.append(box.grow(3.325))
				break

static func planting():
	var rng=RandomNumberGenerator.new()
	rng.seed=38343
	var grid={}
	for z in [0.,-178.,89.]:
		for i in 21:
			var x=-320.+32.*i
			var side=1. if i%2==0 else -1.
			var v=Vector2(x,z+side*(6.52 if not z else 5.81))
			if along(v)<10. or absf(v.x-195.)<28. and z==0. or absf(v.x+164.)<34. and z==0.:continue
			if X.any(func(a):return absf(a-v.x)<8.):continue
			poles.append([v,side,i])
	for n in 2595:
		var at=Vector2(rng.randf_range(-342.,342.),rng.randf_range(-272.,182.))
		if gap(at)<7.13 or hard_at(at):continue
		if absf(at.y)<11. and (absf(at.x+164.)<33. or absf(at.x-198.)<32.):continue
		if PUBLIC.any(func(rect):return rect.grow(1.).has_point(at)):continue
		var cell=Vector2i((at/7.).floor())
		var keep=true
		for j in range(-1,2):
			for i in range(-1,2):
				var k=cell+Vector2i(i,j)
				if grid.has(k) and grid[k].distance_squared_to(at)<31.:keep=false
		if not keep:continue
		if busy.any(func(rect):return rect.grow(3.78).has_point(at)):continue
		if neighbourhood.box_at(at,2.9):continue
		if hard_at(at+Vector2.UP*1.1) or hard_at(at+Vector2.RIGHT*1.1):continue
		grid[cell]=at
		var spruce=rng.randf()<(.41 if at.y< -177. or at.y>125. else .18)
		trees.append([at,rng.randf_range(9.,15.5) if spruce else rng.randf_range(8.3,13.),spruce])
	for v in [Vector2(27,-28),Vector2(39,-23),Vector2(47,-50),Vector2(56,-22),Vector2(61,-47),Vector2(82,-24),Vector2(89,-49),Vector2(100,-26),Vector2(102,-48),Vector2(115,-22)]:
		trees.append([v,rng.randf_range(10.6,14.6),false])

static func setup():
	if not stack.is_empty():return
	PLAN.setup()
	for z in Z:roads.append(Rect2(-339.75,z-3.75,679.5,7.5))
	for x in X:roads.append(Rect2(x-3.75,-269.75,7.5,449.5))
	for j in Z.size()-1:
		for i in ROWS.size()-1:
			var plot=Rect2(ROWS[i]+8.5,Z[j]+8.5,ROWS[i+1]-ROWS[i]-17.,Z[j+1]-Z[j]-17.)
			populate(plot,i,j)
	# The main forecourt and stepping walks only. Trees stay in the lawn.
	for rect in [CIVIC.grow(3.),Rect2(23.,-64.,95.,11.),Rect2(63.,-57.,15.,53.),Rect2(28.,-56.,6.,51.),Rect2(107.,-56.,6.,51.),Rect2(19.,-17.,119.,9.),Rect2(18.,-42.,105.,6.),STORE,WARD,HOTEL,Rect2(-176.,4.,25.,18.),Rect2(186.,-23.,25.,19.)]:
		hard.append(rect)
	neighbourhood=preload("res://city_blocks.gd").new()
	neighbourhood.ridge(busy,roads,PUBLIC,ROWS,Z,OUT)
	pads.append_array(neighbourhood.footprints)
	pads.append_array(neighbourhood.yard_boxes)
	hard.append_array(neighbourhood.paths)
	aperture=Image.create_empty(1376,916,false,Image.FORMAT_R8)
	aperture.fill(Color.BLACK)
	for r in hard:
		var top=((r.position-OUT.position)*2.).round()
		var end=((r.end-OUT.position)*2.).round()
		aperture.fill_rect(Rect2i(Vector2i(top),Vector2i(end-top)),Color.WHITE)
	planting()

static func hard_at(p):
	if not OUT.has_point(p):return false
	var pixel=Vector2i((p-OUT.position)*2.)
	return aperture.get_pixelv(pixel).r>.5

static func blocks(p,pad):
	if not OUT.grow(4.).has_point(p):return false
	for plan in [poles,trees]:
		for v in plan:
			if v[0].distance_squared_to(p)<(pad+.27)*(pad+.27):return true
	for r in pads:
		if r.grow(pad).has_point(p):return true
	for r in PUBLIC:
		if r.grow(pad).has_point(p):return true
	return false
