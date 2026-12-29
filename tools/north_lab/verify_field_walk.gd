extends "res://verify_field_route.gd"
func run():
	if not OS.get_cmdline_user_args().has("--coast") or FileAccess.file_exists("user://tishina_auto.json"):
		quit(2);return
	photos=album!="" and DisplayServer.get_name()!="headless"
	filter="walk_"
	change_scene_to_file("res://review.tscn")
	await scene_changed
	g=current_scene;t.g=g
	await t.wait_frames(8)
	g.set_physics_process(false)
	var path=g.region.nature
	for i in path.STOPS.size():
		press(KEY_F7)
		await t.wait_frames(2)
		var row=path.STOPS[i]
		t.check(path.index==i and g.region.stop==0 and g.first and not g.frozen,"independent index "+str(i))
		var pos=g.pawn.position
		t.check(Vector2(pos.x,pos.z).distance_to(row[0])<.085,"location "+str(i))
		for j in 18:
			g.travel(1./60.,Vector2.ZERO,false,false)
			g.region.tick(g,1./60.)
			g.camera_tick(.02)
		t.check(g.pawn.is_on_floor() and pos.distance_to(g.pawn.position)<.23,"settle "+str(i)+" "+str(g.pawn.position))
		t.check(not g.cast(g.eye(),g.pawn.position+U*.143),"torso free "+str(i))
		if i>=8 and i<=10:
			var school=g.region.fauna.fish
			t.check(school.kind==("herring" if i==10 else "trout") and g.Sea.depth(g)==0.,"fish in sight from shore "+str(i))
			t.check(not g.cast(g.eye(),school.where+U*.135),"no obstructions for school "+str(i))
			t.check((-g.cam.basis.z).dot(g.eye().direction_to(school.where))>.92,"facing the water "+str(i))
		if i==4:
			var focus=g.region.fauna.chase.hen.position+U*.18
			t.check(g.region.fauna.chase.state!="away" and not g.cast(g.eye(),focus),"back yard has line of sight to pheasant")
		if i>=8 and i<=10:
			for k in 90:g.region.tick(g,1./60.)
		await picture("stop"+str(i))
	press(KEY_F7)
	t.check(path.index==0,"wrap")
	press(KEY_F4)
	t.check(g.region.stop==1,"regular route still available")
	g.field_test=false
	var pos=g.pawn.position
	press(KEY_F7)
	t.check(g.pawn.position.is_equal_approx(pos),"no survival warp")
	end()
