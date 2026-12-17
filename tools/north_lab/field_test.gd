extends RefCounted

const SPAWN=Vector3(-6.3,.003,11.41)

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
