extends RefCounted
# Physical loot with stable identities. Cabin coordinates are local to the
# front door's parent. Do not roll a second set when a district is reloaded.
const Tools=preload("res://hand_tools.gd")
const PORT=preload("res://port_layout.gd")
const ROW=preload("res://market_row.gd")
const WORKS=preload("res://boiler_room.gd")
const BENCH=preload("res://service_plan.gd").BENCH
const HOME={
	"paring_home":[0,"paring",Vector3(-1.772,.838,.36)],
	"cleaver_home":[1,"cleaver",Vector3(-1.724,.838,.374)],
	"ammo9_home":[2,"ammo9",Vector3(-2.412,.826,.518)],
	"folding_home":[4,"folding",Vector3(-1.812,.824,.411)],
	"pistol_home":[5,"pistol",Vector3(-2.467,.826,.482)],
	"bat_home":[7,"tool_baseball_bat",Vector3(.91,.028,2.994)]
}
const GALLEYS=[0,1,4,8]
# Preserve the ledges used by old saves and keep the central escape path
# clear. Changing the room's use also changes what the player finds there.
func furnish(z,room,index):
	scene=z;r=room
	if index in GALLEYS:kitchen(index)
	else:desk(index)
	match index:
		0,3,5,7:
			prop("couch_green",Vector3(-2.294,.009,-2.699),.939,0.,true)
			if index==0 or index==5:prop("wall_clock",Vector3(-1.792,1.912,-3.331),.438)
			if index==7:prop("books",Vector3(-1.128,.009,-2.56),.254,.41)
		1,6:
			# Compact reading corner with a side table and a lamp.
			prop("armchair_red",Vector3(-2.921,.009,-2.512),.984,.226,true)
			var table=Vector3(-1.768,.009,-2.757)
			cabinet(table,.81,.698,.58,"725541")
			prop("circular_desklamp",table+Vector3(.126,.698,-.041),.455,-.52)
			prop("paper_stack",table+Vector3(-.171,.699,.038),.044,.142)
		2,4,8:
			if index==4:
				prop("book_case",Vector3(-2.615,.009,-3.097),1.91,0.,true)
				prop("armchair_red",Vector3(-1.459,.009,-2.338),.908,-.245,true)
			else:
				var stand=Vector3(-2.351,.009,-2.899)
				cabinet(stand,1.979,.552,.643,"604735" if index==2 else "536661")
				prop("crt",stand+Vector3(-.342,.552,0.),.612,.086)
				prop("books",stand+Vector3(.468,.552,.043),.273,.029)
	if index in [0,2,5,7]:
		prop("armchair_red",Vector3(-2.546,.009,1.836),.933,PI-.286,true)
	elif index in [1,4,6]:
		prop("conference_chair",Vector3(-2.739,.009,1.456),.912,PI+.215,true)
	elif index==3:
		prop("book_case",Vector3(-3.479,.009,1.962),1.855,PI*.5,true)
	else:
		prop("couch_green",Vector3(-2.47,.009,2.6),.924,PI,true)
	if index in [3,7]:
		var deck=Vector3(1.442,0.,3.051)
		panel(deck+Vector3.UP*.014,Vector3(1.382,.028,.586),"4a4436","veneer")
		panel(Vector3(1.491,1.658,3.385),Vector3(1.376,.113,.062),"8c6b47","veneer")
		for k in 4:panel(Vector3(.994+.331*k,1.68,3.311),Vector3(.038,.039,.143),"393b34","enamel")
	var x=-.2 if index in [4,7] else -.491
	var size=Vector3(1.832 if index in [2,6,7] else 2.756,.009,2.887)
	var center=Vector3(x,.014,-.247)
	var tone=["824d40","52615b","76684e","4c555d","694433","646049","67503e","355158","6d5441"][index]
	panel(center,size,tone,"linen")
	if index not in [2,7]:
		for side in [-1.,1.]:
			for strip in [0.,.089]:
				panel(center+Vector3(0.,.005,side*(1.32-strip)),Vector3(size.x,.002,.033 if strip==0. else .053),"a18d6b","linen")

func prop(key,p,h,yaw=0.,solid=false):
	scene.fit(key,r,p,h,yaw,solid)

func cabinet(base,w,h,depth,tint):
	var size=Vector3(w,h,depth)
	panel(base+Vector3.UP*h*.486,Vector3(w-.064,h*.97,depth-.056),tint,"veneer")
	panel(base+Vector3.UP*(h-.022),Vector3(w,.044,depth),"916d51","veneer")
	scene.collide(r,base+Vector3.UP*h*.5,size).set_meta("surface","wood")
	var count=2 if w<1. else 3
	for i in count:
		var p=base+Vector3((float(i)+.5)*w/count-w*.5,h*.49,depth*.5-.015)
		panel(p,Vector3(w/count-.044,h-.138,.037),tint,"oil")
		panel(p+Vector3(.0,h*.17,.028),Vector3(.114,.026,.038),"b3a68c","enamel")

func desk(index):
	prop("desk1_weathered",Vector3(-2.36,0.,.19),.82,0.,true)
	match index:
		2:
			prop("circular_desklamp",Vector3(-1.627,.824,.049),.512,-.323)
			prop("paper_stack",Vector3(-3.125,.824,.076),.054,-.08)
		3:
			prop("mug",Vector3(-1.758,.824,.363),.117,-.315)
			prop("books",Vector3(-3.047,.824,-.018),.223,.26)
		5:
			prop("desk_phone",Vector3(-1.596,.824,.117),.138,.288)
			prop("circular_desklamp",Vector3(-3.174,.824,.072),.445,.378)
		6:
			prop("mug",Vector3(-2.918,.824,.221),.12)
			prop("desk_phone",Vector3(-1.654,.824,.175),.158,-.068)
		7:
			prop("books",Vector3(-1.636,.824,.147),.25,.242)
			prop("mug",Vector3(-2.218,.824,.177),.127,1.07)
			prop("paper_stack",Vector3(-2.941,.824,.342),.063,-.094)
func kitchen(index):
	# Several of these one-room houses have a stove-side preparation surface.
	# Match the old .82 m ledge so food in earlier saves is still supported.
	var tint=["41605d","765243","526050","596270"][GALLEYS.find(index)]
	panel(Vector3(-2.421,.392,.16),Vector3(2.307,.77,.864),"423e34","veneer")
	panel(Vector3(-2.417,.78,.16),Vector3(2.421,.08,.968),"baa984" if index in [0,8] else "aab1a2","enamel")
	scene.collide(r,Vector3(-2.417,.41,.16),Vector3(2.421,.82,.968)).set_meta("surface","wood")
	for k in 3:
		var x=-3.182+.759*k
		panel(Vector3(x,.391,.621),Vector3(.728,.651,.071),tint,"enamel")
		panel(Vector3(x,.618,.688),Vector3(.211,.029,.061),"b2a486","enamel")
		if k!=1:panel(Vector3(x,.321,.662),Vector3(.578,.353,.018),"3f423c" if index==1 else "384542","oil")
	if index in [0,1]:
		var at=HOME["paring_home" if index==0 else "cleaver_home"][2]
		panel(Vector3(at.x,.827,at.z),Vector3(.654,.014,.4),"856149" if index==0 else "9f815b","veneer")
		panel(Vector3(at.x+.227,.835,at.z),Vector3(.009,.003,.392),"62422f","veneer")
		if index==1:prop("wall_clock",Vector3(-2.903,1.872,-3.336),.391)
	if index==4:prop("books",Vector3(-1.56,.824,-.133),.224,.122)
	var board=Vector3(-3.204,.833,.092)
	panel(board,Vector3(.516,.026,.541),"806044","veneer")
	prop("mug",board+Vector3(-.03,.015,-.053),.133,1.46)
	if index in [0,8]:
		var foot=Vector3(-3.424,0.,-.947)
		prop("book_case",foot,1.53,PI*.5,true)

var scene
var r
func panel(p,size,color,finish):
	var m=scene.box(p,size,color,"",false,r)
	m.material_override=scene.coating(color,finish)

static func add(stock,g,id,key,at):
	if key in Tools.TOOLS:
		var spec=Tools.TOOLS[key]
		g.kit.add(id,spec[0],key,spec[1],"world",at)
	elif key=="sling2":
		var base=g.WORLD.sling2
		g.kit.add(id,base[0],key,base[3],"world",at,"back2")
	else:
		stock.register(g,id,at)
	stock.nodes[id]=at
	stock.extension.append(id)

static func setup(stock,g):
	for id in HOME:
		var row=HOME[id]
		add(stock,g,id,row[1],g.street.doors[row[0]].body.get_parent().to_global(row[2]))
	# A gamekeeper's single-shot above the bench and a tool by the register.
	# Unspent stock never gets topped up by leaving and returning.
	add(stock,g,"sling2_hut","sling2",Vector3(18.049,.709,-179.31))
	add(stock,g,"bird12_hut","bird12",Vector3(18.956,.709,-179.016))
	add(stock,g,"hunter_hut","hunter",Vector3(21.333,.711,-179.083))
	add(stock,g,"mag9_works","mag9",WORKS.BENCH+Vector3(-.073,0.,.206))
	add(stock,g,"pistol_works","pistol",WORKS.BENCH+Vector3(-.358,0.,.159))
	add(stock,g,"lug_service","lug",BENCH+Vector3(.851,.005,-.009))
	var flat=PORT.ORIGIN+PORT.DOORS[PORT.FLAT]
	add(stock,g,"cleaver_port","cleaver",flat+PORT.orient(PORT.FLAT,Vector3(5.683,.979,-7.24)))
	add(stock,g,"paring_port","paring",flat+PORT.orient(PORT.FLAT,Vector3(5.924,.885,-2.284)))
	var outlet=PORT.ORIGIN+ROW.OUTLET
	add(stock,g,"double12_angling","double12",outlet+Vector3(-.83,1.016,-6.018))
	add(stock,g,"pistol_angling","pistol",outlet+Vector3(3.79,1.015,-5.828))
	add(stock,g,"slug12_angling","slug12",outlet+Vector3(.099,1.014,-5.79))
	add(stock,g,"hunter_angling","hunter",outlet+Vector3(1.808,1.016,-5.803))

# Pre-extension v4 saves have the original two long guns in the shop or on
# the player. Only add missing IDs. Never move things the player already owns.
static func adapt(stock,d):
	if d.has("shelves"):return d.shelves==1
	for id in stock.extension:
		if d.items.has(id) or d.scene.drops.has(id) or d.stockroom.has(id):return false
		var pos=stock.nodes[id]
		d.items[id]="world"
		d.scene.drops[id]=[pos.x,pos.y,pos.z]
		if id in stock.delay:d.stockroom[id]=0.
	return true
