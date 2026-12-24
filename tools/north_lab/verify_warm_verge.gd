extends SceneTree

# Run with Godot --headless --script verify_warm_verge.gd -- --seasons.
# Use --verge-photos instead of --headless for matching outdoor frames.
func _initialize():call_deferred("run")

func run():
	var args=OS.get_cmdline_user_args()
	if not args.has("--seasons"):
		push_error("The isolated season tour is required.");quit(2);return
	var g=load("res://review.tscn").instantiate()
	root.add_child(g)
	for frame in 7:await physics_frame
	g.set_physics_process(false)
	var t=load("res://checks.gd").new();t.g=g
	var terrain=g.terrain
	var v=terrain.meadow
	var s=g.zone.shift
	var k=g.kit
	var roof=k.rain.mesh.material.get_shader_parameter("roofs")
	t.check(g.field_test and g.season_test,"isolated weather tour")
	t.check(terrain.rain_marks.get_shader_parameter("roofs")==roof,"road splashes use the same roof mask as falling rain")
	t.check(v.patches.size()>5 and v.stem_count>1500,"grass grouped into culled roadside patches")
	var clear=true
	var positions=0
	# The dummy renderer returns identity for every MultiMesh transform.
	# Check the reproducible generator in headless mode and transforms
	# read back from the GPU-backed instances when capturing proof.
	var points=PackedVector3Array()
	if DisplayServer.get_name()=="headless":
		for rows in v.generate(g)[1].values():
			for row in rows:points.append(row[0].origin)
	else:
		for patch in v.patches:
			var batch=patch.multimesh
			for i in batch.instance_count:points.append(patch.position+batch.get_instance_transform(i).origin)
	for point in points:
		if terrain.road(point) or k.covered_pixel(point) or terrain.drift(point)<.0119:clear=false
		positions+=1
	t.check(clear and positions==v.stem_count,"all "+str(positions)+" clusters avoid pavement and roofs")
	g.first=true;g.active="";g.refresh()
	var photos=args.has("--verge-photos") and DisplayServer.get_name()!="headless"
	if photos:
		g.ui.hide()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://proof"))
	for scene in ["spring","summer","shower","winter","hut"]:
		var rain=scene=="shower"
		s.set_day(3 if scene=="spring" else 24 if scene=="winter" else 10)
		s.set_time(840.);s.set_weather(g,3 if rain else 0,true)
		if rain:s.wetness=.92
		terrain.tick(g)
		t.head(Vector3(8.92,.005,-103.35),-.246,-.195)
		if scene=="hut":t.head(Vector3(8.96,.005,-164.83),-.52,-.118)
		if rain:t.head(Vector3(8.24,.005,-103.35),-.065,-.51)
		k.tick(.055)
		t.check(v.patches.all(func(p):return p.visible==(scene!="winter")),"meadow visibility "+scene)
		t.check(v.material.get_shader_parameter("summer")==(s.season==1),"grass seed heads in summer only "+scene)
		t.check((terrain.pavement.next_pass==terrain.rain_marks)==rain,"thawed rain pass "+scene)
		t.check(terrain.foliage.all(func(m):return is_equal_approx(m.get_shader_parameter("wet"),s.wetness)),"foliage surface moisture "+scene)
		if photos:
			if rain:k.rain.preprocess=1.;k.rain.restart()
			await t.snap("verge_"+scene)
	s.set_weather(g,3,true);s.wetness=.9;s.ice=.62
	terrain.tick(g)
	t.check(terrain.pavement.next_pass==null and is_equal_approx(terrain.pavement.get_shader_parameter("ice"),.62),"black ice takes precedence")
	s.ice=0.;s.snow_depth=.075;terrain.tick(g)
	t.check(terrain.pavement.next_pass==null and not v.patches[0].visible,"old snow still covers warm ground")
	s.snow_depth=0.;terrain.tick(g)
	t.check(terrain.pavement.next_pass==terrain.rain_marks and v.patches[0].visible,"thaw restores rain and meadow")
	k.weather(false);terrain.tick(g)
	t.check(terrain.pavement.next_pass==null and s.wetness>.89,"showers end while road stays wet")
	s.set_day(24);s.set_weather(g,3,true);terrain.tick(g)
	t.check(k.snowing() and terrain.pavement.next_pass==null and not terrain.verge.visible,"winter snowfall excludes rain glints")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
