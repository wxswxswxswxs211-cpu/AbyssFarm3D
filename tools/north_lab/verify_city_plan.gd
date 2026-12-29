extends SceneTree
const W=preload("res://west_layout.gd")
const B=preload("res://city_blocks.gd")
const F=preload("res://city_frontage.gd")
const Services=preload("res://borough_fittings.gd")
const Flats=preload("res://port_blocks.gd")
const Traffic=preload("res://road_sites.gd")
const Test=preload("res://checks.gd")
var t=Test.new()
var types={}
var samples=0

func _initialize():
	call_deferred("inspect")

func middle(a):
	a.sort()
	return a[a.size()/2]

func census(v,anchors,points):
	var step=[]
	var neighbours=[]
	var relief=[]
	for a in anchors:
		var nearest=INF
		var n=0
		var lo=INF
		var high=-INF
		for b in points:
			var d=a.distance_to(b)
			if d>100.:continue
			if d>=1.:nearest=minf(nearest,d)
			n+=1
			var h=v.spot(b).y
			lo=minf(lo,h);high=maxf(high,h)
		step.append(nearest);neighbours.append(n);relief.append(high-lo)
	return [middle(step),middle(neighbours),middle(relief)]

func layout(v):
	var west=v.index==B.WEST
	var rows=W.stack if west else Flats.WINGS+[Flats.MARKET]
	var old=[]
	var built=[]
	for row in rows:
		old.append(Vector2(row[1],row[2]))
		built.append_array(Flats.plates(row))
	if not west:
		for i in B.Port.DOORS.size():
			var rect=B.Port.floor_plan(i)
			built.append(Rect2(rect.position-v.center,rect.size))
	else:built.append(W.CIVIC)
	var new_points=old.duplicate()
	var issues=[]
	var entries=[]
	var edge=[]
	var service=[]
	var land=[]
	var collision=[]
	var old_cars=[]
	var highest=-INF
	var lowest=INF
	for slot in range(Traffic.START.size())+Traffic.Extra.STOPS.keys():
		var q=v.here(Traffic.spawn(slot))
		if v.outside.has_point(q):old_cars.append(q)
	for lot in v.lots:
		if lot.use!="depot":new_points.append(lot.at)
		if not v.outside.encloses(lot.rect):edge.append(lot.at)
		for r in built:
			if r.grow(.819).intersects(lot.rect):issues.append([lot.at,r])
		built.append(lot.rect)
		for r in v.lanes:
			if lot.rect.grow(1.23).intersects(r):issues.append([lot.at,r])
		for q in old_cars:
			if lot.rect.grow(2.52).has_point(q):collision.append(q)
		for z in 7:
			for x in 7:
				var q=lot.rect.position+lot.rect.size*Vector2(x/6.,z/6.)
				var h=v.spot(q).y
				samples+=1
				highest=maxf(h,highest);lowest=minf(h,lowest)
				if h<lot.base-.032 or h>lot.floor+.033:land.append([lot.at,q,h-lot.floor])
		if lot.open:
			var approach=lot.path.grow(.249)
			for r in v.yard_boxes:
				if approach.intersects(r):entries.append([lot.type,r])
			var h=lot.floor-v.spot(lot.entry).y
			if h>.367:entries.append([lot.type,h])
			if v.on_avenue(lot.rect):service.append([lot.type,lot.at])
		if lot.type!="flat" and not types.has(lot.use):
			var shell=F.new()
			var mesh=shell.assemble(lot)
			var triangles=Vector3i(shell.indices.size()/3,shell.middle.size()/3,shell.silhouette.size()/3)
			types[lot.use]=triangles
			t.check(mesh.get_surface_count()==1 and triangles.x>triangles.y and triangles.y>triangles.z and triangles.z>10,"shared material and three levels "+lot.use)
	var before=census(v,old,old)
	var after=census(v,old,new_points)
	var city=census(v,new_points,new_points)
	print("SURVEY ",v.index," original ",old.size()," added ",v.lots.size()," blocks ",v.modules," housing+trade ",new_points.size()," PRE ",before," POST ",after," ALL ",city," rise ",highest-lowest)
	print("VERGE ",v.index," ",v.street_counts," yards ",v.yards.size()," aprons ",v.aprons.size()," trees ",v.trees.size())
	t.check(after[0]<before[0] and after[1]>=20 and after[1]>=before[1]+5,"a denser view from the identical old plots")
	t.check(not issues,"no overlap with the original services, existing stock or street "+str(issues.slice(0,3)))
	t.check(not entries,"all aprons clear "+str(entries.slice(0,3)))
	t.check(not edge and not service,"all addresses within bounds, clear of roads "+str(service))
	t.check(not land,"foundation covers terrain "+str(land.slice(0,4))+" count "+str(land.size()))
	t.check(not collision,"no old cars buried")
	t.check(v.stores.size()==5 and v.aprons.size()>11 and v.street_counts.size()>=9 and v.tree_grates.size()>75,"different curb uses and entries")
	if not west:
		t.check(highest-lowest>7. and v.flats.size()>=6,"suburbs climb the coast with original estate models")
		t.check(is_equal_approx(v.spot(Vector2(51.,33.)).y,B.Port.ORIGIN.y),"original harbour plane preserved")
		var max_grade=.0
		for r in v.lanes:
			var axis=Vector2.RIGHT if r.size.x>r.size.y else Vector2.DOWN
			var len=floori(maxf(r.size.x,r.size.y)*.5)-1
			for i in range(-len,len):
				var pt=r.get_center()+float(i)*axis
				max_grade=maxf(max_grade,absf(v.spot(pt+axis).y-v.spot(pt).y))
		t.check(max_grade<.169,"road incline "+str(max_grade))
	var overlap=[]
	for i in v.yard_boxes.size():
		var box=v.yard_boxes[i]
		for r in built:
			if r.intersects(box):overlap.append([box,r])
		for b in v.lanes:
			if b.grow(.249).intersects(box):overlap.append([box,b])
		for j in range(i):
			if v.yard_boxes[j].intersects(box):overlap.append([box,v.yard_boxes[j]])
		for xy in old_cars:
			if box.grow(2.46).has_point(xy):overlap.append([box,xy])
	t.check(not overlap,"service corridors, parking and curb fit "+str(overlap.slice(0,4))+" count "+str(overlap.size()))
	var wood=[]
	for xy in v.trees:
		for r in built:
			if r.grow(1.19).has_point(xy):wood.append([xy,r])
	t.check(not wood,"trunks spare the facade "+str(wood.slice(0,3)))

func inspect():
	W.setup()
	layout(B.sea())
	layout(W.neighbourhood)
	var new_ids=Services.loads(true)
	var old_ids=Services.loads()
	var overlap=[]
	for id in new_ids:
		if old_ids.has(id):overlap.append(id)
	t.check(not overlap and new_ids.size()>=35 and old_ids.size()==79,"new addresses independent of previous stock")
	print("CITY triangles ",types," samples ",samples)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
