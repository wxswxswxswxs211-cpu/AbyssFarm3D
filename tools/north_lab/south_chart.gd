extends RefCounted

# Shared survey in metres. North is -Z on the paper and world-space X/Z on the HUD.
const BOUNDS=Rect2(-31,-21,62,214)
const POST=Rect2(-10,49,6,6)
const TOWER=Vector2(17,85)
const YARD=Vector2(-11,119)
const STORE=Rect2(-10,109,7,5)
const STORE_DOOR=Vector2(-6.5,114)
const HALL=Rect2(11,154,14,10)
const START=Vector2(6.5,12.15)
const END=Vector2(6.5,168.15)
const TURN=Vector2(6.5,149.5)
const WEST_S=Vector2(-21,149.5)
const WEST_N=Vector2(-21,12.15)
const RETURN_INK=Color("3b424b")
const TRACKS=[175.8,184.2]
const WAGONS=[[-13.8,0],[-27.45,0],[29.,0],[13.5,1],[27.15,1]]

static func south(c:Control,freight:Array,paper:bool):
	var ink=Color("454d43") if paper else Color("222635")
	var road=Color("fbefcc") if paper else Color("c7c3c1")
	var brick=Color("965844") if paper else Color("938d83")
	var yard=Color("c0b694") if paper else Color("545667")
	var sleeper=Color("747564") if paper else Color("7b7b80")
	var lot=Color("d8cead") if paper else Color("434653")
	for r in [Rect2(-14,46,17,12),Rect2(10,78,14,14),Rect2(-20,109,24,21),Rect2(-30,147,60,41)]:
		c.draw_rect(r,lot)
		c.draw_rect(r,sleeper,false,.11)
	c.draw_rect(Rect2(-30,165,60,5),yard)
	c.draw_rect(Rect2(-30,149,60,4.9),yard)
	c.draw_rect(Rect2(2.8,31,7.4,137),ink)
	c.draw_rect(Rect2(3,31,7,137),road)
	c.draw_rect(Rect2(4.25,15.4,4.5,16),ink)
	c.draw_rect(Rect2(4.44,15.4,4.12,16.1),road)
	c.draw_dashed_line(START,END,Color("ab5037") if paper else sleeper,.24,1.73)
	c.draw_line(END,Vector2(0,174),road,4.7)
	for t in TRACKS:
		c.draw_line(Vector2(-45,t),Vector2(45,t),ink,1.94)
		c.draw_dashed_line(Vector2(-45,t),Vector2(45,t),yard,1.28,1.15)
	c.draw_rect(Rect2(-3,174,6,12),Color(road,.65))
	for p in WAGONS:
		var car=Rect2(p[0]-6.29,TRACKS[p[1]]-1.43,12.58,2.86)
		c.draw_rect(car,brick)
		c.draw_rect(car,ink,false,.18)
		c.draw_rect(car.grow(-.44),sleeper,false,.12)
	c.draw_circle(TOWER,3.1,ink)
	c.draw_circle(TOWER,2.8,brick)
	c.draw_circle(TOWER,2.3,lot,false,.18)
	for r in [HALL,POST,STORE]:
		c.draw_rect(r,brick)
		c.draw_rect(r,ink,false,.2)
		c.draw_rect(r.grow(-.49),yard,false,.12)
	for d in [154,164]:
		c.draw_rect(Rect2(17.15,d-.62,1.7,1.24),road)
	c.draw_rect(Rect2(-4.55,51.12,1.1,1.76),road)
	c.draw_rect(Rect2(STORE_DOOR-Vector2(.85,.64),Vector2(1.7,1.28)),road)
	for i in 4:
		c.draw_rect(Rect2(-.53,47.48+i*2.22+(2.65 if i>=2 else 0.),.8,2.14),ink)
	for r in freight:
		c.draw_rect(r,sleeper)
		c.draw_rect(r,ink,false,.14)
	# Draw above the snow and the freight apron. The light dashes keep the
	# trail distinguishable from the highway even in the rotating night HUD.
	var loop=PackedVector2Array([TURN,WEST_S,WEST_N,Vector2(0,START.y)])
	var outline=Color("faf0ce") if paper else Color("132326")
	var trail=RETURN_INK if paper else Color("d6dbe3")
	c.draw_polyline(loop,outline,1.48)
	c.draw_polyline(loop,trail,.88)
	for j in range(1,loop.size()):
		c.draw_dashed_line(loop[j-1],loop[j],outline,.34,1.32)
	for p in [TURN,WEST_S,WEST_N]:
		c.draw_circle(p,1.06,outline)
		c.draw_circle(p,.74,trail)
	for z in range(20,150,20):
		arrow(c,Vector2(WEST_N.x,z),Vector2.UP,trail,outline)
	arrow(c,Vector2(-9,TURN.y),Vector2.LEFT,trail,outline)
	arrow(c,Vector2(-11,START.y),Vector2.RIGHT,trail,outline)

static func arrow(c,p,dir,fill,edge):
	var wing=dir.orthogonal()
	var v=PackedVector2Array([p-dir+wing*1.14,p+dir*.74,p-dir-wing*1.14])
	c.draw_polyline(v,edge,1.22)
	c.draw_polyline(v,fill,.68)
