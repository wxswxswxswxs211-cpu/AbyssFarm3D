extends RefCounted

const SPAWN=Vector3(-6.3,.003,11.41)

# Outfit the confirmed initial character only. Respawns use the street rules.
static func outfit(g):
	if not (g.field_test and g.fitting):return
	g.slots.merge({"scissors":"p0","knife":"p1","cap":"p2","glove":"p3","boots":"p4","cloth1":"p5","ruck":"p6","mask":"p7"},true)
	g.quick=["scissors","knife","","",""]
	g.refresh()

# Called before the normal save lookup, with a fresh street and inventory.
static func start(g):
	if not g.identity.locked:g.identity.fresh()
	g.pawn.position=SPAWN
	g.pawn.velocity=Vector3.ZERO
	g.kit.previous=SPAWN
	g.yaw=0.
	g.pawn.rotation.y=g.yaw
	g.pitch=-.11
	g.first=false
	g.play.posture(0,true)
	g.actor_change()

	g.slots.merge({"sling1":"back1","sling2":"back2","axe":"p0"},true)
	g.quick=["sling1","sling2","axe","",""]
	g.street.select(g.quick[0])
	g.guns.stop() # Start ready to fire, skipping only the initial draw.
	g.camera_tick(.2)
	g.notify("试用模式不读写存档    1 M4    2 Romero    3 斧头",6.)
	g.ui.status()

static func dusk(g):
	if not g.identity.locked:g.identity.fresh()
	g.zone.shift.set_time(17.*60.+26.)
	g.zone.paint_sky()
	g.pawn.position=g.START
	g.kit.previous=g.START
	g.kit.next_weather=48.
	g.kit.temperature=35.6
	g.yaw=0.;g.pitch=-.09;g.pawn.rotation.y=0.
	g.first=false;g.active=""
	g.play.posture(0,true)
	g.slots.merge({"cap":"head","glove":"hands","torch":"belt","flip":"p0","log0":"p1","cloth1":"p2","boots":"p3"},true)
	g.wild.twigs=2
	g.actor_change()
	g.camera_tick(.2)
	g.notify("试用模式不读写存档    进店靠右找炉子    Tab 添柴    L 手电",8.)
	g.ui.status()

static func patrol(g):
	start(g)
	g.pawn.position=Vector3(-1.,.005,10.48)
	g.kit.previous=g.pawn.position
	g.pitch=.123
	g.slots.merge({"ruck":"pack","cap":"head","glove":"hands","flask":"p1","log0":"p24","log1":"p25","log2":"p26","log3":"p27","log4":"p28"},true)
	g.loads.flask=true
	g.quick[3]="log0";g.quick[4]="flask"
	g.refresh();g.orbit.reset();g.camera_tick(.5)
	g.notify("试用模式    直上楼梯    F 进入值班室    Tab 查看负重",5.)
	g.ui.status()

# Sandbox navigation only. No teleport shortcuts or file access in survival.
const STOPS=[
	["14 号楼",Vector3(-170.,.01,-214.4),1.04,.025],
	["二楼火炉",preload("res://housing_block.gd").ENTRY+Vector3(4.87,3.212,-3.12),1.21,-.36],
	["输电塔",Vector3(6.27,.01,-125.04),.31,.075],
	["供暖站西望",Vector3(-74.,.01,-220.85),PI*.5,.17],
	["管桥东望",Vector3(-106.,.01,-220.4),-PI*.5,.15],
	["林务暖屋",Vector3(7.85,.01,-170.05),-1.08,-.075],
	["04 检修院",Vector3(-110.65,.018,-207.5),PI*.5,-.124],
	["北路雾灯",Vector3(-90.5,.01,-215.72),PI,-.21]
]
static func seasons(g):
	dusk(g)
	g.kit.temperature=36.8
	g.slots.paper="p4";g.slots.log1="p5"
	g.slots.merge({"cloth1":"top","shirt":"p2","boots":"feet","shoes":"p3","winter_pants":"legs","trousers":"p6"},true)
	g.refresh()
	g.zone.shift.set_day(24);g.zone.shift.set_time(840.)
	g.zone.shift.set_weather(g,3,true)
	g.season_spot=-1
	if g.coast_test:
		if g.quay_test:
			g.region.port.QUAY.Shop.preview(g)
			if g.flags.has("--crossing"):crossing(g)
			return
		if g.dock_test:
			g.slots.flip="used"
			g.food=42;g.hydration=37
			g.zone.shift.set_day(17);g.zone.shift.set_time(946.)
			g.zone.shift.set_weather(g,3,true);g.kit.next_weather=420.
			g.refresh();g.region.tour(g)
			return
		if g.home_test:
			for id in ["cloth1","log0","log1","boots","flip"]:g.slots[id]="used"
			g.slots.merge({"shirt":"top","shoes":"feet"},true)
			g.kit.temperature=36.6;g.kit.next_weather=480.
			g.food=46;g.hydration=42
			g.refresh();g.region.tour(g)
			return
		if g.cedar_test:
			g.region.cedar.preview(g)
			g.region.tour(g)
			return
		g.zone.shift.set_day(16);g.zone.shift.set_time(860.)
		g.zone.shift.set_weather(g,0,true);g.kit.next_weather=300.
		g.region.tour(g)
		return
	var night_route=OS.get_cmdline_user_args().has("--return")
	if night_route:
		g.zone.shift.set_time(1320.)
		g.zone.shift.set_weather(g,4,true)
		g.kit.next_weather=360. # Enough to walk to the shop in this exercise.
		g.season_spot=STOPS.size()-2
	var service=OS.get_cmdline_user_args().has("--service")
	if service:g.season_spot=STOPS.size()-3
	seek(g,KEY_F4)
	if service:
		g.night_walk=preload("res://service_run.gd").new()
		g.night_walk.setup(g)
		return
	if OS.get_cmdline_user_args().has("--plant"):
		var gate=preload("res://boiler_room.gd").GATE
		g.pawn.position=gate+Vector3(.24,.02,-3.93)
		g.kit.previous=g.pawn.position;g.pawn.velocity=Vector3.ZERO
		g.first=true;g.yaw=PI;g.pitch=.025;g.pawn.rotation.y=PI
		g.orbit.reset();g.camera_tick(.5)
		g.notify("供暖站    F 开门    进门向左看    靠近炉子按 Tab    F1–F4 巡览",9.)
		return
	if night_route:
		g.encounter.preview_works()
		g.night_walk=preload("res://night_walk.gd").new()
		g.notify("合闸会引来感染者    见箭头右转    M 纸图    F7 重试",9.)
		return
	g.notify("四季巡览不存档    F1 季节    F2 天气    F3 时段    F4 换地点",10.)

static func seek(g,key):
	var s=g.zone.shift
	match key:
		KEY_F1:
			g.terrain.trail.clear()
			var kind=s.sky_mode
			s.set_day([3,10,16,24][(s.season+1)%4])
			s.set_weather(g,kind,true)
		KEY_F2:s.set_weather(g,(s.sky_mode+1)%s.COVER.size(),true)
		KEY_F3:
			var next=s.sunrise+25.
			for at in [s.sunrise+25.,840.,s.sunset-25.,1320.]:
				if at>s.minute+6.:next=at;break
			s.set_time(next)
		KEY_F4:
			if g.coast_test:g.region.tour(g);return
			g.night_walk=null
			if g.encounter.active and g.field_test:g.encounter.reset()
			g.terrain.trail.clear()
			g.season_spot=(g.season_spot+1)%STOPS.size()
			var row=STOPS[g.season_spot]
			g.play.clear();g.guns.stop();g.street.reset_view()
			g.pawn.position=row[1];g.pawn.velocity=Vector3.ZERO;g.kit.previous=row[1]
			g.pawn.rotation.y=row[2];g.yaw=row[2];g.pitch=row[3]
			g.jumped=false;g.portrait=false;g.first=g.season_spot in [1,6,7]
			g.play.posture(0,true);g.orbit.reset();g.camera_tick(.5)
			s.interior=1. if g.life.enclosed() else 0.
			g.kit.clock=0.
	g.zone.paint_sky();g.terrain.tick(g)
	if g.coast_test:
		g.notify("%s季    %s    %s    %d ℃    F4 下一站"%[s.season_name(),s.clock_text(),s.weather_name(g.kit.raining),roundi(g.region.local_air(g))],4.);g.ui.status();return
	g.notify("%s   %s   %s季  %s  %d ℃    雪深 %d cm"%[STOPS[g.season_spot][0],s.clock_text(),s.season_name(),s.weather_name(g.kit.raining),roundi(s.air),roundi(s.snow_depth*100)],4.)
	g.ui.status()

# A short reproducible input test without altering ordinary survival stock.
static func crossing(g):
	var car=g.motor
	car.release(g)
	car.position=g.region.port.MAP.ORIGIN+Vector3(533.,.008,1.9)
	car.distance+=39.;car.sync_body()
	g.pawn.position=g.region.port.MAP.ORIGIN+Vector3(541.45,.024,4.88)
	g.pawn.velocity=Vector3.ZERO;g.kit.previous=g.pawn.position
	g.yaw=PI;g.pawn.rotation.y=g.yaw;g.pitch=-.127;g.first=false
	g.zone.shift.set_day(10);g.zone.shift.set_time(860.);g.zone.shift.set_weather(g,1,true)
	g.zone.paint_sky()
	g.slots.glass=g.bag_slot();g.loads.glass=true
	g.slots.can_a=g.bag_slot();g.opened.can_a=true
	g.quick[0]="glass";g.quick[1]="can_a";g.active="glass"
	g.hydration=32;g.food=45
	g.region.ensure(g);g.refresh();g.orbit.reset();g.camera_tick(.5)
	g.notify("长按左键喝水    2 换罐头    右后方是旅行车    F6 引来感染者",7.)
