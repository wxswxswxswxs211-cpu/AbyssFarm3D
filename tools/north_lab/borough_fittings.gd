extends RefCounted
# Street-facing retail and public rooms. Only loose goods in loads() are
# takeable. The placement survey uses the real local sizes of each shelf.
const Staging=preload("res://borough_stock.gd")
const Plans=preload("res://borough_plan.gd")
const Shell=preload("res://borough_masonry.gd")
const Props=preload("res://coast_props.gd")
const X=Vector3.RIGHT
const Z=Vector3.BACK
const U=Vector3.UP
const TOP=.954
# Sign, fitting, countertop goods, secondary sign
const PROGRAM={
	"bakery":["ПЕКАРНЯ","cafe",["paring","pet","opener","fruit00"],"СВЕЖИЙ ХЛЕБ"],
	"pharmacy":["АПТЕКА","medical",["pills","kit","pet"],"РЕЦЕПТЫ"],
	"hotel":["ГОСТИНИЦА   ЛИПА","desk",["pet","can_c","folding"],"РЕГИСТРАЦИЯ"],
	"market":["РЫНОК","grocer",["can_b","can_a","opener","fruit20","pet"],"ПРИЛАВОК"],
	"post":["ПОЧТА","desk",["folding","can_b"],"ПОСЫЛКИ"],
	"hardware":["ИНСТРУМЕНТЫ","hardware",["lug","folding","pet"],"КРЕПЁЖ"],
	"canteen":["СТОЛОВАЯ","cafe",["cleaver","can_a","opener","fruit10"],"ОБЕДЫ"],
	"grocer":["ГАСТРОНОМ","grocer",["pet","can_a","opener","can_b","fruit00"],"КАССА"],
	"watch":["ПОЛИЦИЯ","desk",["kit","tool_baseball_bat","pet"],"ДЕЖУРНЫЙ"],
	"workshop":["АВТОСЕРВИС","garage",["lug","pet","folding","can_c"],"ПРИЁМКА"],
	"bar":["КАФЕ   СОСНЫ","cafe",["can_c","pet","paring"],"КУХНЯ"],
	"aid":["МЕДПУНКТ","medical",["kit","pills","pet"],"ПРИЁМ"],
	"quarry":["МАСТЕРСКАЯ","garage",["lug","pet"],"ИНСТРУМЕНТ"],
	"farm":["ФЕРМЕРСКАЯ ЛАВКА","grocer",["can_b","paring","pet","fruit00","fruit10"],"САД"],
	"fruit":["ФРУКТЫ","grocer",["paring","can_b","pet","fruit10","fruit20","fruit30"],"КАССА"],
	"medic":["СЕЛЬСКАЯ АМБУЛАТОРИЯ","medical",["pills","pet","kit"],"ТЕРАПЕВТ"],
	"ranger":["ЛЕСНИЧЕСТВО","hardware",["hunter","can_c","opener"],"ОБХОД"],
	"tackle":["РЫБОЛОВ","hardware",["folding","opener","can_a","pet"],"СНАСТИ"],
	"fish":["ПРИЧАЛ","cafe",["cleaver","can_c","pet"],"УХА"]
}
static func handed(lot):
	return 1. if lot.seed%3==1 else -1.

static func counter(lot):
	var s=handed(lot)
	var booth=PROGRAM[lot.type][1]
	var z=lot.dim.y*(.016 if booth=="grocer" else -.196 if booth=="cafe" else -.143)
	return Vector3((lot.dim.x*.25-.152)*s,TOP,z)

static func stock_id(n:int,lot,key:String)->String:
	return ("meds" if key=="pills" else key.left(6) if key.begins_with("fruit") else key)+"_ward_"+str(n)+"_"+lot.type

# Reserve the other shop stock first. Keeping service supplies in their
# own save group makes an older save unambiguous even with empty shelves.
static func cases(lot):
	if lot.type=="watch":return ["cleaning_case"]
	if lot.type=="ranger":return ["cleaning_case","sewing_case"]
	if lot.type in ["hotel","hardware","aid","farm","medic","tackle"]:return ["sewing_case"]
	return []

static func layout(lot,with_cases=false):
	var goods=PROGRAM[lot.type][2]
	if with_cases:goods=goods+cases(lot)
	return Staging.new().arrange(lot,handed(lot),counter(lot),goods)

const Cities=preload("res://city_blocks.gd")

static func loads(cities=false):
	var result={}
	for n in Cities.IDS if cities else Plans.DISTRICTS:
		var plan=Cities.trade(n) if cities else Plans.fetch(n)
		for lot in plan.stores:
			var origin=plan.origin_pose()*plan.pose(lot)
			var survey=layout(lot)
			for key in survey.selected:
				result[stock_id(n,lot,key)]=[key,origin*survey.selected[key][0]]
	return result

var p
var w:float
var d:float
var zone
var s:float
var lacquer
var ash
var edge
var bright
var oak
var enamel
var stone
var lamps
var lead

func room(parent,g,lot,glass):
	zone=g.zone
	p=Props.new()
	parent.add_child(p)
	p.name="Hall"
	p.setup(zone)
	w=lot.dim.x*.5;d=lot.dim.y*.5
	s=handed(lot)
	ash=zone.surf("444742","steel")
	lacquer=zone.surf(Shell.SHOP[lot.type][1],"steel")
	edge=zone.surf("8a8981","steel")
	oak=zone.surf("907457","wood")
	bright=zone.surf("b6b5a5","wood")
	enamel=zone.surf("babeb2","steel")
	stone=zone.surf("8e8981","concrete")
	lamps=zone.surf("e4dbbf","",true)
	lead=zone.surf("45443c","wood")
	if lot.get("city",false) and lot.type=="hotel":
		for side in [-1.,1.]:p.block(X*1.518*side+Z*(d+1.451)+U*1.221,Vector3(.184,2.679,.181),"metal")
	var program=PROGRAM[lot.type]
	walls(lot,glass)
	var center=counter(lot)
	reception(center,program[3],lot.type)
	match program[1]:
		"desk":offices(center,lot.type)
		"medical":dispensary(center)
		"cafe":cafe(center,lot)
		"grocer":shop(center,lot.type)
		"hardware":supplies(center,lot.type)
		"garage":repair(center,lot.type)
	preload("res://borough_trim.gd").new().fit(self,lot,glass)
	preload("res://borough_contents.gd").new().stock(self,lot)
	lighting(lot,program)
	p.sign_text(program[0],Z*(d+.249)+U*3.079,.472,"e2dac0")
	p.finish()

func walls(lot,glass):
	var cut=lot.floor-lot.base
	# Clearance matches the wall and jamb positions in Shell.business().
	p.block(U*(-cut*.5),Vector3(w*2.+.135,cut,d*2.+.135),"stone")
	p.block(U*1.86-Z*(d-.132),Vector3(w*2.,3.72,.264),"stone")
	for side in [-1.,1.]:
		p.block(X*side*(w-.132)+U*1.86,Vector3(.264,3.72,d*2.-.528),"stone")
		var mid=X*side*(w+.927)*.5+Z*(d-.132)
		p.block(mid+U*1.855,Vector3(w-.927,3.71,.264),"stone")
		p.box(X*side*(w*.5+.127)+Z*(d-.169)+U*1.566,Vector3(w-2.495,1.882,.018),glass)
		p.opening(X*side*(w*.5+.127)+Z*(d-.343)+U*1.855,-Z,w-2.5)
		p.box(X*side*(w-.303)+U*.102,Vector3(.069,.204,d*2.-.542),lead)
		p.box(X*side*(w-.303)+U*1.197,Vector3(.061,.092,d*2.-.542),lacquer)
	p.box(-Z*(d-.295)+U*.102,Vector3(w*2.-.664,.204,.054),lead)
	p.box(-Z*(d-.296)+U*1.207,Vector3(w*2.-.653,.091,.053),lacquer)
	p.block(Z*(d-.132)+U*3.02,Vector3(1.876,1.114,.264),"stone")
	p.block(U*3.615,Vector3(2.*w,.242,2.*d),"stone")
	p.block(Z*(d+.41)-U*.191,Vector3(3.919,.257,1.068),"stone")
	p.block(Z*(d+1.252)-U*.291,Vector3(4.094,.241,.625),"stone")
	# Two parked leaves and push bars sit outside the capsule corridor.
	for side in [-1.,1.]:
		var a=X*(1.027*side)+Z*(d-.742)
		p.box(a+U*1.207,Vector3(.084,2.413,.916),lacquer,"metal")
		p.box(a+U*1.556-X*side*.048,Vector3(.015,1.29,.713),ash)
		p.box(a+U*1.048-X*side*.093,Vector3(.126,.067,.713),edge)
	p.box(Z*(d-1.239)+U*.014,Vector3(1.628,.026,1.529),lead)

func reception(at,title,kind):
	var length=3.56
	p.box(at-U*.522,Vector3(length-.147,.857,1.029),lacquer,"wood")
	p.box(at-U*.041,Vector3(length,.082,1.173),bright,"wood")
	p.box(at-U*.856,Vector3(length-.082,.124,1.084),ash)
	for i in [-1,0,1]:
		var q=at+Vector3(1.095*i,-.459,.537)
		p.box(q,Vector3(1.041,.629,.058),oak if kind in ["bar","bakery","fish","ranger"] else enamel)
		p.box(q+U*.191+Z*.047,Vector3(.239,.056,.048),edge)
	p.prop("paper_stack",at+Vector3(-1.339*s,.002,-.153),.027,-.163,false)
	if kind not in Staging.FOOD+Staging.GROCER+Staging.TOOLS+["pharmacy"]:p.prop("desk_phone",at+Vector3(1.354*s,.002,-.175),.109,.174*s,false)
	p.box(Vector3(at.x,2.737,-d+.298),Vector3(3.706,.593,.066),lacquer)
	p.sign_text(title,Vector3(at.x,2.741,-d+.338),.239)

const Seating=preload("res://seat_map.gd")

func cushion(key,at,height,yaw):
	var holder=p.prop(key,at,height,yaw,true)
	Seating.cloth(holder,key,height)

func offices(at,kind):
	cushion("conference_chair",at+Vector3(.217,-TOP,-1.403),.926,PI-.167*s)
	locker(Vector3((w-1.257)*s,0.,-d+.756),2.034)
	p.prop("file_cabinet_large_open",Vector3((w-2.824)*s,0.,-d+.922),.919,0.)
	var wing=Vector3(-(w-1.484)*s,.0,-d+1.368)
	if kind=="hotel":
		cushion("couch_green",Vector3(-s*(w-1.277),.0,1.449),.868,s*PI*.5)
		cushion("armchair_red",wing+Z*.245,.872,.291*s)
		for r in range(3):
			for c in range(4):
				var where=Vector3(at.x+c*.407-.617,1.55+.251*r,-d+.362)
				p.box(where,Vector3(.382,.226,.163),oak)
				p.box(where+Z*.098,Vector3(.118,.053,.038),enamel)
	elif kind=="post":
		rack(wing+X*s*.892,3.1,4,true)
		p.prop("Box_wood",wing+Z*2.82,.738,.132)
		p.prop("Box",wing+Z*2.82+U*.741,.382,-.095,false)
		Seating.row(p,Vector3(-s*(w-1.066),0.,1.843),s*PI*.5,"waiting")
	else:
		locker(wing,1.961)
		locker(wing+X*s*1.353,1.961)
		table(Vector3(-s*(w-2.4),0.,.85))
	p.prop("wall_clock",Vector3(.16,2.684,-d+.332),.536,0.,false)

func dispensary(at):
	for i in 3:
		locker(Vector3(at.x+(i-1)*1.211,.0,-d+.769),1.95)
	var bench=Vector3(-s*(w-1.597),0.,-.983)
	p.box(bench+U*.449,Vector3(1.01,.811,2.571),enamel,"metal")
	p.box(bench+U*.922,Vector3(1.124,.159,2.684),zone.surf("819b92","cloth"))
	p.box(bench+U*1.067-Z*.947,Vector3(.774,.142,.41),bright)
	Seating.row(p,Vector3(-s*(w-1.061),0.,2.265),s*PI*.5,"waiting")
	p.prop("water_cooler",Vector3(-s*1.972,.0,-d+.913),1.315)
	p.box(Vector3(.0,2.367,-d+.365),Vector3(.256,1.188,.055),lacquer)
	p.box(Vector3(.0,2.367,-d+.366),Vector3(1.188,.256,.058),lacquer)

func table(q):
	p.box(q+U*.803,Vector3(1.393,.094,.934),oak,"wood")
	p.box(q+U*.392,Vector3(.213,.711,.218),ash)
	p.box(q+U*.069,Vector3(.737,.118,.537),edge)
	for side in [-1.,1.]:
		cushion("conference_chair",q+Z*(.891*side)+X*(side*.133),.916,(.0 if side>0. else PI)+.125*s)
	p.prop("mug",q+Vector3(-.365,.851,.079),.105,-.318,false)

func cafe(at,lot):
	var reach=lot.dim.y
	for location in Staging.tables(lot,s):table(location)
	var bar=Vector3((w-.916)*s,.0,.715)
	p.box(bar+U*.479,Vector3(.984,.963,reach*.48),oak,"wood")
	p.box(bar+U*1.002,Vector3(1.017,.092,reach*.494),edge,"metal")
	p.prop("mug",bar+Vector3(-s*.11,1.051,.193),.122,.368,false)
	p.prop("Conditioner",Vector3(-1.64,2.624,-d+.613),.526,PI*.5,false)

func rack(at,width,tiers,filled):
	for x in [-1.,1.]:p.box(at+X*x*(width*.5-.036)+U*1.052,Vector3(.079,2.104,.725),edge)
	p.box(at+U*1.009-Z*.328,Vector3(width,2.018,.071),lacquer)
	p.block(at+U*1.047-Z*.212,Vector3(width,2.097,.297),"metal")
	for level in tiers:
		var h=.183+level*.485
		p.box(at+U*h,Vector3(width,.073,.764),enamel,"metal")
		if filled and int((level+width)*5.)%4!=0:
			for side in [-1.,1.]:
				if (level+(1 if side>0 else 0))%3==1:continue
				var q=at+U*(h+.037)+X*(side*width*.257)
				p.prop("Box",q,.227+.026*level,.011*side,false)

func shop(at,kind):
	var c=Vector3(-s*(w*.57),0.,-d+.853)
	rack(c,3.28,4,true)
	rack(Vector3(0.,.0,-d+.853),2.282,4,true)

func supplies(at,kind):
	rack(Vector3(at.x,0.,-d+.867),3.544,4,true)
	rack(Vector3(-s*(w*.57),.0,-d+.867),3.393,4,true)
	if kind=="ranger":
		p.prop("book_case",Vector3(-s*(w-.989),.0,.048),1.947,s*PI*.5)
		p.prop("books",Vector3(-s*(w-2.42),1.231,.633),.236,.153,false)
	else:
		p.prop("Palet_stack",Vector3(-s*(w-2.039),0.,1.611),.534,.123)
		p.prop("Box_wood",Vector3(-s*(w-2.161),.535,1.711),.725,-.076)
	p.prop("Barrel_1",Vector3(s*(w-1.182),.0,d-1.478),1.081)

func repair(at,kind):
	locker(Vector3(at.x,0.,-d+.78),1.955)
	p.prop("Box_wood",Vector3(at.x-.98*s,.0,-d+.912),.709,.123)
	rack(Vector3(-s*(w-1.954),0.,-d+.973),2.845,4,true)
	if kind=="workshop":
		for offset in [-1.,1.]:
			var q=Vector3(-s*w*.464+offset*1.929,.0,.637)
			p.box(q+U*1.443,Vector3(.307,2.886,.464),lacquer,"metal")
			p.box(q+U*.359,Vector3(.578,.717,.817),ash)
			p.box(q+U*.659-X*offset*.606,Vector3(1.481,.145,.295),edge)
			p.box(q-X*offset*1.309+U*.761,Vector3(.356,.135,.341),ash)
	else:
		p.prop("Palet_stack",Vector3(-s*(w-2.43),.0,.151),.498,.153)
	for i in 3:p.prop("Barrel",Vector3(-s*(w-1.176),0.,d-1.392-i*1.13),.967,.16*i)

func lighting(lot,program):
	for side in [-1.,1.]:
		var q=Vector3(w*.47*side,3.326,-.278)
		p.box(q,Vector3(1.663,.107,.317),ash)
		p.box(q-U*.068,Vector3(1.516,.042,.236),lamps)
		p.corridor_lamp(q-U*.232,"f0e7d4" if program[1]!="medical" else "dce8f1",.881,.257 if lot.seed%3 else .072)
	p.box(Vector3(.0,2.507,d+.472),Vector3(.986,.045,.168),lamps)
	p.lamp(Z*(d+.92)+U*2.386,"ffcf99",5.89,1.39,.042)

# Two narrow steel leaves with a concealed plinth. Limit depth to the
# measured wall recess. Each pair keeps its own tool and medicine labels.
func locker(at:Vector3,h:float):
	var alloy=zone.surf("929783","zinc")
	p.box(at+U*(h*.511),Vector3(1.116,h*.971,.613),ash,"metal")
	p.box(at+U*(h*.506),Vector3(1.097,h*.98,.618),alloy)
	for i in [-1.,1.]:
		var q=at+X*i*.274+U*(h*.509)+Z*.331
		p.box(q,Vector3(.526,h*.921,.052),alloy)
		p.box(q-X*.191*i+Z*.046,Vector3(.043,.229,.049),edge)
		p.box(q+Z*.029+U*.37,Vector3(.223,.072,.019),bright)
		for l in 3:p.box(q+Z*.031+U*(.526+l*.054),Vector3(.313,.021,.012),ash)
