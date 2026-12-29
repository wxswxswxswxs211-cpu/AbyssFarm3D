extends SceneTree
# The terrain belongs to the real collision grid. Tests below inspect
# actual metre samples and neighbouring worker results, not the paper map.
const P=preload("res://coast_plan.gd")
const Tile=preload("res://coast_survey.gd")
var t=preload("res://checks.gd").new()

func _initialize():
	call_deferred("survey")

func survey():
	P.setup()
	relief_sheet()
	slabs()
	for i in [6,18,19,31]:
		var row=P.SITES[i]
		grades(i,Vector2(row[2],row[3]))
	for i in [23,25,26,27,28,29,30]:
		var row=P.SITES[i]
		var low=INF
		var high=-INF
		for dx in range(-80,81,10):
			for dz in range(-80,81,10):
				var y=P.height(row[2]+dx,row[3]+dz)
				low=minf(low,y)
				high=maxf(high,y)
		print("COURT ",row[0]," ",low,"..",high)
		t.check(high-low>1.8 and high-low<14. and low>P.SEA+.6,"graded neighbourhood "+row[0])
	for n in range(1,16):
		var a=P.SITES[n]
		var flat=0.
		for dx in range(-20,21,5):
			for dz in range(-20,21,5):
				flat=maxf(flat,absf(P.unbuilt(a[2]+dx,a[3]+dz)-P.height(a[2],a[3])))
		t.check(flat<.008,"forecourt upper and lower corners "+str(n)+" variance %.5f"%flat)
	for center in [Vector2(-3370,-5680),Vector2(-2350,-4850),Vector2(-6123,-2050),Vector2(-1310,3680),Vector2(-2950,-4010),Vector2(-3050,-3880),Vector2(5030,1470)]:
		border(P.cell_at(center.x,center.y))
	var relief=0
	for p in [Vector2(-1120,-1335),Vector2(1203,-620),Vector2(-3320,1390),Vector2(-570,1530),Vector2(2870,2200),Vector2(-1010,4830),Vector2(2840,-3370),Vector2(4680,-1430)]:
		var top=P.height(p.x,p.y)
		var trough=INF
		for j in 12:
			var s=p+Vector2.from_angle(j*TAU/12.)*590.
			trough=minf(trough,P.height(s.x,s.y))
		print("DIVIDE ",p," ",top,"..",trough)
		if top-trough>20.:relief+=1
	t.check(relief>=7,"local divides instead of flat intercity horizons")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)

func slabs():
	var src=preload("res://glacial_stones.gd").new()
	src.prepare(null)
	for k in 3:
		var near=src.close[k].surface_get_arrays(0)
		var far=src.middle[k].surface_get_arrays(0)
		var vertices=near[Mesh.ARRAY_VERTEX]
		var reduced=far[Mesh.ARRAY_VERTEX]
		var smallest=INF
		for i in range(0,vertices.size(),3):
			smallest=minf(smallest,(vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).length())
		var a=src.close[k].get_aabb()
		var b=src.middle[k].get_aabb()
		var delta=maxf(a.position.distance_to(b.position),a.end.distance_to(b.end))
		t.check(vertices.size()==3864 and reduced.size()==576,"graded stone budget "+str(k))
		t.check(smallest>.000001 and delta<.19,"piece normals and stable footprint "+str(k)+" "+str(delta))
		t.check(a.position.y<.0 and a.end.y>.33 and src.shapes[k].points.size()>11,"embedded mass and collider "+str(k))

func relief_sheet():
	var atlas=preload("res://bake_landform.gd")
	var image=atlas.read_grid()
	t.check(image!=null and image.get_size()==Vector2i(401,345),"whole mainland elevation atlas")
	if image==null:return
	var invalid=0
	var delta=0.
	for j in range(0,atlas.HEIGHT,4):
		for i in range(0,atlas.WIDTH,4):
			var x=P.REGION.position.x+i*atlas.STEP
			var z=P.REGION.position.y+j*atlas.STEP
			var h=P.height(x,z)
			var y=atlas.sample(image,i,j)
			delta=maxf(delta,absf(h-y))
			if (y<P.SEA)!=(h<P.SEA):invalid+=1
	t.check(delta<.011,"range grid and walkable land within 11 mm at surveyed vertices "+str(delta))
	t.check(invalid==0,"sea and land elevations survive encoding")

func grades(index:int,at:Vector2):
	var grid=PackedFloat32Array()
	for z in range(-320,331,10):
		for x in range(-320,331,10):
			grid.append(P.height(at.x+x,at.y+z))
	var slopes=PackedFloat32Array()
	var steep=0
	for iz in 65:
		for ix in 65:
			var a=iz*66+ix
			var s=Vector2(grid[a+1]-grid[a],grid[a+66]-grid[a]).length()*.1
			if s>1.17:steep+=1
			slopes.append(s)
	slopes.sort()
	print("GRADE ",index," p95 %.3f worst %.3f steep %d / %d"%[slopes[4013],slopes[-1],steep,slopes.size()])
	t.check(slopes[-1]<(1.45 if index==18 else 1.14),"no abrupt bank "+str(index))
	t.check(slopes[4013]<(1.3 if index==18 else .9),"smooth approach "+str(index))
	if index==18:t.check(absf(P.height(at.x,at.y)-924.)<.01 and steep>0 and steep<414,"retain peak and steep flank")
	else:t.check(steep==0,"no pinched terrain at the pass "+str(index))

func border(cell:Vector2i):
	var jobs=[]
	for step in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN]:
		var q=Tile.new(cell+step,P.WIDTH,P.STEP)
		q.start()
		jobs.append(q)
	for q in jobs:q.finish()
	var worst=.0
	var gap=.0
	var pitch=.0
	var orient=.0
	for j in range(1,3):
		for a in P.WIDTH:
			var k=a*P.WIDTH if j==1 else a
			var b=k+(P.N if j==1 else P.WIDTH*P.N)
			gap=maxf(gap,absf(jobs[0].samples[b]-jobs[j].samples[k]))
			worst=maxf(worst,jobs[0].normals[b].distance_to(jobs[j].normals[k]))
		var m=jobs[j].ridge
		var r=jobs[0].ridge
		if m and r:
			var cnt=r.zs.size() if j==1 else r.xs.size()
			for a in cnt:
				var k=a*m.xs.size() if j==1 else a
				var b=(a+1)*r.xs.size()-1 if j==1 else r.xs.size()*(r.zs.size()-1)+a
				gap=maxf(gap,absf(r.heights[b]-m.heights[k]))
				worst=maxf(worst,r.slopes[b].distance_to(m.slopes[k]))
	for a in jobs[0].normals:orient=maxf(orient,absf(a.length()-1.))
	for j in range(0,240,13):
		for i in [7.16,35.1,201.62]:
			var p=Vector2(cell*P.CELL)+Vector2(i,j+.28)
			var h=P.plane(jobs[0].samples,cell,p.x,p.y)
			pitch=maxf(pitch,absf(h-P.unbuilt(p.x,p.y)))
	t.check(gap<.0001,"contiguous survey "+str(cell))
	t.check(worst<.0002 and orient<.00001,"shared unit normals "+str(cell)+" delta "+str(worst))
	t.check(pitch<.0003,"predict grade before stream "+str(cell)+" delta "+str(pitch))
