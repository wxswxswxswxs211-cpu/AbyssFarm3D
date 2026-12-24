extends RefCounted

# Shared survey in metres. North is -Z on the paper and world-space X/Z on the HUD.
const BOUNDS=Rect2(-31,-21,62,214)
const POST=Rect2(-10,49,6,6)
const TOWER=Vector2(17,85)
const YARD=Vector2(-11,119)
const HALL=Rect2(11,154,14,10)
const START=Vector2(6.5,12.15)
const END=Vector2(6.5,168.15)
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
	c.draw_dashed_line(Vector2(-21,29),Vector2(-21,152),sleeper,.42,1.6)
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
	for r in [HALL,POST]:
		c.draw_rect(r,brick)
		c.draw_rect(r,ink,false,.2)
		c.draw_rect(r.grow(-.49),yard,false,.12)
	for d in [154,164]:
		c.draw_rect(Rect2(17.15,d-.62,1.7,1.24),road)
	c.draw_rect(Rect2(-4.55,51.12,1.1,1.76),road)
	for i in 4:
		c.draw_rect(Rect2(-.53,47.48+i*2.22+(2.65 if i>=2 else 0.),.8,2.14),ink)
	for r in freight:
		c.draw_rect(r,sleeper)
		c.draw_rect(r,ink,false,.14)
