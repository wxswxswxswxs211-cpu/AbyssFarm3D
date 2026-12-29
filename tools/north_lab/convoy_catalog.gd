extends RefCounted
# Permanent site IDs use their own range so old ground drops and boot
# addresses never migrate when the map artist adds another stop.
const LAND=preload("res://convoy_shapes.gd").MODELS
const OPEN=preload("res://marina_shapes.gd").MODELS
const STOPS={
	100:["linen",Vector3(-105.55,.025,-226.24),.08],
	101:["mir",Vector3(5069.,-15.782,1486.35),1.58],
	102:["riva",Vector3(5111.,-15.782,1486.35),-1.51],
	103:["ridge",Vector3(2776.8,4.056,775.),.015],
	104:["ward",Vector3(2776.8,4.056,763.),3.135],
	105:["dispatch",Vector3(5144.,-15.782,1486.35),1.57],
	106:["tram",Vector3(5480.,-15.782,1514.85),1.56],
	107:["rail",Vector3(5387.,-15.782,1516.),1.51],
	108:["tarp",Vector3(5418.,-15.782,1512.),-1.54],
	109:["frame",Vector3(5457.,-15.782,1516.),1.57],
	110:["mast",Vector3(2783.2,4.056,775.),.015],
	111:["forge",Vector3(5515.,-15.782,1515.),-1.49],
	112:["scout",Vector3(-112.0,.025,-226.2),-.59],
	113:["roadster",Vector3(5096.,-15.782,1486.35),1.26],
	114:["tender",Vector3(5823.65,-18.,1522.23),-PI*.5],
	115:["tender",Vector3(6483.65,-18.,-3267.2),-PI*.5],
	120:["riva",Vector3(5634.5,-15.71,1472.),PI],
	121:["linen",Vector3(5640.5,-15.71,1472.),PI],
	122:["ridge",Vector3(5651.5,-15.71,1472.),PI],
	123:["ward",Vector3(5657.5,-15.71,1472.),PI],
	124:["scout",Vector3(5634.5,-15.71,1528.),.0],
	125:["roadster",Vector3(5640.5,-15.71,1528.),.0],
	126:["roadster",Vector3(5651.5,-15.71,1528.),.0],
	127:["scout",Vector3(5657.5,-15.71,1528.),.0],
}
# Name, stock motor index, cargo, dynamics (running_gear.configure).
const SERIES={
	"linen":["枣林 · 两厢车",0,12,[914.,.615,1.,.614,1.13,1.,.94,.016]],
	"mir":["曙光 · 旧式轿车",0,12,[1170.,.54,0.,.591,.92,.91,.8,.032]],
	"riva":["沿海 · 长轴轿车",1,18,[1502.,.55,0.,.535,.94,1.03,1.04,.0]],
	"ridge":["岩脊 · 短轴越野",0,12,[1350.,.52,.53,.64,1.07,.96,.89,.14]],
	"ward":["巡卫 · 全地形车",2,18,[2520.,.528,.48,.56,.84,1.04,1.04,.133]],
	"dispatch":["信使 · 厢货",1,18,[2170.,.635,.9,.593,.83,.95,.84,.043]],
	"tram":["北岸 · 市郊客车",2,18,[8140.,.452,.0,.691,.57,.81,.82,-.018]],
	"rail":["江堤 · 栏板货车",2,18,[5670.,.419,.29,.617,.68,.88,.91,.105]],
	"tarp":["林场 · 篷布货车",2,18,[6230.,.388,.29,.616,.64,.87,.85,.098]],
	"frame":["北工 · 底盘车",1,6,[4110.,.554,.28,.62,.715,.89,1.02,.094]],
	"mast":["远讯 · 通信车",2,18,[6840.,.382,.34,.601,.625,.84,.79,.108]],
	"forge":["铁矿 · 自卸车",2,18,[7110.,.483,.0,.64,.59,.84,.85,.126]],
	"scout":["山隼 · 越野摩托",0,6,[183.,.46,.0,.724,1.47,1.11,1.28,.15]],
	"roadster":["星桥 · 公路摩托",0,6,[227.,.486,.0,.66,1.32,1.18,1.49,-.07]],
	"tender":["渡鸥 · 充气艇",0,6,[396.,.41,.0,.49,.61,.46,.752,.0]]
}

static func data(id):
	return LAND[id] if LAND.has(id) else OPEN[id]

static func model(n):
	return STOPS[n][0]

static func layout(n):
	return data(model(n))

static func wheels(n):
	if not STOPS.has(n):return 4
	var d=layout(n)
	return d.axles.size()*(1 if d.category=="bike" else 2)

static func seat(d,index,reference):
	if d.has("seat"):return d.seat-Vector3.UP*.43
	return reference[index]+Vector3(0.,d.lift,d.dz)
