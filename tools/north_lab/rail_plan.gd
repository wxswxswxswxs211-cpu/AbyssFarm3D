extends RefCounted
# Closed belt through the southern settlements. Negative and positive X
# lead into the west and east ends of the surviving station-street siding.
# X, Z, height above datum. Each intersection uses one shared grade.
const ALIGN=[
	[0.,175.8,0.],[-780.,175.8,0.],[-1440.,175.8,0.],
	[-2040.,325.,8.],[-2605.,694.,19.],[-3480.,642.,24.],
	[-4110.,441.,24.9],[-4770.,355.,24.],[-5290.,355.,24.],
	[-5570.,553.,25.],[-5400.,1400.,26.],[-5094.,2080.,25.],
	[-4870.,2820.,21.],[-4860.,3500.,17.],
	[-4670.,3830.,16.],[-4530.,3830.,16.],[-3470.,3830.,16.],
	[-2910.,3535.,14.],[-2480.,3260.,13.],
	[-1620.,3460.,5.],[-980.,3460.,5.],[-477.,3460.,5.],
	[569.,3610.,8.],[1470.,3820.,11.],[2242.,3550.,-1.],
	[3090.,3500.,-2.],[3650.,3500.,-2.],[4160.,2980.,-8.],
	[4370.,2230.,-13.],[4350.,1800.,-15.8],[4350.,1710.,-15.8],[4350.,1250.,-15.8],
	[4040.,920.,-.7],[3690.,407.,4.],[3270.,397.,4.],
	[2140.,397.,4.],[1890.,384.,3.],[1320.,404.,3.],
	[936.,294.,2.],[701.,175.8,.0],[370.,175.8,.0]
]
const SPACING=250.
const MARGIN=85.
const ALIGNMENT=15.8
const PAD=6.1
static var grid={}
static var path=PackedVector3Array()
static var chain=PackedFloat32Array()
static var distance=.0
static var crossing=[]
static var grade_max=.0

static func pt(i):
	var q=ALIGN[posmod(i,ALIGN.size())]
	return Vector3(q[0],q[2],q[1])

static func cell(x,z):
	return Vector2i(floori(x/SPACING),floori(z/SPACING))

static func mark(xz):
	return Vector2(xz.x,xz.z)

static func append_line(b:Vector3):
	if not path.is_empty():
		var a=path[-1]
		var from=mark(a)
		var to=mark(b)
		var len=from.distance_to(to)
		if len<.01:return
		var v=(to-from)/len
		var slope=(b.y-a.y)/len
		var rec=[from,v,len,a.y,slope,distance,path.size()-1]
		var lo=from.min(to)-Vector2.ONE*MARGIN
		var hi=from.max(to)+Vector2.ONE*MARGIN
		for iz in range(floori(lo.y/SPACING),floori(hi.y/SPACING)+1):
			for ix in range(floori(lo.x/SPACING),floori(hi.x/SPACING)+1):
				var k=Vector2i(ix,iz)
				if not grid.has(k):grid[k]=[]
				grid[k].append(rec)
		distance+=len
		grade_max=maxf(grade_max,absf(slope))
	path.append(b);chain.append(distance)

static func straight(to):
	var from=path[-1]
	var gaps=ceili(from.distance_to(to)/84.)
	for j in gaps:append_line(from.lerp(to,float(j+1)/gaps))

static func survey(roads):
	if path.size()>1:return
	# Parallel tangents give a smooth entry and exit, including the
	# transition to the old straight. Long straight portions remain exact.
	append_line(pt(0))
	for i in range(1,ALIGN.size()):
		var a=pt(i-1);var b=pt(i);var c=pt(i+1)
		var d1=a.distance_to(b);var d2=c.distance_to(b)
		var limit=minf(minf(d1,d2)*.446,194.)
		var start=b.lerp(a,limit/d1)
		var end=b.lerp(c,limit/d2)
		straight(start)
		var bend=sqrt((start+end-2.*b).length())
		var n=clampi(ceili(bend*1.561),4,23)
		for j in n:
			var t=float(j+1)/n
			append_line(start.lerp(b,t).lerp(b.lerp(end,t),t))
	straight(pt(0))
	# Intersect centrelines, once each, for level boardwalks and signs.
	for i in range(1,path.size()):
		var p=mark(path[i-1]);var q=mark(path[i])
		for seg in roads.get(cell(p.x,p.y),[]):
			var hit=Geometry2D.segment_intersects_segment(p,q,seg[0],seg[0]+seg[1]*seg[2])
			if hit==null:continue
			var meter=chain[i-1]+p.distance_to(hit)
			if crossing and absf(crossing[-1][0]-meter)<7.:continue
			var h=seg[3]+seg[4]*hit.distance_to(seg[0])
			var gap=lerpf(path[i-1].y,path[i].y,p.distance_to(hit)/p.distance_to(q))-h
			crossing.append([meter,hit,h,gap,seg[1],(q-p).normalized()])

static func locate(p:Vector2):
	var dist=MARGIN*MARGIN
	var best=Vector3(MARGIN,.0,-1.)
	for seg in grid.get(cell(p.x,p.y),[]):
		var t=clampf((p-seg[0]).dot(seg[1]),.0,seg[2])
		var gap=p.distance_squared_to(seg[0]+seg[1]*t)
		if gap<dist:
			dist=gap
			best=Vector3(sqrt(gap),seg[3]+seg[4]*t,seg[5]+t)
	return best

static func at(s:float):
	var t=fposmod(s,distance)
	var index=clampi(chain.bsearch(t),1,chain.size()-1)
	var length=chain[index]-chain[index-1]
	return path[index-1].lerp(path[index],clampf((t-chain[index-1])/length,0.,1.))

static func delta(s,other):
	return fposmod(s-other+distance*.5,distance)-distance*.5

static func survey_y(p:Vector2,land:float,road:Vector2)->float:
	if not grid.has(cell(p.x,p.y)):return land
	var projected=locate(p)
	if projected.x>=MARGIN:return land
	var height=projected.y
	for cross in crossing:
		var shift=absf(projected.z-cross[0])
		if shift<190.:height-=cross[3]*(1.-smoothstep(.0,190.,shift))
	# Roads stay traversable. Where both corridors meet the rail uses
	# the same surface as the road rather than covering it with a collider.
	height=lerpf(height,road.y,1.-smoothstep(11.,43.,road.x))
	return lerpf(land,height,1.-smoothstep(ALIGNMENT,MARGIN,projected.x))

static func reserve(p:Vector2):
	if not grid.has(cell(p.x,p.y)):return false
	return locate(p).x<PAD
