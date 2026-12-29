extends "res://verify_fleet.gd"
const Arcade=preload("res://showroom.gd")
var trade
var photos
var ignores=[]

func shot(id,from,to,fov):
	if not photos:return
	g.cam.fov=fov
	g.cam.look_at_from_position(from,to)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	t.check(root.get_texture().get_image().save_jpg(proof.path_join("showroom_"+id+".jpg"),.954)==OK,"photo "+id)

func trip():
	if not OS.get_cmdline_user_args().has("--motor") or FileAccess.file_exists("user://tishina_auto.json"):quit(2);return
	change_scene_to_file("res://review.tscn");await scene_changed
	for i in 9:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false)
	port=g.region.port;m=g.motor;b=m.base;e=g.encounter
	g.running_tests=true;g.field_test=false
	proof=OS.get_environment("NORTH_QA_PROOF")
	photos=DisplayServer.get_name()!="headless" and not proof.is_empty()
	fleet=m.fleet
	capsule.radius=.286;capsule.height=1.795
	g.zone.shift.set_day(9);g.zone.shift.set_time(766.);g.zone.shift.set_weather(g,0,true)
	g.zone.paint_sky();g.region.weather(g)
	g.ui.visible=false
	var north=Vector3(5646.,Arcade.DECK,1472.)
	var south=Vector3(5646.,Arcade.DECK,1528.)
	await relocate(north+Vector3(-2.,.14,22.))
	trade=m.dealer
	ignores=[g.pawn]
	for slot in range(120,128):
		t.check(fleet.live.has(slot),"live display "+str(slot))
		if fleet.live.has(slot):ignores.append(fleet.live[slot].body)
	await physics_frame
	t.check(trade.panes.size()==20 and trade.record().is_empty(),"20 active intact panes")
	var cover=[]
	trade.roofs(cover,Arcade.CENTRE)
	t.check(cover.size()==2 and cover[0].has_point(Vector2(north.x,north.z)) and cover[1].has_point(Vector2(south.x,south.z)),"two roofs")
	for hall in [north,south]:
		var side=1. if hall==north else -1.
		for x in Arcade.Hall.X:
			var foot=hall+Vector3(x,.0,.0)
			var hit=g.cast(foot+Vector3.UP,foot-Vector3.UP,ignores)
			t.check(hit and absf(hit.position.y-hall.y)<.003,"deck level "+str(foot))
		var mid=hall+Vector3.UP*1.67
		t.check(not g.cast(mid,mid+Vector3.BACK*11.*side),"open bay")
		for d in [6.,8.,12.,16.,18.,20.,24.]:
			var sample=hall+Vector3.BACK*d*side
			var ground=g.cast(sample+Vector3.UP*.31,sample-Vector3.UP)
			t.check(ground and absf(ground.position.y-hall.y)<.085,"low grade approach "+str(d))

	await shot("front",north+Vector3(-11.,2.82,28.),north+Vector3(0.,2.65,5.15),49.)
	await shot("trail",south+Vector3(-13.6,3.17,-28.),south+Vector3(0.,2.56,-5.),48.)
	await shot("floor",north+Vector3(11.03,1.74,5.98),north+Vector3(-1.,1.29,-3.412),59.)
	await shot("desk",north+Vector3(-2.979,1.745,-2.422),north+Vector3(.38,1.366,-8.9),53.)
	await shot("motorcycles",south+Vector3(-12.9,1.618,-5.851),south+Vector3(-2.4,1.217,1.64),60.)
	await shot("bike",south+Vector3(7.29,1.381,-2.51),south+Vector3(5.48,.751,.0),48.)
	await shot("before",south+Vector3(-8.,1.55,.0),south+Vector3(-5.5,1.72,-7.),58.)
	var target=trade.panes[12][0]
	e.active=true
	e.near_outposts()
	t.check(e.Blocks.SHOWROOM.all(func(tag):return e.outposts.has(tag)),"street patrol")
	await physics_frame
	var witness=e.outposts["watch_bike"]
	var demand=Vector3(5640.5,-15.72,1523.45)
	witness.plan(demand)
	t.check(not witness.search_path.is_empty(),"intact frontage forces a detour")
	var count=e.noise.count
	t.check(not trade.strike(g,target,1.9) and not trade.strike(g,g.pawn,20.) and not trade.strike(g,null,20.),"low speed and non-glass remain solid")
	t.check(trade.strike(g,target,-4.6) and trade.record()==[12],"reverse hard strike")
	print("AUDIO ",e.noise.latest," hits=",e.noise.recipients," at ",e.noise.centre," patrol=",e.outposts.keys())
	for who in e.outposts:
		var now=e.outposts[who]
		print("WATCH ",who," ",now.position," dist=",now.position.distance_to(e.noise.centre)," hp=",now.hp," memory=",now.memory)
	t.check(e.noise.latest=="glass" and e.noise.count==count+1 and e.noise.recipients>=1 and e.outposts["watch_bike"].memory>0.,"patrol hears glass")
	t.check(trade.strike(g,target,8.) and e.noise.count==count+1,"one sound per pane")
	var saved=JSON.parse_string(JSON.stringify(trade.record()))
	witness.plan(demand)
	t.check(witness.search_path.is_empty() and witness.last_seen==demand,"open frontage clears the route")
	# Walk only on the remembered sound. Never inject a player sighting.
	var from=target.global_position
	t.check(not g.cast(from-Vector3.BACK*.41,from+Vector3.BACK*.41),"immediate collision release")
	await shot("scatter",south+Vector3(-8.,1.55,.0),south+Vector3(-5.5,1.72,-7.),58.)
	await physics_frame
	var impact_point=Vector3(from.x,witness.home.y,from.z)
	var previous_position=g.pawn.position
	g.pawn.position=Vector3(5646.,-15.78,1443.)
	for i in 840:
		witness.tick(1./60.)
		if witness.position.distance_to(impact_point)<1.08:break
	print("HEARD ",witness.position," from ",witness.home)
	t.check(witness.position.distance_to(impact_point)<1.08,"patrol approaches sound")
	g.pawn.position=previous_position
	t.check(trade.valid(saved) and not trade.valid([12.,12]) and not trade.valid([20]) and not trade.valid([-1]) and not trade.valid([false]) and not trade.valid([1.3]) and not trade.valid({}),"saved panel IDs are unique and bounded")
	trade.restore([])
	t.check(target.collision_layer==1 and g.cast(from-Vector3.BACK*.41,from+Vector3.BACK*.41),"restore a pristine hall")
	trade.restore(saved)
	trade.stream(g,Vector2.ZERO)
	t.check(not trade.root and trade.record()==[12],"unloading retains breaks")
	trade.stream(g,Arcade.CENTRE)
	await physics_frame
	t.check(trade.panes[12][0].collision_layer==0 and trade.panes[11][0].collision_layer==1 and e.noise.count==count+1,"streamed pane state without sound")
	await shot("after",south+Vector3(-8.,1.55,.0),south+Vector3(-5.5,1.72,-7.),58.)
	e.reset()
	for id in trade.panes:
		var pane=trade.panes[id][0]
		t.check(trade.strike(g,pane,3.2) and pane.collision_layer==0,"release "+str(id))
	await physics_frame
	for sign_ in [1.,-1.]:
		var point=north if sign_>0. else south
		for offset in Arcade.Hall.X+[0.]:
			var shape=PhysicsShapeQueryParameters3D.new()
			shape.shape=BoxShape3D.new()
			shape.shape.size=Vector3(2.24,2.6,5.18)
			shape.collision_mask=1
			shape.exclude=ignores.map(func(ob):return ob.get_rid())
			shape.transform=Transform3D(Basis.IDENTITY,point+Vector3(offset,1.498,0.))
			shape.motion=Vector3.BACK*22.*sign_
			var path=g.get_world_3d().direct_space_state.cast_motion(shape)
			if path[0]!=1.:print("BLOCKED ",offset," dir ",sign_," distance ",22.*path[0])
			t.check(path[0]==1.,"clear drive "+str(offset))
	trade.stream(g,Vector2.ZERO)
	print("RESULT %d checks, %d failures"%[t.count,t.errors])
	await t.finish()
