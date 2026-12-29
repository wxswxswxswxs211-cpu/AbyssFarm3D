extends RefCounted
const Sites=preload("res://road_sites.gd")

static func capture(m,previous):
	var state=previous.duplicate(true)
	state.xyz=[m.position.x,m.position.y,m.position.z]
	state.slope=[m.slope.x,m.slope.y];state.yaw=m.heading
	state.fuel=m.fuel;state.metres=m.distance;state.driven=m.driven
	state.lights=m.lamps;state.water=m.water.record()
	return state

static func record(m,rows):
	var cars=[]
	var seat=-1 if m.site<0 else m.seat
	for slot in rows:
		cars.append(capture(m,rows[slot]) if slot==m.site else rows[slot].duplicate(true))
	return {"site":m.site,"seat":seat,"off":seat==0 and m.engine.cut,"cars":cars}

static func integer(n,low,high):
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n) and n>=low and n<=high and n==int(n)

static func valid(m,d):
	var base=d.motor
	if not base.has("road"):return true
	var data=base.road
	if not data is Dictionary or not data.get("cars") is Array or data.cars.size()>Sites.capacity():return false
	if not integer(data.get("site"),-1,999) or not integer(data.get("seat"),-1,3):return false
	if not data.get("off") is bool or (data.off and data.seat!=0):return false
	if (data.seat>=0)!=(data.site>=0) or (data.seat>=0 and base.seat>=0):return false
	var seen={}
	for r in data.cars:
		if not r is Dictionary or not integer(r.get("n"),0,999):return false
		var slot=int(r.n)
		if not Sites.known(slot) or seen.has(slot):return false
		seen[slot]=true
		if not r.get("xyz") is Array or r.xyz.size()!=3 or not r.get("slope") is Array or r.slope.size()!=2:return false
		if not m.number(r.xyz[0],-8000.,8000.) or not m.number(r.xyz[1],m.PLAN.SEA-4.2,2500.) or not m.number(r.xyz[2],-7000.,6750.):return false
		if not m.number(r.slope[0],-.445,.445) or not m.number(r.slope[1],-.365,.365) or not m.number(r.get("yaw"),-3.142,3.142):return false
		if not m.number(r.get("fuel"),0.,12.) or not m.number(r.get("metres"),0.,1.e8) or not integer(r.get("fault"),0,2):return false
		if not r.get("driven") is bool or not r.get("lights") is bool or not r.has("water") or not m.water.valid(r):return false
		if r.metres>0. and not r.driven:return false
		# Odometer advances in the ground plane, including on steep roads.
		var travel=Sites.origin(r)-Sites.spawn(slot)
		if travel.slide(Vector3.UP).length()>r.metres*1.006+.26 or absf(travel.y)>r.metres*.65+.5:return false
		if slot==data.site:
			if data.seat>=Sites.seats(slot) or (data.seat==0 and not r.driven):return false
			if not d.get("p") is Array or d.p.size()!=3 or d.get("active")!="" or d.get("stance")!=0:return false
			for v in d.p:
				if not m.number(v,-10000.,10000.):return false
			var chair=m.SEATS[int(data.seat)]
			if Sites.Extra.STOPS.has(slot):chair=Sites.Extra.seat(Sites.Extra.layout(slot),int(data.seat),m.SEATS)
			if (Sites.at(r)*chair).distance_to(Vector3(d.p[0],d.p[1],d.p[2]))>.156:return false
			for pair in base.get("street_cars",[]):
				if pair[0]==slot:return false
	return data.site<0 or seen.has(int(data.site))
