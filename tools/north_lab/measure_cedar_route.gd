extends "res://measure_port_route.gd"
# Forward+ only, in an empty profile. Two 60 Hz simulation ticks per draw.
# Times below are rendered-frame intervals, not a real-time FPS estimate.
const START_X=3050.
const BEND=Vector2(3180.,-2260.)
const GRADE=540./860.
const CLINIC_X=4134.
const LITRES=3.

func road_z(x:float)->float:
	return BEND.y+minf(x-BEND.x,0.)*GRADE

# Aim a short distance down the road. Only steering, throttle and brake may
# move the vehicle after setup. In particular the bend is not a waypoint warp.
func steer_east(m)->float:
	var ahead=Vector2(9.,road_z(m.position.x+9.)-m.position.z)
	var error=m.heading-atan2(-ahead.x,-ahead.y)
	var wheel=atan(2.*2.78*sin(error)/ahead.length())
	return clampf(wheel/lerpf(.54,.235,absf(m.speed)/18.),-1.,1.)

func run():
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--motor"):
		push_error("Use Forward+ --disable-vsync -s measure_cedar_route.gd -- --motor")
		quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 8:await physics_frame
	var g=current_scene
	g.set_physics_process(false);g.set_process_unhandled_input(false)
	if not g.field_test or not g.motor_test:
		push_error("Requires an isolated vehicle preview")
		quit(1);return
	var m=g.motor
	var region=g.region
	var sky=g.zone.shift
	sky.set_day(25);sky.set_time(540.)
	sky.set_weather(g,sky.Weather.PRECIPITATION,true)
	m.parts.fill(true);m.fuel=LITRES
	m.position=Vector3(START_X,PLAN.height(START_X,road_z(START_X))+.008,road_z(START_X))
	m.heading=atan2(-1.,-GRADE)
	m.sync_body();m.sit(g,0);m.tick(1.)
	region.ensure(g)
	for i in 60:
		g.update_street(DT)
		await RenderingServer.frame_post_draw
	if is_instance_valid(region.cedar.root) or not m.ready_to_move():
		push_error("Cold start requires unloaded Cedar and a roadworthy estate")
		quit(1);return
	print("VIEW ",root.size," device ",RenderingServer.get_video_adapter_name())
	print("DEPART ",m.position," day=",sky.day," air=",sky.air," snow=",sky.snow_depth," ice=",sky.ice)
	var start_metres=m.distance
	var brake_at=-1.
	var brake_speed=0.
	var passed_pumps=false
	var spawn_x=0.
	var spawn_ms=0.
	var tail=0
	var tile_window=0
	var max_gap=0.
	var last=Time.get_ticks_usec()
	for frame in 2800:
		var key=PLAN.cell_at(m.position.x,m.position.z)
		var old_anchor=region.anchor
		var label="approach" if m.position.x<BEND.x-20. else "bend" if m.position.x<BEND.x+25. else "road"
		if absf(m.position.x-3640.)<50.:label="station_8"
		if m.position.x>3960.:label="town"
		for tick in 2:
			if brake_at<0. and m.position.x>=CLINIC_X-23.:
				brake_at=m.distance
				brake_speed=m.speed
			var brake=brake_at>=0.
			if brake:label="brake"
			m.drive(g,DT,Vector2(steer_east(m),0. if brake else -1.),brake)
			g.breath.tick(DT,g.energy,false,g.burden.factor,false)
			g.update_street(DT)
			max_gap=maxf(max_gap,PLAN.road_gap(m.position.x,m.position.z))
			if absf(m.position.x-3640.)<1. and region.landmarks.has(8):passed_pumps=true
			if m.speed==0.:break
		if key!=PLAN.cell_at(m.position.x,m.position.z):
			crossings+=1;tile_window=12
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		var ms=float(now-last)*.001
		last=now
		add("all",ms);add(label,ms)
		if old_anchor!=region.anchor:
			refreshes+=1;add("stream",ms)
		if tile_window>0:
			add("tile_12",ms);tile_window-=1
		if spawn_x==0. and is_instance_valid(region.cedar.root):
			spawn_x=m.position.x;spawn_ms=ms;tail=12
		if tail>0:
			add("cedar_load_12",ms);tail-=1
		if m.speed==0.:break
	report()
	var metres=m.distance-start_metres
	var spent=LITRES-m.fuel
	var stop=m.distance-brake_at if brake_at>=0. else 0.
	var fuel_ok=spent>1. and m.fuel>0. and absf(spent-metres*.00112)<.001
	var brake_ok=brake_speed>16. and stop>16. and stop<28. and m.speed==0. and absf(m.position.x-CLINIC_X)<5.
	var cold=spawn_x>START_X and spawn_x<3640. and is_instance_valid(region.cedar.root)
	var ok=cold and passed_pumps and fuel_ok and brake_ok and metres>1000. and crossings>=4 and refreshes>=20
	ok=ok and max_gap<PLAN.HALF_ROAD and sky.season==3 and sky.ice>.5 and m.seat==0
	print("COLD Cedar x=%.2f frame_ms=%.2f station8="%[spawn_x,spawn_ms],passed_pumps)
	print("WINTER speed=%.2f brake_m=%.2f fuel_l=%.4f road_gap_max=%.2f ice=%.2f"%[brake_speed,stop,spent,max_gap,sky.ice])
	print("ROUTE metres=%.1f cell_changes=%d refreshes=%d end="%[metres,crossings,refreshes],m.position," complete=",ok)
	quit(0 if ok else 1)
