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
	g.identity.use_style(g.identity.choose(0))
	g.identity.fitted=true
	g.identity.locked=true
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
	g.identity.use_style(g.identity.choose(0))
	g.identity.fitted=true
	g.identity.locked=true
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
