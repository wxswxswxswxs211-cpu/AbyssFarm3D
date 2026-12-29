extends "res://port_rooms.gd"
# Glazed bays and warm food counter under an existing URBAN building.
# All x / z coordinates are local to the current street frontage.
const DETAILS=preload("res://market_details.gd")
var doors=[]
var lot
var plan
var paper
var cedar
var tea
var lino
var lamp
var linen
var cloth
var tile
var brass
var board
var peach

func build_row(zone,parent,layout):
	z=zone;plan=layout;medical=false
	palette()
	paper=z.surf("f2e7c5","paper")
	cedar=z.coating("644338","veneer")
	tea=z.coating("305c52","oil")
	lino=z.coating("ada894","lino")
	lamp=z.surf("f4c183","",true)
	linen=z.coating("dfd9c7","linen")
	cloth=z.surf("975645","leather")
	tile=z.coating("acbab6","lino")
	brass=z.coating("b79a5d")
	board=z.coating("9a6346","veneer")
	peach=z.coating("d4ad84","lime")
	start_block(parent,plan.HOUSE,"TeaCourt")
	house()
	preload("res://market_flats.gd").new().furnish(self)
	DETAILS.new().house(self)
	p.finish()
	start_block(parent,plan.OUTLET,"Outfitter")
	outfitter()
	rear_yard()
	DETAILS.new().shop(self)
	p.finish()
	return doors

func start_block(parent,at,title):
	lot=Node3D.new()
	parent.add_child(lot)
	lot.position=at;lot.name=title
	p=Props.new()
	lot.add_child(p);p.setup(z)
	p.name="Storey"

func flat_entry(unit,index,col):
	# This apartment has its own 1.16 m leaf, not the 1.64 m shop shutter.
	var hinge=StaticBody3D.new()
	unit.add_child(hinge)
	hinge.position=Vector3(-.58,0.,0.)
	hinge.set_meta("surface","wood")
	hinge.set_meta("swing_width",1.16)
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=Vector3(1.154,2.146,.074)
	c.position=Vector3(.58,1.102,0.)
	hinge.add_child(c)
	var leaf=Props.new()
	hinge.add_child(leaf);leaf.setup(z)
	leaf.box(c.position,c.shape.size,col)
	for s in [-1.,1.]:
		for y in [.593,1.584]:
			leaf.box(Vector3(.58,y,.043*s),Vector3(.895,.86,.026),iron if index==2 else board)
			leaf.box(Vector3(.58,y,.053*s),Vector3(.806,.783,.036),col)
		leaf.box(Vector3(.986,1.065,.058*s),Vector3(.109,.287,.046),brass)
		leaf.box(Vector3(.927,1.11,.108*s),Vector3(.217,.038,.077),iron)
		leaf.box(Vector3(.986,1.004,.087*s),Vector3(.026,.043,.023),ink)
		leaf.tube(Vector3(.58,1.577,.078*s),.033,.041,brass,false,Vector3.BACK)
		leaf.tube(Vector3(.58,1.577,.097*s),.017,.015,ink,false,Vector3.BACK)
	leaf.finish()
	var casing=Props.new()
	unit.add_child(casing);casing.setup(z)
	for s in [-1.,1.]:
		casing.box(Vector3(s*.795,1.15,0.),Vector3(.233,2.3,.196),plaster,"stone")
		casing.box(Vector3(s*.636,1.102,0.),Vector3(.102,2.204,.291),col,"wood")
		casing.box(Vector3(s*.686,1.102,.115),Vector3(.038,2.204,.076),trim)
	casing.box(Vector3(0.,2.239,0.),Vector3(1.399,.106,.295),col,"wood")
	casing.box(Vector3(0.,2.845,0.),Vector3(1.825,1.112,.192),plaster,"stone")
	casing.box(Vector3(0.,2.497,.117),Vector3(.479,.288,.076),col)
	casing.sign_text("0"+str(index),Vector3(0.,2.499,.169),.222)
	casing.box(Vector3(.824,1.372,.127),Vector3(.121,.23,.085),brass)
	casing.box(Vector3(.824,1.341,.179),Vector3(.064,.069,.053),ink)
	casing.finish()
	return hinge

func entry(index,col):
	var unit=Node3D.new()
	lot.add_child(unit)
	unit.position=plan.FACES[index]
	unit.rotation.y=plan.YAW[index]
	unit.name="Bay"+str(index)
	var old=fascia
	fascia=col
	var leaf=flat_entry(unit,index,col) if index in [1,2] else door(unit)
	fascia=old
	leaf.name="Door";leaf.set_meta("market_index",index)
	doors.append(leaf)
	if index in [1,2]:return
	var frame=Props.new()
	unit.add_child(frame);frame.setup(z)
	for s in [-1.,1.]:
		frame.box(Vector3(s*.893,1.21,-.026),Vector3(.117,2.42,.313),col,"metal")
		frame.box(Vector3(s*.977,1.19,.068),Vector3(.049,2.38,.166),trim)
	frame.box(Vector3(0.,2.411,-.026),Vector3(1.923,.112,.321),col,"metal")
	frame.box(Vector3(0.,2.93,-.076),Vector3(1.853,.966,.172),plaster,"stone")
	frame.box(Vector3(0.,2.593,.036),Vector3(1.651,.284,.058),col)
	frame.finish()

func glazing(left,right,d,y0=1.,y1=2.6,inside=false):
	var wide=right-left
	var x=(left+right)*.5
	var side=-1. if inside else 1.
	box(x,y0*.5,d,wide,y0,.226,plaster,"stone")
	box(x,(3.5+y1)*.5,d,wide,3.5-y1,.23,plaster,"stone")
	box(x,(y0+y1)*.5,d,wide-.05,y1-y0,.021,window,"glass")
	var divisions=maxi(2,roundi(wide/1.06))
	for k in divisions+1:
		var at=left+.033+(wide-.066)*k/divisions
		box(at,(y1+y0)*.5,d,.068,y1-y0+.052,.173,tea)
		box(at,(y1+y0)*.5,d+.09*side,.033,y1-y0,.025,trim)
	for h in [y0,y1-.366,y1]:
		box(x,h,d,wide+.019,.064,.196,tea)
		box(x,h+.008,d+.101*side,wide,.022,.032,brass)
	box(x,y0-.064,d+.034*side,wide+.085,.099,.405,slab)
	box(x,.233,d+.119*side,wide,.407,.056,iron)
	box(x,.235,d+.15*side,wide,.052,.025,ink)

func pier(a,b,d,col):
	var x=(a+b)*.5
	box(x,1.739,d,b-a,3.478,.25,col,"stone")
	box(x,.264,d,(b-a)+.021,.513,.302,slab)
	box(x,.49,d,(b-a)+.043,.087,.33,iron)

func canopy(x,y,d,w,depth,mat,title,height,illum=1.7):
	box(x,y+.33,d-.574,w,.762,.174,mat)
	box(x,y,d-.063,w+.104,.153,depth,slab)
	box(x,y-.006,d+depth*.5-.076,w+.194,.171,.123,mat)
	box(x,y-.114,d+depth*.5-.052,w+.199,.046,.116,brass)
	for s in [-1.,1.]:
		var edge=x+s*(w*.5-.248)
		p.strut(Vector3(edge,y+.802,d-.564),Vector3(edge,y+.051,d+.514),.051,iron)
		box(edge,y+.776,d-.567,.119,.167,.17,iron)
	var sign_y=y+.438
	box(x,sign_y,d+depth*.5-.127,w-.071,.738,.184,mat)
	for h in [-.331,.331]:box(x,sign_y+h,d+depth*.5-.025,w-.114,.029,.046,brass)
	p.sign_text(title,Vector3(x,sign_y,d+depth*.5+.016),height,"f1dfb5")
	box(x,y-.107,d,1.681,.076,.282,iron)
	box(x,y-.152,d,1.551,.054,.165,lamp)
	p.lamp(Vector3(x,y-.399,d+.12),"ffd9aa",4.61,illum)
	p.lamp(Vector3(x,y+.819,d+1.742),"ffdeb4",2.84,.788)
	# The projecting sign remains legible from the opposite kerb.
	for i in [-1,-2]:p.lamps[i][0].distance_fade_begin=43.
	for at in [-w*.382,w*.382]:
		p.strut(Vector3(x+at,y+.81,d+depth*.5-.123),Vector3(x+at,y+.897,d+depth*.5+.281),.037,ink)
		box(x+at,y+.87,d+depth*.5+.267,.606,.091,.166,iron)
		box(x+at,y+.815,d+depth*.5+.241,.528,.031,.113,lamp)

func strip(x,d,depth,col):
	box(x,.182,d,.129,.31,depth,iron)
	box(x,.601,d,.101,.647,depth-.017,col)
	box(x,.966,d,.092,.064,depth,cedar)

func house():
	box(0.,-.047,-8.5,17.,.142,17.,lino,"stone")
	box(0.,3.654,-8.5,17.,.612,17.,plaster,"stone")
	box(0.,3.772,-8.5,17.3,.296,17.2,slab)
	box(0.,3.958,-8.5,17.123,.117,17.106,trim)
	box(0.,3.594,-8.5,17.396,.088,17.346,ink)
	box(0.,3.407,-8.5,17.176,.156,17.118,tea)
	for s in [-1.,1.]:
		box(s*8.38,1.695,-8.5,.24,3.39,17.,slab,"stone")
		box(s*8.228,1.676,-8.5,.101,3.306,16.5,plaster)
		strip(s*8.164,-8.51,16.45,peach if s>0. else paint)
		pier(s*1.48-.253,s*1.48+.253,-16.872,slab)
		pier(s*1.48-.253,s*1.48+.253,-.126,slab)
		glazing(-7.552 if s<0 else 2.887,-2.602 if s<0 else 7.663,-16.878,1.075,2.654,true)
		pier(-8.29 if s<0 else 1.708,-7.552 if s<0 else 2.887,-16.879,slab)
		pier(-2.602 if s<0 else 7.663,-1.704 if s<0 else 8.29,-16.879,slab)
	# The central passage is open at both ends and colder than the rooms.
	for d in [-16.903,-.102]:
		box(0.,3.021,d,2.49,.716,.234,slab,"stone")
		box(0.,2.683,d,2.55,.117,.311,tea)
	for x in [-1.102,1.102]:
		for d in [-4.164,-12.804]:box(x,3.108,d,.08,.079,8.329,iron)
	for d in [-2.118,-8.447,-14.98]:
		box(0.,3.206,d,1.194,.28,.318,iron)
		box(0.,3.054,d,1.077,.047,.192,glow)
		p.lamp(Vector3(0.,2.725,d),"ffe2b9",4.13,1.38)
	# Side mailboxes staggered between the entrances.
	for i in 8:
		var d=-6.413-.512*(i%4)
		var y=1.077+.429*(i/4)
		box(-1.071,y,d,.214,.406,.49,iron,"metal")
		if i==6:continue
		box(-.954,y,d,.044,.36,.45,tea if i%2 else paint)
		box(-.919,y+.093,d,.027,.046,.327,ink)
		box(-.921,y-.049,d,.029,.072,.139,paper)
	for s in [-1.,1.]:
		var door_z=plan.FACES[1 if s<0. else 2].z
		for seg in [[-16.76,door_z-.909],[door_z+.909,-.244]]:
			var d=(seg[0]+seg[1])*.5
			var gap=seg[1]-seg[0]
			box(s*1.26,1.693,d,.194,3.386,gap,plaster,"stone")
			strip(s*1.146,d,gap-.008,tea)
	box(0.,2.394,.054,1.619,.334,.118,tea)
	p.sign_text("ВО ДВОР",Vector3(0.,2.397,.129),.203,"eedfbd")
	box(.0,2.692,-17.103,1.442,.348,.122,tea)
	p.sign_text("НА УЛИЦУ",Vector3(0.,2.696,-17.187),.191,"eedfbd",PI)
	pier(-8.37,-6.449,-.119,peach)
	pier(-4.649,-4.366,-.119,peach)
	glazing(-4.367,-1.721,-.12,.79,2.497)
	pier(1.718,2.114,-.119,slab)
	glazing(2.11,7.139,-.12,1.087,2.64)
	pier(7.137,8.352,-.119,slab)
	canopy(-4.92,2.635,.777,6.792,1.495,fascia,"КАФЕ    БРИЗ",.524)
	box(-7.316,1.596,.088,1.237,1.198,.117,cedar)
	box(-7.316,1.596,.155,1.072,1.101,.041,ink)
	p.sign_text("МЕНЮ",Vector3(-7.316,1.931,.188),.195)
	z.windows.print_at(z,p,"lunch",Vector3(-7.316,1.474,.182),.992,.496)
	entry(0,fascia);entry(1,cedar);entry(2,tea)
	cafe()

func pendant_lamp(x,d,shade):
	p.strut(Vector3(x,3.334,d),Vector3(x,2.429,d),.025,ink)
	p.tube(Vector3(x,2.464,d),.115,.183,brass)
	p.tube(Vector3(x,2.371,d),.266,.083,shade)
	p.tube(Vector3(x,2.328,d),.184,.031,lamp)
	p.lamp(Vector3(x,2.231,d),"ffcb93",3.492,1.62)

func cafe():
	# The till faces the entrance. Staff use the passage beside the bar.
	box(-4.803,1.701,-7.68,6.891,3.394,.173,peach,"stone")
	box(-4.803,.068,-7.541,6.888,.079,.178,cedar)
	box(-5.032,.464,-5.057,4.234,.874,.671,tea,"wood")
	box(-5.032,.925,-5.057,4.382,.082,.778,board,"wood")
	for i in 9:
		var x=-6.902+.466*i
		box(x,.499,-4.704,.423,.638,.051,paint)
		box(x,.514,-4.674,.327,.526,.032,tea)
	box(-5.032,.884,-4.658,4.4,.057,.065,brass)
	p.tube(Vector3(-5.012,.221,-4.504),.046,3.961,brass,false,Vector3.RIGHT)
	for x in [-6.803,-3.225]:
		box(x,.214,-4.606,.039,.074,.27,iron)
		pendant_lamp(x,-4.933,fascia)
	p.prop("mug",Vector3(-4.219,.968,-4.923),.174,.22,false)
	p.prop("paper_stack",Vector3(-3.469,.968,-5.063),.026,-.14,false)
	# Steel espresso machine and group heads above the drip tray.
	box(-5.95,.484,-7.144,3.574,.912,.856,cedar,"wood")
	box(-5.95,.961,-7.144,3.627,.064,.915,slab)
	box(-5.195,1.253,-7.324,1.412,.565,.312,iron)
	box(-5.195,1.57,-7.141,1.489,.341,.656,fascia)
	box(-5.195,1.037,-7.091,1.464,.074,.777,ink)
	for j in 3:
		var x=-5.643+.453*j
		p.tube(Vector3(x,1.354,-6.98),.117,.113,iron)
		box(x+.081,1.34,-6.823,.06,.055,.293,ink)
		box(x,1.578,-6.811,.226,.129,.072,paper)
		for k in 3:box(x-.077+k*.076,1.586,-6.775,.042,.046,.028,tea)
		p.prop("mug",Vector3(x,1.751,-7.092),.127,.6+j,false)
	# Service side of the counter. Leave the blade clear of the cup rack.
	box(-6.867,1.006,-7.013,.721,.026,.45,z.surf("c09863","ash"))
	box(-7.27,1.006,-7.017,.129,.026,.119,board)
	for x in [-7.144,-6.597]:box(x,1.019,-7.013,.015,.003,.443,cedar)
	for n in 3:
		p.tube(Vector3(-7.401,1.011+.036*n,-7.322),.129,.034,linen)
	p.prop("mug",Vector3(-7.387,1.099,-7.322),.099,.42,false)
	# A low cabinet with a pair of cylindrical hot-water urns.
	box(-2.99,.471,-7.106,2.149,.916,.855,tea,"wood")
	box(-2.99,.954,-7.106,2.187,.073,.901,slab)
	for x in [-3.477,-2.655]:
		box(x,1.052,-7.092,.594,.122,.563,ink)
		p.tube(Vector3(x,1.441,-7.103),.244,.667,iron)
		p.tube(Vector3(x,1.781,-7.103),.259,.068,ink)
		p.tube(Vector3(x,1.836,-7.103),.065,.064,brass)
		box(x,1.302,-6.83,.077,.081,.153,brass)
		box(x,1.237,-6.782,.058,.148,.056,ink)
	for x in [-5.93,-4.011]:
		box(x,2.241,-7.519,1.81,.91,.089,cedar)
		box(x,2.241,-7.467,1.723,.824,.037,ink)
		z.windows.print_at(z,p,"lunch" if x< -5. else "coffee",Vector3(x,2.241,-7.44),1.574,.774)
	z.windows.picture(z,p,"trawler",Vector3(-8.166,2.025,-4.66),.993,1.324,PI*.5)
	# Booth and two smaller window tables. The standing point remains clear.
	box(-2.604,.217,-3.67,1.943,.389,.542,cedar,"wood")
	box(-2.604,.454,-3.67,1.987,.102,.576,cloth,"wood")
	box(-2.604,.717,-3.935,2.014,.814,.124,cloth,"wood")
	for n in 5:box(-3.397+n*.396,.828,-3.862,.019,.432,.021,cedar)
	for x in [-2.705,-7.363]:
		var d=-1.688 if x>-6. else -2.775
		p.tube(Vector3(x,.391,d),.092,.729,iron,true)
		p.tube(Vector3(x,.057,d),.332,.07,ink)
		box(x,.788,d,1.314,.078,.8,board,"wood")
		box(x-.08,.832,d,.374,.014,.742,cloth)
		p.prop("mug",Vector3(x+.269,.829,d+.116),.145,.2*x,false)
	p.prop("conference_chair",Vector3(-7.381,.026,-1.815),.942,-.112)
	p.prop("conference_chair",Vector3(-7.624,.026,-3.786),.912,3.012)
	p.prop("wall_clock",Vector3(-1.475,2.24,-3.239),.54,-PI*.5,false)
	task_light(Vector3(-4.72,2.816,-1.833))

func outfitter():
	# Separate corner store. Low front windows and a service lane on the east.
	fascia=tea
	box(0.,-.044,-5.25,14.4,.134,10.5,lino,"stone")
	box(0.,3.462,-5.25,14.689,.263,10.755,z.coating("d5d1c2","perforated"),"stone")
	box(0.,3.651,-5.25,14.83,.118,10.873,ink)
	box(0.,3.772,-5.25,14.881,.127,10.913,snow)
	for s in [-1.,1.]:
		box(s*7.087,1.715,-5.25,.224,3.43,10.5,slab,"stone")
		box(s*6.957,1.628,-5.232,.068,3.21,10.011,plaster)
		strip(s*6.896,-5.216,10.061,tea)
		box(s*7.111,1.64,.019,.093,3.28,.098,iron)
		for h in [.38,1.382,2.72]:box(s*7.111,h,.019,.152,.079,.191,ink)
	pier(-7.065,-6.372,-.12,slab)
	glazing(-6.376,-3.746,-.12,.861,2.475)
	pier(-3.747,-3.436,-.12,slab)
	pier(-1.644,-1.271,-.12,slab)
	glazing(-1.271,2.086,-.12,.868,2.475)
	pier(2.086,2.471,-.12,slab)
	glazing(2.471,6.382,-.12,.868,2.475)
	pier(6.382,7.066,-.12,slab)
	pier(-7.076,3.928,-10.386,slab)
	pier(5.714,7.075,-10.386,slab)
	for span in [[-6.999,3.493],[5.878,6.997]]:
		var x=(span[0]+span[1])*.5
		box(x,1.718,-7.749,span[1]-span[0],3.428,.162,plaster,"stone")
		box(x,.524,-7.641,span[1]-span[0]-.019,.984,.087,paint)
		box(x,1.066,-7.611,span[1]-span[0]-.017,.082,.103,iron)
	box(4.684,2.911,-7.739,2.405,.97,.174,plaster,"stone")
	for x in [3.52,5.852]:box(x,1.206,-7.731,.129,2.42,.234,tea)
	box(4.681,2.426,-7.747,2.411,.115,.237,tea)
	box(4.69,2.712,-7.602,1.573,.335,.093,ink)
	p.sign_text("СКЛАД",Vector3(4.69,2.717,-7.544),.21)
	canopy(0.,2.67,.709,14.429,1.414,tea,"ОХОТА    И    РЫБАЛКА",.665,2.16)
	for s in [-1.,1.]:
		var x=5.777*s
		box(x,3.101,1.408,1.751,.118,.083,brass)
		for i in [-1.,1.]:
			p.strut(Vector3(x+.741,3.092,1.434),Vector3(x+.446,3.097+.17*i,1.443),.064,brass)
	# Shallow counter with a brass cap and a glass display panel.
	box(1.381,.485,-6.014,5.317,.918,.763,cedar,"wood")
	box(1.382,.969,-6.018,5.441,.085,.848,slab,"wood")
	for j in 6:
		var x=-.793+.879*j
		box(x,.508,-5.615,.821,.638,.049,tea)
		box(x,.503,-5.583,.731,.531,.019,ink)
		for k in 3:box(x-.208+.217*k,.331,-5.557,.151,.125+.101*((k+j)%3),.058,brass if j%2 else cloth)
		box(x,.51,-5.514,.756,.534,.031,window)
		box(x,.251,-5.509,.783,.041,.161,brass)
	p.prop("desk_phone",Vector3(1.449,1.015,-6.142),.081,-.34,false)
	for i in 2:
		var d=-1.951-2.209*i
		box(6.121,.308,d,.961,.571,1.935,tea,"metal")
		box(6.121,.6,d,1.039,.067,1.993,board)
		if i==0:p.prop("Box",Vector3(6.04,.634,d),.542,.13,false)
	for x in [-4.57,1.298,5.377]:
		box(x,3.222,-3.873,.405,.195,2.049,ink)
		for side in [-1.,1.]:box(x+side*.108,3.115,-3.873,.099,.049,1.884,glow)
		task_light(Vector3(x,2.74,-3.869))
	p.prop("Metal_cabinet_1",Vector3(-5.526,.03,-9.612),2.001)
	p.prop("Palet_stack",Vector3(-3.276,.034,-8.93),.58)
	p.prop("Box_wood",Vector3(-3.295,.618,-8.923),.786,.13,false)
	for x in [1.098,2.39]:p.prop("Box_wood",Vector3(x,.026,-9.723),.741,.23*x)
	task_light(Vector3(2.2,2.849,-9.021))
	tackle()
	entry(3,tea)
	entry(4,iron)

func tackle():
	# Fishing rods have alternating tip heights, guides and different reels.
	box(-6.301,.19,-3.858,.726,.337,4.267,cedar,"wood")
	box(-6.568,1.261,-3.858,.138,.155,4.168,board)
	for i in 11:
		if i in [2,8]:continue
		var d=-5.693+i*.381
		var top=2.437+.153*(i%4)
		p.strut(Vector3(-6.17,.328,d),Vector3(-6.751,top,d),.034,ink)
		p.strut(Vector3(-6.164,.333,d),Vector3(-6.265,.696,d),.079,board)
		box(-6.199,.823,d,.184,.132,.117,brass)
		for j in 3:
			var v=Vector3(-6.17,.328,d).lerp(Vector3(-6.751,top,d),.438+.242*j)
			box(v.x+.032,v.y,d,.094,.043,.056,trim)
	# A reclaimed skiff rack and an angled toolboard in the cashier's sightline.
	box(1.926,.274,-2.784,2.963,.491,1.247,cedar,"wood")
	for k in 3:
		var x=.98+k*.923
		box(x,.591,-2.789,.835,.177,1.107,tea)
		for i in 4:
			var d=-3.142+.231*i
			box(x,.677,d,.716,.044,.202,[brass,iron,paint,wood][posmod(i+k,4)])
			for j in [-1.,1.]:box(x+j*.217,.707,d,.058,.035,.164,trim)
	box(-4.85,1.649,-7.515,3.468,2.203,.161,cedar)
	box(-4.85,1.649,-7.411,3.321,2.066,.094,paint)
	for j in 5:
		var x=-6.127+.634*j
		box(x,1.76,-7.332,.034,1.481,.092,iron)
		for k in 4:
			if (j+k)%4==0:continue
			var y=2.404-.389*k
			box(x,y,-7.227,.302,.269,.126,trim if j%2==0 else tea)
			box(x,y+.039,-7.158,.212,.071,.033,fascia if j%2==0 else brass)
	p.prop("Metal_cabinet_1",Vector3(-2.274,.03,-7.103),2.048,PI)

func rear_yard():
	box(4.82,2.705,-11.072,3.189,.137,1.287,slab,"metal")
	box(4.82,2.801,-11.072,3.223,.072,1.323,snow)
	for x in [3.573,6.113]:
		p.strut(Vector3(x,2.164,-10.521),Vector3(x,2.639,-11.522),.084,iron)
	box(4.82,2.553,-10.885,.91,.134,.184,lamp)
	p.lamp(Vector3(4.82,2.43,-11.159),"ffba81",4.946,1.7)
	box(-2.634,2.176,-10.544,2.12,.528,.065,tea)
	p.sign_text("ПРИЁМ  ГРУЗА",Vector3(-2.634,2.176,-10.607),.22,"eadcba",PI)
	p.prop("Conditioner",Vector3(-5.213,2.41,-10.748),.642,PI,false)
	p.prop("Ventilation_2",Vector3(1.908,2.671,-10.628),.529,PI,false)
