extends Control
var panel:=""
var font:=SystemFont.new()
var num:=SystemFont.new()
var rand:=RandomNumberGenerator.new()
var cache:Dictionary={}
const BONE=Color("d6cfbc")
const GOLD=Color("cfab6b")
const GREY=Color("aca99b")
const DARK=Color("1a1916")
func _ready():
	font.font_names=["Microsoft YaHei","Arial"]
	font.font_weight=600
	num.font_names=["Consolas","Microsoft YaHei"]
	num.font_weight=700
func rect(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)
func tx(x:float,y:float,txt:String,s:=16,c:=BONE,type:=false):
	draw_string(num if type else font,Vector2(x,y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)
func iron(x:float,y:float,w:float,h:float,strong:=false):
	rect(x-2,y-2,w+4,h+4,Color("100f0eda"))
	rect(x,y,w,h,Color("534c41") if strong else Color("3c3933e0"))
	rect(x+2,y+2,w-4,h-4,Color("24221ffb") if strong else Color("1212129c"))
	rect(x+3,y+3,w-6,1,Color("9b8f7860"))
	for i in int(w*h*.00048):
		var r:=rand.randf()
		rect(x+rand.randf()*w,y+rand.randf()*h,rand.randf_range(.5,2.4),1.,Color(r,r*.91,r*.87,rand.randf_range(.024,.113)))
	for xx in [x+5,x+w-6]:
		for yy in [y+5,y+h-6]:
			draw_circle(Vector2(xx,yy),3.2,Color("11110e"))
			draw_circle(Vector2(xx,yy-.55),2.5,Color("5d5649"))
			draw_line(Vector2(xx-1,yy+1),Vector2(xx+1,yy-1),Color("242120"),1.)
func icon(id:String,x:float,y:float,w:float,h:float,a:=0.):
	if not cache.has(id):
		cache[id]=load("res://assets/north/"+id+".png")
	var t:Texture2D=cache[id]
	var dim:=t.get_size()*minf(w/t.get_width(),h/t.get_height())
	draw_set_transform(Vector2(x+w*.5,y+h*.5),a)
	draw_texture_rect(t,Rect2(-dim*.5+Vector2(3,4),dim),false,Color(0,0,0,.66))
	draw_texture_rect(t,Rect2(-dim*.5,dim),false,Color(1.19,1.19,1.19))
	draw_set_transform(Vector2.ZERO,0)
func strip(x:float,y:float,w:float,title:String,detail:String):
	rect(x,y,w,28,Color("605749"))
	rect(x+1,y+1,w-2,1,Color("92846e"))
	tx(x+10,y+20,title,15,Color("f2e4ce"))
	tx(x+w-113,y+20,detail,14,BONE,true)
var game
var cursor:=0
var hover:=-1
var targets:=[]
var paper:Texture2D
const COVER=preload("res://assets/north/fire.jpg")
const MOSS=Color("a6c6a3")
const RUST=Color("ec8c68")
const SHADOW=Color("090b0cd9")
const WHITE=Color("f4eee1")
func make_map():
	var img:=Image.create(513,385,false,Image.FORMAT_RGB8)
	var h:PackedFloat32Array=game.land.z
	for y in 385:
		for x in 513:
			var i:=y*513+x
			var z:=h[i]
			var slope:float=clampf(.94+.036*(h[maxi(0,i-514)]-z),.53,1.26)
			var paper_color:=Color("677258").lerp(Color("c7b594"),smoothstep(8.,206.,z))
			if fposmod(z,24.)<1.6:paper_color*=.83
			if z<.1:paper_color=Color("395966")
			img.set_pixel(x,y,Color(paper_color.r*slope,paper_color.g*slope,paper_color.b*slope))
	paper=ImageTexture.create_from_image(img)
func point(pos:Vector2,click:bool):
	hover=-1
	for pair in targets:
		if pair[0].has_point(pos):
			hover=pair[1]
			if click:
				if hover==-2:game.load_run()
				elif hover==-3:get_tree().quit()
				elif hover==-4:game.save_run()
				elif hover==-5:game.switch("play")
				else:
					cursor=hover
					game.choose()
			break
	queue_redraw()
func btn(x,y,w,label:String,key:String,id:int,main:=false):
	targets.append([Rect2(x,y,w,45),id])
	var active:=hover==id or (hover==-1 and main)
	rect(x,y,w,45,GOLD if active else Color("0a0d0cd6"))
	rect(x,y,3,45,BONE if active else GOLD)
	tx(x+19,y+30,label,19,DARK if active else WHITE)
	tx(x+w-71,y+29,key,16,DARK if active else GOLD,true)
func _draw():
	targets.clear()
	rand.seed=132
	if game.mode=="title":
		draw_texture_rect(COVER,Rect2(0,0,1280,720),false)
		for i in 96:rect(i*7,0,7,720,Color(.024,.036,.04,.93*pow(1.-float(i)/96.,1.6)))
		rect(64,96,48,3,GOLD)
		tx(64,130,"余 烬 农 场    /    生 存 试 玩 版",16,GOLD)
		tx(53,239,"北 岸",106,WHITE)
		tx(69,274,"С Е В Е Р Н Ы Й   Б Е Р Е Г",17,BONE,true)
		tx(66,337,"雪线在逼近。找补给，在入夜前搭好住处。",16,BONE)
		if game.ready_world:
			btn(67,398,267,"开始生存","ENTER",0,true)
			if FileAccess.file_exists(game.slot) and not game.testing:btn(67,452,267,"继续旅程","F9",-2)
			btn(67,506 if FileAccess.file_exists(game.slot) and not game.testing else 452,267,"退出","ESC",-3)
		else:tx(68,427,"正在准备北岸林区…",20,GOLD)
		tx(66,669,"NORTH SHORE   /   0.8     F11  全屏",14,GREY,true)
		if game.linger>0:tx(68,610,game.toast,16,GOLD)
		return
	if game.mode=="play":field()
	else:
		rect(0,0,1280,720,Color("080b0d8e"))
		match game.mode:
			"map":map_view()
			"bag":inventory()
			"car":workshop()
			"pause","dead":pause_screen()
	if game.linger>0 and game.toast!="":
		var w:=font.get_string_size(game.toast,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+42
		var y:=162 if game.mode=="play" else 674
		rect(640-w*.5,y,w,35,SHADOW)
		rect(640-w*.5,y,2,35,GOLD)
		tx(661-w*.5,y+23,game.toast,16,WHITE)
func pause_screen():
	var dead:bool=game.mode=="dead"
	iron(250,126,780,464,true)
	tx(292,205,"本次生存结束" if dead else "暂停",36,WHITE)
	tx(294,243,"第 %d 天   /   已搜寻 %d 处   /   建造 %d 件"%[TimeManager.day,game.taken.size(),game.housing.pieces.size()],16,GOLD)
	btn(294,285,236,"重新出发" if dead else "继续生存","ENTER",0,true)
	if not dead:btn(294,340,236,"保存进度","F5",-4)
	if FileAccess.file_exists(game.slot):btn(294,395,236,"读档","F9",-2)
	btn(294,450,236,"退出游戏","ESC" if dead else "Q",-3)
	tx(294,543,"手动存档   /   退出前请保存",15,GREY)
	var lines:=["WASD   移动     Shift   跑步     空格   跳跃","E   搜寻 / 开门     Tab   背包与换装","鼠标左键   击退     V   切换视角","B   建造     R   旋转 / 营火旁休息","M   地图     Z   望远镜     F11   全屏","F   上下车     X   部件     C   充电","1   荧光棒      2   食物      3   饮品","4   医疗用品     5   手电筒"]
	for i in lines.size():tx(588,203+i*43,lines[i],16,BONE)
func field():
	var riding:bool=game.fleet.driving!=null
	var place:Dictionary=game.nearby
	if game.zoom:
		for i in 2:draw_arc(Vector2(480+i*320,360),363.,0,TAU,128,Color("10110fe6"),14.,true)
		rect(0,0,117,720,Color.BLACK)
		rect(1163,0,117,720,Color.BLACK)
		for i in range(-8,9):rect(639+i*18,356,1,9 if i%4 else 17,BONE)
	if game.flash>0:draw_rect(Rect2(0,0,1280,720),Color(.68,.09,.05,game.flash),false,27.)
	if "墨镜" in game.extra:rect(0,0,1280,720,Color("40281522"))
	rect(24,22,245,63,SHADOW)
	rect(24,22,3,63,GOLD)
	tx(39,47,"第 %d 天    %02d:%02d     %s"%[TimeManager.day,int(TimeManager.hour),int(TimeManager.hour*60)%60,TimeManager.weather_name()],16,WHITE)
	var current:String=place.name if place.p.distance_to(game.hero.position)<95. else "北岸林地"
	tx(39,71,current+"    /    M 地图",14,GREY)
	if game.count("指南针") or riding:
		rect(494,22,292,38,SHADOW)
		var angle:=fposmod(-rad_to_deg(game.yaw),360.)
		for i in 24:
			var x:=wrapf(float(i*15)-angle,-180.,180.)
			if absf(x)>54:continue
			if i%3==0:tx(633+x*2.3,46,["N","NE","E","SE","S","SW","W","NW"][i/3],15,GOLD,true)
			else:rect(640+x*2.3,32,1,10,GREY)
		rect(639,51,2,9,GOLD)
	if game.goal!="" and (not game.goal.begins_with("camp") or game.hero.position.distance_to(game.settlements.point(game.goal).p)>8.):
		var dest:Dictionary=game.settlements.point(game.goal)
		var v:Vector3=dest.p-game.hero.position
		var angle:=wrapf(atan2(v.x,-v.z)+game.yaw,-PI,PI)
		var p:=Vector2(clampf(640+angle*390.,51.,1229.),81)
		if p.x<300. or p.x>952.:p.y=109.
		draw_set_transform(p,angle)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-9),Vector2(7,8),Vector2(0,4),Vector2(-7,8)]),GOLD)
		draw_set_transform(Vector2.ZERO,0)
		var x:=clampf(p.x-72.,18.,1116.)
		rect(x,p.y+9,145,24,SHADOW)
		tx(x+8,p.y+26,"%s  %dm"%[dest.name,int(v.length())],14,GOLD)
	var hints:=[]
	if game.bleeding:hints.append("失血中  ·  用绷带止血")
	if game.threat>.01:hints.append("辐射区  ·  穿防化服或撤离")
	if game.ration<24:hints.append("饥饿  ·  2 进食")
	if game.drink<24:hints.append("缺水  ·  3 饮水")
	if hints.is_empty():
		if not game.taken.has("camp"+str(game.origin)):hints.append("搜寻红白补给箱")
		elif game.housing.pieces.is_empty():hints.append("转身朝向空地，按 B 建小屋")
		elif not game.rested:hints.append("R   在小屋内或营火旁休息")
		elif not game.route_seen:hints.append("M   标记地点，前往城镇搜寻")
		else:hints.append("已安营  ·  继续探索北岸")
	rect(996,22,260,39+24*hints.size(),SHADOW)
	tx(1012,46,"生存手记",14,GOLD)
	for i in hints.size():tx(1012,72+24*i,hints[i],16,BONE)
	if not riding:draw_circle(Vector2(640,360),2.1,WHITE)
	var labels:=["生命","耐力","饱食","水分","辐射","血量"]
	var colors:=[MOSS,Color("9baad3"),GOLD,Color("89babc"),RUST,Color("d29789")]
	var values:=[game.hero.health,game.breath,game.ration,game.drink,game.rad,game.blood]
	rect(24,545,178,151,Color("070a0bbd"))
	for i in 6:
		var y:=566+23*i
		tx(36,y,labels[i],13,colors[i])
		rect(76,y-8,74,5,Color("393936"))
		rect(76,y-8,74*values[i]/100.,5,colors[i])
		tx(160,y,"%3d"%int(values[i]),15,WHITE,true)
	var hint:=""
	var car=game.fleet.nearest()
	var b=game.housing
	if riding:
		hint="W S   加减速     A D   转向     空格   刹车     F   下车"
		var spec:Dictionary=game.db.cars[car.kind]
		iron(947,607,308,89,true)
		tx(963,637,spec.name+"   /   "+spec.engine,16,GOLD)
		tx(963,677,"%03d km/h"%int(absf(car.speed)*3.6),26,WHITE,true)
		if car.kind=="ev":tx(1128,674,"电量 %d%%  C"%int(car.fuel),15,MOSS)
	elif b.active:
		var cost:Array=b.recipes[b.title()]
		iron(397,487,486,86,true)
		tx(413,517,b.title(),19,WHITE)
		tx(574,516,"木料 %d / %d      铁钉 %d / %d"%[game.count("木料"),cost[0],game.count("铁钉"),cost[1]],16,GOLD)
		tx(413,550,"滚轮 / Q  切换     R  旋转     左键  建造     右键  取消",16,BONE)
		hint="可以放置" if b.valid else b.reason
	elif game.housing.close_to(game.hero.position,"木门",2.2)>=0:hint="E   开关木门"
	elif place.p.distance_to(game.hero.position)<3.75 and game.taken.get(place.id,-1)!=TimeManager.day:hint="E   搜寻  /  "+place.name
	elif car:
		hint="F   上车     X   检查   /   "+game.db.cars[car.kind].name
		if game.rest_hint()!="":hint+="      "+game.rest_hint()
	else:hint=game.rest_hint()
	if not hint.is_empty():
		var w:=font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+44
		var top:=636 if riding else 570 if game.third and not b.active else 416
		rect(640-w*.5,top,w,39,SHADOW)
		tx(662-w*.5,top+26,hint,17,WHITE)
	if not riding:
		for i in 5:
			var item:String=game.quick(i+1)
			var x:=460+i*73
			iron(x,627,68,68,(i==0 and game.light==1) or (i==4 and game.light==2))
			if game.count(item):
				if item=="手电筒":
					draw_set_transform(Vector2(x+34,661),-.79)
					rect(-22,-5,39,11,Color("57584e"))
					for j in 7:rect(-20+4*j,-5,2,11,Color("242623"))
					rect(7,-9,14,18,Color("6a6a60"))
					rect(19,-9,4,18,BONE)
					draw_set_transform(Vector2.ZERO,0)
				else:icon(game.icon_id(item),x+3,630,62,58)
			tx(x+7,645,str(i+1),14,WHITE,true)
		rect(958,636,296,60,Color("070a0bb3"))
		tx(972,660,"Tab 背包    V 视角    Z 望远镜    B 建造",14,BONE)
		tx(972,684,"左键 击退     F5 保存     Esc 暂停与帮助",14,GREY)
func map_pos(p:Vector3)->Vector2:return Vector2(53+p.x*.1875,70+p.z*.1875)
func map_view():
	iron(34,48,805,620,true)
	draw_texture_rect(paper,Rect2(53,70,768,576),false)
	for i in 9:rect(53+i*96,70,1,576,Color("e4e1b252"))
	for i in 7:rect(53,70+i*96,768,1,Color("e4e1b252"))
	for path in game.db.roads+[game.db.rail]:
		var line:=PackedVector2Array()
		for p in path:line.append(Vector2(53+p[0]*.75,70+p[1]*.75))
		draw_polyline(line,Color("372d25"),3.4,true)
		if path!=game.db.rail:draw_polyline(line,Color("c5ae85"),1.6,true)
	var points:Array=game.settlements.points
	for i in points.size():
		var a:Dictionary=points[i]
		var uv:=map_pos(a.p)
		if a.rad>0:draw_circle(uv,18,Color("9c383ba6"))
		draw_circle(uv,6,SHADOW)
		draw_circle(uv,4,GOLD if i<9 else WHITE)
		if i==cursor or hover==i:draw_arc(uv,11,0,TAU,24,WHITE,2)
		targets.append([Rect2(uv-Vector2(10,10),Vector2(20,20)),i])
		if i>=9:
			var w:int=a.name.length()*13+6
			var x:=clampf(uv.x-w*.5,54.,820.-w)
			rect(x,uv.y+6,w,18,SHADOW)
			tx(x+3,uv.y+20,a.name,13,WHITE)
	var here:=map_pos(game.hero.position)
	draw_circle(here,9,Color("142329"))
	draw_set_transform(here,-game.yaw)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-11),Vector2(6,6),Vector2(0,3),Vector2(-6,6)]),Color("8ee8ea"))
	draw_set_transform(Vector2.ZERO,0)
	rect(62,606,331,31,SHADOW)
	tx(73,627,"青色  你     金色  营地     白色  城镇     红色  辐射",13,BONE)
	rect(752,82,55,26,SHADOW)
	tx(767,100,"N ↑",15,WHITE,true)
	iron(858,48,387,620,true)
	tx(882,95,"北岸地形图",27,WHITE)
	tx(1109,94,"4.1 × 3.1 km",15,GOLD,true)
	var a:Dictionary=points[cursor]
	strip(879,117,344,a.name,"%5d m"%int(a.p.distance_to(game.hero.position)))
	if cursor>=9:icon("poi_"+a.id,915,154,260,154)
	else:icon("build_storage",970,158,160,142)
	tx(884,333,"可能找到",14,GOLD)
	var loot:Array=a.loot
	for i in mini(5,loot.size()):tx(884,365+i*29,loot[i],16,BONE)
	if a.rad>0:tx(884,535,"危险  /  辐射污染",15,RUST)
	btn(881,557,339,"设置目的地","ENTER",cursor,true)
	tx(884,636,"点地图标记  ·  滚轮选择  ·  M 返回",15,GREY)
func inventory():
	iron(658,28,588,616,true)
	tx(682,73,"随身物资",27,WHITE)
	tx(1057,71,"TAB   /   返回",15,GOLD)
	var o:Array=game.db.outfits[game.outfit]
	strip(680,90,544,"当前穿着","V  第三视角")
	icon("wear_"+game.outfit,678,124,135,142)
	tx(830,156,o[0],20,WHITE)
	tx(830,187,"火焰减伤 %d%%       辐射减免 %d%%"%[o[4]*100,o[5]*100],15,MOSS)
	tx(830,219,"配饰    "+("无" if game.extra.is_empty() else "   ".join(game.extra)),15,BONE)
	tx(830,247,"滚轮或 ↑ ↓ 选择物资，单击或回车使用",14,GREY)
	var items:Array=game.pack.keys()
	cursor=clampi(cursor,0,maxi(0,items.size()-1))
	strip(680,271,544,"背包","%d / %d"%[cursor+1,items.size()])
	var start:=clampi(cursor-3,0,maxi(0,items.size()-7))
	for i in range(start,mini(items.size(),start+7)):
		var y:=307+(i-start)*45
		var id:String=items[i]
		rect(680,y,544,43,Color("50493d") if i==cursor or i==hover else SHADOW)
		targets.append([Rect2(680,y,544,43),i])
		icon(game.icon_id(id),696,y,60,42)
		tx(774,y+28,id,16,WHITE)
		if id in game.extra:tx(1020,y+27,"已佩戴",14,MOSS)
		tx(1153,y+28,"× "+str(game.count(id)),16,GOLD,true)
func workshop():
	var c=game.fleet.selected
	var data:Dictionary=game.db.cars[c.kind]
	iron(137,52,1006,586,true)
	tx(174,106,data.name,26,WHITE)
	tx(176,139,data.engine+"    /    "+("可行驶" if game.fleet.can_run(c) else "无法启动"),17,GOLD)
	icon("parts_"+c.kind,153,169,474,335)
	tx(176,567,"点击部件拆下或装回    /    X 返回",16,BONE)
	tx(176,599,"↑ ↓ 选择    Enter 确认    ·    车架固定",14,GREY)
	for i in data.parts.size():
		var y:int=79+i*35
		rect(651,y,461,33,Color("50493d") if i==cursor or i==hover else SHADOW)
		targets.append([Rect2(651,y,461,33),i])
		tx(674,y+23,data.parts[i],15,WHITE)
		tx(1012,y+23,"缺件" if i in c.missing else "在车上",15,RUST if i in c.missing else MOSS)
