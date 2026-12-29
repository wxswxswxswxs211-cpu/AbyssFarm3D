extends RefCounted
# Curbs are reservations on the same metre plan as rooms and traffic.
# Side streets are surveyed once. No random repairs on re-entry.
const SHAPE={
	"canopy":Vector2(5.861,1.934),"signal":Vector2(.468,.548),
	"post":Vector2(.413,.423),"tree":Vector2(1.28,1.28),
	"rail":Vector2(3.269,.312),"rack":Vector2(2.482,1.032),
	"hydrant":Vector2(.674,.521),"crate":Vector2(1.423,.845),
	"planter":Vector2(2.073,1.072),"bench":Vector2(1.976,.724)}
const ANGLE=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
var grid={}
var urban
var counts={}

func put(r):
	var a=Vector2i((r.position/16.).floor())
	var b=Vector2i((r.end/16.).floor())
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var key=Vector2i(x,z)
			if not grid.has(key):grid[key]=[]
			grid[key].append(r)

func clear_rect(r):
	var a=Vector2i((r.position/16.).floor())
	var b=Vector2i((r.end/16.).floor())
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			for prev in grid.get(Vector2i(x,z),[]):
				if r.intersects(prev):return false
	return true

func try_at(kind,at,q,k):
	var shape=SHAPE[kind]
	if q%2:shape=Vector2(shape.y,shape.x)
	var box=Rect2(at-shape*.5,shape)
	if not urban.outside.encloses(box.grow(.32)) or not clear_rect(box.grow(.372)):return false
	if kind=="tree" and not clear_rect(box.grow(1.742)):return false
	for r in urban.lanes:
		if r.grow(.562).intersects(box):return false
	if urban.P.road_sample(urban.global(at)).x<5.43+shape.length()*.5:return false
	var range_h=urban.range_y(box)
	if range_h.y-range_h.x>(.085 if kind in ["canopy","rail","rack","bench"] else .134):return false
	put(box.grow(1.922 if kind=="tree" else .888))
	urban.curb.append([kind,at,q,k])
	urban.yard_boxes.append(box if kind!="tree" else Rect2(at-Vector2.ONE*.241,Vector2.ONE*.482))
	if kind=="tree":
		urban.trees.append(at)
		urban.tree_grates[at]=true
	elif kind=="canopy":
		urban.pave(box.grow(.388))
	counts[kind]=counts.get(kind,0)+1
	return true

func survey(v):
	urban=v
	var west=v.index==21
	for group in [v.restricted,v.footprints,v.front,v.yard_boxes]:
		for r in group:put(r)
	# Real door aprons, bus bays, loading, ambulance and fire lanes.
	for lot in v.stores:
		var shape=Vector2(11.,8.4)
		if lot.q%2:shape=Vector2(shape.y,shape.x)
		put(Rect2(lot.entry+lot.front*3.-shape*.5,shape))
	if not west:
		put(Rect2(-218.,-24.,561.,48.))
		for side in [-1.,1.]:put(Rect2(-33.,73.*side-8.5,67.,17.))
	else:
		for z in [0.,-178.,89.]:
			for i in 21:put(Rect2(-321.21+32.*i,z+(1. if i%2==0 else -1.)*(6.52 if not z else 5.81)-1.21,2.42,2.42))
		for fire in [Vector2(194.,.0),Vector2(-164.,.0)]:
			put(Rect2(fire-Vector2(32.,12.),Vector2(64.,24.)))
		put(Rect2(15.,-10.,109.,19.))
		put(Rect2(137.,-12.,84.,23.))
	for i in v.lanes.size():
		var lane=v.lanes[i]
		var ew=lane.size.x>lane.size.y
		var axis=Vector2.RIGHT if ew else Vector2.DOWN
		var outward=Vector2.DOWN if ew else Vector2.RIGHT
		var base=lane.get_center()
		var half=maxf(lane.size.x,lane.size.y)*.5
		var width=minf(lane.size.x,lane.size.y)*.5
		var main=west and ew and absf(base.y)<1.
		var gap=width+(2.173 if not main else 3.431)
		var original=west and ew and base.y in [.0,-178.,89.]
		var light_gap=33.5 if west else 37.41
		if width<=2.21:continue
		for s in [-1,1]:
			var turn=(2 if s>0 else 0) if ew else (3 if s>0 else 1)
			var offset=base+outward*s*gap
			var seed_id=210+v.index*632+i*36+s
			var start=-half+14.+fposmod(119.276*i+s*7.17,13.)
			if half>155. and i%3!=1 and not main:
				for delta in [0.,9.,-11.,22.,-33.]:
					if try_at("canopy",offset+axis*(half*.61*s+delta),turn,seed_id):break
			if not original:
				var step=start+(light_gap if s<0 else .0)
				while step<half-10.:
					try_at("post",offset+axis*step,turn,seed_id+roundi(step+half))
					step+=2.*light_gap
			var t=start
			while t<half-9.:
				var k=absi(hash(Vector2i(seed_id,roundi(t))))
				var choice=["tree","tree","tree","tree","rack","bench","planter","tree","rail","hydrant","tree","crate","post","rail"][k%14]
				if choice=="post" and original:choice="tree"
				var xy=offset+outward*s*(.382 if choice=="tree" else -.348 if choice=="rail" else .0)+axis*t
				try_at(choice,xy,turn,k)
				t+=13.942+float(k%115)*.058
	# Road-name and direction arrows sit on the approach, clear of the
	# corner sight triangle and always facing approaching pedestrians.
	for row in v.lanes:
		if row.size.x<row.size.y or row.size.y<4.5:continue
		for cross in v.lanes:
			if cross.size.x>cross.size.y:continue
			var r=row.intersection(cross)
			if not r.has_area():continue
			var k=absi(hash(Vector2i(r.get_center())))
			for s in [-1,1]:
				if k%4 and s<0:continue
				var pos=r.get_center()+Vector2((r.size.x*.5+2.17)*s,(r.size.y*.5+1.758)*s)
				try_at("signal",pos,2 if s>0 else 0,k)
	v.street_counts=counts
