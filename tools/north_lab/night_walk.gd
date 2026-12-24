extends RefCounted

# Optional timed walk in the isolated preview. No flags or rewards leak
# into the player's journal. The same cabinet works in ordinary survival.
const MAP=preload("res://housing_chart.gd")
enum Stage { READY, TO_BEND, TO_HUT, TO_SHOP, HOME, FAILED }
var stage=Stage.READY
var seconds=0.

func fail():
	if stage!=Stage.HOME:stage=Stage.FAILED

func advance(g,dt):
	if stage>=Stage.HOME:return
	if g.hp<=0:
		stage=Stage.FAILED
		return
	if not g.zone.beacons.powered:
		stage=Stage.READY
		seconds=0.
		return
	seconds+=dt
	var pos=Vector2(g.pawn.position.x,g.pawn.position.z)
	match stage:
		Stage.READY:stage=Stage.TO_BEND
		Stage.TO_BEND:
			if pos.distance_squared_to(MAP.BEND)<11.*11.:
				stage=Stage.TO_HUT
				g.notify("路口右转    向南 45 米，左侧有暖屋",4.)
		Stage.TO_HUT:
			if pos.y>=MAP.HUT_TURN.y-7.:
				stage=Stage.TO_SHOP
				g.notify("林务暖屋    可进屋生火，或沿路继续南行",4.)
		Stage.TO_SHOP:
			if pos.distance_squared_to(MAP.START)<25. or g.inside():
				stage=Stage.HOME
				g.notify("已回站前街    %d 分 %02d 秒    F7 再走一次"%[floori(seconds/60.),int(seconds)%60],9.)
