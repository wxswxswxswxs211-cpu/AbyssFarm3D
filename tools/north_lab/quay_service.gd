extends "res://coast_props.gd"
# An open motor shop in the old 46 x 27 metre store. The eastern lane
# stays driveable in both directions. The western doors are still locked.
const Map=preload("res://port_layout.gd")
const RECORD=preload("res://service_records.gd")
const FLOOR=Rect2(Map.CENTER+Vector2(394.,-58.5),Map.DEPOT_SIZE)
const STOCK=["gauze_quay","pet_quay","lighter_quay"]
const MODELS=["gauze0","pet","flip"]
const BENCH=Vector3(425.,.905,-45.)
const POINTS=[BENCH+Vector3.LEFT*.97,BENCH,BENCH+Vector3.RIGHT*.97]
const TOUR=[
	[20,Vector2(575.,4.7),1.42,.045,"港湾东街    西行约 30 米，左侧 55 号服装店"],
	[20,Vector2(487.,-7.2),.84,-.09,"旧车停放区    往西找一号仓的双门"],
	[20,Vector2(433.5,-20.),.28,.024,"一号仓    黄盒控门    F6 巡逻"],
	[20,Vector2(578.,77.),PI,.17,"南坡山径    沿红白路标上山，回头看港湾"],
	[20,Vector2(592.395,173.),.25,-.211,"南坡眺望点    F1 换季    F3 换时段"]
]
const TASKS=["驾驶旅行车","向西行驶 100 米","到一号仓维修棚","找到绷带","取一瓶水","喝水并留下空瓶","带上打火机"]
const ARRIVAL_ODOMETER=82.

# Review only. The normal game continues to require repair and refuelling.
static func preview(g):
	var car=g.motor
	for id in car.IDS:g.slots[id]="used"
	car.parts.fill(true);car.inspected=true;car.fuel=7.8
	car.position=Map.ORIGIN+Vector3(572.,.008,2.23)
	# This preview picks up after the short approach from pump 11. Preserve
	# the normal save invariant that displacement cannot exceed odometer.
	car.distance=ARRIVAL_ODOMETER
	car.heading=PI*.5
	g.hydration=43;g.slots.flip="used"
	g.zone.shift.set_day(16);g.zone.shift.set_time(951.)
	g.zone.shift.set_weather(g,1,true);g.kit.next_weather=420.
	g.refresh();g.region.tour(g)
	car.stream(g);car.sync_body();car.sit(g,0)
	g.camera_tick(.5)
	g.notify("前方 30 米左侧服装店    140 米右侧一号仓    H 切视角",8.)

static func goals(g):
	var seen=inside(g.pawn.position) or g.owns("gauze_quay") or g.owns("pet_quay") or g.owns("lighter_quay")
	return [g.motor.driven,g.motor.distance-ARRIVAL_ODOMETER>=100.,seen,g.slots.gauze_quay!="world",g.owns("pet_quay"),g.owns("pet_quay") and not g.loads.pet_quay,g.owns("lighter_quay")]

static func guide(g):
	var route=g.region.port.freight.guide(g)
	if route:return route
	var store=g.region.port.arcade
	if store.COURT.FLOOR.has_point(Vector2(g.pawn.position.x,g.pawn.position.z)):
		return "56 号楼两户不同。01 室是住宅，02 室修电器。\n穿过走廊到后院，回大街向西是服装店。"
	if store.inside(g.pawn.position):
		if g.pawn.position.z>store.ENTRY.z+10.84:return "分拣台旁是鞋架，后门通往晾衣院。\n回到试衣间，穿过卖场就能到大街。"
		if store.in_tray(g,0) or store.in_tray(g,1):return "进门右侧收银台下有两只抽屉。\n瞄准把手按 F，拉开后按 Tab 取衣物。"
		return "门外沿街向西约 110 米到一号仓。\n回到旅行车，打开尾门按 Tab 存放衣物。"
	if g.pawn.position.distance_squared_to(store.ENTRY)<42.*42.:return "路南 55 号，红招牌下是服装店。\n继续往西，右转进一号仓。"
	if not goals(g)[2]:return "沿主路往西，经过两辆旧车。\n右转进一号仓，东侧车道能直通后场。"
	if not goals(g).slice(3).has(false):return "长桌左边，绿十字下方有木箱。\n按 G 搬起，送往东边的船厂食堂。"
	return "维修间长桌左侧有绿十字木箱。\nF 开箱，合盖后按 G 搬到车尾。"

static func setup_stock(g):
	for i in STOCK.size():
		var model=g.WORLD[MODELS[i]]
		g.kit.add(STOCK[i],model[0],model[1],model[3],"world",Map.ORIGIN+POINTS[i])
	g.loads.pet_quay=true

static func inside(pt):
	return absf(pt.y-Map.ORIGIN.y-3.85)<4.01 and FLOOR.has_point(Vector2(pt.x,pt.z))

static func build(g,parent):
	var shop=new()
	shop.name="AutoService"
	parent.add_child(shop)
	shop.setup(g.zone)
	shop.hall()
	var crate=g.region.port.freight
	var floor_spot=crate.HOME-Map.ORIGIN
	preload("res://crate_art.gd").landing(shop,floor_spot)
	# Match the hand-painted emblem at the canteen receiving counter.
	var center=floor_spot+Vector3(0,3.021,-.41)
	var paint=g.zone.surf("285950","steel")
	var white=g.zone.surf("d6d1b8","plaster")
	for side in [-.704,.704]:
		shop.strut(center+Vector3.RIGHT*side,center+Vector3(side,4.56,0),.019,paint)
	shop.box(center,Vector3(1.65,.546,.064),paint)
	var icon=center+Vector3(-.564,0,.042)
	shop.box(icon,Vector3(.308,.094,.012),white)
	shop.box(icon+Vector3.BACK*.006,Vector3(.094,.31,.012),white)
	shop.sign_text("ГРУЗ",center+Vector3(.19,0,.044),.304,"f0e7cb")
	g.region.port.shutters.attach(g,shop)
	shop.finish()

const DepotModel=preload("res://workshop_stock.gd")
const Hardware=preload("res://bay_hardware.gd")
const STACKS=[
	["BCTW","W.WC","T.WP","C..."],
	["PTWB","CT.W",".CWW","..P."],
	["WWBP",".TW.","CC.W",".P.."]
]

func racks():
	# The labels belong to each tier. Keep loads inside the old outline,
	# heavy first. A rack retains one continuous physical footprint.
	for i in 3:
		var x=[403.,410.,422.][i]
		var origin=Vector3(x,.0,-56.83)
		DepotModel.place(self,zone,"bay_rack",origin)
		block(Vector3(x,1.78,-56.83),Vector3(5.37,3.56,1.43),"metal")
		for tier in 4:
			for j in 4:
				var item=STACKS[i][tier][j]
				var at=origin+Vector3(Hardware.COLUMNS[j],Hardware.DECK[tier],.0)*.001
				var turn=.043*sin(x*1.31+j*7.3+tier*4.7)
				match item:
					"W":prop("Box_wood",at+Vector3.BACK*.091,.75,turn*2.,false)
					"P":DepotModel.place(self,zone,"bay_cases",at+Vector3.BACK*.165,turn)
					"C":DepotModel.place(self,zone,"bay_coils",at+Vector3.BACK*.017,turn)
					"T":DepotModel.place(self,zone,"bay_chests",at+Vector3.BACK*.158,turn)
					"B":
						for side in [-1.,1.]:
							DepotModel.place(self,zone,"bay_barrel",at+Vector3(.303*side,0.,.287+turn*side),turn+.312*side)

func hall():
	preload("res://garage_bays.gd").fit(self,zone,false)
	var blockwork=zone.surf("847466","brick")
	var zinc=zone.surf("767c77","zinc")
	var black=zone.surf("292e2d","steel")
	var teal=zone.surf("355955","enamel")
	var saffron=zone.surf("e1a848","steel")
	var red=zone.surf("98452e","steel")
	var ivory=zone.surf("cdc5a5","plaster")
	var bulb=zone.surf("ffd29e","",true)
	# Physical cut-outs for both bays. Do not leave the warehouse's old solid
	# collider in the middle, or a low invisible lip at either threshold.
	for x in [394.16,439.84]:
		box(Vector3(x,3.9,-45),Vector3(.32,7.8,27.),blockwork,"stone")
	box(Vector3(406.,3.9,-31.66),Vector3(23.4,7.8,.32),blockwork,"stone")
	box(Vector3(411.5,3.9,-58.34),Vector3(34.4,7.8,.32),blockwork,"stone")
	box(Vector3(417.,7.72,-45.),Vector3(46.,.16,27.),zone.surf("847f73","roof"),"metal")
	for z in [-58.34,-31.66]:
		var rear=z< -45.
		var sign_z=-1. if rear else 1.
		var first=428.7 if rear else 417.7
		box(Vector3((first+439.68)*.5,6.37,z),Vector3(439.68-first,2.86,.32),blockwork,"stone")
		for x in ([429.3,438.4] if rear else [418.3,428.,438.4]):
			var w=2.56 if x>438. else 1.2 if x!=428. else 3.8
			box(Vector3(x,2.47,z),Vector3(w,4.94,.32),blockwork,"stone")
			for s in [-1.,1.]:
				var edge=x+s*(w*.5-.068)
				box(Vector3(edge,2.5,z),Vector3(.171,5.,.48),teal)
				for k in 5:
					box(Vector3(edge,.23+k*.4,z+sign_z*.252),Vector3(.179,.19,.063),saffron)
		for x in ([433.5] if rear else [422.5,433.5]):
			box(Vector3(x,5.15,z),Vector3(7.51,.58,.82),teal)
			for k in 5:box(Vector3(x,4.896+.094*k,z+.425*sign_z),Vector3(7.25,.048,.05),zinc)
			box(Vector3(x,6.43,z+sign_z*.231),Vector3(7.52,1.35,.18),teal)
			box(Vector3(x,7.18,z+.34*sign_z),Vector3(7.8,.12,.67),zinc)
			sign_text("ПРОЕЗД" if x>430. else "РЕМОНТ",Vector3(x,6.4,z+.335*sign_z),.91,"eed9ad",PI if rear else 0.)
			box(Vector3(x,4.825,z),Vector3(2.11,.09,.118),bulb)
			lamp(Vector3(x,4.51,z),Color("ffd197"),7.,1.18)
	# Suspended bridge crane with diagonal trusses and overhead task lights.
	for x in [395.,416.6,439.]:
		box(Vector3(x,5.89,-45.),Vector3(.32,.43,26.7),red)
		for z in [-56.4,-46.8,-34.4]:
			box(Vector3(x,2.95,z),Vector3(.28,5.9,.28),teal,"metal")
			box(Vector3(x,.76,z),Vector3(.31,1.52,.31),saffron)
	for z in [-55.,-42.,-35.]:
		for y in [6.18,7.27]:box(Vector3(417.,y,z),Vector3(45.4,.139,.17),black)
		for i in 24:
			var at=Vector3(394.5+i*1.875,6.18,z)
			strut(at+Vector3.UP*(i%2)*1.09,at+Vector3(1.875,((i+1)%2)*1.09,0.),.087,zinc)
		for x in [407.,424.,434.]:
			box(Vector3(x,6.04,z),Vector3(2.14,.21,.411),teal)
			box(Vector3(x,5.9,z),Vector3(1.95,.077,.353),bulb if z== -42. else ivory)
			if z== -42.:task_light(Vector3(x,5.54,z),Color("ffdeb4"),10.,3.8)
	task_light(Vector3(416.59,2.92,-39.57),Color("ffd59f"),4.82,1.9)
	task_light(Vector3(413.,3.14,-39.3),Color("ebe8ce"),6.52,3.27)
	task_light(BENCH+Vector3(0.,1.73,.32),Color("ffd799"),4.23,2.1)
	# Long central bench with real pick-ups. Racks stay well clear of the
	# lane and there is space for a character on either side of the table.
	preload("res://workshop_stock.gd").place(self,zone,"bay_aid",BENCH-Vector3.UP*.895)
	block(BENCH-Vector3.UP*.053,Vector3(3.44,.097,.972),"wood")
	for x in [-1.54,1.54]:
		for z in [-.38,.38]:block(BENCH+Vector3(x,-.459,z),Vector3(.099,.903,.099))
	racks()
	for x in [397.,398.1,418.3]:
		prop("Barrel_1",Vector3(x,.01,-37.6),.94,x,true)
	DepotModel.place(self,zone,"bay_lift",Vector3(413.,.007,-41.))
	for x in [410.9,415.1]:
		block(Vector3(x,1.49,-41.),Vector3(.264,2.98,.33),"metal")
	for j in 3:
		prop("Box_wood",Vector3(397.5+1.46*j,.011,-52.1),1.19,.13*j,true)
	# Wall stripe and numbered bays can be read from the rear approach too.
	for x in [394.36,439.64]:
		var s=signf(417.-x)
		box(Vector3(x,.88,-45.),Vector3(.059,1.76,26.45),teal)
		box(Vector3(x,1.87,-45.),Vector3(.079,.098,26.45),saffron)
		for i in 3:
			var marker=Vector3(x,3.56,-37.-i*8.)
			var face=Vector3.RIGHT*s
			var right=Vector3.FORWARD*s
			box(marker,Vector3(.116,1.26,3.12),black)
			box(marker+face*.066,Vector3(.029,1.17,3.03),teal)
			box(marker+face*.087-right*.936,Vector3(.022,1.17,1.166),red)
			sign_text("0"+str(i+1),marker+face*.104-right*.936,.814,"f0e6ce",PI*.5*s)
			var labels=["МОЙКА","ШИНЫ","СКЛАД"] if s<0. else ["МАСЛО","МОТОР","УЗЛЫ"]
			sign_text(labels[i],marker+face*.096+right*.586,.45,"e1d9bf",PI*.5*s)
			for dy in [-.506,.506]:
				for dz in [-1.417,1.417]:box(marker+Vector3(.102*s,dy,dz),Vector3(.029,.047,.047),zinc)
	for i in 4:
		var at=Vector3(419.22,.126+i*.24,-50.16)
		var tyre=preload("res://motor_parts.gd").model(zone,2)
		add_child(tyre)
		tyre.position=at
		tyre.rotation.z=PI*.5
	block(Vector3(419.22,.483,-50.16),Vector3(.63,.966,.63),"metal")

# Task lights stay on under the deep roof even in daylight.
func task_light(at:Vector3,tint:Color,reach:float,energy:float):
	var light=OmniLight3D.new()
	light.position=at
	light.light_color=tint
	light.omni_range=reach
	light.light_energy=energy
	light.distance_fade_enabled=true
	light.distance_fade_begin=48.
	light.distance_fade_length=18.
	add_child(light)
