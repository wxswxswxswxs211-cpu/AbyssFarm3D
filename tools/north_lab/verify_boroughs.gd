extends SceneTree
const B=preload("res://borough_plan.gd")
const M=preload("res://borough_masonry.gd")
const Services=preload("res://borough_fittings.gd")
const Move=preload("res://town_clearance.gd")
const Test=preload("res://checks.gd")
var t=Test.new()
var loads={}
var count=0
var lots=0
var corners=0
var chimneys=0
var depots=0
var town_neighbours=[]
var country_neighbours=[]
var town_corners=[]
var country_corners=[]
var mesh_counts={}
var shelters=0
var allotments=0
var curbs=0
var crowns=0
var slots=0
var useful={}

func median(values):
	var a=values.duplicate()
	a.sort()
	return a[a.size()/2]

func density(v):
	var nearest=[]
	var around=[]
	var grades=[]
	for a in v.lots:
		if a.type=="shed" or a.open:continue
		var gap=INF
		var other=0
		var lo=INF
		var hi=-INF
		for b in v.lots:
			if b.type=="shed" or b.open:continue
			var d=a.at.distance_to(b.at)
			if d>100.:continue
			other+=1
			if d>2.:gap=minf(gap,d)
			lo=minf(lo,b.floor);hi=maxf(hi,b.floor)
		if gap<INF:nearest.append(gap)
		around.append(other);grades.append(hi-lo)
	var near=median(nearest)
	var rings=median(around)
	if v.town:
		town_neighbours.append_array(nearest);town_corners.append_array(around)
	else:
		country_neighbours.append_array(nearest);country_corners.append_array(around)
	t.check(near>13. and near<34. and rings>=6,"coherent frontage at "+str(v.index))
	print("FORM ",v.index," lots ",v.lots.size()," URBAN ",v.flats.size()," services ",v.stores.size()," trees ",v.trees.size()," spacing %.2f / %d / %.2f"%[near,rings,median(grades)])

func test(n):
	var v=B.fetch(n)
	var overlap=[]
	var blocked=[]
	var ramp=[]
	var flanks=[]
	var goods=[]
	var mesh_issues=[]
	var lost=[]
	var trees=[]
	var roads=[]
	var shape=Vector3i.ZERO
	var plan=B.new()
	plan.work(n)
	t.check(plan.lots==v.lots and plan.trees==v.trees,"stable parcel IDs "+str(n))
	t.check(v.lanes.size()<=8 and v.stores.size()<=5 and v.stores.size()==B.SHOPS[n].size(),"all street and retail masks fit "+str(n))
	for i in v.lots.size():
		var a=v.lots[i]
		var r=a.rect
		for j in range(i+1,v.lots.size()):
			if r.grow(.582).intersects(v.lots[j].rect):overlap.append(i)
		for lane in v.lanes:
			if lane.grow(1.1).intersects(r):roads.append(i)
		for x in [.0,.25,.5,.75,1.]:
			for y in [.0,.25,.5,.75,1.]:
				var q=r.position+r.size*Vector2(x,y)
				var pt=v.global(q)
				var at=v.spot(q)
				if B.P.road_sample(pt).x<8.009 or B.P.RAIL.reserve(pt):blocked.append(i)
				if absf(B.P.unbuilt(pt.x,pt.y)-at.y)>.001:lost.append(i)
				if at.y>a.floor-.017 or at.y<a.base+.041:flanks.append(i)
				corners+=1
		if a.open:
			count+=1
			for step in [.0,.446,.921,1.25,1.54]:
				var q=a.entry+a.front*step
				var rise=a.floor-v.spot(q).y
				if rise<.038 or rise>.385:ramp.append([a.type,rise])
			var survey=Services.layout(a)
			slots+=survey.sockets
			for key in Services.PROGRAM[a.type][2]:
				var id=Services.stock_id(n,a,key)
				if not loads.has(id) or not v.sheltered(loads[id][1]):goods.append(id)
		if a.type=="flat":continue
		var fixture=M.new()
		var mesh=fixture.assemble(a)
		var total=Vector3i(fixture.indices.size()/3,fixture.middle.size()/3,fixture.silhouette.size()/3)
		shape+=total
		if not a.type in mesh_counts:mesh_counts[a.type]=[]
		mesh_counts[a.type].append(total.x)
		if mesh.get_surface_count()!=1 or not mesh.get_aabb().is_finite() or total.z>total.y or total.x<total.y:
			mesh_issues.append(i)
		if a.type=="shed":depots+=1
		for k in range(0,fixture.indices.size(),3):
			var ia=fixture.indices[k];var ib=fixture.indices[k+1];var ic=fixture.indices[k+2]
			var v0=fixture.vertex[ia]
			var band=(fixture.vertex[ib]-v0).cross(fixture.vertex[ic]-v0)
			if not band.is_finite() or band.dot(fixture.normal[ia])>=-.0000001:
				mesh_issues.append([i,k]);break
		if a.type=="walkup":chimneys+=1
	var occupied=[]
	for item in v.yards:useful[item[0]]=useful.get(item[0],0)+1
	shelters+=v.stops.size()
	curbs+=v.parking.size()
	allotments+=v.verge.size()
	crowns+=v.trees.size()
	for r in v.stops+v.parking+v.verge+v.yard_boxes:
		for lane in v.lanes:
			if r.intersects(lane):occupied.append(r)
		for pad in v.footprints:
			if r.intersects(pad):occupied.append(pad)
	t.check(not occupied and v.rows.size()==v.verge.size() and v.parking.size()>=4 and (n==24 or v.stops.size()==2),"shelters, gardens, bays clear "+str(n))
	lots+=v.lots.size()
	for p in v.trees:
		if v.lane_at(p) or B.P.road_sample(v.global(p)).x<6.159:trees.append(p)
		for r in v.footprints:
			if r.grow(.315).has_point(p):trees.append(p)
	t.check(overlap.is_empty(),"no intersecting overhangs "+str(n)+" "+str(overlap.slice(0,2)))
	t.check(blocked.is_empty() and roads.is_empty(),"no arterial, rail or alley conflict "+str(n)+" "+str(blocked.slice(0,3))+" "+str(roads.slice(0,3)))
	t.check(flanks.is_empty() and lost.is_empty(),"continuous footings "+str(n)+" "+str(flanks.slice(0,3))+" "+str(lost.slice(0,2)))
	t.check(trees.is_empty(),"no tree in road/house "+str(n)+" "+str(trees.slice(0,2)))
	t.check(goods.is_empty() and ramp.is_empty(),"shop access and goods "+str(n)+" "+str(ramp.slice(0,3))+" "+str(goods.slice(0,2)))
	t.check(mesh_issues.is_empty(),"finite meshes, positive area and consistent winding "+str(n)+" "+str(mesh_issues.slice(0,3)))
	for i in [0,v.lots.size()-1]:
		var old=v.spot(v.lots[i].at)
		var pos=Move.safe(null,3,old,true,[old])
		var spot=Move.safe(null,3,old,false,[pos])
		t.check(not v.box_at(v.here(pos),2.54) and not v.box_at(v.here(spot),.46) and pos.distance_to(spot)>3.08,"relocate old car and person "+str(n)+" "+str(i))
		t.check(Move.safe(null,Move.STAGE,old,true,[])==old,"never move current save "+str(n))
	density(v)
	print("BUILD ",n," ",shape)

func _initialize():
	call_deferred("run")

func run():
	loads=Services.loads()
	for n in B.DISTRICTS:test(n)
	for k in ["cottage","walkup","work","shed","hip"]:
		var a=mesh_counts[k]
		print("MESH ",k," ",a.size()," ",a.min(),"..",median(a),"..",a.max())
	t.check(count==22 and lots>=558 and loads.size()>=60,"all service premises and stock")
	t.check(median(country_neighbours)>median(town_neighbours)+4. and median(town_corners)>median(country_corners)+5,"village gardens remain larger than town lots")
	t.check(useful.size()>=8 and useful.bins>60 and useful.glasshouse>5,"different service and household objects")
	print("COURTS ",useful)
	print("DISTRICT posts ",shelters," curb bays ",curbs," gardens ",allotments," crowns ",crowns," addressable points ",slots)
	print("ALL lots ",lots," shops ",count," sheds ",depots," multi ",chimneys," floor samples ",corners," goods ",loads.size())
	print("TOWN ",median(town_neighbours)," / ",median(town_corners)," VILLAGE ",median(country_neighbours)," / ",median(country_corners))
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(0 if t.errors==0 else 1)
