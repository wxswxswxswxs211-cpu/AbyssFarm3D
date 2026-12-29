extends Control

const Route=preload("res://south_chart.gd")
const North=preload("res://housing_chart.gd")
const INK=Color("23252a")
const RED=Color("983d2a")
const NAVY=Color("395269")
const PALE=Color("f6eacc")
const FRAME=Rect2(463,165,750,477)
const ZOOM=10.
const PLAN_ZOOM=24.
const MINI=2.1
const LABELS=["站前街","检查岗","水塔","货场","货运站"]
const SITES=[Route.START,Vector2(-7,52),Route.TOWER,Route.YARD,Route.END]
var game
var plan=preload("res://radar.gd").new()
var coast=preload("res://coast_chart.gd").new()
var coast_page=false
var region_page=false
var regional=preload("res://north_index.gd").new()
var inset=Control.new()
var center=Vector2.ZERO
var browse=-1
var northbound=false
var house_level=0

func _ready():
	inset.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inset.position=FRAME.position
	inset.size=FRAME.size
	inset.clip_contents=true
	add_child(inset)
	inset.draw.connect(_detail)
	visibility_changed.connect(_opened)

func _process(_dt):
	if coast.advance():
		set_process(false)
		if visible and coast_page:queue_redraw()

func _opened():
	if visible:
		_follow()
		coast_page=plan.outside(here())
		if coast_page:coast.near(here())
		inset.visible=not region_page and not coast_page
		queue_redraw()
	else:coast_page=false

func _follow():
	browse=-1
	northbound=here().y < -7.
	if plan.outside(here()):browse=nearest()

func page_input(key):
	if key==KEY_R:
		coast_page=region_page or not coast_page
		region_page=false
		if coast_page:coast.near(here())
		else:_follow()
		inset.visible=not coast_page
	elif key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		region_page=not region_page
		inset.visible=not region_page and not coast_page
	elif coast_page and not region_page:coast.browse(here(),key)
	elif key in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		var move=-1 if key in [KEY_UP,KEY_LEFT] else 1
		if region_page:regional.step(move)
		else:
			var current=nearest() if browse<0 else browse
			if northbound:
				browse=North.ORDER[posmod(North.ORDER.find(current)+move,North.ORDER.size())]
			else:browse=posmod(current+move,SITES.size())
	elif key==KEY_HOME and not region_page:_follow()
	elif key==KEY_END and not region_page:
		northbound=not northbound
		browse=0
	else:return
	queue_redraw()

func here():
	return Vector2(game.pawn.position.x,game.pawn.position.z)
func followed_level()->int:
	if region_page or coast_page or not northbound or browse>=0:return 0
	return North.level_at(game.pawn.position)
func nearest():
	var pick=0
	var stops=North.SITES if northbound else SITES
	var pos=here()
	for i in range(1,stops.size()):
		if pos.distance_squared_to(stops[i])<pos.distance_squared_to(stops[pick]):pick=i
	return pick

func overview(at):
	return Vector2(277,224)+at*MINI
func local(at):
	return FRAME.size*.5+(at-center)*(PLAN_ZOOM if house_level>0 else ZOOM)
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
	house_level=followed_level()
	if region_page:
		regional.paint(self)
		tag(402,98,"R  全域图",RED,15)
		return
	if coast_page:
		coast.paint(self)
		return
	var focus=nearest() if browse<0 else browse
	var stops=North.SITES if northbound else SITES
	var names=North.LABELS if northbound else LABELS
	var target=here() if browse<0 else stops[focus]
	center=target if northbound else Vector2(0,clampf(target.y,2.5,169.5))
	if house_level>0:center=North.HOUSE.get_center()
	inset.queue_redraw()
	draw_rect(Rect2(0,0,1366,768),Color("101114be"))
	preload("res://north_steel.gd").folio(self,Rect2(115,48,1136,674),Color("d5cebb"))
	draw_rect(Rect2(134,64,1098,642),INK,false,2)
	draw_rect(Rect2(134,64,1098,55),INK)
	tag(152,100,"北岸   /   北线住宅区" if northbound else "北岸   /   南线铁路",PALE,24)
	var line="ЖИЛОЙ КВАРТАЛ" if northbound else "ЮЖНАЯ ЛИНИЯ"
	tag(423,98,"СЕВЕРНЫЙ БЕРЕГ     •     "+line,Color("c7c8c8"),15)
	draw_rect(Rect2(984,76,220,31),Color("363c43"))
	tag(997,98,"End     切换至南线铁路" if northbound else "End     切换至北线住宅区",PALE,16)
	tag(154,150,"北线全程     420 m" if northbound else "南线全程     156 m",RED,18)
	if house_level>0:
		tag(463,150,"14 号居民楼   /   "+("首层" if house_level==1 else "二层"),INK,18)
		tag(992,149,"楼梯向北上行" if house_level==1 else "楼梯向南下行",NAVY,15)
	else:
		tag(463,150,names[focus]+"   /   "+("当前位置" if browse<0 else "地标详图"),INK,18)
		var destination=North.DOOR if northbound else stops.back()
		var name_on_map="楼门" if northbound else names.back()
		if northbound and focus==North.HUT_SITE:
			destination=North.HUT_DOOR
			name_on_map="暖屋西门"
		elif northbound and focus==North.YARD_SITE:
			destination=North.YARD.WEST if not game.zone.beacons.powered else North.YARD.EAST
			name_on_map="检修院西口" if not game.zone.beacons.powered else "检修院东门"
		elif northbound and game.zone.beacons.powered:
			destination=North.START
			name_on_map="站前街"
		elif northbound and focus==4:
			destination=game.zone.beacons.SITE
			name_on_map="雾灯电箱"
		tag(992,149,"距%s直线  %d m"%[name_on_map,roundi(here().distance_to(destination))],NAVY,15)
	draw_rect(Rect2(153,165,287,477),Color("e6ddc8"))
	draw_rect(Rect2(153,165,287,477),INK,false,1.5)
	preload("res://north_steel.gd").fold(self,Rect2(153,165,287,477))
	if northbound:_north_strip(focus)
	else:_south_strip(focus)
	draw_rect(FRAME.grow(1),INK,false,2)
	draw_line(Vector2(153,657),Vector2(1213,657),INK,1.)
	draw_circle(Vector2(162,679),5,NAVY)
	tag(176,684,"你的位置",NAVY)
	draw_circle(Vector2(281,679),5,RED)
	tag(295,684,"所选地标",RED)
	tag(422,684,"方向键  切换地标     Home  回到当前位置     R  全域图     PgUp / PgDn  旧规划图     M / Esc  收起")

func _south_strip(focus):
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
	if Route.BOUNDS.has_point(here()):marker(self,overview(here()),6.)

func _north_point(at):
	return Vector2(373,543)+at

func _north_strip(focus):
	# One pixel per metre keeps the turn and the detail frame to scale.
	var scope=FRAME.size/(PLAN_ZOOM if house_level>0 else ZOOM)
	var box=Rect2(_north_point(center)-scope*.5,scope)
	box=box.intersection(Rect2(155,167,283,473))
	draw_rect(box,Color("44655f24"))
	draw_rect(box,Color("44655fac"),false,1.)
	var path=PackedVector2Array([_north_point(North.START),_north_point(North.BEND),_north_point(North.END)])
	draw_polyline(path,INK,7.)
	draw_polyline(path,PALE,4.)
	draw_polyline(path,RED,2.)
	for at in [Vector2(379.5,515),Vector2(379.5,434),Vector2(379.5,345)]:
		_turn_arrow(at,Vector2.DOWN if game.zone.beacons.powered else Vector2.UP)
	for at in [Vector2(328,323.15),Vector2(233,323.15)]:
		_turn_arrow(at,Vector2.RIGHT if game.zone.beacons.powered else Vector2.LEFT)
	var turn=_north_point(North.HUT_TURN)
	var door=_north_point(North.HUT_DOOR)
	draw_line(turn,door,Route.RETURN_INK,3.)
	draw_rect(Rect2(door-Vector2(3,3),Vector2(6,6)),Route.RETURN_INK)
	for i in North.ORDER:
		var p=_north_point(North.SURVEY[i])
		var ink=RED if i==focus else INK
		if i==North.YARD_SITE:
			draw_line(p,Vector2(p.x,365),INK,1.25)
			tag(p.x-26,385,North.LABELS[i],ink,16)
			tag(p.x-25,405,"%03d m"%North.distance_along(i),INK,14)
		elif North.SURVEY[i].y==North.BEND.y:
			draw_line(p,Vector2(p.x,265),INK,1.25)
			tag(p.x-29,232,North.LABELS[i],ink,16)
			tag(p.x-29,252,"%03d m"%North.distance_along(i),INK,14)
		else:
			var row=p.y
			if i==North.HUT_SITE:row-=10
			elif i==2:row+=10
			draw_line(p,Vector2(313,row),INK,1.25)
			tag(244,row-4,North.LABELS[i],ink,16)
			tag(244,row+15,"%03d m"%North.distance_along(i),INK,14)
		draw_circle(p,6,INK)
		draw_circle(p,4,RED if i==focus else PALE)
	draw_line(Vector2(166,593),Vector2(425,593),Color("44655f80"),1.)
	var hint=["沿北路行 232 m，左转向西","从门厅左侧上楼，在平台右转","西户封闭，从东户原路返回"]
	if game.zone.beacons.powered:hint[0]="向东到路口，右转回商店" if center.x<North.BEND.x-8. else "沿北路向南回商店"
	if focus==North.HUT_SITE:hint[0]="北路 %d m 处往东，从西门进屋"%North.distance_along(focus)
	if focus==4:hint[0]="沿灯向东，再右转回商店" if game.zone.beacons.powered else "管桥东侧合闸，烟囱东边进北门"
	if focus==North.YARD_SITE:hint[0]="过管堆出东门，去烟囱下合闸" if not game.zone.beacons.powered else "出东门，沿琥珀灯向东回商店"
	tag(167,620,hint[house_level],Route.RETURN_INK,15)
	if North.NORTH.has_point(here()) or North.WEST.has_point(here()) or Route.BOUNDS.has_point(here()) and here().y<46.:
		marker(self,_north_point(here()),6.)

func _detail():
	var c=inset
	c.draw_rect(Rect2(Vector2.ZERO,FRAME.size),Color("e5dbbc"))
	if house_level>0:
		_house_plan(c)
		return
	c.draw_set_transform(local(Vector2.ZERO),0.,Vector2.ONE*ZOOM)
	var edge=Color("5e715b60")
	var grid=center.snapped(Vector2(10,10))
	for i in range(-4,5):
		c.draw_line(grid+Vector2(i*10,-30),grid+Vector2(i*10,30),edge,.065)
	for i in range(-3,4):
		c.draw_line(grid+Vector2(-45,i*10),grid+Vector2(45,i*10),edge,.065)
	for x in [-31,31]:
		c.draw_dashed_line(Vector2(x,-21),Vector2(x,193),Color("725d4788"),.15,.62)
	for t in plan.trees:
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
	if center.y>-25:Route.south(c,plan.freight,true)
	if center.y<35:North.draw(c,center,true,North.level_at(game.pawn.position),game.zone.beacons.powered)
	if North.YARD.BOUNDS.grow(40.).has_point(center):North.YARD.gate_marks(c,game.street.gates,RED)
	for sector in [plan.blocks,plan.north]:
		for r in sector:
			if not r.grow(45.).has_point(center):continue
			c.draw_rect(r,Color("8e8873"))
			c.draw_rect(r,INK,false,.17)
			if minf(r.size.x,r.size.y)>.9:c.draw_rect(r.grow(-.45),Color("b7ad8f"),false,.09)
	c.draw_line(Vector2(9.95,18.4),Vector2(18.3,18.4),INK,.18)
	c.draw_rect(Rect2(-4,-4,8,8),RED)
	c.draw_rect(Rect2(-4,-4,8,8),INK,false,.22)
	for house in game.life.homes:
		c.draw_rect(Rect2(house.x-.73,house.z+(3.25 if house.z<0 else -4.25),1.46,1.2),PALE)
	c.draw_set_transform(Vector2.ZERO)
	_note(North.SHELTER+Vector2(6,0),"候车亭")
	_note(North.PYLON+Vector2(0,-5.4),"输电塔")
	_note(North.Hut.BOUNDS.get_center()+Vector2(0,-6.6),"林务暖屋 · 保暖补给",RED)
	_note(North.HUT_DOOR+Vector2(-3,2.7),"西门",Route.RETURN_INK)
	var lit=plan.hut_stove.on
	c.draw_circle(local(North.HUT_STOVE),6,RED if lit else INK)
	c.draw_circle(local(North.HUT_STOVE),3,PALE)
	_note(North.HUT_STOVE+Vector2(6,0),"炉火已燃" if lit else "火炉未点燃",RED if lit else INK)
	_note(North.BEND+Vector2(-7,-6.7),"向南回商店" if game.zone.beacons.powered else "向西至居民楼",RED)
	_note(North.STACK+Vector2(0,4.2),"供暖站",RED)
	_note(North.YARD.EAST+Vector2(-1.7,-2.21),"东门",Route.RETURN_INK)
	_note(North.YARD.NORTH+Vector2(4.4,-1.8),"北门",Route.RETURN_INK)
	_note(North.YARD.WEST+Vector2(-3.,3.1),"西口",Route.RETURN_INK)
	_note(North.YARD.BAY.get_center()+Vector2(0,5.5),"04 检修棚",RED)
	var boiler_on=game.life.stoves[11].on
	c.draw_circle(local(North.PLANT_FIRE),5,RED if boiler_on else INK)
	c.draw_circle(local(North.PLANT_FIRE),2,PALE)
	_note(North.PLANT_FIRE+Vector2(3,4.7),"炉火已燃" if boiler_on else "炉火未点",RED if boiler_on else INK)
	_note(North.PLANT_GATE+Vector2(3,-2.6),"北门",Route.RETURN_INK)
	var feed=game.zone.beacons
	var ink=Route.RETURN_INK if feed.powered else RED
	c.draw_rect(Rect2(local(feed.SITE)-Vector2(5,5),Vector2(10,10)),ink)
	_note(feed.SITE+Vector2(7,0),"雾灯 · 已通电" if feed.powered else "雾灯 · 未通电",ink)
	_note(North.DOOR-Vector2(0,14.5),"14  居民楼",RED)
	_note(North.DOOR+Vector2(5,1.9),"入口")
	_note(Vector2(-175,-205.5),"活动场地")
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
	for pump in game.zone.pumps:
		var well=Vector2(pump.point.x,pump.point.z)
		c.draw_circle(local(well),6,NAVY)
		c.draw_circle(local(well),3,PALE)
		_note(well+Vector2(4.9,0),"压水井",NAVY)
	if game.wild.fuel>0:
		var p=game.wild.camp.position
		_note(Vector2(p.x,p.z),"营火",RED)
	marker(c,local(here()),8.)
	_compass(c,8)

func _compass(c,metres):
	regional.label(c,Vector2(708,33),"N",INK,18)
	c.draw_line(Vector2(713,42),Vector2(713,76),INK,2.)
	c.draw_colored_polygon(PackedVector2Array([Vector2(713,37),Vector2(706,58),Vector2(713,53),Vector2(720,58)]),INK)
	c.draw_rect(Rect2(19,440,129,24),PALE)
	var bar=metres*(PLAN_ZOOM if house_level>0 else ZOOM)
	c.draw_rect(Rect2(28,450,bar,5),INK)
	c.draw_rect(Rect2(28+bar*.5,451,bar*.5-1,3),PALE)
	regional.label(c,Vector2(34+bar,457),str(metres)+" m",INK,12)

func _room(c,x,z,title,color=INK):
	var at=local(North.DOOR+Vector2(x,z))
	var width=regional.paper_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var delta=local(here())-at
	if absf(delta.x)<width*.5+19. and absf(delta.y)<26.:
		at.y+=-32. if delta.y>=0 else 32.
	regional.label(c,(at+Vector2(-width*.5,6)).round(),title,color,16)

func _house_plan(c):
	var upper=house_level==2
	var grid=Color("5e715b32")
	for i in range(-7,8):
		var x=FRAME.size.x*.5+i*2*PLAN_ZOOM
		c.draw_line(Vector2(x,0),Vector2(x,FRAME.size.y),grid)
	for i in range(-4,5):
		var y=FRAME.size.y*.5+i*2*PLAN_ZOOM
		c.draw_line(Vector2(0,y),Vector2(FRAME.size.x,y),grid)
	c.draw_set_transform(local(Vector2.ZERO),0.,Vector2.ONE*PLAN_ZOOM)
	North.draw_house(c,true,house_level)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(20,20,61,36),RED)
	regional.label(c,Vector2(36,46),str(house_level)+"F",PALE,24)
	regional.label(c,Vector2(91,44),"ДОМ 14   /   ЭТАЖ 0"+str(house_level),INK,15)
	var stairs=North.DOOR+North.STAIRS.get_center()
	var tick=local(stairs).x
	c.draw_line(Vector2(tick,65),Vector2(tick,93),Route.RETURN_INK,2.)
	c.draw_circle(Vector2(tick,92),3.,Route.RETURN_INK)
	regional.label(c,Vector2(tick-36,57),"下至首层" if upper else "上至二层",Route.RETURN_INK,18)
	if upper:
		_room(c,-7.,-6.,"西户封闭",RED)
		_room(c,4.9,-9.1,"玄关")
		_room(c,9.65,-9.1,"卧室")
		_room(c,7.,-3.3,"裁缝间")
		_room(c,0.,-2.8,"走廊")
	else:
		_room(c,-7.,-9.,"洗衣房")
		_room(c,-7.,-3.,"厨房")
		_room(c,7.,-9.,"卧室")
		_room(c,7.,-3.,"客厅")
		_room(c,0.,-2.8,"门厅")
		regional.label(c,Vector2(345,435),"南侧出口",RED,15)
	marker(c,local(here()),8.)
	_compass(c,4)

func _note(p,s,col=INK):
	var at=local(p)
	if at.y<12 or at.y>FRAME.size.y-12 or at.x<0 or at.x>FRAME.size.x:return
	var width=14*len(s)+9
	var delta=local(here())-at
	if absf(delta.x)<width*.5+12. and absf(delta.y)<24.:
		at.y+=-33 if delta.y>=0 and at.y>45 or at.y>FRAME.size.y-45 else 33
	inset.draw_rect(Rect2(at-Vector2(width*.5,11),Vector2(width,22)),col)
	var w=regional.paper_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	regional.label(inset,(at+Vector2(-w*.5,5)).round(),s,PALE,14)
