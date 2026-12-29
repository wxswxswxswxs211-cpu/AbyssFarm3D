extends RefCounted
# Industrial spur on the sheltered side of the west road. X/Z metres.
# The heavy curb, map gaps and pedestrian hinges all use these spans.
const BOUNDS=Rect2(-153.5,-212.2,41.,15.4)
const BAY=Rect2(-142.2,-202.4,13.2,5.8)
const BENCH=Vector3(-135.42,.895,-197.69)
const EAST=Vector2(-112.5,-207.5)
const WEST=Vector2(-153.5,-203.45)
const NORTH=Vector2(-128.,-212.2)
const CLEAR=.94
const EXITS=[EAST,NORTH]
const GATE_INDEX=13
const SPAN=1.81
const RACKS=[Rect2(-122.1,-206.3,6.2,2.1),Rect2(-151.1,-208.9,5.3,2.1)]
const SHIELDS=[Rect2(-139.95,-204.86,3.45,1.45),Rect2(-135.8,-207.88,4.9,.7)]
const BOX=Rect2(-124.6,-200.7,7.7,2.75)
const SUPPORTS=[-143.65,-124.]
const POSTS=[-207.42,-203.27]
const YARD_ID="gantry"
const GUARD=Vector3(-145.1,.03,-201.1)
const TRAIL=[Vector2(-107.7,-209.85),Vector2(-110.3,EAST.y),EAST,
	Vector2(-123.,EAST.y),Vector2(-123.,-205.97),Vector2(-141.75,-205.97),
	Vector2(-145.,-205.97),Vector2(-145.,WEST.y),WEST,Vector2(-161.,-203.45),Vector2(-166.3,-211.1)]
const WALLS=[
	[Vector2(-153.5,-212.2),Vector2(-128.-CLEAR,-212.2)],
	[Vector2(-128.+CLEAR,-212.2),Vector2(-112.5,-212.2)],
	[Vector2(-112.5,-212.2),Vector2(-112.5,-207.5-CLEAR)],
	[Vector2(-112.5,-207.5+CLEAR),Vector2(-112.5,-196.8)],
	[Vector2(-153.5,-212.2),Vector2(-153.5,-205.)],
	[Vector2(-153.5,-201.9),Vector2(-153.5,-196.8)],
	[Vector2(-153.5,-196.8),Vector2(-142.2,-196.8)],
	[Vector2(-129.,-196.8),Vector2(-112.5,-196.8)]
]

static func ground(p:Vector2,h:=.0)->Vector3:
	return Vector3(p.x,h,p.y)

static func inside(p:Vector3)->bool:
	return p.y<4.25 and BOUNDS.has_point(Vector2(p.x,p.z))

static func under_roof(p:Vector3)->bool:
	return p.y<3.54 and BAY.has_point(Vector2(p.x,p.z))

static func cleared(x:float,depth:float)->bool:
	return x> -160. and x< -108. and depth> -213.8 and depth< -195.

static func draw(c,paper,ink,yard,rust,road):
	var path=Color("367967") if paper else Color("99d5bb")
	c.draw_rect(BOUNDS,yard)
	for wall in WALLS:c.draw_line(wall[0],wall[1],ink,.32)
	c.draw_rect(BAY,rust)
	c.draw_rect(BAY.grow(-.32),yard)
	c.draw_line(BAY.position+Vector2(1.,0),Vector2(BAY.end.x-1.,BAY.position.y),yard,.8)
	c.draw_rect(Rect2(Vector2(BENCH.x-1.78,BENCH.z-.44),Vector2(3.56,.88)),ink)
	for r in RACKS+SHIELDS+[BOX]:
		c.draw_rect(r,ink)
		c.draw_rect(r.grow(-.2),rust)
	for x in SUPPORTS:
		for depth in POSTS:c.draw_rect(Rect2(x-.26,depth-.26,.52,.52),ink)
	for i in range(1,TRAIL.size()):
		c.draw_dashed_line(TRAIL[i-1],TRAIL[i],path,.29,.79)
	c.draw_dashed_line(NORTH-Vector2(0.,4.),NORTH+Vector2(0.,4.65),path,.29,.79)
	c.draw_dashed_line(Vector2(-135.,-206.),Vector2(-135.,-199.),path,.29,.79)
	for p in [EAST,NORTH,WEST]:
		c.draw_circle(p,.76,ink)
		c.draw_circle(p,.54,road)

static func gate_marks(c,panels,ink):
	for i in mini(EXITS.size(),panels.size()):
		var body=panels[i].body
		var a=body.global_position
		var b=body.to_global(Vector3(SPAN,0,0))
		c.draw_line(Vector2(a.x,a.z),Vector2(b.x,b.z),ink,.35)
