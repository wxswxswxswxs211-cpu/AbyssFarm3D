extends SceneTree
# Run with --headless -s verify_coast_chart.gd -- --service in a test profile.
const PLAN=preload("res://coast_plan.gd")
const CHART=preload("res://coast_chart.gd")
const T=preload("res://checks.gd")
var t=T.new()
# Maximum distance from a centreline to its nearest service turnoff. Insert
# the fifteen turnoffs on their edges before propagating the distances.
func coverage(chart):
	var net=chart.survey
	var d={}
	var pumps={}
	for id in net.ids.values():d[id]=INF
	for idx in chart.fuel_order:
		var s=net.project(CHART.pos(idx))
		var e=s[0]
		if not pumps.has(e[0]):pumps[e[0]]=[]
		pumps[e[0]].append([e[1],s[1]])
		for i in 2:d[e[i]]=minf(d[e[i]],s[1].distance_to(e[2+i]))
	for k in net.ids.size():
		var dirty=false
		for e in net.edges:
			var size=e[2].distance_to(e[3])
			for i in 2:
				var other=d[e[1-i]]+size
				if d[e[i]]>other:
					d[e[i]]=other;dirty=true
		if not dirty:break
	var far=0.
	var where=Vector2.ZERO
	for e in net.edges:
		var length=e[2].distance_to(e[3])
		var n=ceili(length/50.)
		for i in n+1:
			var a=float(i)/n
			var here=e[2].lerp(e[3],a)
			var gap=minf(d[e[0]]+a*length,d[e[1]]+(1.-a)*length)
			for s in pumps.get(e[0],[]):
				if s[0]==e[1]:gap=minf(gap,here.distance_to(s[1]))
			if gap>far:far=gap;where=here
	print("SERVICE DISTANCE ",far," at ",where)
	t.check(is_finite(far) and far<5000.,"all road sections connect to fuel")
	var station=CHART.pos(PLAN.SITES.find_custom(func(site):return site[1]=="reactor"))
	for entry in [Vector2(5680.,-3260.),Vector2(5230.,-3700.)]:
		var approach=net.route(entry,station)
		t.check(approach.size()>=3 and net.length(approach)<729.,"direct access from "+str(entry))
	for i in chart.fuel_order:
		var path=net.route(CHART.pos(0),CHART.pos(i))
		t.check(path.size()>=2 and net.length(path)>=CHART.pos(0).distance_to(CHART.pos(i))-29.,"road to fuel "+str(i))
	t.check(is_equal_approx(net.length(net.route(CHART.pos(24),CHART.pos(8))),540.),"cedar junction turns west onto actual cross-road")
	t.check(net.graph.get_point_count()==net.ids.size(),"no route query nodes retained")
	t.check(net.route(CHART.pos(18),CHART.pos(1)).is_empty(),"no invented road on mountain summit")
	t.check(absf(net.length(net.route(Vector2(255.,12.15),CHART.pos(1)))-130.)<.1,"same segment has no backtracking")

var photos=DisplayServer.get_name()!="headless"

func _initialize():call_deferred("run")
func run():
	if not OS.get_cmdline_user_args().has("--service"):
		push_error("Use -- --service");quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	var g=current_scene
	t.g=g
	g.set_physics_process(false)
	var sheet=g.ui.atlas
	var chart=sheet.coast
	var old=g.pawn.position
	t.press_key(KEY_M)
	t.check(g.play.atlas and sheet.visible and not sheet.coast_page and sheet.inset.visible,"opening at yard shows street")
	t.press_key(KEY_R)
	t.check(sheet.coast_page and not sheet.region_page and not sheet.inset.visible,"R opens survey and hides floor detail")
	var started=Time.get_ticks_usec()
	while not chart.advance(3000):await process_frame
	print("Survey microseconds remaining on open ",Time.get_ticks_usec()-started)
	sheet.queue_redraw()
	await t.wait_frames(2)
	t.check(chart.relief.get_size()==Vector2(CHART.CELLS),"cached terrain plate")
	t.check(CHART.point(PLAN.REGION.position)==CHART.FRAME.position and CHART.point(PLAN.REGION.end)==CHART.FRAME.end,"220 square km without stretching")
	t.check(CHART.cell(PLAN.REGION.position)=="A1" and CHART.cell(PLAN.REGION.end)=="H7","grid corners")
	t.check(chart.roads.size()==PLAN.LINES.size() and chart.stops.size()==PLAN.SITES.size(),"region road and site coverage")
	t.check(chart.fuel_order.size()==15 and chart.destination==0,"nearest landmark in street and fuel count")
	t.check(CHART.bearing(Vector2.RIGHT*10.).ends_with("090°") and CHART.bearing(Vector2.UP*10.).ends_with("000°"),"bearings from north clockwise")
	t.check(CHART.bearing(Vector2.UP)=="已到达","within two metres is at destination")
	if photos:await t.snap("coast_street")
	t.press_key(KEY_END)
	t.check(chart.destination==1 and chart.fuel_order[0]==1,"nearest pump to yard is east station")
	t.check(chart.trip.size()>1 and chart.trip_length>300.,"fuel turnoff highlighted")
	coverage(chart)
	if photos:await t.snap("coast_fuel_route")
	t.press_key(KEY_DOWN)
	t.check(chart.destination==chart.fuel_order[1],"down browses fuel by range")
	t.press_key(KEY_UP)
	t.check(chart.destination==1,"up returns to nearest fuel")
	t.press_key(KEY_HOME)
	t.check(chart.destination==0 and g.pawn.position==old,"Home returns to local site, no teleport")
	t.press_key(KEY_PAGEUP)
	t.check(sheet.region_page and not sheet.inset.visible,"retain planning insert")
	t.press_key(KEY_PAGEDOWN)
	t.check(not sheet.region_page and sheet.coast_page,"return to region")
	t.press_key(KEY_R)
	t.check(not sheet.coast_page and sheet.inset.visible,"return to street")
	t.press_key(KEY_ESCAPE)
	for i in [16,17,18,6,25]:
		var p=CHART.pos(i)
		g.pawn.position=Vector3(p.x,PLAN.height(p.x,p.y),p.y)
		t.press_key(KEY_M)
		t.check(sheet.coast_page and chart.destination==i and not sheet.inset.visible,"outside follows "+str(i))
		t.check(sheet.plan.outside(p) and sheet.here().distance_to(p)<.01 and not g.ui.hud.visible,"paper region centered "+str(i))
		t.press_key(KEY_RIGHT)
		t.check(chart.destination==i+1,"cycle destination "+str(i))
		t.press_key(KEY_LEFT)
		if photos and i in [16,18]:await t.snap("coast_site_"+str(i))
		t.press_key(KEY_END)
		var nearest=p.distance_to(CHART.pos(chart.destination))
		for id in chart.fuel_order:nearest=minf(nearest,p.distance_to(CHART.pos(id)))
		t.check(is_equal_approx(nearest,p.distance_to(CHART.pos(chart.destination))),"End selects nearest fuel "+str(i))
		t.press_key(KEY_R)
		t.check(sheet.browse>=0 and not sheet.coast_page,"far away can browse actual street "+str(i))
		t.press_key(KEY_M)
		if photos and i in [16,18]:
			# Physics is paused. Stream the location explicitly before taking
			# a photograph outside the sheet, otherwise this only shows sky.
			g.region.ensure(g)
			g.pawn.position.y=g.region.ground_at(p.x,p.y)+.05
			g.first=true
			g.play.clear()
			g.pitch=-.14;g.yaw=.76
			g.camera_tick(1.)
			g.prompts=g.action_hint(g.focused());g.note_time=0.;g.frames=504
			g.ui.status()
			await t.snap("coast_view_"+str(i))
			t.check(not sheet.visible and g.ui.hud.visible and g.ui.condition.size.y<=72 and chart.relief!=null,"terrain stays on the paper after closing")
	g.pawn.position=old
	t.check(not sheet.plan.outside(sheet.here()) and not sheet.coast_page and not sheet.visible,"back in street")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
