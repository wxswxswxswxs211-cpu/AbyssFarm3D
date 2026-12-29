extends RefCounted
# Old terrain held no masonry or traffic here. Only an older, already
# validated save can need displacement. Work on the decoded rows in memory.
const STAGE=7
const Belt=preload("res://windbreak.gd")
const Cities=preload("res://city_blocks.gd")
const WARDS=preload("res://borough_plan.gd")
const PLANT=preload("res://white_tide.gd")
const WEST=preload("res://west_layout.gd")
const FIRE=preload("res://ash_line.gd")
const SITES=preload("res://road_sites.gd")
const U=Vector3.UP

static func valid(d):
	if not d.has("town_stage"):return true
	var stage=d.town_stage
	return typeof(stage) in [TYPE_INT,TYPE_FLOAT] and is_finite(stage) and stage>=1 and stage<=STAGE and stage==int(stage)

static func point(a):
	return Vector3(a[0],a[1],a[2])

static func xyz(v):
	return [v.x,v.y,v.z]

static func clear_of(q,parked,reach):
	for other in parked:
		if (other-q).slide(U).length_squared()<reach*reach:return false
	return true

static func in_fire(origin,pad):
	for i in FIRE.SCENES.size():
		var spec=FIRE.SCENES[i]
		if origin.distance_squared_to(spec[0])>36.*36.:continue
		var rel=Basis(U,-spec[1])*(origin-spec[0])
		if absf(rel.y)>6.4:continue
		if absf(rel.x)<6.84+pad and rel.z> -4.-pad and rel.z<5.29+pad:return i
		for k in spec[3]:
			var car=FIRE.vehicle(i,k)
			var local=Basis(U,-car[1])*(rel-car[0])
			if absf(local.x)<1.18+pad and absf(local.z)<2.35+pad:return i
	return -1

# New road cuts and the White Tide terrace replaced unsurveyed wilderness.
# Use the actual terrain triangles; the floating height sampler alone is
# not accurate enough for a saved vehicle near the edge of an unloaded cell.
static func height(at):
	var p=(at*.1).floor()*10.
	var f=(at-p)*.1
	var land=preload("res://coast_plan.gd")
	var y=land.height(p.x,p.y)*(1.-maxf(f.x,f.y))+land.height(p.x+10.,p.y+10.)*minf(f.x,f.y)
	if f.x>f.y:return y+land.height(p.x+10.,p.y)*(f.x-f.y)
	return y+land.height(p.x,p.y+10.)*(f.y-f.x)

static func correction(at):
	if Rect2(-354.,-357.,708.,714.).has_point(at):return true
	if not Rect2(-604.,-165.,816.,980.).has_point(at):return false
	var plan=preload("res://coast_plan.gd")
	var q=at+PLANT.C
	for j in [-2,-1]:
		var line=plan.LINES[j]
		for k in range(1,line.size()):
			var a=line[k-1];var b=line[k]
			if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,Vector2(a[0],a[1]),Vector2(b[0],b[1])))<112.*112.:return true
	return false

# Before the precincts were occupied a valid camp could sit on what is
# now a wall or a newly graded garden. Never disturb the existing Cedar row.
static func under_car(p:Vector3,pad:float)->bool:
	# The painted bay is wider than the body. Preserve unobstructed kerbs,
	# neighbouring landings and goods placed off to either side of the car.
	var search2=(pad+5.6)*(pad+5.6)
	for slot in SITES.Extra.STOPS:
		if not SITES.Extra.curb(slot):continue
		var row=SITES.Extra.STOPS[slot]
		if p.distance_squared_to(row[1])>search2:continue
		var rel=Basis(U,-row[2])*(p-row[1])
		var size=SITES.Extra.layout(slot).size
		if rel.y>size.y+.254 or rel.y< -1.126:continue
		if absf(rel.x)<size.x*.5+pad and absf(rel.z)<size.z*.5+pad:return true
	return false

static func borough(p:Vector3,car:bool,parked:Array,cities=false,vehicle=null,curbs_only=false):
	var world=Vector2(p.x,p.z)
	var pad=2.56 if car else .494
	if vehicle!=null:pad=maxf(pad,vehicle.length*.5+.184)
	for n in Cities.IDS if cities else WARDS.DISTRICTS:
		var row=WARDS.P.SITES[n]
		var reach=605. if cities else 354.
		if world.distance_squared_to(Vector2(row[2],row[3]))>reach*reach:continue
		var v
		if n==Cities.WEST:
			WEST.setup()
			v=WEST.neighbourhood
		elif n==Cities.COAST:v=Cities.sea()
		else:v=WARDS.fetch(n)
		var local=v.here(p)
		if n==24 and WARDS.CLEAR.has_point(local):return p
		if not v.outside.grow(145. if n==Cities.COAST else 68.).has_point(local):continue
		var occupied=cities and under_car(p,pad)
		if curbs_only and not occupied:return p
		var blocked=occupied or v.box_at(local,pad)
		if n==Cities.WEST and not blocked:
			# The planting survey changed when the courtyards were occupied.
			for tree in WEST.trees:
				if local.distance_squared_to(tree[0])<(pad+.28)*(pad+.28):
					blocked=true;break
		if not blocked:
			# A save on the existing hospital floor, clock hall or its steps
			# must retain its Y. Regrade only the two sloping suburbs.
			if cities and (n!=Cities.COAST or absf(local.y)<=150. or local.x< -304. or local.x>375.):return p
			var y=height(world)
			if y>WARDS.P.SEA+.21 and absf(p.y-y)>.287:
				return Vector3(p.x,y+(.026 if car else .058),p.z)
			return p
		var best=INF
		var result=p
		# Start near the obstructed address. Clamp to the actual lane;
		# keep previously corrected vehicles clear of every later seat.
		var lanes=v.lanes.duplicate()
		if not cities:lanes.append(Rect2(-84. if n!=29 else 0.,-4.,(163. if n!=29 else 87.),8.))
		for r in lanes:
			var main=r.size.x>r.size.y
			var axis=Vector2.RIGHT if main else Vector2.DOWN
			var extent=maxf(r.size.x,r.size.y)*.5-maxf(4.,pad+.6)
			if extent<=.0:continue
			var along=axis.dot(local-r.get_center())
			for j in 11:
				var delta=ceilf(j*.5)*5.84*(1. if j%2 else -1.)
				var q=r.get_center()+axis*clampf(along+delta,-extent,extent)
				var distance=local.distance_squared_to(q)
				if distance>=best or (n==24 and WARDS.CLEAR.grow(pad).has_point(q)):continue
				# Long vehicles need longitudinal clearance even on a narrow lane.
				var width=2.56 if car else pad
				var nose=axis*maxf(.0,pad-width)
				if v.box_at(q,width) or (nose!=Vector2.ZERO and (v.box_at(q+nose,width) or v.box_at(q-nose,width))):continue
				if cities and v.restricted.any(func(r):return r.grow(width).intersects(Rect2(q-nose,nose*2.).grow(.012))):continue
				var candidate=v.spot(q)+U*(.021 if car else .055)
				if cities and in_fire(candidate,pad)>=0:continue
				var gap=5.67 if car else 3.15
				if vehicle!=null:gap=maxf(gap,pad+vehicle.neighbour+.43)
				if not clear_of(candidate,parked,gap):continue
				best=distance;result=candidate
				if vehicle!=null:
					var direction=v.global(q+axis)-v.global(q)
					vehicle.yaw=atan2(direction.x,direction.y)
		return result
	return p

# The new trunks are confined to the former empty border. A character,
# placed item or occupied vehicle stays where it was unless it overlaps
# one of them. Prefer the same clearing and preserve the vehicle heading.
static func margin(p:Vector3,car:bool,parked:Array,vehicle=null):
	var at=Vector2(p.x,p.z)
	var pad=.76
	if car:pad=2.987 if vehicle==null else sqrt(vehicle.length*vehicle.length*.25+1.92)+.312
	for plot in WARDS.P.plots.get(WARDS.P.cell_at(p.x,p.z),[]):
		if plot[3] not in ["city","quay","town","village"]:continue
		var n=plot[4]
		var d=(at-plot[0]).abs()-plot[1]
		if maxf(d.x,d.y)>pad:continue
		var trunks=Belt.obstructions(n)
		var hit=false
		for tree in trunks:
			var delta=p-tree
			if delta.y>4.52 or delta.y< -1.2:continue
			if delta.x*delta.x+delta.z*delta.z<pad*pad:
				hit=true;break
		if not hit:return p
		var beds=Belt.Beds.new()
		beds.restore(Belt.chart(n)[0])
		var buffer=parked.duplicate()
		if car:buffer.erase(p)
		var gap=maxf(5.67,pad+vehicle.neighbour+.34) if vehicle!=null else 5.67 if car else 3.15
		var envelope=beds.side.grow(pad+.143)
		for ring in 16:
			var radius=pad+.148+ring*(.673 if not car else 1.173)
			for k in 24:
				var q=at+Vector2.from_angle(k*TAU/24.+ring*1.698)*radius
				var offset=q-plot[0]
				var edge=offset.abs()-plot[1]
				if maxf(edge.x,edge.y)>1.613-pad or envelope.has_point(beds.local(offset)):continue
				if beds.cut(q)!=Belt.Beds.WILD or WARDS.P.RAIL.locate(q).x<6.15+pad:continue
				var next=Vector3(q.x,0.,q.y)
				if not clear_of(next,trunks,pad) or not clear_of(next,buffer,gap):continue
				next.y=height(q)+(.021 if car else .055)
				if next.y>WARDS.P.SEA+.45:return next
	return p

static func safe(g,stage,p,car,parked,vehicle=null):
	if stage>=STAGE:return p
	var result=streets(g,stage,p,car,parked,vehicle)
	return margin(result,car,parked,vehicle)

static func streets(g,stage,p,car,parked,vehicle=null):
	if stage<6:
		var moved=borough(p,car,parked,true,vehicle,stage>=5)
		if moved!=p:return moved
	if stage<4:
		var ward=borough(p,car,parked,false,vehicle)
		if ward!=p:return ward
	if stage<3 and p.x>5100. and p.z< -3120.:
		var spot=PLANT.xz(p)
		if correction(spot):
			# Never put a pre-accident save into the hot yard. Use one
			# clear shoulder of the access road outside the control point.
			if spot.length()<285. or PLANT.LOT.grow(10.).has_point(spot):
				for i in 64:
					var q=Vector2(-40./210.*maxf(.0,5.93*i-33.),307.+5.93*i) if i<22 else Vector2(-312.-4.69*(i-22),113.+7.035*(i-22))
					q+=PLANT.C
					var candidate=Vector3(q.x,height(q)+(.014 if car else .052),q.y)
					if clear_of(candidate,parked,5.41 if car else 3.11):return candidate
			var y=height(spot+PLANT.C)
			if absf(p.y-y)>.34 and y>-17. and absf(p.y+15.8)>.16:
				return Vector3(p.x,y+(.02 if car else .059),p.z)

	if stage<1:
		var i=in_fire(p,2.46 if car else .43)
		if i>=0:
			var site=FIRE.SCENES[i]
			var facing=Basis(U,site[1])
			var sign_=1. if facing.x.dot(p-site[0])>=0. else -1.
			# The lane is open even at the narrowest point of the queue.
			for n in 60:
				var q=site[0]+facing*Vector3(sign_*(24.5+floori(n*.5)*5.8)*(1. if n%2==0 else -1.),0.,site[2])
				if clear_of(q,parked,5.5 if car else 3.01):
					q.y=g.region.ground_at(q.x,q.z)+(.012 if car else .029)
					return q
	if stage<2 and WEST.OUT.grow(5.).has_point(WEST.here(p)):
		WEST.setup()
		var at=WEST.here(p)
		var reach=2.46 if car else .42
		if not WEST.blocks(at,reach):return p
		var nearest=INF
		var result=p
		for r in WEST.roads:
			var horizontal=r.size.x>r.size.y
			var along=Vector2.RIGHT if horizontal else Vector2.DOWN
			var dist=(at-r.get_center()).dot(along)
			var extent=maxf(r.size.x,r.size.y)*.5-5.
			for j in 7:
				var jump=ceilf(j*.5)*5.7*(1. if j%2 else -1.)
				var q=r.get_center()+along*clampf(dist+jump,-extent,extent)
				if q.distance_squared_to(at)>=nearest:continue
				var spot=WEST.A+Vector3(q.x,WEST.elevation(q),q.y)+U*(.012 if car else .031)
				if in_fire(spot,reach)>=0 or not clear_of(spot,parked,5.5 if car else 3.12):continue
				nearest=q.distance_squared_to(at);result=spot
		return result
	return p

static func adjust(g,d):
	var stage=int(d.get("town_stage",0))
	if stage>=STAGE:return
	var parked=[]
	var seat=-1
	if d.has("motor"):
		var home=d.motor
		var road=home.get("road",{"cars":[],"site":-1,"seat":-1})
		var cars=[home]+road.cars
		var widest=2.56
		for j in cars.size():
			var state=cars[j]
			parked.append(point(state.xyz))
			if j>0 and SITES.Extra.STOPS.has(int(state.n)):
				widest=maxf(widest,SITES.Extra.layout(int(state.n)).size.z*.5+.184)
		# Cars which have never moved do not have rows in a saved game.
		# Reserve their spawn positions before testing any replacement lane.
		for slot in SITES.Extra.STOPS:
			if SITES.Extra.curb(slot):parked.append(SITES.spawn(slot))
		for i in cars.size():
			var r=cars[i]
			seat=int(home.seat) if not i else int(road.seat) if r.n==road.site else -1
			if not r.driven or r.get("water",{}).get("wreck",false):continue
			var slot=int(r.n) if i else -1
			var layout=SITES.Extra.layout(slot) if SITES.Extra.STOPS.has(slot) else null
			if layout!=null and layout.category=="boat":continue
			var body={"length":layout.size.z if layout!=null else 4.7,"neighbour":widest}
			var q=safe(g,stage,parked[i],true,parked,body)
			if q==parked[i]:continue
			var start=SITES.spawn(slot) if i else g.motor.base+Vector3(14.,.008,7.)
			r.xyz=xyz(q);r.yaw=body.get("yaw",r.yaw);r.slope=[0.,0.]
			var travel=q-start
			r.metres=maxf(r.metres,maxf(travel.length(),absf(travel.y)/.65))
			parked[i]=q
			if seat>=0:
				var chair=g.motor.SEATS[seat] if layout==null else SITES.Extra.seat(layout,seat,g.motor.SEATS)
				d.p=xyz(SITES.at(r)*chair)
		seat=maxi(int(home.seat),int(road.seat))
	else:
		for slot in SITES.Extra.STOPS:
			if SITES.Extra.curb(slot):parked.append(SITES.spawn(slot))
	if seat<0:d.p=xyz(safe(g,stage,point(d.p),false,parked))
	for drops in [d.scene.drops,d.street.get("dropped",{})]:
		for id in drops:
			if d.items.get(id)!="world":continue
			var row=drops[id]
			if not row is Array or row.size()!=3:continue
			var at=point(row)
			# New stock introduced by migration already rests on its own shelf.
			if g.WORLD.has(id) and at.distance_squared_to(g.WORLD[id][2])<.0001:continue
			var q=safe(g,stage,at,false,parked)
			if q==at:continue
			q.y+=.018
			drops[id]=xyz(q)
			if d.street.get("placed",{}).has(id):d.street.placed[id]=[d.street.placed[id][0],0.,0.]
