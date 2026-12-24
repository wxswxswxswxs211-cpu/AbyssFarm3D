extends Control

const Route=preload("res://south_chart.gd")
const INK=Color("253c38")
const RED=Color("983d2a")
const NAVY=Color("135577")
const PALE=Color("f6eacc")
const FRAME=Rect2(463,165,750,477)
const ZOOM=10.
const MINI=2.1
const LABELS=["站前街","检查岗","水塔","货场","货运站"]
const SITES=[Route.START,Vector2(-7,52),Route.TOWER,Route.YARD,Route.END]
var game
var region_page=false
var regional=preload("res://north_index.gd").new()
var inset=Control.new()
var center=Vector2.ZERO
var browse=-1

func _ready():
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inset.position=FRAME.position
	inset.size=FRAME.size
	inset.clip_contents=true
	add_child(inset)
	inset.draw.connect(_detail)
	visibility_changed.connect(_opened)

func _opened():
	if visible:
		browse=-1
		inset.visible=not region_page
		queue_redraw()

func page_input(key):
	if key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		region_page=not region_page
		inset.visible=not region_page
	elif key in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		var move=-1 if key in [KEY_UP,KEY_LEFT] else 1
		if region_page:regional.step(move)
		else:browse=posmod((nearest() if browse<0 else browse)+move,SITES.size())
	elif key==KEY_HOME and not region_page:browse=-1
	else:return
	queue_redraw()

func here():
	return Vector2(game.pawn.position.x,game.pawn.position.z)
func nearest():
	var pick=0
	for i in range(1,SITES.size()):
		if absf(here().y-SITES[i].y)<absf(here().y-SITES[pick].y):pick=i
	return pick

func overview(at):
	return Vector2(277,224)+at*MINI
func local(at):
	return FRAME.size*.5+(at-center)*ZOOM
func tag(x,y,s,color=INK,sz=14):
	regional.label(self,Vector2(x,y),s,color,sz)
func marker(c,at,r):
	var up=Vector2.UP.rotated(-game.yaw)
	c.draw_line(at,at+up*r*2.3,PALE,5.)
	c.draw_line(at,at+up*r*2.3,NAVY,3.)
	c.draw_circle(at,r+2,PALE)
	c.draw_circle(at,r,NAVY)
	c.draw_circle(at,r*.35,PALE)

func _turn_arrow(at,dir):
	var wing=dir.orthogonal()*6.
	draw_polyline(PackedVector2Array([at-dir*4.+wing,at+dir*3.,at-dir*4.-wing]),Route.RETURN_INK,3.)

func _draw():
	if region_page:
		regional.paint(self)
		return
	var focus=nearest() if browse<0 else browse
	var z=here().y if browse<0 else SITES[focus].y
	center=Vector2(0,clampf(z,2.5,169.5))
	inset.queue_redraw()
	draw_rect(Rect2(0,0,1366,768),Color("101915be"))
	draw_rect(Rect2(123,56,1136,674),Color("0b0f0d80"))
	draw_rect(Rect2(115,48,1136,674),Color("d0c5a4"))
	draw_rect(Rect2(134,64,1098,642),INK,false,2)
	draw_rect(Rect2(134,64,1098,55),INK)
	tag(152,100,"北岸   /   南线铁路",PALE,24)
	tag(423,98,"СЕВЕРНЫЙ БЕРЕГ     •     ЮЖНАЯ ЛИНИЯ",Color("b8c9b9"),15)
	tag(1041,100,"01   /   02",PALE,20)
	tag(154,150,"南线全程     156 m",RED,18)
	tag(463,150,LABELS[focus]+"   /   "+("当前位置" if browse<0 else "地标详图"),INK,18)
	var length=roundi(here().distance_to(Route.END))
	tag(992,149,"距货运站直线  %d m"%length,NAVY,15)
	draw_rect(Rect2(153,165,287,477),Color("e3d8b8"))
	draw_rect(Rect2(153,165,287,477),INK,false,1.5)
	var band_center=overview(center).y
	var h=FRAME.size.y*MINI/ZOOM
	draw_rect(Rect2(155,band_center-h*.5,283,h),Color("44655f24"))
	for y in [band_center-h*.5,band_center+h*.5]:
		draw_dashed_line(Vector2(154,y),Vector2(439,y),Color("44655fac"),1.,5.)
	var a=overview(Route.START)
	var b=overview(Route.END)
	draw_line(Vector2(218,a.y),Vector2(343,a.y),INK,4.)
	for track in Route.TRACKS:
		var y=overview(Vector2(0,track)).y
		draw_line(Vector2(167,y),Vector2(427,y),INK,5.)
		draw_dashed_line(Vector2(167,y),Vector2(427,y),PALE,2.,5.)
	draw_line(a,b,INK,7.)
	draw_line(a,b,PALE,4.)
	draw_line(a,b,RED,2.)
	var north=overview(Route.WEST_N)
	var south=overview(Route.WEST_S)
	var lane=PackedVector2Array([overview(Route.TURN),south,north,overview(Vector2(0,Route.START.y))])
	draw_polyline(lane,PALE,6.)
	draw_polyline(lane,Route.RETURN_INK,3.)
	draw_dashed_line(south,north,PALE,1.,4.)
	for at in [north,south,overview(Route.TURN)]:
		draw_circle(at,4.,Route.RETURN_INK)
		draw_circle(at,2.,PALE)
	for depth in [26,69,109,136]:
		_turn_arrow(overview(Vector2(Route.WEST_N.x,depth)),Vector2.UP)
	_turn_arrow(overview(Vector2(-14,Route.WEST_S.y)),Vector2.LEFT)
	_turn_arrow(overview(Vector2(-12,Route.WEST_N.y)),Vector2.RIGHT)
	tag(165,211,"北行回商店",Route.RETURN_INK,15)
	tag(161,405,"西侧便道",Route.RETURN_INK,14)
	for i in SITES.size():
		var at=overview(SITES[i])
		var side=1 if i in [0,2,4] else -1
		var rim=Vector2(353 if side==1 else 228,at.y)
		draw_line(at,rim,INK,1.5)
		var tx=359 if side==1 else 165
		var row=at.y-10 if i==4 else at.y
		tag(tx,row-4,LABELS[i],RED if i==focus else INK,16)
		tag(tx,row+14,"%03d m"%roundi(SITES[i].y-Route.START.y),INK,13)
		draw_circle(at,6,INK)
		draw_circle(at,4,RED if i==focus else PALE)
	marker(self,overview(here()),6.)
	draw_rect(FRAME.grow(1),INK,false,2)
	draw_line(Vector2(153,657),Vector2(1213,657),INK,1.)
	draw_circle(Vector2(162,679),5,NAVY)
	tag(176,684,"你的位置",NAVY)
	draw_circle(Vector2(281,679),5,RED)
	tag(295,684,"所选地标",RED)
	tag(462,684,"方向键   切换地标       Home   回到当前位置       PgUp / PgDn   区域图       M / Esc   收起")

func _detail():
	var c=inset
	c.draw_rect(Rect2(Vector2.ZERO,FRAME.size),Color("e5dbbc"))
	c.draw_set_transform(local(Vector2.ZERO),0.,Vector2.ONE*ZOOM)
	var edge=Color("5e715b60")
	for i in range(-3,4):
		c.draw_line(Vector2(i*10,-25),Vector2(i*10,200),edge,.065)
	for i in range(-2,20):
		c.draw_line(Vector2(-39,i*10),Vector2(39,i*10),edge,.065)
	for x in [-31,31]:
		c.draw_dashed_line(Vector2(x,-21),Vector2(x,193),Color("725d4788"),.15,.62)
	for t in game.ui.radar.trees:
		if absf(t.y-center.y)<25.5:c.draw_circle(t,.51,Color("616f4d88"))
	for i in 430:
		var z=32+(i*71)%160
		if absf(z-center.y)>25:continue
		var x=24+((i*179)%83)*.16
		if i%2:x=-x
		var p=Vector2(x,z)
		c.draw_polyline(PackedVector2Array([p+Vector2(-.48,.47),p+Vector2(0,-.5),p+Vector2(.48,.47)]),Color("61745987"),.16)
	c.draw_line(Vector2(-40,12.15),Vector2(40,12.15),INK,7.6)
	c.draw_line(Vector2(-40,12.15),Vector2(40,12.15),PALE,7.2)
	c.draw_dashed_line(Vector2(-40,12.15),Vector2(40,12.15),Color("b8956c"),.16,1.4)
	Route.south(c,game.ui.radar.freight,true)
	for r in game.ui.radar.blocks:
		if absf(r.get_center().y-center.y)>35:continue
		c.draw_rect(r,Color("8e8873"))
		c.draw_rect(r,INK,false,.17)
		if minf(r.size.x,r.size.y)>.9:c.draw_rect(r.grow(-.45),Color("b7ad8f"),false,.09)
	c.draw_line(Vector2(-15,-10.67),Vector2(15,-10.67),INK,.18)
	c.draw_line(Vector2(9.95,18.4),Vector2(18.3,18.4),INK,.18)
	c.draw_rect(Rect2(-4,-4,8,8),RED)
	c.draw_rect(Rect2(-4,-4,8,8),INK,false,.22)
	for house in game.life.homes:
		c.draw_rect(Rect2(house.x-.73,house.z+(3.25 if house.z<0 else -4.25),1.46,1.2),PALE)
	c.draw_set_transform(Vector2.ZERO)
	_note(Vector2.ZERO,"12  商店",RED)
	_note(Vector2(-7,18),"公交站")
	_note(Vector2(-7,52),"检查岗")
	_note(Route.TOWER+Vector2(0,-4.6),"水塔")
	_note(Route.STORE.get_center()+Vector2(0,-.6),"货场库房",RED)
	_note(Route.YARD+Vector2(.5,8.7),"集装箱货场")
	var lane_z=clampf(center.y,Route.WEST_N.y,Route.WEST_S.y)
	_note(Vector2(-26.9,lane_z),"西侧便道",Route.RETURN_INK)
	_note(Vector2(-5.2,Route.TURN.y-2.7),"向西接北返便道",Route.RETURN_INK)
	_note(Route.HALL.get_center(),"候车厅",RED)
	_note(Vector2(-12,167),"货运站台")
	_note(Vector2(0,180),"道口")
	var well=Vector2(game.zone.WELL.x,game.zone.WELL.z)
	c.draw_circle(local(well),6,NAVY)
	c.draw_circle(local(well),3,PALE)
	_note(well+Vector2(4.9,0),"压水井",NAVY)
	if game.wild.fuel>0:
		var p=game.wild.camp.position
		_note(Vector2(p.x,p.z),"营火",RED)
	marker(c,local(here()),8.)
	regional.label(c,Vector2(708,33),"N",INK,18)
	c.draw_line(Vector2(713,42),Vector2(713,76),INK,2.)
	c.draw_colored_polygon(PackedVector2Array([Vector2(713,37),Vector2(706,58),Vector2(713,53),Vector2(720,58)]),INK)
	c.draw_rect(Rect2(19,440,129,24),PALE)
	c.draw_rect(Rect2(28,450,80,5),INK)
	c.draw_rect(Rect2(68,451,39,3),PALE)
	regional.label(c,Vector2(113,457),"8 m",INK,12)

func _note(p,s,col=INK):
	var at=local(p)
	if at.y<12 or at.y>FRAME.size.y-12:return
	var width=14*len(s)+9
	var delta=local(here())-at
	if absf(delta.x)<width*.5+12. and absf(delta.y)<24.:
		at.y+=-33 if delta.y>=0 else 33
	inset.draw_rect(Rect2(at-Vector2(width*.5,11),Vector2(width,22)),col)
	var w=regional.paper_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	regional.label(inset,(at+Vector2(-w*.5,5)).round(),s,PALE,14)
