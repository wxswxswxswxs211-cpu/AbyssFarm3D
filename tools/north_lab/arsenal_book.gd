extends RefCounted
# Player-facing game balance. Lengths are mesh spans. Cadence is animation
# time in ms, the optics value is the field of view in this game.
enum { LABEL, SHAPE, FINISH, SPAN, FEED, CYCLE, OPTIC, KG, SITE, DETAIL }
const GUNS={
	"ns_gold":["黄金沙鹰","eagle","gold",272,"eagle",427,0,1.77,2,"rare"],
	"ns_silver":["白银沙鹰","eagle","silver",272,"eagle",427,0,1.77,3,"rare"],
	"ns_1911":["M1911","auto","walnut",216,"colt",241,0,1.1,4,"plain"],
	"ns_engraved":["M1911 雕花","auto","silver",216,"colt",241,0,1.14,8,"scroll"],
	"ns_fnx":["FNX-45","auto","sand",228,"fnx",205,0,.84,2,"sight"],
	"ns_g19":["G19","auto","poly",190,"nine",186,0,.71,1,"square"],
	"ns_makarov":["IJ-70","auto","russet",169,"pm",271,0,.7,7,"round"],
	"ns_p1":["P1","auto","iron",207,"p1",264,0,.84,3,"round"],
	"ns_cz":["CZ 75","auto","charcoal",212,"nine",205,0,.93,4,"spur"],
	"ns_mkii":["MK II","auto","blue",270,"mk",232,0,.6,8,"tube"],
	"ns_revolver":["马格南","wheel","silver",321,"wheel",359,0,1.25,9,"long"],
	"ns_snub":["短管左轮","wheel","iron",186,"wheel",342,0,.76,6,"short"],
	"ns_derr":["德林格","pocket","ivory",126,"derr",323,0,.34,1,"double"],
	"ns_rose":["粉红德林格","pocket","rose",126,"derr",323,0,.34,5,"double"],
	"ns_flare":["红色信号枪","pocket","red",220,"flare",989,0,.48,2,"flare"],
	"ns_longhorn":["长角单发手枪","pocket","walnut",388,"horn",920,28,1.64,7,"scope"],
	"ns_scorpion":["Škorpion 61","smg","walnut",510,"scorp",89,0,1.33,7,"wire"],
	"ns_mp5":["MP5-K","smg","iron",595,"mp",85,0,2.05,2,"short"],
	"ns_mp5sd":["MP5-SD","smg","charcoal",766,"mp",91,0,2.87,9,"silent"],
	"ns_ump":["UMP-45","smg","poly",697,"ump",101,0,2.34,1,"loop"],
	"ns_bizon":["PP-19 野牛","smg","blue",708,"bizon",97,0,2.41,3,"helix"],
	"ns_vikhr":["SR-3M","smg","fern",649,"nine39",87,0,2.31,0,"wire"],
	"ns_m16":["M16A2","ar","charcoal",998,"stanag",118,0,3.44,0,"carry"],
	"ns_m4glass":["M4 光学型","ar","poly",885,"stanag",102,32,3.24,0,"scope"],
	"ns_akm":["AKM","ak","walnut",884,"akm",112,0,3.37,0,"wood"],
	"ns_akdrum":["AKM 鼓匣型","ak","russet",966,"drum",116,0,4.46,3,"drum"],
	"ns_ak74":["AK-74","ak","russet",939,"ak74",104,0,3.36,9,"brake"],
	"ns_aks":["AKS-74U","ak","russet",724,"ak74",96,0,2.7,1,"wire"],
	"ns_101":["AK-101","ak","poly",947,"ak101",102,0,3.49,2,"black"],
	"ns_aks74":["AKS-74 折托","ak","iron",931,"ak74",107,0,3.14,3,"fold"],
	"ns_rpk":["RPK 班用型","ak","walnut",1063,"drum",109,0,4.93,9,"bipod"],
	"ns_famas":["FAMAS F1","bull","iron",763,"fam",78,0,3.62,0,"arch"],
	"ns_aug":["AUG A1","bull","fern",790,"aug",92,28,3.56,3,"bridge"],
	"ns_aug3":["AUG A3","bull","blue",824,"stanag",96,0,3.62,9,"rail"],
	"ns_fal":["FAL","battle","charcoal",1092,"fal",150,0,4.39,4,"standard"],
	"ns_falfold":["FAL 折托型","battle","blue",932,"fal",145,29,4.06,9,"fold"],
	"ns_sks":["SKS","field","russet",1119,"strip",294,0,3.83,4,"spike"],
	"ns_svd":["SVD","marks","walnut",1218,"svd",344,20,4.61,3,"thumb"],
	"ns_vss":["VSS","marks","walnut",895,"nine39",108,23,2.98,0,"silent"],
	"ns_val":["AS VAL","marks","blue",875,"nine39",91,0,2.58,9,"wire"],
	"ns_mosin":["莫辛 91/30","bolt","walnut",1232,"mos",1130,0,4.01,5,"spike"],
	"ns_obrez":["短莫辛","bolt","russet",635,"mos",1030,0,2.46,7,"short"],
	"ns_tundra":["M70 苔原","bolt","cedar",1110,"hunt",1150,19,3.48,5,"hunting"],
	"ns_cr527":["CR-527","bolt","walnut",1078,"cz",1110,22,3.17,8,"hunting"],
	"ns_cr550":["CR-550","bolt","amber",1134,"czh",1200,18,3.76,7,"hunting"],
	"ns_sporter":["Sporter 22","field","cedar",1010,"sporter",223,0,2.36,8,"slim"],
	"ns_pioneer":["先锋侦察步枪","bolt","poly",990,"scout",992,26,3.22,4,"rail"],
	"ns_lever":["杠杆连珠枪","lever","russet",953,"lever",746,0,3.03,6,"loop"],
	"ns_bk18":["BK-18 单发步枪","single","cedar",1038,"break",1030,0,2.87,5,"flat"],
	"ns_bk18s":["BK-18 短型","single","walnut",602,"break",997,0,1.92,6,"short"],
	"ns_blaze":["Blaze 上下双管","single","walnut",1090,"blaze",343,22,3.5,8,"double"],
	"ns_bk43":["BK-43 并列双管","twin","cedar",1137,"buck",365,0,3.4,6,"side"],
	"ns_bk43s":["BK-43 短双管","twin","russet",643,"buck",346,0,2.06,4,"short"],
	"ns_pump":["BK-133 泵动霰弹枪","pump","russet",1063,"pump",674,0,3.41,1,"slide"],
	"ns_vaiga":["Vaiga 弹鼓霰弹枪","ak","charcoal",938,"vaiga",299,0,4.09,2,"drum"],
	"ns_cross":["猎用弩","bow","walnut",793,"bow",1670,0,2.83,5,"string"],
	"ns_recurve":["短反曲弩","bow","poly",652,"bow",1480,0,2.25,6,"light"],
	"ns_ace":["紧凑信号枪","pocket","red",184,"flare",959,0,.44,8,"flare"],
	"ns_trumpet":["折装运动步枪","pump","walnut",913,"plink",483,0,2.44,7,"slim"],
	"ns_ssg":["SSG 82","bolt","walnut",1084,"ssg",998,24,3.48,5,"slim"],
	"ns_red9":["C96 红九","auto","walnut",295,"fixed9",246,0,1.08,1,"front"],
	"ns_blazes":["Blaze 短型","single","russet",636,"blaze",355,0,2.16,6,"short"],
	"ns_m14":["M14 木托型","marks","walnut",1117,"m14",218,0,4.22,4,"field"],
	"ns_sv98":["SV-98","bolt","fern",1219,"sv98",1197,16,6.19,3,"match"],
	"ns_pb":["PB 6P9","auto","iron",303,"pm",265,0,0.97,7,"quiet"],
	"ns_uzi":["Mini Uzi","smg","poly",583,"uzi",71,0,2.45,1,"centre"],
	"ns_rak":["PM-73","smg","iron",568,"rak",96,0,1.84,2,"rack"],
	"ns_scarh":["SCAR-H","battle","sand",989,"scar",122,0,3.86,0,"rail"],
	"ns_m249":["M249","ar","poly",1035,"belt",81,0,7.36,9,"box"],
	"ns_pkm":["PKM","ak","walnut",1173,"link",97,0,7.88,0,"box"],
	"ns_ots14":["OTs-14","bull","walnut",716,"nine39",94,0,3.11,2,"handle"],
	"ns_augshort":["AUG 短型","bull","fern",689,"aug",98,0,3.22,4,"short"],
	"ns_famas_s":["FAMAS 短型","bull","blue",625,"fam",81,0,3.13,7,"arch"],
	"ns_r12":["R12","gas","charcoal",1015,"r12",281,0,3.54,1,"vent"],
	"ns_pump_s":["BK-133 短托型","pump","poly",768,"pump",731,0,2.83,6,"short"],
	"ns_18ga":["BK-12 单管","single","walnut",1096,"one",944,0,2.82,5,"plain"],
	"ns_18gas":["BK-12 短单管","single","russet",538,"one",895,0,1.92,6,"short"],
	"ns_sporter_s":["Sporter 22 光学型","field","cedar",1010,"sporter",224,28,2.53,8,"slim"]
}
# Exchanged magazines are real items. An empty feed key denotes integral
# storage. Different models can share a cartridge but need different clips.
# feed -> [cartridge, capacity, magazine design]
const FEEDS={
	"m14":["hunt",20,"m_m14"], "sv98":["long",10,"m_sv"], "uzi":["ammo9",25,"m_uzi"],
	"rak":["short",25,"m_rak"], "scar":["hunt",20,"m_scar"], "belt":["light",100,"m_belt"],
	"link":["long",100,"m_link"], "r12":["buck12",7,""], "one":["buck12",1,""],
	"eagle":["e_box",7,"e_mag"], "colt":["acp",7,"m_colt"], "fnx":["acp",15,"m_fnx"],
	"nine":["ammo9",15,"mag9"], "pm":["short",8,"m_pm"], "p1":["ammo9",8,"m_p1"],
	"mk":["rim",10,"m_mk"], "wheel":["wheel",6,""], "derr":["wheel",2,""],
	"flare":["star",1,""], "horn":["hunt",1,""], "fixed9":["ammo9",10,""],
	"scorp":["short",20,"m_scorp"], "mp":["ammo9",30,"m_mp"], "ump":["acp",25,"m_ump"],
	"bizon":["short",48,"m_bizon"], "nine39":["sub",20,"m_n39"],
	"stanag":["light",30,"m_nato"], "akm":["east",30,"m_akm"], "drum":["east",60,"m_drum"],
	"ak74":["small",30,"m_ak74"], "ak101":["light",30,"m_101"], "fam":["light",25,"m_fam"],
	"aug":["light",30,"m_aug"], "fal":["hunt",20,"m_fal"], "strip":["east",10,""],
	"svd":["long",10,"m_svd"], "mos":["long",5,""], "hunt":["hunt",5,""],
	"cz":["east",5,"m_cz"], "czh":["hunt",5,"m_czh"], "ssg":["small",5,"m_ssg"],
	"sporter":["rim",15,"m_sport"], "scout":["light",5,"m_scout"], "lever":["wheel",7,""],
	"break":["east",1,""], "blaze":["hunt",2,""], "buck":["buck12",2,""],
	"pump":["buck12",6,""], "vaiga":["buck12",8,"m_vaiga"], "bow":["quarrel",1,""], "plink":["rim",10,""]
}
# Name, supply size, per-unit game burden, impact, flight speed, contact
# class, report radius, recoil. These are virtual combat values.
const AMMO={
	"e_box":["重手枪弹",14,.025,64,153.,3,105.,.043],
	"ammo9":["9mm",24,.011,28,121.,2,78.,.021],
	"acp":[".45",21,.018,37,128.,2,86.,.028],
	"short":["短手枪弹",24,.010,23,113.,2,69.,.018],
	"rim":[".22",34,.008,16,104.,1,46.,.011],
	"wheel":[".357",18,.021,51,149.,3,93.,.038],
	"star":["红色信号弹",4,.065,12,42.,1,73.,.02],
	"sub":["9×39",20,.022,46,129.,3,82.,.021],
	"light":["5.56",30,.012,39,159.,2,106.,.016],
	"east":["7.62 短弹",30,.018,49,173.,3,122.,.023],
	"small":["5.45",30,.011,37,163.,2,104.,.015],
	"hunt":[".308",20,.026,82,246.,4,133.,.032],
	"long":["7.62 长弹",15,.028,93,254.,4,139.,.035],
	"buck12":["鹿弹",6,.043,15,110.,1,117.,.036],
	"quarrel":["弩矢",6,.055,73,62.,3,15.,.009]
}
const HAND=["auto","wheel","pocket","eagle"]
const DIRECT=["e_box","ammo9","buck12","e_mag","mag9"]
const LOCKED=["bow","bolt","lever","single","twin","pump"]
const QUIET=["ns_pb","ns_mkii","ns_val","ns_vss","ns_mp5sd"]
const MIXED=["ns_r12","ns_pump_s","ns_18ga","ns_18gas","ns_pump","ns_bk43","ns_bk43s","ns_vaiga"]
const SLING=[
	"ns_m14","ns_sv98","ns_uzi","ns_rak","ns_scarh","ns_m249","ns_pkm","ns_ots14","ns_augshort","ns_famas_s","ns_r12","ns_pump_s","ns_18ga","ns_18gas","ns_sporter_s",
	"ns_scorpion","ns_mp5","ns_mp5sd","ns_ump","ns_bizon","ns_vikhr",
	"ns_m16","ns_m4glass","ns_akm","ns_akdrum","ns_ak74","ns_aks",
	"ns_101","ns_aks74","ns_rpk","ns_famas","ns_aug","ns_aug3",
	"ns_fal","ns_falfold","ns_sks","ns_svd","ns_vss","ns_val",
	"ns_mosin","ns_obrez","ns_tundra","ns_cr527","ns_cr550","ns_sporter",
	"ns_pioneer","ns_lever","ns_bk18","ns_bk18s","ns_blaze","ns_bk43",
	"ns_bk43s","ns_pump","ns_vaiga","ns_cross","ns_recurve","ns_trumpet",
	"ns_ssg","ns_blazes"]

static func action(id):
	return GUNS[id][SHAPE]
static func feed(id):
	return FEEDS[GUNS[id][FEED]]
static func mag(id):
	return feed(id)[2]
static func caliber(id):
	return feed(id)[0]
static func box(id):
	var typ=caliber(id)
	return typ if typ in DIRECT else "carton_"+typ
static func size_of(key):
	if key.begins_with("carton_") and key.substr(7) in AMMO:return AMMO[key.substr(7)][1]
	if key.begins_with("m_"):
		for row in FEEDS.values():
			if row[2]==key:return row[1]
	return 0
static func automatic(id):
	return id in GUNS and GUNS[id][CYCLE]<=150
static func hand(id):
	return action(id) in HAND
static func bolt(id):
	return id in GUNS and action(id)=="bolt"
static func level(id):
	return GUNS[id][OPTIC] if id in GUNS else 0
static func span(id):
	return GUNS[id][SPAN]*.001
static func reach(id):
	return span(id)+(.397 if hand(id) else -.127)
static func fire_rate(id):
	return GUNS[id][CYCLE]*.001
static func duration(id):
	if mag(id):return (1.79 if hand(id) else 2.13)+.075*GUNS[id][KG]
	return 1.4+.119*feed(id)[1]+(.48 if action(id)=="bow" else 0.)
# Height of the top edge in the local view mesh. Used by both the
# sculpted irons and the camera, including the high carry handles.
static func sight_mm(id):
	if id not in GUNS:return 85.6 if id=="eagle" else 81.
	if action(id)=="eagle":return 85.6
	if id=="ns_fnx":return 87.
	if hand(id):return 82. if action(id)=="auto" else 88. if action(id)=="wheel" else 79.
	if id=="ns_m16":return 144.
	if id in ["ns_famas","ns_famas_s","ns_ots14"]:return 131.
	match action(id):
		"ar","smg","battle","bull":return 105.
		"ak","marks":return 94.
		"pump","gas","single","twin":return 71.
		"bow":return 86.
	return 83.

static func noise(id):
	return AMMO[caliber(id)][6]*(.38 if id in QUIET else 1.)
static func params(id):
	var row=AMMO[caliber(id)]
	var extra=1.14 if action(id) in ["bolt","single","lever","marks"] else .88 if GUNS[id][DETAIL]=="short" else 1.
	return {"count":1,"damage":roundi(row[3]*extra),"cone":0.,"speed":row[4]*extra,"power":row[5]}
static func recoil(id):
	return AMMO[caliber(id)][7]*clampf(1.15-.055*GUNS[id][KG],.75,1.14)
static func mount(id):
	if id in QUIET or id in MIXED or id in ["ns_pkm","ns_m249"] or action(id) in ["pump","wheel","single","twin","lever","bow","pocket"] or id=="ns_vaiga":return ""
	if action(id)=="eagle":return "quiet_e"
	if hand(id):return "quiet_patrol"
	if caliber(id) in ["hunt","long"]:return "quiet_a"
	return "quiet_armory"
static func muzzle(id):
	return Vector3(0.,span(id)-.005,-.055 if hand(id) else -.039)
static func model_ids():
	var result=GUNS.keys()
	for id in GUNS:
		for key in [mag(id),box(id)]:
			if key and key not in DIRECT and key not in result:result.append(key)
	return result
static func new_chambers():
	var out={}
	for k in GUNS:
		out[k]={"rounds":0,"mag":""}
		if not mag(k):out[k]["reserve"]=0
		if k in MIXED:out[k].merge({"kind":"buck12","choice":"buck12","loose":{}})
	return out
