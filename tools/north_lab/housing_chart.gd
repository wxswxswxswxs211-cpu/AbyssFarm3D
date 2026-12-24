extends RefCounted
# World X/Z, in metres. Distances to off-road landmarks are measured to
# their turnoffs. The last six metres to the front door are on foot.
const Route=preload("res://south_chart.gd")
const START=Route.START
const SHELTER=Vector2(13,-67.85)
const PYLON=Vector2(-7,-147.85)
const BEND=Vector2(6.5,-219.85)
const STACK=Vector2(-96,-208)
const END=Vector2(-181.5,-219.85)
const DOOR=Vector2(-181.5,-225.85)
const WELL=Vector2(-182.7,-212.5)
const HOUSE=Rect2(-193.5,-237.85,24,12)
const NORTH=Rect2(-21,-246,55,226)
const WEST=Rect2(-208,-246,188,52)
const SITES=[START,SHELTER,PYLON,BEND,STACK,END]
const LABELS=["站前街","候车亭","输电塔","西行路口","供暖烟囱","居民楼"]
const SURVEY=[START,Vector2(START.x,SHELTER.y),Vector2(START.x,PYLON.y),BEND,Vector2(STACK.x,BEND.y),END]

static func distance_along(i):
	var p=SURVEY[i]
	return roundi(START.y-p.y+START.x-p.x)

static func draw_road(c,from,to,width,road,ink,stripe,paper):
	c.draw_line(from,to,ink,width+.4)
	c.draw_line(from,to,road,width)
	if paper:c.draw_dashed_line(from,to,stripe,.22,1.74)

static func survey_marks(c,where):
	# Trace the outside perimeter only. The two strips overlap at the bend.
	var rim=[Vector2(NORTH.position.x,NORTH.end.y),Vector2(NORTH.position.x,WEST.end.y),WEST.position+Vector2(0,WEST.size.y),WEST.position,Vector2(NORTH.end.x,NORTH.position.y),NORTH.end]
	var visible=Rect2(where-Vector2(39,25),Vector2(78,50))
	for i in range(1,rim.size()):
		if visible.intersects(Rect2(rim[i-1],rim[i]-rim[i-1]).abs().grow(.2)):
			c.draw_dashed_line(rim[i-1],rim[i],Color("725d4788"),.15,.62)
	# The arrows point toward house 14, like the signs on the ground.
	for segment in [[START,BEND],[BEND,END]]:
		var dir=segment[0].direction_to(segment[1])
		for metres in range(24,roundi(segment[0].distance_to(segment[1])),20):
			var pos=segment[0]+dir*metres
			if visible.has_point(pos):Route.arrow(c,pos,dir,Route.RETURN_INK,Color("fbefcc"))

static func draw(c,where:Vector2,paper:bool):
	var ink=Color("454d43") if paper else Color("222635")
	var road=Color("fbefcc") if paper else Color("c7c3c1")
	var stripe=Color("ab5037") if paper else Color("837f80")
	var rust=Color("964833") if paper else Color("ad8870")
	var yard=Color("d7cdab") if paper else Color("474b59")
	if where.x>-40:
		var neck=Vector2(START.x,-14)
		draw_road(c,Vector2(START.x,8.55),neck,3.5,road,ink,stripe,paper)
		draw_road(c,neck,BEND,7.18,road,ink,stripe,paper)
		if absf(where.y-SHELTER.y)<33:
			c.draw_rect(Rect2(10.3,SHELTER.y-4,5.8,8),yard)
			c.draw_rect(Rect2(SHELTER-Vector2(1,2.2),Vector2(2,4.4)),ink)
		if absf(where.y-PYLON.y)<33:
			c.draw_rect(Rect2(PYLON-Vector2(3,3),Vector2(6,6)),ink,false,.26)
			for side in [-1,1]:
				var diag=Vector2(3,3*side)
				c.draw_line(PYLON-diag,PYLON+diag,ink,.26)
		if where.y>-40:
			for segment in [[-15,4.6],[8.4,15]]:
				c.draw_line(Vector2(segment[0],-10.67),Vector2(segment[1],-10.67),ink,.21)
	if absf(where.y-BEND.y)>46:
		if paper:survey_marks(c,where)
		return
	draw_road(c,BEND+Vector2(3.8,0),END,7.18,road,ink,stripe,paper)
	c.draw_rect(Rect2(BEND-Vector2(3.59,3.59),Vector2(7.18,7.18)),road)
	c.draw_polyline(PackedVector2Array([BEND+Vector2(0,3.6),BEND,BEND-Vector2(3.6,0)]),stripe,.24)
	if paper:survey_marks(c,where)
	for r in [Rect2(-107,-206,22,10),Rect2(-187.71,-199.69,24.3,5.28)]:
		c.draw_rect(r,ink)
		c.draw_rect(r.grow(-.25),rust)
	c.draw_rect(Rect2(-97.52,-227.15,3.04,14.3),ink,false,.24)
	c.draw_rect(Rect2(-180.22,-209,4.44,2),ink,false,.15)
	c.draw_rect(Rect2(-172,-208,3.2,2),ink,false,.15)
	c.draw_circle(STACK,2.1,ink)
	c.draw_circle(STACK,1.8,rust)
	c.draw_circle(STACK,1.,yard)
	c.draw_line(END,DOOR,road,2.2)
	c.draw_rect(HOUSE,ink)
	c.draw_rect(HOUSE.grow(-.3),yard)
	c.draw_rect(Rect2(DOOR-Vector2(.9,.43),Vector2(1.8,.86)),road)
	for s in [-1.,1.]:
		for span in [[-12,-4],[-2.2,0]]:
			c.draw_line(DOOR+Vector2(s*2.2,span[0]),DOOR+Vector2(s*2.2,span[1]),ink,.2)
		for span in [[2.2,4.75],[6.55,12]]:
			c.draw_line(DOOR+Vector2(s*span[0],-6),DOOR+Vector2(s*span[1],-6),ink,.2)
		c.draw_line(DOOR+Vector2(s*.96,.1),DOOR+Vector2(s*1.51,1.23),rust,.29)
