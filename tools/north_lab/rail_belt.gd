extends "res://coast_sites.gd"
# All rail, ballast, signs, posts and catenary live in bounded strips.
# Tracks follow the same triangles as the walkable collider, including
# distance chunks that are still being loaded. The old yard is untouched.
const Land=preload("res://coast_plan.gd")
const Rail=preload("res://rail_plan.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const LENGTH=89.6
const DRAW=625.
const FREE=727.
const START=78.
const GAP=.64
var patrol=preload("res://rail_patrol.gd").new()
var strips={}
var perches={}
var heights={}
var terminal=preload("res://station_house.gd").new()
var halt=preload("res://wayside_halt.gd").new()
var origin=Vector3.ZERO
var slice=-1
var ballast
var bolt
var creosote
var wire
var crown
var centers=PackedVector3Array()

func stream(g,at:Vector2):
	halt.stream(g,at)
	terminal.stream(g,at)
	for key in strips.keys():
		if Rail.mark(strips[key].position).distance_squared_to(at)>FREE*FREE:
			strips[key].free()
			strips.erase(key)
			perches.erase(key)
	if centers.is_empty():
		for k in ceili((Rail.distance-2.*START)/LENGTH):
			var s=START+k*LENGTH
			centers.append(Rail.at(.5*(s+minf(s+LENGTH,Rail.distance-START))))
	# An 89.6 m strip has 140 sleepers and three spans of wire.
	for k in centers.size():
		if strips.has(k):continue
		origin=centers[k]
		if at.distance_squared_to(Rail.mark(origin))>DRAW*DRAW:continue
		var start=START+k*LENGTH
		var end=minf(start+LENGTH,Rail.distance-START)
		slice=k
		p=Props.new();g.zone.add_child(p)
		p.name="SouthLoop"+str(k);p.position=origin;p.setup(g.zone)
		if not ballast:
			palette(g.zone,2)
			ballast=g.zone.surf("80756c","aggregate")
			crown=g.zone.surf("a49d92","steel")
			bolt=g.zone.surf("46332b","steel")
			creosote=g.zone.surf("554238","wood")
			wire=g.zone.surf("342f2c")
		strips[k]=p
		perches[k]=[]
		roadbed(g,start,end)
		for cross in Rail.crossing:
			if cross[0]>=start and cross[0]<end:level_crossing(g,cross)
		for j in 3:
			var s=start+LENGTH*(j+.5)/3.
			if s>=Rail.distance-START-2.:break
			if k==0 and j==0:span(g,68.,s)
			var next=s+LENGTH/3.
			if next>=Rail.distance-START-2.:next=Rail.distance-72.
			mast(g,s);span(g,s,next)
		p.finish();p.set_process(false)
		for child in p.get_children():
			if child is StaticBody3D:child.force_update_transform()
			elif child is MultiMeshInstance3D:
				child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var m=child.material_override
				if m in [creosote,bark,bolt,crown]:child.visibility_range_end=205.
				elif m==wire:child.visibility_range_end=300.
				elif m!=ballast:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		p=null
	heights.clear()
	patrol.stream(g)

func vertex(x:int,z:int):
	var k=Vector2i(x,z)
	if not heights.has(k):heights[k]=Land.height(x*Land.STEP,z*Land.STEP)
	return heights[k]

func ground(g,q:Vector3):
	var k=Land.cell_at(q.x,q.z)
	if g.region.cells.has(k):q.y=g.region.ground_at(q.x,q.z)
	else:
		var a=q.x/Land.STEP;var b=q.z/Land.STEP
		var ix=floori(a);var iz=floori(b)
		var u=a-ix;var v=b-iz
		q.y=vertex(ix,iz)*(1.-maxf(u,v))+vertex(ix+1,iz+1)*minf(u,v)+vertex(ix+1,iz)*maxf(.0,u-v)+vertex(ix,iz+1)*maxf(.0,v-u)
	return q

func side(s):
	return (Rail.at(s+.44)-Rail.at(s-.44)).cross(Y).normalized()

func plank(a:Vector3,b:Vector3,w:float,h:float,material,raise:float):
	var length=a.distance_to(b)
	if length<.003:return
	var x=(b-a)/length
	var z=x.cross(Y).normalized()
	p.bucket(material).append(Transform3D(Basis(x*(length+.006),z.cross(x)*h,z*w),(a+b)*.5+Y*raise-origin))

func roadbed(g,start,end):
	var prev=ground(g,Rail.at(start))
	var left=side(start)
	for i in ceili((end-start)/3.2-.00001):
		var s=minf(end,start+3.2*(i+1))
		var next=ground(g,Rail.at(s))
		var right=side(s)
		plank(prev,next,3.48,.124,ballast,-.053)
		for sign_ in [-.76,.76]:
			var a=prev+left*sign_
			var b=next+right*sign_
			plank(a,b,.117,.046,bolt,.051)
			plank(a,b,.074,.025,crown,.083)
		prev=next;left=right
	for i in ceili((end-start)/GAP-.00001):
		var s=start+(i+.5)*GAP
		if s>=end:break
		var q=ground(g,Rail.at(s))
		var b=side(s)
		var across=Land.road_sample(Rail.mark(q)).x<=5.88
		if across:
			for k in [-1.225,.0,1.225]:
				p.box(q+b*k+Y*.035-origin,Vector3(.634,.084,1.3 if k==.0 else .766),bark,"",atan2(b.x,b.z))
		else:
			p.box(q+Y*.014-origin,Vector3(.227,.049,2.68),creosote,"",atan2(b.x,b.z))
			if i%2==1:
				for j in [-.76,.76]:p.box(q+b*j+Y*.041-origin,Vector3(.185,.026,.28),bolt,"",atan2(b.x,b.z))

func mast(g,s):
	var center=ground(g,Rail.at(s))
	var b=side(s)
	var point=center+b*3.18
	# Do not plant a post on a crossing. A stopped wire still passes
	# overhead between the adjoining spans.
	if Land.road_gap(point.x,point.z)<6.47:return
	var base=ground(g,point)-origin
	var top=center-origin+Y*7.35
	var arm=top+b*3.18
	p.box(base+Y*.393,Vector3(.475,1.032,.475),iron)
	p.strut(base,arm+Y*.65,.212,slab)
	p.block(base+Y*4.,Vector3(.33,8.,.33),"stone")
	p.strut(arm+Y*.093,top-b*.34,.099,iron)
	p.strut(arm-Y*1.85,top+b*.13,.081,bolt)
	p.strut(top+Y*.34,top-Y*1.51,.037,wire)
	for i in 3:p.box(top+Y*(.121+.082*i),Vector3(.238,.047,.238),slate)
	p.box(base+Y*1.45,Vector3(.238,.382,.238),trim)
	for i in 2:p.box(base+Y*(1.366+i*.174),Vector3(.244,.062,.244),ink)
	perches[slice].append(arm+origin+Y*.657)

func span(g,s,t):
	var a=ground(g,Rail.at(s))-origin
	var b=ground(g,Rail.at(t))-origin
	p.strut(a+Y*5.84,b+Y*5.84,.035,wire)
	var prev=a+Y*7.676
	for j in range(1,9):
		var mid=a.lerp(b,j*.125)
		var next=mid+Y*(7.676-.925*sin(PI*j*.125))
		p.strut(prev,next,.041,wire)
		if j%2==0:p.strut(next,mid+Y*5.84,.024,wire)
		prev=next

func level_crossing(g,record):
	var road=Vector3(record[4].x,0,record[4].y)
	var across=road.cross(Y)
	# Stagger the two crosses so neither sits in the point of the junction.
	var id=Rail.crossing.find(record)
	patrol.signals[id]=[]
	var offset=7.3/maxf(absf(record[4].cross(record[5])),.35)
	for sign_ in [-1.,1.]:
		var pole=Rail.at(record[0])-road*offset*sign_-across*5.85*sign_
		if Rail.locate(Rail.mark(pole)).x<4.:pole-=road*8.*sign_
		var base=ground(g,pole)-origin
		p.box(base+Y*1.31,Vector3(.111,2.62,.111),iron,"metal")
		for i in 5:
			p.box(base+Y*(.24+i*.31),Vector3(.132,.31,.132),trim if i%2==1 else rust)
		p.box(base+Y*1.58,Vector3(.805,.397,.135),ink,"",atan2(road.x,road.z))
		for lamp in [-1.,1.]:
			var head=base+Y*1.58+across*.178*lamp-road*sign_*.09
			p.tube(head,.141,.119,iron,false,road)
			p.tube(head-road*sign_*.064,.106,.031,ink,false,road)
			p.tube(head-road*sign_*.087,.106,.024,beacon_red,false,road)
			patrol.signals[id].append(p.get_child(-1))
		for j in [-1,1]:
			var a=base+Y*2.27+road*.054*j
			var d=across*.78+Y*.468*j
			plank(a-d,a+d,.066,.201,rust,.0)
			plank(a-d*.77-road*.037,a+d*.77-road*.037,.016,.107,trim,.0)
			plank(a-d*.77+road*.037,a+d*.77+road*.037,.016,.107,trim,.0)
