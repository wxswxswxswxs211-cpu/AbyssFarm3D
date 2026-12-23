extends Control
const Pixel=preload("res://pixel.gd")
var game
var region_page=false
var regional=preload("res://north_index.gd").new()

func page_input(key):
	if key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		region_page=not region_page
	elif region_page and key in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		regional.step(-1 if key in [KEY_UP,KEY_LEFT] else 1)
	else:return
	queue_redraw()

const ink=Color("363b35")
const rust=Color("883b2b")
func plot(p):
	return Vector2(683,410)+Vector2(p.x,p.z-11.)*14.8
func tag(at,s,color=ink,sz=12):
	draw_string(Pixel.face(),at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)
func _draw():
	if region_page:
		regional.paint(self)
		return
	draw_rect(Rect2(0,0,1366,768),Color("101413b0"))
	draw_rect(Rect2(115,48,1136,674),Color("bcb59c"))
	draw_rect(Rect2(134,64,1098,642),ink,false,2)
	for i in 18:
		var x=148+63*i
		draw_line(Vector2(x,130),Vector2(x,678),Color("38332231"))
		tag(Vector2(x,124),str(i+1))
	for i in 9:
		var y=139+63*i
		draw_line(Vector2(148,y),Vector2(1217,y),Color("38332231"))
		tag(Vector2(150,y+15),char(65+i))
	tag(Vector2(158,100),"北岸   /   站前街",ink,24)
	tag(Vector2(794,98),"PgUp / PgDn   北岸全图      M / Esc   收起",ink,14)
	draw_line(Vector2(151,430),Vector2(1214,430),Color("8c8774"),100)
	draw_dashed_line(Vector2(151,430),Vector2(1214,430),Color("dbd6c2"),2,15)
	for p in game.ui.radar.trees:
		var pt=plot(Vector3(p.x,0,p.y))
		if Rect2(156,138,1053,523).has_point(pt):draw_circle(pt,3.5,Color("566049"))
	for r in game.ui.radar.blocks:
		var b=Rect2(plot(Vector3(r.position.x,0,r.position.y)),r.size*14.8)
		if b.intersects(Rect2(156,138,1053,523)):
			b=b.intersection(Rect2(156,138,1053,523))
			draw_rect(b,Color("716c5c"));draw_rect(b,ink,false,1)
	for p in game.life.homes:
		var pt=plot(p)
		draw_rect(Rect2(pt-Vector2(56,50),Vector2(112,100)),Color("787263"))
		draw_rect(Rect2(pt-Vector2(56,50),Vector2(112,100)),ink,false,2)
	draw_rect(Rect2(plot(Vector3.ZERO)-Vector2(61,59),Vector2(122,118)),rust)
	tag(plot(Vector3.ZERO)+Vector2(-26,5),"12  商店",Color("f3edd9"))
	draw_circle(plot(game.zone.WELL),6,Color("27647a"));tag(plot(game.zone.WELL)+Vector2(11,4),"压水井")
	tag(plot(Vector3(-7,0,17.85))+Vector2(-22,28),"公交站")
	if game.wild.fuel>0.:tag(plot(game.wild.camp.position),"营火",rust)
	var here=plot(game.pawn.position)
	here.x=clampf(here.x,159,1205);here.y=clampf(here.y,143,664)
	draw_circle(here,10,Color("faf3dd"));draw_circle(here,7,rust)
	draw_line(here,here+Vector2.UP.rotated(-game.yaw)*19,rust,3)
	tag(Vector2(167,690),"红点  当前位置      蓝点  取水点      本图仅覆盖站前街，街区外位置显示在图边缘")
	tag(Vector2(1170,172),"N",ink,24)
	draw_line(Vector2(1175,180),Vector2(1175,207),ink,3)
	draw_line(Vector2(1175,180),Vector2(1169,189),ink,3)
	draw_line(Vector2(1175,180),Vector2(1181,189),ink,3)
