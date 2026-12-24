extends RefCounted
# Regional paper insert. Coordinates are in 4 m cells from the NW corner.
# Station Street is schematic on this sheet. Only the street page tracks the pawn.
const START=Vector2i(734,578)
const UNIT=4.0
const SCALE=0.69
const OFFSET=Vector2(152,129)
const SITES=[
	["湖滨码头",220,360,"沿西侧湖岸寻找木屋和栈桥"],
	["余烬农场",256,572,"在农舍和工棚寻找种子与工具"],
	["林场",323,235,"山路入口附近的木料和工具"],
	["诊所",323,430,"药柜内的绷带和消毒剂"],
	["餐厅",405,360,"后厨的食材、厨具和饮品"],
	["刀具店",405,430,"查看临街展柜和柜台"],
	["警察局",494,360,"值班桌旁的手电和指南针"],
	["咖啡店",494,430,"检查吧台与储物架"],
	["消防局",568,310,"车库置物架与防护服"],
	["服装店",568,360,"衣架、手套、背包和冬装"],
	["杂货店",610,430,"食品货架与冷柜"],
	["医院",687,360,"急诊室和护士站的药品"],
	["枪械店",687,430,"查看柜台和陈列柜"],
	["居民楼",687,520,"向西过烟囱。首层及二层东户开放"],
	["货运站",734,617,"已开放。沿水塔南行，进候车厅查看行李架"],
	["燃油站",793,430,"汽油壶与值班室"],
	["公路车库",849,520,"车辆维护工具和替换件"],
	["军事基地",849,177,"辐射风险，注意防护"],
	["北峰雷达站",581,113,"高辐射区，沿盘山路接近"]
]
const ROUTES=[
	[[220,360],[300,360],[323,360],[405,360],[494,360],[568,360],[610,360],[687,360],[793,360],[849,360],[912,330],[1024,340]],
	[[323,430],[405,430],[494,430],[568,430],[610,430],[687,430],[793,430],[849,430]],
	[[256,572],[323,520],[494,520],[687,520],[734,520],[849,520],[938,570],[1024,580]],
	[[120,721],[175,636],[256,572],[256,487],[323,430],[323,360],[323,235],[389,192],[486,217],[568,310],[568,360],[568,430]],
	[[405,360],[405,430]],
	[[494,360],[494,430],[494,520]],
	[[610,360],[610,430]],
	[[687,520],[687,430],[687,360],[687,310],[568,310]],
	[[793,360],[793,430]],
	[[849,520],[849,430],[849,360],[849,257],[874,218],[849,177],[754,169],[687,215],[687,310]],
	[[389,192],[334,151],[453,149],[382,97],[459,40],[526,132],[597,45],[694,99],[581,113]],
	[[734,520],[734,546],[734,578],[734,617],[767,698],[770,768]]
]
const RAIL=[[0,551],[131,527],[304,605],[421,621],[734,617],[929,502],[969,235],[921,0]]
const SHORE=[[91,181],[113,171],[146,178],[171,201],[192,248],[203,292],[198,330],[204,369],[194,411],[177,447],[147,481],[107,491],[72,465],[53,424],[36,382],[39,315],[41,274],[52,231],[65,208],[91,181]]
const CAMP=[[277,487],[275,552],[307,351],[384,610],[743,576],[162,647],[775,685],[925,550],[356,205]]
const FOREST=Color("53604c")
const INK=Color("303d36")
const PAPER=Color("d6cdb1")
const RED=Color("993c29")
const BLUE=Color("456d73")
const Pixel=preload("res://pixel.gd")
var paper_font:FontVariation
var links={}
var distances={}
var previous={}
var destination=3

func _init():
	for road in ROUTES:
		for i in range(1,road.size()):
			var a=cell(road[i-1])
			var b=cell(road[i])
			var cost=Vector2(a).distance_to(Vector2(b))*UNIT
			if not links.has(a):links[a]={}
			if not links.has(b):links[b]={}
			links[a][b]=cost
			links[b][a]=cost
	distances[START]=0.0
	var todo=links.keys()
	while not todo.is_empty():
		var node=null
		var best=INF
		for v in todo:
			var dist=distances.get(v,INF)
			if dist<best:
				node=v
				best=dist
		if node==null:break
		todo.erase(node)
		for neighbour in links[node]:
			var length=best+links[node][neighbour]
			if length<distances.get(neighbour,INF):
				distances[neighbour]=length
				previous[neighbour]=node

func cell(p):
	return Vector2i(p[0],p[1])
func point(p):
	return OFFSET+Vector2(p[0],p[1])*SCALE
func site(idx):
	return Vector2i(SITES[idx][1],SITES[idx][2])
func path_to(idx):
	var dest=site(idx)
	if not distances.has(dest):return []
	var path=[dest]
	while dest!=START and path.size()<=links.size():
		if not previous.has(dest):return []
		dest=previous[dest]
		path.push_front(dest)
	return path if dest==START else []
func step(dir):
	destination=posmod(destination+dir,SITES.size())
func line(sheet,raw,color,width):
	var pts=PackedVector2Array()
	for pt in raw:pts.append(point(pt))
	if pts.size()>1:sheet.draw_polyline(pts,color,width,true)
func label(sheet,at,txt,color=INK,size=14):
	if not paper_font:
		paper_font=FontVariation.new()
		paper_font.base_font=Pixel.face()
		var system=SystemFont.new()
		system.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","SimHei","PingFang SC"])
		paper_font.fallbacks=[system]
	sheet.draw_string(paper_font,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func paint(sheet):
	sheet.draw_rect(Rect2(0,0,1366,768),Color("101413b0"))
	sheet.draw_rect(Rect2(115,48,1136,674),Color("bcb59c"))
	sheet.draw_rect(Rect2(134,64,1098,642),INK,false,2)
	label(sheet,Vector2(155,100),"北岸   /   区域规划图",INK,23)
	label(sheet,Vector2(495,98),"PgUp / PgDn   街区详图      方向键   选择地点      M / Esc   收起",INK,15)
	var frame=Rect2(OFFSET,Vector2(1024,768)*SCALE)
	sheet.draw_rect(frame,PAPER)
	var lake=PackedVector2Array()
	for item in SHORE:lake.append(point(item))
	sheet.draw_colored_polygon(lake.slice(0,lake.size()-1),Color("829da0"))
	line(sheet,SHORE,BLUE,2.)
	label(sheet,point([82,337]),"大  湖",Color("253e41"),14)
	for j in range(8):
		var pts=PackedVector2Array()
		for k in range(129):
			var x=k*8.
			var y=38.+j*21.+sin(x*.022)*19.+sin(x*.043+j*.26)*8.+sin(x*.069)*3.
			pts.append(OFFSET+Vector2(x,y)*SCALE)
		sheet.draw_polyline(pts,Color("786c4f63"),.95,true)
	for i in range(1,8):
		sheet.draw_line(point([i*128,0]),point([i*128,768]),Color("38332232"))
	for j in range(1,6):
		sheet.draw_line(point([0,j*128]),point([1024,j*128]),Color("38332232"))
	for i in range(175):
		var x=225+(i*61)%757
		var y=215+(i*173)%513
		if y>285 and y<550 and x<881:continue
		var pos=point([x,y])
		sheet.draw_line(pos+Vector2(-3,3),pos+Vector2.UP*4,Color("5b735971"),1.5)
		sheet.draw_line(pos+Vector2(3,3),pos+Vector2.UP*4,Color("5b735971"),1.5)
	for idx in [17,18]:
		var r=(135. if idx==17 else 180.)*SCALE/UNIT
		sheet.draw_circle(point(site(idx)),r,Color("a4492d36"))
		sheet.draw_arc(point(site(idx)),r,0.,TAU,42,RED,1.5,true)
	for road in ROUTES:line(sheet,road,FOREST,4.8)
	for road in ROUTES:line(sheet,road,Color("f3e8c7"),2.45)
	line(sheet,RAIL,INK,3.6)
	for j in range(1,RAIL.size()):
		sheet.draw_dashed_line(point(RAIL[j-1]),point(RAIL[j]),PAPER,1.8,5.)
	var path=path_to(destination)
	line(sheet,path,RED,4.)
	for base in CAMP:
		var pos=point(base)
		if pos.distance_to(point(START))<15.:
			var inset=pos+Vector2(14,-22)
			sheet.draw_line(pos,inset,BLUE,1.3,true)
			pos=inset
		sheet.draw_polyline(PackedVector2Array([pos+Vector2(-4,4),pos+Vector2(0,-4),pos+Vector2(4,4),pos+Vector2(-4,4)]),BLUE,1.65,true)
	for i in range(SITES.size()):
		var p=point(site(i))
		var chosen=i==destination
		if chosen:sheet.draw_circle(p,14.,Color("ffe8ac"))
		sheet.draw_circle(p,10.,RED if chosen or i>=17 else INK)
		label(sheet,p+Vector2(-7,4),"%02d"%(i+1),Color("fff8e0"),11)
	sheet.draw_circle(point(START),7.5,RED)
	sheet.draw_circle(point(START),3.5,PAPER)
	label(sheet,point(START)+Vector2(-54,4),"站前街",RED,14)
	sheet.draw_rect(frame,INK,false,1.7)
	label(sheet,point([25,44]),"北   N",INK,16)
	sheet.draw_line(point([49,61]),point([49,108]),INK,2.)
	sheet.draw_line(point([49,61]),point([40,76]),INK,2.)
	sheet.draw_line(point([49,61]),point([58,76]),INK,2.)
	sheet.draw_line(point([30,734]),point([155,734]),INK,4.)
	label(sheet,point([32,720]),"500 m",INK,13)
	label(sheet,Vector2(892,149),"从站前街出发",INK,19)
	for i in range(SITES.size()):
		var p=Vector2(894,179+i*20)
		var active=i==destination
		if active:sheet.draw_rect(Rect2(p-Vector2(9,15),Vector2(312,20)),RED)
		var ink=Color("fff3d7") if active else (RED if i>=17 else INK)
		label(sheet,p,"%02d"%(i+1),ink,13)
		label(sheet,p+Vector2(39,0),SITES[i][0],ink,14)
		if i in [13,14]:label(sheet,p+Vector2(131,0),"1F / 2F" if i==13 else "开放",ink,13)
		var metres=distances.get(site(i),-1.)
		var caption="—"
		if metres>=0.:
			caption="%d m"%roundi(metres) if metres<1000. else "%.2f km"%(metres/1000.)
		label(sheet,p+Vector2(204,0),caption,ink,13)
	sheet.draw_line(Vector2(888,558),Vector2(1193,558),INK,1.)
	label(sheet,Vector2(889,584),SITES[destination][0],RED,18)
	label(sheet,Vector2(889,608),SITES[destination][3],INK,14)
	label(sheet,Vector2(889,638),"三角为营地，红圈为辐射区，虚线为铁路",BLUE,13)
	label(sheet,Vector2(155,690),"已开放    北线 14 号居民楼    /    南线 15 号货运站      其余地点为规划。红线为公路参考路线，里程从站前街起算。",INK,14)
