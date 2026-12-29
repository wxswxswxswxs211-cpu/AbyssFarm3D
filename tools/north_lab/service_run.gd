extends RefCounted

# A short winter extraction for the opt-in sandbox. No stock or objective
# writes to the normal street profile, even when the scene is reloaded.
const PLAN=preload("res://service_plan.gd")
const BLOCK=preload("res://housing_chart.gd")
const OBJECTIVES=["进入 04 检修院","拉开检修棚的急救柜","取一件医疗用品","带走木材和打火机","从西口出院","进入 14 号楼","点燃二楼的炉火"]
const HINTS=[
	"F 开东门。沿高管堆前行，\n过第一根红色吊车支架再向左。",
	"朝发光的工作台走。面向桌面时，\n带白十字的柜子在左手边。",
	"按 F 取绷带或急救包。金属柜的\n响动可能引来巡逻员。",
	"打火机在台上，木材在蓝桶旁。\n口袋里已有两根引火短枝。",
	"沿院墙往西，走写有 ДОМ 14 的\n敞口。北门可以绕回公路。",
	"经过秋千去井边。穿过斑马线，\n向 14 号楼的正门走。",
	"进门靠左上楼，向右进屋。\n靠近小炉按 Tab，放短枝和木材。"
]
var flags=[false,false,false,false,false,false,false]
var failed=false
var complete=false
var seconds=0.
var previous=Vector2.ZERO

func setup(g):
	g.encounter.preview_service()
	g.slots.axe="p7"
	g.slots.flip="world"
	g.slots.log0="used"
	g.slots.log1="used"
	g.slots.knife="p8"
	g.quick=["knife","axe","","",""]
	g.wild.twigs=2
	g.kit.next_weather=320.
	g.zone.shift.set_weather(g,2,true)
	g.zone.shift.set_time(860.)
	g.zone.paint_sky()
	g.refresh()
	previous=Vector2(g.pawn.position.x,g.pawn.position.z)
	g.ui.show_tasks(true)
	g.notify("F 开东门    到检修棚拿药和燃料    Tab 任务    M 纸图    F7 重试",9.)
	g.ui.status()

func fail():
	if not complete:failed=true

func hint():
	if failed:return "行动中断，按 F7 从东门重试。"
	if complete:return "已在二层点火。F7 重试，\nF4 进入自由巡览。"
	return HINTS[flags.find(false)]

func advance(g,dt):
	if failed or complete:return
	if g.hp<=0:fail();return
	seconds+=dt
	var point=Vector2(g.pawn.position.x,g.pawn.position.z)
	var old=flags.find(false)
	flags[0]=flags[0] or PLAN.BOUNDS.grow(-.34).has_point(point)
	flags[1]=flags[1] or g.street.aid.opened and g.street.aid.fraction>=1.
	flags[2]=flags[2] or g.owns("kit_service") or g.owns("gauze_service")
	flags[3]=flags[3] or g.kit.count("log")>0 and g.life.has_lighter()
	if previous.x>=PLAN.WEST.x and point.x<PLAN.WEST.x and absf(point.y-PLAN.WEST.y)<1.54:
		flags[4]=true
	previous=point
	flags[5]=flags[5] or BLOCK.level_at(g.pawn.position)>0
	flags[6]=flags[6] or g.life.stoves[9].on
	var next=flags.find(false)
	if next==-1:
		complete=true
		g.notify("二楼已生火    用时 %d 分 %02d 秒    F7 重试    F4 巡览"%[floori(seconds/60.),floori(seconds)%60],10.)
	elif next!=old:
		g.notify("下一步    "+OBJECTIVES[next]+"    Tab 查看路线",4.2)
