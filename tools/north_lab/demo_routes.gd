extends RefCounted
# Private launch options used only after entering through demo_menu.tscn.
# The normal project, automation and existing route flags stay independent.
const KEY=&"north_demo_route"
const LOADER=&"north_loading_layer"
const PACKED=&"north_game_definition"
const MENU="res://demo_menu.tscn"
const GAME="res://review.tscn"
const AUTO="user://tishina_auto.json"
const PROFILE="TISHINA_North_P4F27"
const TITLE="TISHINA · 北岸 P4F27"
const SURVIVAL=9
const PLATES=["sign1135","bar1194","ward","fuel1155","hall","car1081","run","range","medevac","start"]
const FLAGS=[
	["--quay"],["--port"],["--ward"],["--motor"],["--seasons"],
	["--quay"],["--quay","--crossing"],["--range","--outbreak","--arsenal"],["--coast"],[]
]
const PLACES=["港湾服装店","滨海生活街","市医院急诊","加油站与修车","老街住宅楼","旅行车货运","试跑与饮水","武器练习","山海四季","单人生存"]
const HEADINGS=["55 号收货口","街角咖啡馆","急诊大厅","南港海关 11 号站","14 号楼梯间","从东街到一号仓","东街试跑","感染者演练","机场、瀑布与林海","站前街的第一天"]
const NOTES=[
	["穿过试衣间旁的过道，去库房找衣物。","后门外有木箱。按 G 搬放，按 F 开门。"],
	["咖啡馆还留着刀和罐头，穿堂通往后院。","两户住宅各有房门。按 F6 可启用巡逻。"],
	["穿过分诊台，到护士站和药房找补给。","按 F4 去 11 号站，可取医疗箱送回医院。"],
	["先搜便利店，再去油泵旁检修旅行车。","按 F 检查零件，按 Tab 查看维修任务。"],
	["从一楼门框旁走上楼，推开二层房门。","按 H 切换视角，按 F4 可前往楼上炉边。"],
	["旅行车已经修好。向西开到一号仓。","按 F 下车，靠近打开的尾门按 Tab 存取。"],
	["按住左键喝水，按 2 换罐头再长按进食。","按 Y 换手，按住 Shift 冲刺，F6 引敌。"],
	["按 6 换新枪组，1 至 3 换枪，R 装填。","右键瞄准，左键开火，F6 换训练对手。"],
	["F4 巡游  F6 机场  Shift+F6 石桥站  F7 动物","F1 换季，F2 改天气，F3 调整时段。"],
	["随机幸存者从站前街出发，附近有一家商店。","生存进度单独保存。按 F5 保存，F9 读取。"]
]

# Keep the previous completed save so a failed or interrupted disk write
# cannot strand a survivor. This is scoped to the Windows demo profile.
static func has_progress()->bool:
	return FileAccess.file_exists(AUTO) or FileAccess.file_exists(AUTO+".previous") or FileAccess.file_exists("user://street_01.json")

static func write_progress(path:String,json:String,recovered:bool)->bool:
	var pending=path+".pending"
	var previous=path+(".damaged" if recovered else ".previous")
	var out=FileAccess.open(pending,FileAccess.WRITE)
	if out==null:return false
	out.store_string(json)
	out.flush()
	var ok=out.get_error()==OK
	out.close()
	if not ok or FileAccess.get_file_as_string(pending)!=json:return false
	var had_file=FileAccess.file_exists(path)
	var disk=DirAccess.open("user://")
	if disk==null:return false
	if had_file and disk.rename(path,previous)!=OK:return false
	if disk.rename(pending,path)==OK:return true
	if had_file:disk.rename(previous,path)
	return false

static func index()->int:
	var n=int(Engine.get_meta(KEY,-1))
	return n if n>=0 and n<FLAGS.size() else -1

static func options()->PackedStringArray:
	var n=index()
	return PackedStringArray(FLAGS[n]) if n>=0 else OS.get_cmdline_user_args()

static func position_player(g,at:Vector3,yaw:float,pitch:float,tip:String):
	g.play.clear();g.guns.stop();g.street.reset_view()
	g.pawn.position=at;g.pawn.velocity=Vector3.ZERO
	g.region.ensure(g)
	var floor_hit=g.cast(at+Vector3.UP*.47,at-Vector3.UP*.6)
	if floor_hit and floor_hit.normal.y>.9:
		g.pawn.position.y=floor_hit.position.y+.002
	g.kit.previous=g.pawn.position
	g.yaw=yaw;g.pitch=pitch;g.pawn.rotation.y=yaw;g.first=true
	g.play.posture(0,true);g.jumped=false;g.portrait=false
	g.kit.clock=0.;g.kit.next_weather=420.
	g.zone.shift.interior=1. if g.life.enclosed() else 0.
	g.zone.paint_sky();g.region.weather(g)
	g.refresh();g.orbit.reset();g.camera_tick(.45)
	g.notify(tip,9.);g.ui.status()

# These short approaches never execute in survival. Previous scenic stops
# still work with F4. Keep the single freight crate and its real contents.
static func arrive(g):
	var port=g.region.port
	match g.demo_route:
		0:
			g.motor.release(g)
			var store=port.arcade
			var crate=port.freight
			crate.at=store.ENTRY+Vector3(.95,.034,18.45)
			crate.sync(g)
			g.zone.shift.set_time(912.)
			position_player(g,store.ENTRY+Vector3(.21,.049,-4.43),PI-.043,-.055,"55 号    F 开门    试衣间旁通往库房    后院按 G 搬木箱")
		1:
			g.region.stop=8
			position_player(g,port.MAP.ORIGIN+Vector3(79.08,.064,-15.14),.078,-.012,"海风咖啡馆    右边穿堂通往两户住宅和后院    F6 巡逻")
		3:
			var site=g.region.landmarks[11].position
			position_player(g,site+Vector3(-.17,.078,-4.02),-.034,-.064,"11 号站    前方是便利店    回到油泵旁检修旅行车    Tab 查看任务")
		4:
			g.zone.shift.set_day(10);g.zone.shift.set_time(845.)
			g.zone.shift.set_weather(g,1,true)
			var home=preload("res://housing_block.gd").ENTRY
			position_player(g,home+Vector3(3.41,.072,-3.01),1.478,-.075,"14 号楼    前方通往楼梯    F 开门    F4 前往二楼")
