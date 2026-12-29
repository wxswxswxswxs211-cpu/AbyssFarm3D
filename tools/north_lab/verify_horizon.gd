extends SceneTree
# Run only in a disposable copy. All changes of region use the production
# fill, sample, mesh and collision path, with the normal main scene.
const P=preload("res://coast_plan.gd")
const DT=1./60.
var t=preload("res://checks.gd").new()
var g
var r
var commits=0
var worst=0
func _initialize():call_deferred("run")

func relocate(x,z):
	var pos=Vector3(x,P.height(x,z)+.08,z)
	g.pawn.position=pos
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=pos
	r.ensure(g)
	var middle=P.cell_at(x,z)
	var valid=true
	for dx in range(-1,2):
		for dz in range(-1,2):
			var k=middle+Vector2i(dx,dz)
			if not r.cells.has(k) or r.wanted.has(k):valid=false;continue
			var rec=r.cells[k]
			if not rec.node.is_inside_tree() or not rec.node.get_child(1) is StaticBody3D:valid=false
	t.check(valid,"nine immediate colliders "+str(middle))

func aligned(spot:Vector2):
	var y=r.ground_at(spot.x,spot.y)
	var origin=Vector3(spot.x,y,spot.y)
	var hit=g.cast(origin+Vector3.UP*.45,origin-Vector3.UP*.45)
	return hit and hit.collider.get_meta("surface","")=="earth" and absf(y-hit.position.y)<.0035

func settle(label):
	var start=Time.get_ticks_usec()
	var peak=0
	var safe=true
	var progress=0
	var n=0
	for j in 460:
		await physics_frame
		var before=r.queue.size()
		# Simulate catch-up ticks in a single rendering frame.
		var stamp=Time.get_ticks_usec()
		for i in 7:r.stream_ground(g)
		var cost=Time.get_ticks_usec()-stamp
		peak=maxi(peak,cost)
		var delta=before-r.queue.size()
		if delta<0 or delta>1 or r.wanted.size()!=r.queue.size() or r.surveys.size()>r.MAX_SURVEYS:safe=false
		progress+=delta
		n=j+1
		if not r.queue and not r.surveys:break
	var total=Time.get_ticks_usec()-start
	worst=maxi(worst,peak)
	commits+=progress
	print("BACKLOG ",label," frames=",n," cells=",progress," wall_ms=",total*.001," main_worst_ms=",peak*.001)
	t.check(safe and progress>0,label+" one commit per rendered frame, at most two jobs")
	t.check(r.queue.is_empty() and r.wanted.is_empty() and r.surveys.is_empty(),label+" queue drains")
	var complete=true
	var clean=true
	var checked=0
	for key in r.cells:
		var cell=r.cells[key]
		var center=(Vector2(key)+Vector2.ONE*.5)*P.CELL
		if center.distance_to(r.anchor)>r.RANGE+260.:clean=false
		if not cell.node.is_inside_tree():clean=false
		if cell.heights.size()!=r.WIDTH*r.WIDTH:complete=false;continue
		if cell.paint.get_shader_parameter("weather")!=r.surface.get_shader_parameter("weather"):complete=false
		# Check the source height and exact seam equality, including signs
		# and negative coordinates. The surface and collider share triangles.
		var point=Vector2(key*P.CELL)
		for j in [0,5,13,23,25]:
			for i in [0,7,20,25]:
				var h=P.height(point.x+i*r.STEP,point.y+j*r.STEP)
				if absf(cell.heights[j*r.WIDTH+i]-h)>.0001:complete=false
				checked+=1
		for other in [Vector2i.RIGHT,Vector2i.DOWN]:
			if not r.cells.has(key+other):continue
			var heights=r.cells[key+other].heights
			for j in r.WIDTH:
				var k=j*r.WIDTH if other==Vector2i.RIGHT else j
				var gap=r.N if other==Vector2i.RIGHT else r.WIDTH*r.N
				if cell.heights[k+gap]!=heights[k]:complete=false
	t.check(complete and checked>950,label+" height, shared seam and weather "+str(checked)+" samples")
	t.check(clean and r.cells.size()<140,label+" no stale terrain after a jump")

func change_region():
	relocate(4710.,1497.3)
	await physics_frame
	r.stream_ground(g)
	t.check(r.surveys.size()>0,"preload port fringe")
	var old=r.surveys.keys()
	relocate(-3334.,-5772.)
	await physics_frame
	r.stream_ground(g)
	relocate(7240.,2230.)
	await physics_frame
	r.stream_ground(g)
	relocate(-6699.,150.)
	g.zone.shift.snow_depth=.24
	r.weather(g)
	await settle("west")
	t.check(old.all(func(k):return not r.cells.has(k)),"discard results from unloaded port")
	t.check(aligned(Vector2(-6655.3,150.7)) and aligned(Vector2(-6749.99,150.7)) and aligned(Vector2(-6750.01,150.7)),"road collider on both sides of edge")
	relocate(-3334.,-5772.)
	await settle("ridge")
	t.check(aligned(Vector2(-3342.,-5776.)) and aligned(Vector2(-3266.12,-5710.31)),"alpine slopes agree with ray height")
	relocate(7182.,3000.)
	await settle("sea")
	t.check(r.ocean.visible and r.ground_at(7163.,2960.)<P.SEA and aligned(Vector2(7163.,2960.)),"seabed and sea level are separate")

func drive():
	var car=g.motor
	var start=Vector3(-6880.,P.height(-6880.,150.)+.01,150.)
	car.position=start;car.heading=-PI*.5;car.parts.fill(true);car.fuel=4.
	relocate(start.x,start.z)
	await t.wait_frames(2)
	car.sync_body()
	car.sit(g,0)
	var k=P.cell_at(start.x,start.z)
	var seams=0
	var valid=true
	for i in 1830:
		car.drive(g,DT,Vector2.UP,false)
		r.tick(g,DT)
		if car.speed==0. or absf(car.position.y-r.ground_at(car.position.x,car.position.z))>.062:valid=false;break
		var key=P.cell_at(car.position.x,car.position.z)
		if key!=k:
			seams+=1
			k=key
		if not r.cells.has(k):valid=false;break
		if car.position.x>= -6450.:break
		if i%8==0:await physics_frame
	print("CROSS ",car.position," metres=",car.distance," seams=",seams)
	t.check(valid and seams>=2 and car.position.x-start.x>420.,"drive through adjacent terrain cells without missing support")
	car.release(g)

func run():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists("user://tishina_auto.json") or FileAccess.file_exists("user://street_01.json"):
		printerr("FRESH PROFILE AND --coast REQUIRED");quit(2);return
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g;r=g.region
	await t.wait_frames(9)
	g.set_physics_process(false)
	await change_region()
	await drive()
	relocate(4513.,1523.)
	await physics_frame
	r.stream_ground(g)
	t.check(not r.surveys.is_empty(),"quit with surveys in flight")
	g.silence_for_exit()
	t.check(not r.surveys and not r.wanted and not r.queue and not g.is_physics_processing(),"join and retire pending work")
	r.close_surveys()
	t.check(r.surveys.is_empty(),"safe to exit twice")
	print("DRAIN total_cells=",commits," peak_main_us=",worst)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
