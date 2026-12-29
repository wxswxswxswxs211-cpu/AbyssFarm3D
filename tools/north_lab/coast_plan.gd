extends RefCounted
# Survey coordinates are absolute metres. Positive z is south. Region limits
# describe the whole sheet including sea, never the dry-land area alone.
const RAIL=preload("res://rail_plan.gd")
const FORM=preload("res://highland_form.gd")
const PORT=preload("res://port_layout.gd")
const REGION=Rect2(-8000,-7000,16000,13750)
const SEA=-18.
const ROCK=preload("res://hollow_plan.gd")
const FLOW=preload("res://current_basin.gd")

static func waterline(x:float,z:float)->float:
	if x>=3100.:return SEA
	if x< -2450. and z< -2600.:return FLOW.water(x,z)
	return FLOW.NONE

const CELL=250
const N=25
const STEP=10.
const WIDTH=N+1
const HALF_ROAD=4.5
const DATUM=Vector2(-86.,-27.)
const SITES=[
	["站前街","station",6.5,12.15],
	["北岸东站","fuel",385.,-15.85],
	["白桦公路","fuel",-1260.,-15.85],
	["西岭服务区","fuel",-4300.,122.],
	["矿区路口","fuel",-6580.,-1908.],
	["北坡驿站","fuel",-4820.,-3868.],
	["垭口补给站","fuel",-1950.,-4878.],
	["高地林场","fuel",1140.,-3198.],
	["雪松镇口","fuel",3640.,-2288.],
	["北港货运路","fuel",5810.,-3288.],
	["机场东路","fuel",3560.,792.],
	["南港海关","fuel",5270.,1472.],
	["松溪弯","fuel",2710.,3732.],
	["南线公路","fuel",-580.,3652.],
	["牧场道口","fuel",-3840.,3992.],
	["西湾林道","fuel",-6760.,2632.],
	["南岸船厂","harbor",5770.,1500.],
	["寒湾港","harbor",6430.,-3260.],
	["双针峰","peak",-3340.,-5770.],
	["北风垭口","pass",-2350.,-4850.],
	["滨海市","quay",4650.,1500.],
	["西岭市","city",-5070.,150.],
	["北岸机场","airport",2780.,820.],
	["椴木镇","town",-1340.,3680.],
	["雪松镇","town",4180.,-2260.],
	["松溪镇","town",3350.,3760.],
	["采石村","village",-6340.,-1880.],
	["石桥村","village",-4670.,4020.],
	["榆林村","village",-6330.,2660.],
	["高岭村","village",460.,-3170.],
	["渔火村","village",5230.,4770.],
	["雪山观测台","peak",820.,-5800.],
	["双针瀑布","falls",-2850.,-3874.],
	["松涧湖","lake",-2878.,-2900.],
	["红锈矿硐","mine",ROCK.ADIT.x,ROCK.ADIT.z],
	["回声洞","cave",ROCK.CLEFT.x,ROCK.CLEFT.z],
	["石桥农庄","farm",-4120.,4020.],
	["石桥站","rail",-4180.,3830.],
	["滨海港站","rail",4350.,1664.],
	["白潮核电站","reactor",5720.,-3990.]
]
# From west to east. Each sample is x, z, road elevation. Longitudinal
# grades are independent from the uncut rock face. Short level stretches
# at the forecourts allow cars to enter the shop and turn round.
const LINES=[
	[[-7520,150,38],[-5070,150,24],[-4140,150,24],[-3470,460,19],[-2690,370,17],[-1950,12.15,6],[-1440,12.15,0],[-400,12.15,0],[-41.55,12.15,0]],
	[[41.55,12.15,0],[545,12.15,0],[1340,230,3],[1960,660,4],[2270,820,4],[3750,820,4],[4180,1220,-5],[4410,1500,-15.8],[4650,1500,-15.8],[5770,1500,-15.8]],
	[[-181.5,-219.85,0],[-600,-219.85,0],[-1250,-685,8],[-2590,-840,40],[-3560,-1480,58],[-4990,-1560,63],[-5580,-1880,66],[-6870,-1880,66],[-7180,-1380,56],[-7520,150,38],[-7170,1530,30],[-7130,2660,18],[-6230,2660,18],[-5670,3140,22],[-5040,4020,16],[-3630,4020,16],[-2470,3490,12],[-1760,3680,5],[-390,3680,5],[1450,4040,11],[2260,3760,-2],[3630,3760,-2],[4110,4290,-8],[5230,4770,-13]],
	[[6.5,-219.85,0],[6.5,-620,0],[-410,-1300,14],[-360,-2270,52],[460,-3170,88],[1430,-3170,88],[2320,-2800,55],[3180,-2260,26],[4180,-2260,26],[4530,-2260,26],[4960,-2550,11],[5310,-3260,-15.8],[5680,-3260,-15.8],[6430,-3260,-15.8]],
	[[-6870,-1880,66],[-7010,-3020,122],[-6490,-3580,167],[-5260,-3840,222],[-4590,-3840,222],[-4410,-4150,235],[-5400,-4510,299],[-5540,-4810,318],[-4540,-5040,382],[-3510,-4810,445],[-3300,-4560,462],[-3010,-4510,475],[-2350,-4850,513],[-1740,-4850,513],[-1240,-5150,479],[-830,-4830,448],[-1840,-4210,373],[-1650,-3940,355],[-780,-4000,304],[50,-4570,241],[480,-4460,212],[-180,-3750,151],[460,-3170,88]],
	[[-5070,150,24],[-5230,-650,38],[-4990,-1560,63],[-4650,-2220,106],[-5100,-2930,158],[-5260,-3840,222]],
	[[4180,-2260,26],[3970,-1230,36],[4500,-620,28],[5060,430,14],[4870,880,-1],[4650,1320,-15.8],[4650,1500,-15.8],[4650,1680,-15.8],[4810,2490,-9],[4270,3180,-5],[3630,3760,-2]],
	[[-5070,150,24],[-4670,1430,30],[-5040,2490,23],[-5040,4020,16],[-6180,4820,11],[-7040,5790,2]],
	[[32.,12.15,0],[135.,166.,0],[135.,460.,0],[580.,970.,4],[590.,1840.,21],[-270,2890,8],[-390,3680,5],[-130,4750,2],[830,5710,-7]],
	[[2270,820,4],[1990.,1690.,13],[2290.,2480.,11],[2260.,3760.,-2.]],
	[[5310,-3260,-15.8],[5230,-3700,-4.9],[5150,-4140,6],[4210,-4520,27],[3260,-5240,73],[3080,-6320,97]],
	[[-2590,-840,40],[-2690,370,17],[-2310,1800,27],[-2470,3490,12]],
	[[4410.,1500.,-15.8],[4410.,1664.,-15.8],[4385.,1664.,-15.8]],
	[[5680.,-3260.,-15.8],[5680.,-3440.,-13.4],[5720.,-3650.,-6.1],[5720.,-3750.,-5.],[5720.,-3940.,-5.]],
	[[5230.,-3700.,-4.9],[5350.,-3790.,-5.],[5450.,-3940.,-5.],[5720.,-3940.,-5.],[5854.,-3940.,-5.]]
]
# A grid lookup ensures that a village on another coast adds no cost to
# the current patch. Segment data are shared by traffic, physics and map.
static var routes:Array=[]
static var tiles={}
static var plots={}
static var cuts={}
static var relief:FastNoiseLite
static var peaks:FastNoiseLite

static func setup():
	if relief:return
	relief=FastNoiseLite.new()
	relief.seed=14817;relief.frequency=.00185;relief.fractal_octaves=4
	peaks=FastNoiseLite.new()
	peaks.seed=6103;peaks.frequency=.00082;peaks.fractal_octaves=3
	peaks.fractal_gain=.343
	peaks.fractal_type=FastNoiseLite.FRACTAL_RIDGED
	for line in LINES:
		var points=PackedVector2Array()
		var walked=0.
		for i in line.size():
			var p=Vector2(line[i][0],line[i][1])
			points.append(p)
			if i==0:continue
			var a=points[i-1]
			var d=p-a
			var length=d.length()
			var segment=[a,d/length,length,float(line[i-1][2]),float(line[i][2]-line[i-1][2])/length,walked]
			index(tiles,a.min(p)-Vector2.ONE*103.,a.max(p)+Vector2.ONE*103.,segment)
			if minf(a.y,p.y)< -1660.+FORM.SPAN:
				index(cuts,a.min(p)-Vector2.ONE*FORM.SPAN,a.max(p)+Vector2.ONE*FORM.SPAN,segment)
			walked+=length
		routes.append(points)
	RAIL.survey(tiles)
	for i in SITES.size():
		var r=SITES[i]
		var center=Vector2(r[2],r[3])
		var half=Vector2.ZERO
		match r[1]:
			"fuel":half=Vector2(35,35)
			"harbor":half=Vector2(130,116)
			"airport":half=Vector2(512,165)
			"farm":half=Vector2(164,135)
			"reactor":half=Vector2(193,196)
			"rail":half=Vector2(95,66)
			"city","quay":half=Vector2(368,297)
			"town":half=Vector2(222,168)
			"village":half=Vector2(128,95)
			_:continue
		var h=road_sample(center).y
		if r[1]=="fuel":h=road_sample(center+Vector2(0,28)).y
		if r[1]=="harbor":
			h=SEA+2.2
			center.x-=100.
		if r[1]=="airport":center.y-=180.
		if r[1]=="rail":h=RAIL.locate(center).y
		if r[1]=="reactor":h=-5.
		var span=half+Vector2.ONE*160.
		index(plots,center-span,center+span,[center,half,h,r[1],i])

static func index(table:Dictionary,lo:Vector2,hi:Vector2,entry:Array):
	for iz in range(floori(lo.y/CELL),floori(hi.y/CELL)+1):
		for ix in range(floori(lo.x/CELL),floori(hi.x/CELL)+1):
			var k=Vector2i(ix,iz)
			if not table.has(k):table[k]=[]
			table[k].append(entry)

static func roads()->Array:
	setup()
	return routes

static func cell_at(x:float,z:float)->Vector2i:
	return Vector2i(floori(x/CELL),floori(z/CELL))

static func road_sample(p:Vector2)->Vector2:
	var d=102.0*102.0
	var h=0.
	for seg in tiles.get(cell_at(p.x,p.y),[]):
		var m=clampf((p-seg[0]).dot(seg[1]),0.,seg[2])
		var gap=p.distance_squared_to(seg[0]+seg[1]*m)
		if gap<d:
			h=seg[3]+m*seg[4];d=gap
	return Vector2(sqrt(d),h)

static func road_gap(x:float,z:float)->float:
	setup()
	return road_sample(Vector2(x,z)).x

static func clear_land(x:float,z:float)->bool:
	if x>211. and x<263. and z> -6. and z<20.:return true
	if x< -3500. and z< -1870. and ROCK.reserve(x,z):return true
	if x< -2450. and z< -2600. and (FLOW.margin(x,z)<7.5 or FLOW.RIDGE.reserve(x,z)):return true
	if absf(x+86.)<223. and absf(z+27.)<329.:return true
	if PORT.clear(x,z) or road_gap(x,z)<8.8 or RAIL.reserve(Vector2(x,z)):return true
	var p=Vector2(x,z)
	for site in plots.get(cell_at(x,z),[]):
		var d=(p-site[0]).abs()-site[1]
		if maxf(d.x,d.y)<2.:return true
	return false

static func shore(z:float)->float:
	var coast=6310.+405.*sin(z*.0018-.75)+218.*sin(z*.0043)+53.*cos(z*.014)+25.*sin(z*.025)
	coast-=1000.*smoothstep(4900.,6800.,z)
	for port in [SITES[16],SITES[17]]:
		coast=lerpf(coast,float(port[2])+30.,1.-smoothstep(125.,845.,absf(z-port[3])))
	return coast

static func hill(x:float,z:float,cx:float,cz:float,w:float,d:float)->float:
	return exp(-pow((x-cx)/w,2.)-pow((z-cz)/d,2.))

static func height(x:float,z:float)->float:
	setup()
	var center=maxf(absf(x+86.)-226.,absf(z+27.)-336.)
	if center<=0.:return 0.
	var p=Vector2(x,z)
	var coast=shore(z)-x
	var n=relief.get_noise_2d(x,z)
	if coast<0.:return SEA-maxf(.36,minf(38.,absf(coast)*.144)+n*2.)
	var mountains=586.*hill(x,z,-3110.,-5890.,2790.,2010.)+390.*hill(x,z,820.,-5800.,1570.,1770.)+123.*hill(x,z,-6140.,-4930.,1230.,2670.)
	var flutes=peaks.get_noise_2d(x,z)
	var ridge=1.+flutes*(.137-.034*smoothstep(0.,600.,x))+n*.035
	var valley=19.+n*25.+7.*sin(z*.0024+x*.0016)+19.*hill(x,z,-4440.,2450.,1110.,1840.)
	var h=valley+mountains*ridge+FORM.basins(p,n)
	h+=176.*hill(x,z,-3110.,-5890.,486.,545.)+173.*hill(x,z,820.,-5800.,429.,489.)
	if z< -3460.:
		# Secondary crests break the skyline without touching the plateau.
		var band=(1.-smoothstep(-5160.,-3460.,z))*(1.-.64*smoothstep(-120.,625.,x))
		var tilted=x+.21*z
		var incision=absf(sin(tilted*.0103+sin(z*.0051)*1.14+1.11*flutes))
		h+=mountains*band*(.022-.039*incision)
		h+=92.*FORM.spur(p,Vector2(-1565.,-5315.),Vector2(.89,-.456),164.,540.)
		h+=76.*FORM.spur(p,Vector2(-2378.,-5310.),Vector2(.49,-.872),169.,629.)
		h+=73.*FORM.spur(p,Vector2(1231.,-5563.),Vector2(.954,-.3),227.,453.)
	h=lerpf(SEA+.038*coast,h,smoothstep(0.,510.,coast))
	h*=smoothstep(0.,365.,center)
	# A small summit shelf at the crest, with a continuous transition to the ridge.
	if z< -5100.:h=FORM.divide(p,h,n)
	var north=1.-smoothstep(-3260.,-1660.,z)
	for site in plots.get(cell_at(x,z),[]):
		var outside=((p-site[0]).abs()-site[1]).max(Vector2.ZERO).length()
		var w=1.-smoothstep(0.,155.,outside)
		if site[3]=="fuel":w=1.-smoothstep(0.,lerpf(52.,155.,north),outside)
		if w>.0:h=lerpf(h,FORM.flank(p,site),w)
	var road=road_sample(p)
	var narrow=lerpf(h,road.y,1.-smoothstep(15.,102.,road.x))
	if north>0.:
		var cut=FORM.cut(p,h,road,cuts.get(cell_at(x,z),[]))
		# Keep the seven inhabited slopes graded up to the last turn-in.
		for site in plots.get(cell_at(x,z),[]):
			if not FORM.VERGES.has(site[4]):continue
			var edge=((p-site[0]).abs()-site[1]).max(Vector2.ZERO).length()
			cut=lerpf(narrow,cut,smoothstep(0.,140.,edge))
		h=lerpf(narrow,cut,north)
	else:h=narrow
	if FLOW.AREA.has_point(p):h=FLOW.bed(x,z,h,n)
	if x< -3500. and z< -1870.:h=ROCK.ground(x,z,h)
	h=PORT.freight_level(p,h)
	if road.x<=15.:h=road.y
	h=RAIL.survey_y(p,h,road)
	if x>=-4170. and x<=-4130. and z>=3940. and z<=3980.:
		h=preload("res://stone_cellar.gd").grade(x,z,h)
	if coast<1.:return maxf(SEA+.01,h)
	return maxf(SEA+.02,h)

# Predict the coarse collider before streaming a cell. Fine falls use
# their locally subdivided grid instead. Both share the NW-SE diagonal.
static func unbuilt(x:float,z:float)->float:
	var a=floorf(x/STEP)*STEP
	var b=floorf(z/STEP)*STEP
	var u=(x-a)/STEP
	var v=(z-b)/STEP
	var north=height(a,b)
	if u==0. and v==0.:return north
	var other=height(a+STEP,b) if u>v else height(a,b+STEP)
	return north*(1.-maxf(u,v))+height(a+STEP,b+STEP)*minf(u,v)+other*absf(u-v)

# Exact interpolation over the same NW-SE triangles that are rendered
# and collided. Also used by the detachable local vegetation survey.
static func plane(h:PackedFloat32Array,key:Vector2i,x:float,z:float)->float:
	var u=(x-CELL*key.x)/STEP
	var v=(z-CELL*key.y)/STEP
	var i=clampi(floori(u),0,N-1)
	var j=clampi(floori(v),0,N-1)
	var a=j*WIDTH+i
	u-=i;v-=j
	return h[a]*(1.-maxf(u,v))+h[a+WIDTH+1]*minf(u,v)+h[a+1]*maxf(0.,u-v)+h[a+WIDTH]*maxf(0.,v-u)
