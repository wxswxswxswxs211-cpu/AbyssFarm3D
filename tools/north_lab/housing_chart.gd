extends RefCounted
# World X/Z, in metres. Distances to off-road landmarks are measured to
# their turnoffs. The last six metres to the front door are on foot.
const Route=preload("res://south_chart.gd")
const Hut=preload("res://road_hut.gd")
const START=Route.START
const SHELTER=Vector2(13,-67.85)
const PYLON=Vector2(-7,-147.85)
const HUT_DOOR=Vector2(Hut.DOOR.x,Hut.DOOR.z)
const HUT_STOVE=Vector2(Hut.STOVE.x,Hut.STOVE.z)
const HUT_TURN=Vector2(START.x,HUT_DOOR.y)
const BEND=Vector2(6.5,-219.85)
const STACK=Vector2(-96,-208)
const PLANT=preload("res://boiler_room.gd")
const PLANT_GATE=Vector2(PLANT.GATE.x,PLANT.GATE.z)
const PLANT_FIRE=Vector2(PLANT.HEARTH.x,PLANT.HEARTH.z)
const END=Vector2(-181.5,-219.85)
const DOOR=Vector2(-181.5,-225.85)
const WELL=Vector2(-182.7,-212.5)
const HOUSE=Rect2(-193.5,-237.85,24,12)
const STAIRS=Rect2(-1.87,-10.05,1.5,5.)
const EAST_ENTRY=Vector2(2.2,-8.9)
const NORTH=Rect2(-21,-246,55,226)
const WEST=Rect2(-208,-246,188,52)
# Keep landmark IDs stable. The new spur lies between sites 2 and 3.
const HUT_SITE=6
const YARD=preload("res://service_plan.gd")
const YARD_SITE=7
const ORDER=[0,1,2,HUT_SITE,3,4,YARD_SITE,5]
const SITES=[START,SHELTER,PYLON,BEND,STACK,END,HUT_DOOR,YARD.BOUNDS.position+YARD.BOUNDS.size*.5]
const LABELS=["站前街","候车亭","输电塔","西行路口","供暖站","居民楼","林务暖屋","检修院"]
const SURVEY=[START,Vector2(START.x,SHELTER.y),Vector2(START.x,PYLON.y),BEND,Vector2(STACK.x,BEND.y),END,HUT_TURN,Vector2(YARD.NORTH.x,BEND.y)]

static func distance_along(i):
	var p=SURVEY[i]
	return roundi(START.y-p.y+START.x-p.x)

static func level_at(pos:Vector3)->int:
	var at=Vector2(pos.x,pos.z)
	if not HOUSE.has_point(at):return 0
	# Switch partway up the flight, but never on a jump near the lower end.
	if STAIRS.has_point(at-DOOR) and at.y-DOOR.y<=STAIRS.get_center().y and pos.y>=1.55:return 2
	return 2 if pos.y>=2.88 else 1

static func draw_road(c,from,to,width,road,ink,stripe,paper):
	c.draw_line(from,to,ink,width+.4)
	c.draw_line(from,to,road,width)
	if paper:c.draw_dashed_line(from,to,stripe,.22,1.74)

static func survey_marks(c,where,returning):
	# Trace the outside perimeter only. The two strips overlap at the bend.
	var rim=[Vector2(NORTH.position.x,NORTH.end.y),Vector2(NORTH.position.x,WEST.end.y),WEST.position+Vector2(0,WEST.size.y),WEST.position,Vector2(NORTH.end.x,NORTH.position.y),NORTH.end]
	var visible=Rect2(where-Vector2(39,25),Vector2(78,50))
	for i in range(1,rim.size()):
		if visible.intersects(Rect2(rim[i-1],rim[i]-rim[i-1]).abs().grow(.2)):
			c.draw_dashed_line(rim[i-1],rim[i],Color("725d4788"),.15,.62)
	# The lit circuit points back to the shop. Otherwise follow house 14.
	for segment in [[START,BEND],[BEND,END]]:
		var dir=segment[0].direction_to(segment[1])
		for metres in range(24,roundi(segment[0].distance_to(segment[1])),20):
			var pos=segment[0]+dir*metres
			if visible.has_point(pos):Route.arrow(c,pos,-dir if returning else dir,Route.RETURN_INK,Color("fbefcc"))

static func draw(c,where:Vector2,paper:bool,level:=1,returning:=false):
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
		if absf(where.y-HUT_DOOR.y)<39:
			var path=Route.RETURN_INK if paper else Color("d6dbe3")
			c.draw_rect(Hut.PORCH,yard)
			c.draw_rect(Hut.PORCH,ink,false,.18)
			c.draw_line(HUT_TURN+Vector2(3.4,0),HUT_DOOR,road,1.8)
			c.draw_dashed_line(HUT_TURN+Vector2(3.4,0),HUT_DOOR,path,.3,.7)
			Route.arrow(c,HUT_DOOR-Vector2(2.9,0),Vector2.RIGHT,path,road)
			c.draw_rect(Hut.BOUNDS,ink)
			c.draw_rect(Hut.BOUNDS.grow(-.3),yard)
			c.draw_rect(Rect2(HUT_DOOR-Vector2(.4,.8),Vector2(.9,1.6)),road)
			c.draw_rect(Rect2(HUT_STOVE-Vector2(.45,.65),Vector2(.9,1.3)),ink)
		if where.y>-40:
			for segment in [[-15,4.6],[8.4,15]]:
				c.draw_line(Vector2(segment[0],-10.67),Vector2(segment[1],-10.67),ink,.21)
	if absf(where.y-BEND.y)>46:
		if paper:survey_marks(c,where,returning)
		return
	draw_road(c,BEND+Vector2(3.8,0),END,7.18,road,ink,stripe,paper)
	c.draw_rect(Rect2(BEND-Vector2(3.59,3.59),Vector2(7.18,7.18)),road)
	c.draw_polyline(PackedVector2Array([BEND+Vector2(0,3.6),BEND,BEND-Vector2(3.6,0)]),stripe,.24)
	if paper:survey_marks(c,where,returning)
	for r in [Rect2(-107,-206,22,10),Rect2(-187.71,-199.69,24.3,5.28)]:
		c.draw_rect(r,ink)
		c.draw_rect(r.grow(-.25),rust)
	c.draw_rect(Rect2(-97.52,-227.15,3.04,14.3),ink,false,.24)
	c.draw_rect(Rect2(-180.22,-209,4.44,2),ink,false,.15)
	c.draw_rect(Rect2(-172,-208,3.2,2),ink,false,.15)
	if absf(where.x-YARD.NORTH.x)<65.:YARD.draw(c,paper,ink,yard,rust,road)
	c.draw_rect(PLANT.BOUNDS.grow(-.39),yard)
	for i in 3:c.draw_circle(Vector2(-104.56+i*3.56,-198.7),1.22,ink)
	c.draw_rect(Rect2(PLANT_GATE-Vector2(.86,.34),Vector2(1.72,.9)),road)
	c.draw_rect(Rect2(PLANT_FIRE-Vector2(.66,.46),Vector2(1.32,.92)),ink)
	c.draw_dashed_line(Vector2(PLANT_GATE.x,-216.),PLANT_GATE,Route.RETURN_INK if paper else Color("d6dbe3"),.27,.68)
	c.draw_circle(STACK,2.1,ink)
	c.draw_circle(STACK,1.8,rust)
	c.draw_circle(STACK,1.,yard)
	c.draw_line(END,DOOR,road,2.2)
	draw_house(c,paper,level)

static func draw_house(c,paper:bool,level:int):
	var ink=Color("454d43") if paper else Color("202333")
	var yard=Color("d7cdab") if paper else Color("51576a")
	var open=Color("fbefcc") if paper else Color("858998")
	c.draw_rect(HOUSE,ink)
	c.draw_rect(HOUSE.grow(-.3),yard)
	c.draw_rect(Rect2(DOOR+Vector2(-2.2,-11.7),Vector2(4.4,11.4)),open)
	if level==2:
		var closed=Rect2(DOOR+Vector2(-11.7,-11.7),Vector2(9.5,11.4))
		c.draw_rect(closed,Color("c4b897") if paper else Color("353842"))
		for i in range(-11,10):
			var a=closed.position+Vector2(maxi(i,0),maxi(-i,0))
			var b=a+Vector2.ONE*minf(closed.end.x-a.x,closed.end.y-a.y)
			c.draw_line(a,b,Color("454d4355") if paper else Color("15182488"),.08)
		c.draw_line(DOOR+Vector2(-2.2,-12),DOOR+Vector2(-2.2,0),ink,.2)
		for span in [[-12,EAST_ENTRY.y-.9],[EAST_ENTRY.y+.9,0]]:
			c.draw_line(DOOR+Vector2(EAST_ENTRY.x,span[0]),DOOR+Vector2(EAST_ENTRY.x,span[1]),ink,.2)
		for span in [[2.2,4.75],[6.55,12]]:
			c.draw_line(DOOR+Vector2(span[0],-6.35),DOOR+Vector2(span[1],-6.35),ink,.2)
		for span in [[-12,-9.8],[-8.,-6.35]]:
			c.draw_line(DOOR+Vector2(7.45,span[0]),DOOR+Vector2(7.45,span[1]),ink,.2)
	else:
		_ground_plan(c,ink,open,paper)
	_stair_plan(c,level==2,paper)

static func _ground_plan(c,ink,open,paper):
	c.draw_rect(Rect2(DOOR-Vector2(.9,.43),Vector2(1.8,.86)),open)
	for s in [-1.,1.]:
		for span in [[-12,-4],[-2.2,0]]:
			c.draw_line(DOOR+Vector2(s*2.2,span[0]),DOOR+Vector2(s*2.2,span[1]),ink,.2)
		for span in [[2.2,4.75],[6.55,12]]:
			c.draw_line(DOOR+Vector2(s*span[0],-6),DOOR+Vector2(s*span[1],-6),ink,.2)
		c.draw_line(DOOR+Vector2(s*.96,.1),DOOR+Vector2(s*1.51,1.23),Color("964833") if paper else Color("ad8870"),.29)

static func _stair_plan(c,down:bool,paper:bool):
	var box=Rect2(DOOR+STAIRS.position,STAIRS.size)
	var mid=box.get_center()
	var dir=Vector2.DOWN if down else Vector2.UP
	var tint=Route.RETURN_INK if paper else Color("18232d")
	var line=Color("fbefcc") if paper else Color("f3f2f0")
	c.draw_rect(box,tint)
	for i in range(1,10):
		var p=box.position+Vector2(0,.5*i)
		c.draw_line(p,p+Vector2(box.size.x,0),Color(line,.38),.085)
	c.draw_line(mid-dir*1.84,mid+dir*1.76,line,.18)
	c.draw_polyline(PackedVector2Array([mid+dir*1.04+Vector2.LEFT*.55,mid+dir*1.9,mid+dir*1.04+Vector2.RIGHT*.55]),line,.24)
