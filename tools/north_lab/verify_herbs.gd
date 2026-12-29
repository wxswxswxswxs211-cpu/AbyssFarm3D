extends "res://verify_coast.gd"
# Compare generation with the uploaded batches in a separate Forward+ run.
var field
var peaks=[]
var habitats={}
var maximum=0

func scatter(tile):
	return field.Survey.new(g.region,tile,field.shade).scatter()
func plant_at(position:Vector2,tag:String):
	var region=g.region
	g.pawn.position=Vector3(position.x,P.height(position.x,position.y)+.04,position.y)
	region.ensure(g)
	field.request(g)
	var ticks=0
	while not field.queue.is_empty() and ticks<256:
		await process_frame
		var elapsed=Time.get_ticks_usec()
		field.step(g)
		var cost=(Time.get_ticks_usec()-elapsed)*.001
		peaks.append(cost)
		if cost>3.:print("STALL ",tag," remaining ",field.queue.size()," ms ",cost)
		var count=field.samples.size()
		field.step(g)
		maximum=maxi(maximum,field.samples.size())
		if count!=field.samples.size() or field.pending.size()>field.PIPELINE:push_error("two batches in a single frame")
		ticks+=1
	t.check(field.queue.is_empty() and field.samples.size()<=81,"bounded ring "+tag)
	var mismatch=0
	var total=0
	var seen=0
	var densest=Vector2i.ZERO
	var peak=-1
	var actual=DisplayServer.get_name()!="headless"
	var overlap=false
	for tile in field.samples:
		var draw=field.samples[tile]
		if draw==null:continue
		var poses=scatter(tile)
		if peak<poses.size():densest=tile;peak=poses.size()
		if draw.multimesh.instance_count!=poses.size() or draw.material_override!=field.plant or draw.multimesh.mesh!=field.mesh:mismatch+=1
		for i in poses.size():
			var model=poses[i][0]
			if actual and (not model.is_equal_approx(draw.multimesh.get_instance_transform(i)) or not poses[i][1].is_equal_approx(draw.multimesh.get_instance_custom_data(i))):mismatch+=1
			var w=model.origin+draw.position
			var p=Vector2(w.x,w.z)
			if field.Survey.excluded(p) or P.road_gap(p.x,p.y)<5.96 or region.HOME.has_point(p):overlap=true
			if absf(w.y+.046-region.ground_at(w.x,w.z))>.003:overlap=true
			habitats[roundi(poses[i][1].a*3.)]=true
			total+=1
			if p.distance_squared_to(position)<25.*25.:seen+=1
	var rows=scatter(densest) if peak>=0 else []
	t.check(not overlap and mismatch==0,"clear of paved surfaces, grounded, matching mesh "+tag+" "+str(mismatch))
	t.check(peak<0 or rows==scatter(densest),"deterministic density "+tag)
	print("AT ",tag," total ",total," near ",seen," patches ",field.samples.size()," ticks ",ticks)
	if tag in ["station","hospital","peak"]:t.check(total==0,"no plants under "+tag)
	if tag in ["summer","delta","path"]:t.check(seen>97,"natural verge in range "+tag)
	if actual and tag=="summer":
		g.cam.look_at_from_position(g.pawn.position+Vector3.UP*1.6,g.pawn.position+Vector3(1.,1.44,-1.))
		for active in [false,true]:
			field.root.visible=active
			for i in 11:await process_frame
			var start=Time.get_ticks_usec()
			for i in 80:await process_frame
			var frame=(Time.get_ticks_usec()-start)/80000.
			print("FRAME ",tag," herbs ",active," drawn ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," ms ",frame)
	return rows

func outrun():
	# Cross two grids and reverse with surveys still pending. Changing the
	# order must not block generation, or attach the old patch in a new town.
	var region=g.region
	var origin=Vector2(-1145.,53.)
	for i in 24:
		var route=origin+Vector2(20.,-9.)*(i if i<=12 else 24-i)
		g.pawn.position=Vector3(route.x,P.height(route.x,route.y)+.08,route.y)
		await process_frame
		region.ensure(g)
		field.step(g)
	t.check(field.pending.size()<=field.PIPELINE and field.samples.size()<=81,"rapid direction change stays bounded")
	await plant_at(origin,"turn")
	t.check(field.wanted.is_empty() and field.pending.is_empty(),"completed off-axis jobs do not block the near queue")
	field.close()
	region.ensure(g)
	await process_frame
	g.pawn.position=Vector3(5600.,-15.,1519.)
	region.ensure(g)
	await plant_at(Vector2(5600.,1519.),"harbour")
	t.check(field.samples.keys().all(func(cell):return (field.patch_cell-cell).length_squared()<=25),"no stale meadow after unload")

func trip():
	if not OS.get_cmdline_user_args().has("--coast"):quit(2);return
	change_scene_to_file("res://review.tscn")
	for i in 10:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	g.ui.hide();g.pawn.hide();g.hand_view.hide()
	field=g.region.herbs
	var sky=g.zone.shift
	sky.set_day(10);sky.set_time(813.);sky.set_weather(g,1,true)
	var seed_before=sky.forecast_seed
	var prior=await plant_at(Vector2(-1112.,30.),"summer")
	await plant_at(Vector2(0.,-38.),"station")
	await plant_at(Vector2(4650.,1500.),"hospital")
	await plant_at(Vector2(-3342.,-5761.),"peak")
	await plant_at(Vector2(P.shore(2240.)-28.,2240.),"delta")
	await plant_at(Vector2(-1000.,192.),"path")
	var saved=await plant_at(Vector2(-1112.,30.),"return")
	t.check(saved==prior and saved.size()>0,"same scatter after crossing map")
	t.check(habitats.size()==4,"heath, grassland, reeds and salt marsh")
	t.check(sky.forecast_seed==seed_before,"scenery uses an independent random stream")
	for d in [4,12,17,24]:
		sky.set_day(d)
		g.region.weather(g)
		var v=field.plant.get_shader_parameter("climate")
		t.check(int(v.x)==sky.season and is_equal_approx(v.y,sky.snow_depth),"season and settled snow "+str(d))
	sky.snow_depth=.36;g.region.weather(g)
	t.check(not field.root.visible,"snow covers all low profiles")
	sky.snow_depth=.0;g.region.weather(g)
	t.check(field.root.visible,"spring reveal")
	await outrun()
	peaks.sort()
	print("PATCH p50 ",peaks[peaks.size()/2]," p95 ",peaks[floori(peaks.size()*.95)]," ms, max ",peaks.back()," resident ",maximum)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
