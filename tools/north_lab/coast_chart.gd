extends RefCounted
# Regional sheet for the traversable coast. World X is east, Z is south.
# The old 19-point planning sketch uses its own origin and scale.
const PLAN=preload("res://coast_plan.gd")
const PAPER=Color("d8d1ba")
const CREAM=Color("f3efe3")
const INK=Color("252a31")
const RED=Color("9d3c28")
const GOLD=Color("e1d7b8")
const BLUE=Color("174e6a")
const GRAPHITE=Color("5e6256")
const SEA_INK=Color("668d99")
const FRAME=Rect2(158,122,640,550)
const STEP=.04
const GRID=2000.
const CELLS=Vector2i(320,275)
const COMMUNITIES=["town","village"]
const LOCAL=preload("res://borough_plan.gd")
const TYPE={"rail":"环线车站","farm":"农庄","mine":"矿硐","cave":"山洞","river":"河谷","falls":"瀑布","lake":"湖泊","peak":"山峰","pass":"山口","harbor":"港区","station":"北岸街区","fuel":"加油站","quay":"港城主街","city":"城区","town":"镇区","village":"村落","airport":"机场"}
const BEARINGS=["北","东北","东","东南","南","西南","西","西北"]
const LETTERS="ABCDEFGH"
var destination=0
var roads=[]
var track=PackedVector2Array()
var bars=PackedVector2Array()
var stops=[]
var heights:Image
var plate:Image
var relief:ImageTexture
var row=0
var fuel_order=[]
var label_boxes=[]
var drawn=[]
var routes_ready=false
var survey=preload("res://coast_routes.gd").new()
var trip=PackedVector2Array()
var trip_length=0.

func directions(at:Vector2):
	trip.clear()
	trip_length=0.
	var site=PLAN.SITES[destination]
	if site[1] not in ["fuel","harbor","station","pass","quay","rail","reactor","city","town","village"] or at.distance_to(pos(destination))<60.:return
	var path=survey.route(at,pos(destination))
	if path.size()<2:return
	trip_length=survey.length(path)
	for v in path:
		var dot_pos=point(v)
		if trip.is_empty() or trip[-1].distance_to(dot_pos)>.05:trip.append(dot_pos)

static func point(at:Vector2)->Vector2:
	return FRAME.position+(at-PLAN.REGION.position)*STEP

static func cell(at:Vector2)->String:
	var offset=(at-PLAN.REGION.position)/GRID
	return LETTERS[clampi(floori(offset.x),0,7)]+str(1+clampi(floori(offset.y),0,6))

static func km(metres:float)->String:
	return "%d m"%roundi(metres) if metres<1000. else "%.2f km"%(metres*.001)

static func bearing(delta:Vector2)->String:
	if delta.length_squared()<4.:return "已到达"
	var angle=fposmod(atan2(delta.x,-delta.y),TAU)
	return BEARINGS[roundi(angle*4./PI)%8]+"  %03d°"%(roundi(rad_to_deg(angle))%360)

static func pos(id:int)->Vector2:
	var place=PLAN.SITES[id]
	return Vector2(place[2],place[3])

func prepare():
	if routes_ready:return
	routes_ready=true
	for road in PLAN.roads():
		var line=PackedVector2Array()
		for v in road:line.append(point(v))
		if line.size()>1:roads.append(line)
	for v in PLAN.RAIL.path:track.append(point(PLAN.RAIL.mark(v)))
	for m in range(0,int(PLAN.RAIL.distance),183):
		var a=PLAN.RAIL.mark(PLAN.RAIL.at(m))
		var b=PLAN.RAIL.mark(PLAN.RAIL.at(m+6.))
		var right=(b-a).normalized().orthogonal()*1.85
		bars.append(point(a)-right)
		bars.append(point(a)+right)
	for i in PLAN.SITES.size():
		stops.append(point(pos(i)))
		if PLAN.SITES[i][1]=="fuel":fuel_order.append(i)

# Survey the same elevation function as the terrain on a 100 m grid, then
# print the relief and coast at 50 m per texel. Work in short frame slices.
func advance(budget_us:=1300):
	if relief:return true
	var start=Time.get_ticks_usec()
	if not heights:
		heights=Image.create(161,139,false,Image.FORMAT_RF)
		plate=Image.create(CELLS.x,CELLS.y,false,Image.FORMAT_RGB8)
	while row<139+CELLS.y:
		if row<139:
			var z=PLAN.REGION.position.y+PLAN.REGION.size.y*row/138.
			for x in 161:
				heights.set_pixel(x,row,Color(PLAN.height(PLAN.REGION.position.x+x*100.,z),0.,0.))
		else:
			if row==139:heights.resize(CELLS.x+1,CELLS.y+1,Image.INTERPOLATE_BILINEAR)
			_shade(row-139)
		row+=1
		if Time.get_ticks_usec()-start>=budget_us:return false
	relief=ImageTexture.create_from_image(plate)
	heights=null
	plate=null
	return true

func _shade(y:int):
	var shore=PLAN.shore(PLAN.REGION.position.y+50.*(y+.5))
	var top=heights.get_pixel(0,y).r
	var bottom=heights.get_pixel(0,y+1).r
	for x in CELLS.x:
		var u=heights.get_pixel(x+1,y).r
		var v=heights.get_pixel(x+1,y+1).r
		var level=(top+bottom+u+v)*.25-PLAN.SEA
		var color=Color("babb95")
		if PLAN.REGION.position.x+50.*(x+.5)>=shore:
			color=SEA_INK.lerp(Color("a2b6ae"),smoothstep(-25.,1.,level))
		else:
			if level<6.:color=Color("d9c9a1")
			elif level>410.:color=Color("ece6ce")
			elif level>275.:color=Color("b7ad92")
			elif level>160.:color=Color("a59e78")
			elif level>80.:color=Color("88956d")
			elif level>35.:color=Color("9eab80")
			var light=clampf((v-top)*.007,-.25,.21)
			var contour=floorf(level/50.)!=floorf((top-PLAN.SEA)/50.)
			color*=1.+light-(.125 if contour else 0.)
		plate.set_pixel(x,y,color)
		top=u
		bottom=v

func near(at:Vector2):
	prepare()
	fuel_order.sort_custom(func(a,b):return pos(a).distance_squared_to(at)<pos(b).distance_squared_to(at))
	var best=INF
	for i in stops.size():
		var d=pos(i).distance_squared_to(at)
		if d<best:
			best=d
			destination=i
	directions(at)

func browse(at:Vector2,key):
	if key==KEY_HOME:near(at)
	elif key==KEY_END and not fuel_order.is_empty():destination=fuel_order[0]
	elif key in [KEY_RIGHT,KEY_LEFT,KEY_UP,KEY_DOWN]:
		var direction=-1 if key in [KEY_LEFT,KEY_UP] else 1
		if key in [KEY_UP,KEY_DOWN] and not fuel_order.is_empty():
			var i=fuel_order.find(destination)
			destination=fuel_order[posmod(i+direction,fuel_order.size())] if i>=0 else fuel_order[0]
		else:destination=posmod(destination+direction,stops.size())
	directions(at)

func _icon(c,p:Vector2,kind:String,col:Color):
	c.draw_circle(p,8.,CREAM)
	c.draw_circle(p,7.,col)
	match kind:
		"reactor":
			c.draw_circle(p,1.29,CREAM)
			for k in 3:
				var offset=TAU*k/3.-PI*.5
				c.draw_arc(p,3.792,offset-.474,offset+.474,6,CREAM,2.696)
		"village":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-5,-.5),p+Vector2(0,-4.6),p+Vector2(5,-.5)]),CREAM)
			c.draw_rect(Rect2(p+Vector2(-3.27,-1),Vector2(6.54,4.77)),CREAM)
			c.draw_rect(Rect2(p+Vector2(-.91,.91),Vector2(1.82,2.91)),col)
		"city","town":
			for k in 3:
				var h=[5.,8.,4.][k]
				c.draw_rect(Rect2(p+Vector2(-4.+k*3.,3.-h),Vector2(2.,h)),CREAM)
		"fuel":
			c.draw_rect(Rect2(p+Vector2(-4,-4),Vector2(6,8)),CREAM)
			c.draw_rect(Rect2(p+Vector2(-3,-3),Vector2(4,3)),col)
			c.draw_polyline(PackedVector2Array([p+Vector2(2,2),p+Vector2(4,2),p+Vector2(4,-2),p+Vector2(3,-3)]),CREAM,1.)
		"rail":
			c.draw_rect(Rect2(p-Vector2(3.36,4.24),Vector2(6.72,6.97)),CREAM)
			c.draw_rect(Rect2(p-Vector2(2.32,3.),Vector2(4.64,2.33)),col)
			for k in [-1,1]:
				c.draw_line(p+Vector2(1.27*k,2.22),p+Vector2(3.44*k,4.58),CREAM,1.27)
		"farm":
			c.draw_line(p+Vector2(0,-5),p+Vector2(0,5),CREAM,1.4)
			for j in [-1,1]:
				for k in [-3,0]:c.draw_line(p+Vector2(j*3.3,k-.66),p+Vector2(0,k+2.47),CREAM,1.54)
		"airport":
			c.draw_line(p+Vector2(0,-5),p+Vector2(0,4),CREAM,1.8)
			c.draw_polyline(PackedVector2Array([p+Vector2(-5,1),p+Vector2(0,-2),p+Vector2(5,1)]),CREAM,1.52)
			c.draw_line(p+Vector2(-2,3),p+Vector2(2,3),CREAM,1.25)
		"harbor":
			c.draw_circle(p+Vector2.UP*3.,1.7,CREAM)
			c.draw_line(p+Vector2.UP*3.,p+Vector2.DOWN*4.,CREAM,1.4)
			c.draw_line(p+Vector2.LEFT*3.,p+Vector2.RIGHT*3.,CREAM,1.)
			c.draw_polyline(PackedVector2Array([p+Vector2(-4,2),p+Vector2(0,5),p+Vector2(4,2)]),CREAM,1.6)
		"river","lake","falls":
			for i in [-1,1]:
				c.draw_polyline(PackedVector2Array([p+Vector2(-4,i*2),p+Vector2(-2,i*2-1),p+Vector2(1,i*2+1),p+Vector2(4,i*2)]),CREAM,1.4,true)
		"mine","cave":
			c.draw_polyline(PackedVector2Array([p+Vector2(-4,4),p+Vector2(-3,-2),p+Vector2(0,-4),p+Vector2(3,-2),p+Vector2(4,4)]),CREAM,1.55)
			if kind=="mine":c.draw_line(p+Vector2(-3,0),p+Vector2(3,0),CREAM,1.2)
		"peak","pass":
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-5),p+Vector2(-5,3),p+Vector2(5,3)]),CREAM)
		_:c.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),CREAM)

func _label(c,index:int,selected:bool):
	var place=PLAN.SITES[index]
	var p=stops[index]
	var label=place[0]
	var w=ceilf(c.regional.paper_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+10.
	var offsets=[Vector2(11,-10),Vector2(-11-w,-10),Vector2(-w*.5,11),Vector2(-w*.5,-31),Vector2(8,-29),Vector2(-8-w,8)]
	if selected:
		offsets=[Vector2(-w*.5,-49),Vector2(-w*.5,28),Vector2(-w-28,-10),Vector2(28,-10),Vector2(-w-18,-44),Vector2(18,-44),Vector2(-w-18,24),Vector2(18,24)]
	for offset in offsets:
		var box=Rect2((p+offset).round(),Vector2(w,20))
		if not FRAME.grow(-3.).encloses(box):continue
		var clear=true
		for r in label_boxes:
			if r.intersects(box):
				clear=false
				break
		if not clear:continue
		if selected:
			var edge=p.clamp(box.position,box.end)
			c.draw_line(p+p.direction_to(edge)*13.,edge,RED,1.7,true)
		c.draw_rect(box,RED if selected else Color("eae2c6e5"))
		c.tag(box.position.x+5,box.position.y+15,label,CREAM if selected else INK,14)
		label_boxes.append(box.grow(2.))
		drawn.append(index)
		return
func _map(c,at:Vector2):
	if relief:c.draw_texture_rect(relief,FRAME,false)
	else:
		c.draw_rect(FRAME,Color("babb95"))
		var sea=PackedVector2Array([FRAME.end,Vector2(FRAME.end.x,FRAME.position.y)])
		for y in range(0,551,5):
			var z=PLAN.REGION.position.y+y/STEP
			sea.append(point(Vector2(PLAN.shore(z),z)))
		c.draw_colored_polygon(sea,SEA_INK)
	var stream=PackedVector2Array()
	for z in range(int(PLAN.FLOW.SOURCE),int(PLAN.FLOW.MOUTH)+1,10):
		stream.append(point(Vector2(PLAN.FLOW.center(z),z)))
	c.draw_polyline(stream,SEA_INK,1.88,true)
	for z in [-4200.,-3920.,-2910.]:
		c.draw_circle(point(Vector2(PLAN.FLOW.center(z),z)),PLAN.FLOW.halfwidth(z)*STEP,SEA_INK)
	var grid=Color("31473d48")
	for i in 8:
		var x=158+i*80
		c.draw_line(Vector2(x,122),Vector2(x,672),grid,1.)
		c.tag(x+36,116,LETTERS[i])
	for i in 7:
		var y=122+i*80
		c.draw_line(Vector2(158,y),Vector2(798,y),grid,1.)
		c.tag(141,y+43,str(i+1))
	if track.size()>1:
		c.draw_polyline(track,CREAM,2.47,true)
		c.draw_polyline(track,INK,1.25,true)
		c.draw_multiline(bars,INK,1.23,true)
	for road in roads:c.draw_polyline(road,Color("4c5242"),4.,true)
	for road in roads:c.draw_polyline(road,CREAM,2.,true)
	if trip.size()>1:
		c.draw_polyline(trip,CREAM,5.,true)
		c.draw_polyline(trip,RED,3.,true)
	c.draw_rect(FRAME,INK,false,2.)
	var self_at=point(at)
	label_boxes=[Rect2(self_at-Vector2(20,20),Vector2(40,40))]
	drawn.clear()
	for i in stops.size():
		var kind=PLAN.SITES[i][1]
		var p=stops[i].round()
		label_boxes.append(Rect2(p-Vector2(9,9),Vector2(18,18)))
		if i==destination:c.draw_circle(p,13.,GOLD)
		_icon(c,p,kind,RED if i==destination or kind=="reactor" else BLUE if kind in ["harbor","lake","river","falls"] else INK)
	_label(c,destination,true)
	for i in stops.size():
		if i!=destination and PLAN.SITES[i][1] not in COMMUNITIES:_label(c,i,false)
	for i in stops.size():
		if i!=destination and PLAN.SITES[i][1] in COMMUNITIES:_label(c,i,false)
	c.draw_arc(stops[destination],12.,0.,TAU,36,RED,2.,true)
	c.marker(c,self_at,6.)

func _sidebar(c,at:Vector2):
	var site=PLAN.SITES[destination]
	var target=pos(destination)
	var delta=target-at
	c.draw_rect(Rect2(818,122,408,141),Color("c8bf9f"))
	c.draw_rect(Rect2(818,122,408,31),RED)
	c.tag(831,144,"图幅  "+cell(target)+"    /    "+TYPE.get(site[1],"地标"),CREAM,15)
	c.tag(1131,144,"%02d   /   %02d"%[destination+1,stops.size()],CREAM,15)
	c.tag(832,189,site[0],INK,24)
	c.tag(1110,185,"海拔 %d m"%roundi(PLAN.height(target.x,target.y)-PLAN.SEA),RED,15)
	c.tag(833,219,"直线  "+km(delta.length()),INK,16)
	c.tag(1048,219,"方位  "+bearing(delta),INK,16)
	var note="距离与方位从你当前的位置起算"
	if trip.size()>1:note="沿公路约 "+km(trip_length)+"    不含进出辅路"
	if site[1]=="quay":note="警局、消防站和住宅在主街南侧" if trip.size()<2 else "主街开放    "+note
	if site[1]=="city":note="沿主路进城    广场在路北，南接铁路" if trip.size()<2 else "西岭市    "+note
	if site[1]=="fuel":note="油站 %02d    "%destination+note
	if site[1] in COMMUNITIES:
		note=LOCAL.TITLES[destination]
		if trip.size()>1:note+="    /    公路 "+km(trip_length)
	c.tag(833,247,note,RED if trip.size()>1 else GRAPHITE,14)
	c.draw_rect(Rect2(818,279,408,31),INK)
	c.tag(831,301,"沿线加油站   /   直线最近四处",CREAM,16)
	c.tag(1135,301,"共 %d 处"%fuel_order.size(),CREAM,14)
	for i in mini(4,fuel_order.size()):
		var id=fuel_order[i]
		var y=335+i*31
		var dist=pos(id)-at
		var ink=RED if id==destination else INK
		if i%2==0:c.draw_rect(Rect2(818,y-21,408,30),Color("c8bf9f"))
		c.tag(831,y,cell(pos(id)),ink,15)
		c.tag(876,y,PLAN.SITES[id][0],ink,15)
		c.tag(1044,y,km(dist.length()),ink,15)
		c.tag(1130,y,bearing(dist),ink,14)
	c.draw_line(Vector2(818,449),Vector2(1226,449),INK,1.)
	for i in 4:
		var x=831+i*98
		_icon(c,Vector2(x,475),["fuel","harbor","peak","village"][i],BLUE if i==1 else INK)
		c.tag(x+14,480,["加油站","港口","高山","村落"][i])
	for i in 6:
		var x=819+i*68
		c.draw_rect(Rect2(x,505,67,16),Color(["668d99","babb95","9eab80","88956d","b7ad92","ece6ce"][i]))
		c.tag(x+8,541,["海域","平原","丘陵","山麓","山地","高峰"][i])
	c.draw_line(Vector2(818,557),Vector2(1226,557),INK,1.)
	c.draw_circle(Vector2(832,581),7.,BLUE)
	c.draw_circle(Vector2(832,581),2.,CREAM)
	c.tag(848,587,"你的位置   "+cell(at),BLUE,16)
	c.tag(1060,587,"海拔  %d m"%roundi(c.game.pawn.position.y-PLAN.SEA),BLUE,16)
	c.tag(823,615,"X  %d m    Z  %d m"%[roundi(at.x),roundi(at.y)],INK,15)
	c.tag(1161,615,"北  N",INK,15)
	for i in 4:
		var x=823+40*i
		c.draw_rect(Rect2(x,634,40,7),INK)
		if i%2:c.draw_rect(Rect2(x+1,635,38,5),PAPER)
	c.tag(823,660,"0",INK,13)
	c.tag(893,660,"2",INK,13)
	c.tag(969,660,"4 km",INK,13)
	c.draw_colored_polygon(PackedVector2Array([Vector2(1179,620),Vector2(1170,654),Vector2(1179,648),Vector2(1188,654)]),INK)
	if not relief:c.tag(1028,647,"绘制地形中",RED,14)

func paint(c):
	prepare()
	c.draw_rect(Rect2(0,0,1366,768),Color("101114be"))
	preload("res://north_steel.gd").folio(c,Rect2(109,27,1144,706),PAPER)
	c.draw_rect(Rect2(125,44,1112,672),INK,false,2.)
	c.draw_rect(Rect2(125,44,1112,51),INK)
	c.tag(143,78,"北岸   /   沿海公路图",CREAM,24)
	c.tag(502,76,"СЕВЕРНЫЙ БЕРЕГ    /    01",Color("bec5cc"),16)
	c.tag(878,77,"16 × 13.75 km       220 平方公里（含海面）",CREAM,16)
	_map(c,c.here())
	preload("res://north_steel.gd").fold(c,FRAME)
	_sidebar(c,c.here())
	c.draw_line(Vector2(145,681),Vector2(1227,681),INK,1.)
	c.tag(145,704,"左右  地标      上下  油站      End  最近油站      Home  最近地标      R  街区图      PgUp / PgDn  旧规划图      M / Esc  收起",INK,15)
