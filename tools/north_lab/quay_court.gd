extends "res://port_flat.gd"
# Number 56 is built around an open passage. Its two doors lead off the
# passage into a family kitchen and an electronics repairer's live/work unit.
const MAP=preload("res://port_layout.gd")
const ENTRY=MAP.ORIGIN+Vector3(564.,0.,24.5)
const FLOOR=Rect2(MAP.CENTER+Vector2(555.5,24.5),Vector2(17.,17.))
const CANOPY=Rect2(MAP.CENTER+Vector2(562.38,22.93),Vector2(3.24,1.57))
const STOCK={
	"boots_court":["boots",Vector3(2.252,.055,-4.574)],
	"cloth_court2":["cloth2",Vector3(6.027,.845,-14.24)],
	"gauze_court":["gauze0",Vector3(-4.37,.869,-1.402)],
	"ruck_court":["ruck",Vector3(-3.24,.047,-13.77)]
}

static func unit(at):
	var pt=at-ENTRY
	if pt.y<-.155 or pt.y>3.69 or pt.z<.12 or pt.z>16.89 or absf(pt.x)>8.25 or absf(pt.x)<1.49:return -1
	return 0 if pt.x<0. else 1

static func construct(g,group):
	var node=Node3D.new()
	node.name="Court56"
	group.add_child(node)
	node.position=ENTRY-MAP.ORIGIN
	node.rotation.y=PI
	var suite=new()
	suite.start_room(g.zone,node)
	suite.p.name="Passage"
	suite.plaster=g.zone.surf("b9bbac","plaster")
	suite.red=g.zone.surf("654635","cloth")
	suite.teal=g.zone.surf("6a776e","plaster")
	suite.envelope(true)
	var leaves=suite.gallery(node)
	suite.family()
	suite.workshop()
	suite.p.finish()
	return leaves

func gallery(node):
	var leaves=[]
	for i in 2:
		var s=1. if i==0 else -1.
		var at=-6.28 if i==0 else -4.211
		for span in [[-16.77,at-.87],[at+.87,-.236]]:
			var mid=(span[0]+span[1])*.5
			var l=span[1]-span[0]
			panel(1.49*s,1.826,mid,.167,3.642,l,plaster,"stone")
			panel(1.394*s,.692,mid,.05,1.361,l-.017,teal)
			panel(1.361*s,1.394,mid,.061,.064,l-.019,room.fascia)
			panel(1.37*s,.125,mid,.074,.209,l-.022,room.slab)
		var frame=Node3D.new()
		frame.name="Kitchen" if i==0 else "Workshop"
		node.add_child(frame)
		frame.position=Vector3(1.49*s,0.,at)
		frame.rotation.y=-s*PI*.5
		room.fascia=z.surf("78523e" if i==0 else "435f62","steel")
		var leaf=room.door(frame)
		leaf.name="ApartmentDoor"
		leaves.append(leaf)
		panel(1.49*s,3.012,at,.174,1.215,1.751,plaster,"stone")
		for offset in [-.857,.857]:panel(1.49*s,1.211,at+offset,.26,2.428,.057,dark)
		panel(1.49*s,2.412,at,.253,.098,1.736,dark)
		panel(1.331*s,1.783,at+1.124,.092,.303,.39,room.fascia)
		p.sign_text("01" if i==0 else "02",Vector3(1.269*s,1.784,at+1.124),.186,"f2dac1",-s*PI*.5)
		for d in [-3.44,-12.545]:
			panel(.947*s,3.417,d,.1,.098,7.809,room.iron)
	# Old utility riser, two short lines of parcel boxes, one missing lid.
	for i in 8:
		var d=-9.324-(i%4)*.506
		var h=1.109+(i/4)*.439
		panel(1.255,h,d,.196,.428,.501,room.ink)
		if i==5:continue
		panel(1.137,h,d,.049,.401,.466,room.fascia)
		panel(1.107,h+.071,d,.031,.042,.289,dark)
		panel(1.101,h-.098,d+.102,.021,.081,.152,cream)
	for d in [-2.981,-9.816,-15.39]:
		panel(.031,3.279,d,.753,.148,.251,room.iron)
		panel(.031,3.188,d,.644,.054,.201,room.glow)
		room.task_light(Vector3(0,2.892,d))
	panel(-1.346,1.858,-11.304,.111,1.362,1.891,timber)
	for j in 4:
		var d=-10.653-.433*j
		panel(-1.256,1.779+.071*(j%2),d,.071,.734,.361,cream if j else teal)
		for k in 5:panel(-1.213,1.944-.063*k,d,.019,.027,.213,room.iron)
	return leaves

func family():
	# Window dining nook at the street end. Bathroom and kitchen share a wet wall.
	panel(4.887,.032,-4.199,6.577,.015,7.758,tile)
	panel(4.888,.032,-14.242,6.591,.015,4.896,timber)
	panel(1.697,1.777,-4.384,.107,.183,1.568,timber)
	for j in 5:panel(1.821,1.812,-4.916+.274*j,.162,.081,.055,room.iron)
	panel(1.93,.286,-3.473,.647,.443,1.144,timber,"wood")
	# Cooker, sink and worktop along the outside wall.
	panel(7.605,.491,-4.137,1.021,.926,4.325,timber,"wood")
	panel(7.61,.971,-4.123,1.108,.07,4.42,cream)
	for j in 5:
		var d=-2.476-j*.827
		panel(7.084,.487,d,.061,.781,.781,cream if j!=1 else room.ink)
		panel(7.023,.791,d,.081,.042,.432,room.iron)
		if j>1:
			panel(7.908,2.221,d,.538,.976,.812,timber)
			panel(7.624,2.225,d,.062,.885,.753,teal)
	for x in [7.34,7.812]:
		for d in [-3.479,-3.095]:p.tube(Vector3(x,1.028,d),.157,.036,room.ink)
	panel(7.292,1.785,-3.304,.949,.27,.869,room.iron)
	panel(7.608,1.014,-5.139,.744,.024,1.031,room.iron)
	panel(7.59,1.037,-5.139,.572,.03,.841,room.ink)
	panel(7.909,1.207,-5.187,.056,.419,.055,room.iron)
	panel(7.741,1.403,-5.187,.378,.056,.055,room.iron)
	pendant(4.596,-2.929)
	panel(4.582,.82,-2.712,1.759,.104,1.233,timber,"wood")
	for x in [3.878,5.286]:
		for d in [-2.227,-3.182]:panel(x,.412,d,.106,.788,.096,dark,"wood")
	p.prop("conference_chair",Vector3(4.666,.044,-1.503),.955,PI-.137)
	p.prop("conference_chair",Vector3(4.132,.044,-3.97),.884,.296)
	p.prop("mug",Vector3(4.187,.875,-3.028),.14,.22,false)
	p.prop("paper_stack",Vector3(4.907,.875,-2.388),.061,-.33,false)
	p.prop("couch_green",Vector3(6.245,.041,-7.302),1.042)
	p.prop("wall_clock",Vector3(5.492,2.456,-7.978),.42,0.,false)
	bath()
	# An off-centre bed faces the wardrobe, leaving access to both windows.
	panel(6.651,.332,-14.232,2.451,.571,1.822,dark,"wood")
	panel(6.651,.69,-14.232,2.437,.177,1.837,cloth)
	panel(6.248,.81,-14.233,1.641,.064,1.846,z.surf("334e52","cloth"))
	panel(7.931,.684,-14.233,.104,1.219,1.943,timber)
	for d in [-14.651,-13.812]:panel(7.503,.867,d,.503,.186,.797,cloth)
	p.prop("book_case",Vector3(2.022,.039,-14.46),2.184,PI*.5)
	p.prop("books",Vector3(2.101,.456,-14.694),.331,PI*.5,false)
	# Reading corner faces the window. Narrow storage leaves the hall
	# and the path along the foot of the bed clear.
	var amber=z.surf("ab8055","cloth")
	panel(6.647,1.473,-11.693,3.014,2.723,.029,z.surf("665b49","wood"))
	for n in 9:panel(5.298+n*.337,1.45,-11.723,.032,2.673,.051,dark)
	sideboard(6.656,-12.125,2.723)
	p.prop("books",Vector3(6.954,.976,-12.198),.412,.146,false)
	p.prop("circular_desklamp",Vector3(5.784,.976,-12.082),.533,.496,false)
	# Framed woven panel above the family bed.
	panel(8.163,1.928,-14.218,.022,1.225,2.379,amber)
	for h in [-.505,.505]:panel(8.14,1.928+h,-14.218,.027,.077,2.381,dark)
	for j in 9:
		var d=-15.229+j*.251
		for n in 5:
			var height=1.928+.162*(n-2)
			panel(8.127,height,d,.023,.119,.198,cloth if abs(n-2)==abs(j%4-2) else red)
	panel(4.469,.053,-14.379,1.42,.018,3.162,z.surf("394c4a","cloth"))
	for n in 12:
		panel(4.473,.068,-15.788+n*.253,1.368,.009,.05,amber if n%3==0 else dark)
	pendant(4.842,-14.282)
	room.task_light(Vector3(4.136,2.896,-6.927))

func bath():
	# Stepped partitions make a short private hall. Doorways do not line up
	# with the kitchen table or with the view from the street.
	for d in [-8.113,-11.593]:
		panel(6.321,1.82,d,3.775,3.625,.164,plaster,"stone")
		panel(2.227,1.82,d,1.289,3.625,.164,plaster,"stone")
		panel(3.653,3.04,d,1.572,1.179,.166,plaster,"stone")
		panel(3.653,2.447,d,1.62,.09,.203,dark)
	for d in [-8.634,-11.067]:
		panel(4.647,1.82,d,.158,3.616,.934,plaster,"stone")
	panel(4.647,3.035,-9.85,.158,1.184,1.538,plaster,"stone")
	panel(6.389,.033,-9.874,3.337,.019,3.27,tile)
	panel(6.438,1.169,-11.471,3.376,2.279,.064,tile)
	panel(7.546,.345,-9.842,.948,.653,2.622,cream,"metal")
	panel(7.532,.689,-9.839,.788,.05,2.418,room.iron)
	panel(7.529,.718,-9.833,.652,.037,2.218,teal)
	panel(7.59,1.534,-8.414,.05,2.106,.052,room.iron)
	p.tube(Vector3(7.568,2.56,-8.546),.143,.06,room.iron)
	panel(6.959,2.628,-9.879,.049,.048,2.922,room.iron)
	for j in 10:panel(6.951+.037*(j%2),1.638,-11.259+.091*j,.049,1.968,.097,cloth)
	panel(5.525,.49,-11.028,1.228,.902,.639,room.fascia,"wood")
	panel(5.529,.98,-11.037,1.274,.145,.662,cream)
	panel(5.539,1.793,-11.404,1.015,1.177,.068,timber)
	panel(5.539,1.791,-11.358,.925,1.085,.045,room.iron)
	panel(5.414,.589,-8.381,.66,1.09,.277,cream,"stone")
	p.tube(Vector3(5.414,.261,-8.886),.279,.453,cream,true)
	p.tube(Vector3(5.414,.508,-8.886),.319,.056,room.iron)
	room.task_light(Vector3(5.611,2.891,-9.948))

func workshop():
	# Salvaged electronics bench under the front window and storage against
	# the party wall. Two unequal rooms separated by a bookcase and transom.
	# Blue washable wainscot and shallow parts shelf over the bench.
	var blue=z.surf("475f67","steel")
	panel(-8.157,.891,-3.387,.027,1.607,6.074,blue)
	panel(-8.132,1.717,-3.387,.074,.072,6.096,room.iron)
	panel(-5.968,1.719,-6.284,3.249,.076,.386,timber)
	p.prop("books",Vector3(-6.877,1.757,-6.288),.277,0.,false)
	p.prop("books",Vector3(-5.949,1.757,-6.288),.336,PI,false)
	panel(-4.862,.032,-3.369,6.473,.015,6.188,room.slab)
	panel(-4.882,.032,-11.531,6.48,.014,10.233,timber)
	p.prop("desk1_weathered",Vector3(-4.666,.041,-1.451),.824,0.)
	p.prop("computer_monitor",Vector3(-5.087,.867,-1.193),.433,PI+.264,false)
	p.prop("computer_keyboard",Vector3(-5.064,.867,-1.63),.043,PI+.141,false)
	p.prop("conference_chair",Vector3(-5.274,.039,-2.497),.944,.272)
	p.prop("Metal_cabinet_1",Vector3(-7.564,.041,-4.716),2.111,PI*.5)
	p.prop("file_cabinet_large_open",Vector3(-7.43,.044,-2.211),1.098,PI*.5)
	sideboard(-6.251,-5.949,2.828)
	p.prop("crt",Vector3(-6.728,.976,-5.977),.576,.187,false)
	p.prop("circular_desklamp",Vector3(-5.296,.976,-5.984),.452,-.323,false)
	panel(-5.93,1.827,-6.53,4.469,3.601,.145,teal,"stone")
	panel(-2.638,2.961,-6.527,2.117,1.326,.152,dark,"stone")
	panel(-2.661,2.993,-6.529,1.988,1.114,.172,room.window)
	for x in [-7.336,-5.811,-4.393]:
		panel(x,2.193,-6.41,1.373,.833,.045,cloth)
		for i in 6:panel(x-.566+.21*i,2.192,-6.375,.021,.695,.034,room.iron)
	panel(-4.644,3.205,-3.08,2.481,.16,.319,room.iron)
	panel(-4.644,3.111,-3.08,2.201,.053,.241,room.glow)
	room.task_light(Vector3(-4.744,2.852,-3.182))
	p.prop("book_case",Vector3(-2.066,.042,-9.864),2.149,-PI*.5)
	p.prop("books",Vector3(-2.272,.536,-9.533),.376,-PI*.5,false)
	p.prop("armchair_red",Vector3(-6.418,.042,-9.957),1.047,1.426)
	p.prop("crt",Vector3(-2.088,.683,-8.186),.469,-1.297,false)
	panel(-2.023,.361,-8.248,.744,.639,1.224,dark,"wood")
	panel(-4.862,.498,-9.431,1.126,.111,.748,dark,"wood")
	panel(-4.862,.276,-9.431,.691,.401,.527,timber,"wood")
	p.prop("mug",Vector3(-4.826,.556,-9.388),.126,.44,false)
	rug(-5.128,-9.832)
	pendant(-4.815,-9.784)
	# An old curtain provides some privacy for the single bed.
	panel(-5.912,2.975,-12.269,4.192,.052,.061,room.iron)
	for j in 18:panel(-7.887+j*.18,1.641,-12.267+.054*(j%2),.197,2.654,.061,cloth)
	p.block(Vector3(-6.33,1.363,-12.24),Vector3(3.183,2.598,.107),"wood")
	panel(-6.867,.307,-14.358,1.307,.534,2.403,timber,"wood")
	panel(-6.867,.635,-14.358,1.318,.176,2.405,cloth)
	panel(-6.84,.733,-14.013,1.341,.047,1.742,red)
	panel(-6.886,.779,-15.208,1.026,.173,.442,cloth)
	sideboard(-2.916,-15.819,1.929)
	p.prop("desk_phone",Vector3(-2.596,.976,-15.811),.145,.198,false)
	room.task_light(Vector3(-4.245,2.66,-14.522))
