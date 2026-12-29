extends RefCounted
# Old terrain held no masonry or traffic here. Only an older, already
# validated save can need displacement. Work on the decoded rows in memory.
const STAGE=4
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
static func borough(p:Vector3,car:bool,parked:Array):
	var world=Vector2(p.x,p.z)
	var pad=2.56 if car else .494
	for n in WARDS.DISTRICTS:
		var row=WARDS.P.SITES[n]
		if world.distance_squared_to(Vector2(row[2],row[3]))>354.*354.:continue
		var v=WARDS.fetch(n)
		var local=v.here(p)
		if n==24 and WARDS.CLEAR.has_point(local):return p
		if not v.outside.grow(68.).has_point(local):continue
		if not v.box_at(local,pad):
			var y=height(world)
			if y>WARDS.P.SEA+.21 and absf(p.y-y)>.287:
				return Vector3(p.x,y+(.026 if car else .058),p.z)
			return p
		var best=INF
		var result=p
		# Start near the obstructed address. Clamp to the actual lane;
		# keep previously corrected vehicles clear of every later seat.
		var lanes=v.lanes.duplicate()
		lanes.append(Rect2(-84. if n!=29 else 0.,-4.,(163. if n!=29 else 87.),8.))
		for r in lanes:
			var main=r.size.x>r.size.y
			var axis=Vector2.RIGHT if main else Vector2.DOWN
			var extent=maxf(r.size.x,r.size.y)*.5-4.
			var along=axis.dot(local-r.get_center())
			for j in 11:
				var delta=ceilf(j*.5)*5.84*(1. if j%2 else -1.)
				var q=r.get_center()+axis*clampf(along+delta,-extent,extent)
				var distance=local.distance_squared_to(q)
				if distance>=best or (n==24 and WARDS.CLEAR.grow(pad).has_point(q)) or v.box_at(q,pad):continue
				var candidate=v.spot(q)+U*(.021 if car else .055)
				if not clear_of(candidate,parked,5.67 if car else 3.15):continue
				best=distance;result=candidate
		return result
	return p

static func safe(g,stage,p,car,parked):
	if stage<4:
		var ward=borough(p,car,parked)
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
		for state in cars:parked.append(point(state.xyz))
		for i in cars.size():
			var r=cars[i]
			seat=int(home.seat) if not i else int(road.seat) if r.n==road.site else -1
			if not r.driven or r.get("water",{}).get("wreck",false):continue
			var q=safe(g,stage,parked[i],true,parked)
			if q==parked[i]:continue
			var start=SITES.START[int(r.n)][2] if i else g.motor.base+Vector3(14.,.008,7.)
			r.xyz=xyz(q);r.yaw=PI*.5;r.slope=[0.,0.]
			var travel=q-start
			r.metres=maxf(r.metres,maxf(travel.length(),absf(travel.y)/.65))
			parked[i]=q
			if seat>=0:d.p=xyz(SITES.at(r)*g.motor.SEATS[seat])
		seat=maxi(int(home.seat),int(road.seat))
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
