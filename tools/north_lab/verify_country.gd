extends "res://verify_frontage.gd"
# In-engine comparisons of distant and near surfaces. Fresh isolated copy,
# Forward+ and the same colour pass as gameplay. No time-of-day drift.
const Atlas=preload("res://coast_plan.gd")

func scene_at(x:float,z:float,distant:=false):
	g.pawn.position=Vector3(x,Atlas.height(x,z)+.05,z)
	g.kit.previous=g.pawn.position
	g.region.ensure(g)
	g.motor.stream(g)
	g.terrain.tick(g)
	for i in (155 if distant else 34):
		if i>5 and g.region.queue.is_empty() and g.region.herbs.queue.is_empty():break
		g.region.stream_ground(g)
		g.region.herbs.step(g)
		await process_frame
	for i in 2:await physics_frame

func season_at(day,time,kind,damp=-1.):
	var s=g.zone.shift
	s.set_day(day);s.set_time(time);s.set_weather(g,kind,true)
	s.interior=0.
	if damp>=0.:s.wetness=damp
	g.zone.paint_sky()
	g.region.tick(g,.01);g.region.weather(g)
	g.terrain.tick(g)

func print_at(x,z,h,look,key,fov=64.):
	var pos=Vector3(x,Atlas.height(x,z)+h,z)
	g.pawn.position=pos-Vector3.UP*1.6
	g.kit.previous=g.pawn.position
	g.cam.fov=fov;g.cam.look_at_from_position(pos,pos+look)
	g.terrain.tick(g)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var file=ProjectSettings.globalize_path("res://../proof/"+prefix+key+".jpg")
	t.check(image.save_jpg(file,.96)==OK,"saved "+prefix+key)
	if key=="surf":await ocean_check(image)

func ocean_check(with_water):
	var ocean=g.region.ocean
	var initial=ocean.visible
	ocean.hide()
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var dry=root.get_texture().get_image()
	ocean.visible=initial
	var w=dry.get_width()
	var h=dry.get_height()
	var count=0
	var area=0
	var teal=0
	var visible=0
	for i in range(31,49):
		for j in range(10,90):
			var x=floori(w*j*.01)
			var y=floori(h*i*.01)
			var a=with_water.get_pixel(x,y)
			var b=dry.get_pixel(x,y)
			if absf(a.g-b.g)+absf(a.b-b.b)+absf(a.r-b.r)>.063:visible+=1
			# Fog above an empty seabed is lighter in all three channels.
			# Compare the chroma shift, not the absolute blue brightness.
			if a.g>a.r+.007 and (a.b-a.r)>(b.b-b.r)+.019:teal+=1
			count+=1
	var drift=0.
	for i in range(88,96):
		for j in range(26,52):
			var x=floori(w*j*.01)
			var y=floori(h*i*.01)
			drift+=absf(with_water.get_pixel(x,y).g-dry.get_pixel(x,y).g)
			area+=1
	print("SEA  affected ",visible," / ",count,"  cool ",teal,"  sand ",drift/area)
	t.check(initial and visible>count*.54 and teal>count*.31,"tide remains visible after game postprocessing")
	t.check(drift/area<.043,"water stays behind the near beach")

func trip():
	var flags=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not flags.has("--coast"):quit(1);return
	prefix="was_" if flags.has("--before") else "is_"
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	m=g.motor;port=g.region.port
	m.release(g);g.pawn.hide();g.ui.hide();g.hand_view.hide()
	await scene_at(6.,-87.)
	season_at(9,845.,1)
	await print_at(6.7,-91.,1.61,Vector3(.4,-1.22,-2.2),"lane")
	await print_at(2.1,-87.,1.62,Vector3(-1.7,-1.26,-1.35),"path")
	season_at(13,1032.,1,.93)
	await print_at(6.7,-91.,1.61,Vector3(.4,-1.22,-2.2),"lanewet")
	await print_at(8.7,-96.,1.53,Vector3(-1.46,-.45,3.57),"runoff")
	season_at(24,887.,2)
	await print_at(7.3,-88.,1.6,Vector3(1.43,-.68,-2.1),"frost")
	await print_at(2.1,-87.,1.62,Vector3(-1.7,-1.26,-1.35),"drift")
	await scene_at(-1128.,12.15,true)
	season_at(8,775.,1)
	await print_at(-1128.,10.,1.64,Vector3(-3.6,-.75,.38),"route")
	await print_at(-1125.,16.22,1.64,Vector3(-1.44,-1.21,.77),"border")
	await print_at(-1112.,30.,1.65,Vector3(-1.21,-.24,.54),"birch")
	await print_at(-1112.,30.,1.65,Vector3(-1.21,-1.65,.54),"grass")
	season_at(16,990.,1)
	await print_at(-1112.,30.,1.65,Vector3(-1.21,-.24,.54),"leaves")
	season_at(25,806.,1)
	await print_at(-1128.,10.,1.64,Vector3(-3.6,-.75,.38),"routeice")
	await scene_at(-3348.,-5762.,true)
	season_at(7,733.,0)
	await print_at(-3348.,-5762.,1.62,Vector3(-1.1,-.83,1.3),"peak")
	await print_at(-3348.,-5762.,1.62,Vector3(-1.1,-1.32,.15),"snow")
	var edge=Atlas.shore(2240.)
	await scene_at(edge-8.,2240.,true)
	season_at(9,813.,1)
	await print_at(edge-8.,2240.,1.62,Vector3(1.28,-.42,1.43),"surf")
	await print_at(edge-6.,2240.,1.62,Vector3(.52,-1.45,1.1),"tide")
	await print_at(edge-22.,2240.,1.62,Vector3(-.12,-.14,1.43),"dune")
	await scene_at(5728.,1499.,true)
	season_at(11,920.,1)
	await print_at(5728.,1499.,1.65,Vector3(3.26,-.41,-.32),"slip")
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
