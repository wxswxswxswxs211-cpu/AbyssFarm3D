extends RefCounted
# Street-facing threshold is (0,0,0). Both buildings can be turned 180
# degrees without changing the hinge, shelves or garage control coordinates.
const Room=preload("res://port_rooms.gd")
const Props=preload("res://coast_props.gd")
const STOCK=Room.STOCK
const BAY_X=7.5
const LIFT=4.04
const SWITCH_OUT=Vector3(4.06,1.38,.22)
const SWITCH_IN=Vector3(4.06,1.38,-.39)
var room=Room.new()
var p
var z
var station
var wall
var corner
var accent
var yellow
var brick
var dark
var white
var steel
var floor_mat
var alarm

static func build(g,parent:Node3D,police:bool)->Node3D:
	var site=new()
	return site.construct(g,parent,police)

func construct(g,parent,police):
	z=g.zone
	station=police
	p=Props.new()
	parent.add_child(p)
	p.name="PoliceOffice" if police else "Firehouse"
	p.setup(z)
	room.medical=police
	room.z=z
	room.p=p
	room.palette()
	room.fascia=z.surf("294b65" if police else "993328","steel")
	room.paint=z.surf("7c969e" if police else "b58d65","plaster")
	brick=z.surf("a4513d","brick")
	wall=z.surf("bcb59e","plaster") if police else brick
	corner=z.surf("a99e87","concrete")
	accent=room.fascia
	yellow=z.surf("c89744","steel")
	dark=room.ink
	white=room.trim
	steel=room.iron
	floor_mat=z.surf("a09a8c","tile") if police else z.surf("827972","concrete")
	alarm=z.surf("c6482f","",true)
	front()
	reception()
	if police:
		precinct()
	else:
		brigade()
		gate(parent)
	p.finish()
	var entry=room.door(parent)
	entry.name="PoliceDoor" if police else "FireDoor"
	return entry

func box(x,y,d,w,h,l,mat,solid:=""):
	p.box(Vector3(x,y,d),Vector3(w,h,l),mat,solid)

func front():
	var r=10. if station else 12.
	var depth=14. if station else 18.
	var right=r if station else 3.6
	var middle=(right-r)*.5
	box(0,-.061,-depth*.5,r*2.,.144,depth,floor_mat,"stone")
	box(middle,4.192,-depth*.5,r+right+.28,.264,depth+.46,corner,"stone")
	box(middle,4.369,-depth*.5,r+right+.322,.094,depth+.48,dark)
	box(middle,4.472,-depth*.5,r+right+.346,.112,depth+.56,room.snow,"stone")
	box(middle,2.03,.12-depth,r+right,4.06,.24,wall,"stone")
	box(-r+.12,2.03,-depth*.5,.24,4.06,depth-.48,wall,"stone")
	if station:box(r-.12,2.03,-depth*.5,.24,4.06,depth-.48,wall,"stone")
	for s in [-1.,1.]:
		if s>0 and not station:
			box(2.2125,2.03,-.113,2.775,4.06,.226,brick,"stone")
			break
		var w=r-.825
		var mid=(r+.825)*.5*s
		box(mid,.537,-.113,w,1.074,.226,wall,"stone")
		box(mid,3.511,-.113,w,1.098,.226,wall,"stone")
		box(mid,.282,.059,w,.564,.122,corner)
		box(mid,.906,.032,w,.126,.068,accent)
		var edge=.825
		for i in 3:
			var x=(3.126 if station else 3.46)+i*(2.453 if station else 3.114)
			var width=1.648 if station else 2.247
			var end=x-width*.5
			box((edge+end)*.5*s,2.018,-.113,end-edge,1.888,.226,wall,"stone")
			room.window_bay(x*s,width)
			edge=x+width*.5
		box((edge+r)*.5*s,2.018,-.113,r-edge,1.888,.226,wall,"stone")
		box((r-.198)*s,2.041,.104,.151,4.098,.145,steel)
		for y in [.58,1.86,3.41]:box((r-.198)*s,y,.104,.208,.079,.211,dark)
	box(0,3.205,-.113,1.65,1.71,.226,wall,"stone")
	for s in [-1.,1.]:
		box(s*.898,1.175,-.061,.146,2.35,.368,accent)
		box(s*1.018,1.244,-.073,.103,2.488,.394,white)
		box(s*1.977,1.303,.18,.329,2.606,.361,corner,"stone")
		for k in 6:box(s*1.977,.419+k*.388,.369,.333,.038,.041,dark)
		p.strut(Vector3(s*1.977,1.901,.267),Vector3(s*1.977,2.612,1.481),.103,steel)
	box(0,2.432,-.072,1.672,.164,.364,accent)
	box(0,2.707,.785,5.60,.214,1.75,corner,"stone")
	box(0,2.862,.785,5.626,.096,1.75,room.snow)
	box(0,2.699,1.673,5.693,.207,.081,accent)
	box(0,2.545,.748,1.201,.089,.219,room.glow)
	p.lamp(Vector3(0,2.398,.728),"ffdaae",6.,2.16)
	box(middle,3.914,.078,r+right+.141,.149,.305,corner)
	box(0.,3.393,.297,6.848,.901,.195,dark)
	box(0.,3.392,.421,6.718,.804,.093,accent)
	for y in [3.043,3.759]:box(0.,y,.479,6.663,.041,.033,yellow if station else white)
	p.sign_text("П О Л И Ц И Я" if station else "ПОЖАРНАЯ  ЧАСТЬ",Vector3(0.,3.388,.507),.529)
	for s in [-1.,1.]:
		box(s*1.432,1.669,.049,.579,.688,.109,accent)
		box(s*1.432,1.929,.126,.493,.036,.046,yellow)
		if s>0:
			p.sign_text("02" if station else "01",Vector3(s*1.432,1.617,.118),.303)
		else:
			for j in 4:box(-1.432,1.784-j*.097,.129,.294 if j%2 else .396,.031,.027,white)
	# Fascia, perimeter pipes and a warm, low lamp at the rear workbench.
	box(middle,1.491,.277-depth,right+r-.483,.083,.071,accent)
	box(middle,.121,.303-depth,right+r-.483,.18,.107,dark)
	box(-r+.272,1.491,-depth*.5,.084,.086,depth-.517,steel)
	box(-r+.281,.15,-depth*.5,.098,.212,depth-.54,dark)
	p.prop("Ventilation_2",Vector3(-r-.041,2.769,-5.6),.831,-PI*.5,false)
	# Enamel and galvanised vents continue around the rear service lane.
	for x in [middle-4.66,middle+4.66]:
		box(x,2.376,-depth-.056,2.087,.992,.136,corner)
		box(x,2.376,-depth-.14,1.931,.851,.082,dark)
		for i in 6:box(x,2.028+i*.132,-depth-.187,1.876,.06,.047,steel)
	for side in [-1.,1.]:
		box((r+.041)*side,.309,-depth*.5,.124,.619,depth,corner)
		box((r+.032)*side,3.56,-depth*.5,.1,.17,depth,accent)
		box((r+.107)*side,1.833,-depth+1.24,.149,3.618,.151,steel)
		for i in 3:box((r+.106)*side,.581+i*1.221,-depth+1.24,.178,.073,.206,dark)
	box(0.,.306,-depth-.039,r*2.,.612,.093,corner)
	box(0.,3.482,-depth-.043,r*2.,.082,.093,steel)

func reception():
	room.counter(-3.214,-5.048,3.469)
	room.counter(3.214 if station else 2.429,-5.048,3.469 if station else 1.855)
	room.counter(0.,-11.,3.92)
	p.prop("desk_phone",Vector3(-4.237,.976,-4.936),.116,.257,false)
	p.prop("paper_stack",Vector3(-3.435,.976,-5.071),.035,-.091,false)
	p.prop("computer_monitor",Vector3(-1.113,.976,-11.125),.413,-.282,false)
	p.prop("computer_keyboard",Vector3(-1.249,.976,-10.703),.027,-.149,false)
	p.prop("conference_chair",Vector3(-.924,.012,-12.029),.924,PI-.351)
	p.prop("conference_chair",Vector3(-3.161,.012,-6.329),.932,PI+.274)
	for d in [-3.623,-10.269]:
		box(0.,3.724,d,2.423,.182,.395,steel)
		for s in [-1.,1.]:
			box(0.,3.59,d+s*.084,2.302,.081,.082,room.glow)
			box(s*1.066,3.931,d,.055,.336,.048,dark)
		room.task_light(Vector3(0.,3.221,d))
	for x in [-7.,2.578]:
		box(x,3.821,-6.861,.092,.091,13.304,steel)
		for j in 4:box(x,3.944,-1.42-j*3.67,.134,.243,.133,steel)
	box(-3.13,2.617,-5.011,2.729,.518,.129,accent)
	for k in [-1.,1.]:box(-3.13+k*1.119,3.46,-5.011,.041,1.204,.051,steel)
	p.sign_text("ДЕЖУРНЫЙ" if station else "ДИСПЕТЧЕР",Vector3(-3.13,2.617,-4.916),.29)

func precinct():
	# Concrete cornice and the precinct radio mast.
	box(0,4.647,-.349,7.34,.669,.662,corner)
	box(0,5.009,-.349,7.583,.119,.861,dark)
	box(0,5.123,-.349,7.618,.121,.885,room.snow)
	box(0,4.672,.013,6.793,.469,.099,accent)
	p.sign_text("ПРИМОРСКИЙ  ОТДЕЛ",Vector3(0,4.677,.086),.292)
	for s in [-1.,1.]:
		for j in 3:
			var x=(3.126+j*2.453)*s
			box(x,3.382,.084,1.715,.299,.132,corner)
			for i in 5:box(x+.286*(i-2),3.384,.164,.157,.185,.033,accent)
		box(s*6.66,4.671,-9.267,1.1,.664,1.233,wall)
		box(s*6.66,5.072,-9.267,1.253,.151,1.439,steel)
	box(-5.749,7.741,-4.773,.091,6.794,.092,steel)
	for i in 5:box(-5.749,9.208+.413*i,-4.773,2.348-i*.312,.054,.064,steel)
	for s in [-1.,1.]:
		p.strut(Vector3(-5.749,8.56,-4.773),Vector3(-5.749+3.536*s,4.389,-5.33),.029,dark)
	box(-5.749,11.216,-4.773,.147,.18,.147,alarm)
	# Secure records room, with an open section at the left for access.
	box(-5.38,.494,-10.276,.17,.962,6.838,corner,"stone")
	box(-5.38,2.451,-10.276,.111,2.951,6.838,room.window,"glass")
	for i in 27:box(-5.388,2.451,-6.955-i*.257,.119,2.95,.044,steel)
	for y in [.982,2.51,3.91]:box(-5.384,y,-10.276,.174,.083,6.838,steel)
	box(-6.642,1.913,-6.884,2.526,3.806,.082,room.window,"glass")
	for y in [.13,1.633,3.69]:box(-6.642,y,-6.832,2.541,.101,.14,steel)
	for k in 14:box(-5.478-k*.18,1.904,-6.815,.046,3.838,.059,steel)
	for i in 2:p.prop("Metal_cabinet_1",Vector3(-6.58-1.757*i,.011,-13.328),1.939)
	for i in 4:
		box(-4.039,1.663+.312*i,-13.594,2.052,.291,.176,accent)
		for k in 5:box(-4.871+.41*k,1.658+.312*i,-13.466,.23,.108,.039,white)
	p.sign_text("АРХИВ",Vector3(-6.719,3.122,-6.743),.37)
	for i in 4:p.prop("conference_chair",Vector3(-9.038,.011,-1.443-i*1.245),1.006,PI*.5)
	# Route board behind the dispatch counter with pinned interview slips.
	box(0.,2.426,-13.638,4.914,2.202,.187,room.wood)
	box(0.,2.434,-13.526,4.718,2.032,.058,room.plaster)
	for j in 6:
		box(-1.813+j*.675,2.416,-13.482,.023,1.936,.029,steel)
		box(0.,1.614+j*.306,-13.478,4.534,.024,.029,steel)
	for k in 4:
		p.strut(Vector3(-2.099+k,2.427+.488*sin(k),-13.445),Vector3(-1.099+k,2.427+.488*sin(k+1),-13.445),.079,accent)
		box(-1.099+k,2.427+.488*sin(k+1),-13.388,.143,.147,.074,room.rust)
	p.prop("wall_clock",Vector3(3.293,2.692,-13.642),.533)
	for x in [5.44,7.538]:
		p.prop("file_cabinet_large_open",Vector3(x,.011,-13.11),.961,PI)
		box(x,2.253,-13.653,1.898,1.802,.16,dark)
		for k in 3:
			box(x-.591+.598*k,2.338,-13.531,.514,1.213,.093,room.plaster)
			for i in 7:box(x-.591+.598*k,1.934+.129*i,-13.458,.361,.049,.04,steel)
	for i in 2:
		p.prop("conference_chair",Vector3(5.267+2.339*i,.011,-8.625),1.045,(-1 if i else 1)*PI*.5)
	room.counter(6.46,-8.647,1.31)
	p.prop("circular_desklamp",Vector3(6.697,.976,-8.751),.47,.77,false)
	room.task_light(Vector3(6.38,3.496,-8.55))
	box(6.378,3.926,-8.619,1.233,.221,.216,room.glow)
	box(9.672,1.5,-6.949,.153,2.983,13.481,room.paint)
	for k in 3:
		box(7.794,.582,-1.58-k*.995,.721,.982,.763,room.wood,"wood")
		box(7.794,1.093,-1.58-k*.995,.811,.09,.851,steel)

func brigade():
	# Full-height engine bay and the passage through to the watch room.
	box(11.88,4.136,-9.,.24,8.272,18.,brick,"stone")
	box(7.62,4.136,-17.88,8.28,8.272,.24,brick,"stone")
	for d in [-3.128,-13.952]:
		var span=6.256 if d> -8. else 8.096
		box(3.6,4.136,d,.259,8.272,span,brick,"stone")
		box(3.458,1.314,d,.053,2.617,span,room.plaster)
		box(3.758,1.67,d,.069,3.324,span,corner)
		box(3.79,3.331,d,.104,.173,span,white)
		box(3.781,.322,d,.08,.626,span,dark)
	box(11.714,1.649,-9.,.103,3.282,17.548,corner)
	box(11.683,3.268,-9.,.132,.161,17.548,white)
	box(7.687,1.158,-17.724,8.021,2.296,.081,corner)
	for side in [-1.,1.]:
		var x=7.68+side*4.014
		for i in 3:
			var d=-3.616-i*5.319
			box(x,5.91,d,.154,1.728,3.801,steel)
			for k in 5:box(x-side*.105,5.91,d-.696*(k-2),.091,1.515,.588,dark)
			box(x-side*.142,6.141,d,.108,.09,3.745,white)
	box(3.6,5.736,-8.08,.259,5.072,3.648,brick,"stone")
	box(3.446,3.606,-8.08,.093,.551,2.66,accent)
	p.sign_text("ГАРАЖ",Vector3(3.384,3.61,-8.08),.327,"e8ddc7",-PI*.5)
	for x in [4.05,11.13]:
		var w=.9 if x<6. else 1.26
		box(x,4.136,-.12,w,8.272,.238,brick,"stone")
		box(x,2.51,.063,w*.68,5.02,.163,corner)
		for i in 5:box(x,.224+i*.493,.166,w*.725,.189,.046,accent)
	# The lift moves between an outer parapet and the interior lintel.
	box(7.5,6.136,-.305,6.,4.272,.212,brick,"stone")
	box(7.5,6.162,.302,6.313,4.221,.188,brick)
	box(7.826,8.38,-8.91,8.958,.216,18.712,steel,"metal")
	box(7.826,8.524,-8.91,9.031,.107,18.776,room.snow)
	box(7.5,4.316,.426,6.91,.312,.27,corner)
	box(7.5,5.017,.425,6.52,.993,.181,accent)
	p.sign_text("Ч А С Т Ь   0 7",Vector3(7.5,5.026,.562),.487)
	for i in 5:
		var x=4.936+i*1.287
		box(x,6.797,.412,1.143,1.824,.149,white)
		for k in 3:box(x,6.257+k*.548,.502,1.043,.451,.05,dark)
	for x in [4.416,10.584]:
		box(x,2.021,.192,.146,4.043,.181,steel)
		box(x,4.577,.531,.277,.231,.223,alarm)
		box(x,4.789,.541,.363,.193,.278,steel)
	# Both switch boxes have a clear eye ray from the appropriate side.
	for sign in [-1.,1.]:
		var pos=SWITCH_OUT if sign>0 else SWITCH_IN
		p.box(pos+Vector3(0.,0.,-.071*sign),Vector3(.341,.635,.126),yellow)
		for k in 2:p.box(pos+Vector3(0.,.178-.278*k,.001*sign),Vector3(.157,.128,.027),accent if k else dark)
	# Hazard lines and inspection pit cover in the clear vehicle lane.
	for s in [-1.,1.]:
		box(7.5+s*2.259,.019,-8.783,.109,.014,17.228,yellow)
		box(7.5+s*.882,.038,-9.421,.098,.034,7.91,dark)
	for i in 22:box(7.5,.027,-5.728-i*.352,1.719,.026,.325,steel if i%3 else dark)
	for i in 4:
		var d=-1.443-i*4.372
		box(7.68,7.79,d,8.218,.474,.158,steel)
		box(7.68,7.512,d,8.211,.133,.314,dark)
		box(7.68,7.237,d,2.341,.111,.282,room.glow)
		if i%2==0:room.task_light(Vector3(7.68,4.37,d))
		for s in [-1.,1.]:
			p.strut(Vector3(7.68+s*3.941,5.774,d),Vector3(7.68+s*2.16,7.592,d),.18,steel)
	# Fixed ladder, sectional hose reels and wall-mounted piping.
	for y in [2.187,2.776]:box(11.437,y,-5.778,.096,.095,8.638,yellow)
	for j in 21:box(11.412,2.479,-1.644-j*.41,.093,.597,.077,white)
	for j in 3:
		var d=-3.415-j*3.023
		p.tube(Vector3(11.373,1.057,d),.617,.696,dark,false,Vector3.RIGHT)
		for i in 4:p.tube(Vector3(11.124+i*.148,1.057,d),.637,.131,room.rust,false,Vector3.RIGHT)
		p.tube(Vector3(11.003,1.057,d),.691,.074,accent,false,Vector3.RIGHT)
		p.tube(Vector3(10.959,1.057,d),.335,.072,white,false,Vector3.RIGHT)
		box(11.331,.297,d,.782,.569,1.224,steel,"metal")
		p.block(Vector3(11.331,1.121,d),Vector3(.786,1.058,1.148))
	for x in [4.071,4.418]:
		box(x,4.758,-8.96,.166,.165,17.473,accent)
		for i in 4:box(x,4.832,-1.224-4.52*i,.269,.314,.171,steel)
	for i in 5:p.prop("Metal_cabinet_1",Vector3(4.687+i*1.427,.011,-17.317),1.644)
	box(7.503,3.097,-17.576,5.709,.774,.151,accent)
	p.sign_text("ВЫЕЗД  НЕ  ЗАНИМАТЬ",Vector3(7.503,3.092,-17.474),.399)
	for j in 4:
		p.prop("Metal_cabinet_1",Vector3(-11.302,.011,-3.102-j*1.894),2.044,PI*.5)
		p.prop("Box_wood",Vector3(-8.613+j*1.116,.012,-15.808),.897,j*.032)
	p.prop("armchair_red",Vector3(-6.97,.012,-8.548),1.078,-.804)
	p.prop("armchair_red",Vector3(-9.771,.012,-10.48),1.052,PI*.62)
	p.prop("wall_clock",Vector3(-1.238,2.813,-17.564),.724)
	for k in 3:
		var x=-9.859+k*2.632
		box(x,2.396,-17.628,2.403,1.583,.128,room.plaster)
		box(x,2.869,-17.524,2.038,.324,.133,accent)
		for j in 6:box(x,1.894+j*.133,-17.539,1.361 if j%3 else 1.753,.035,.091,steel)
	for i in 3:
		box(-2.706+i*1.351,1.521,-17.626,1.331,2.981,.127,corner)
		box(-2.706+i*1.351,1.438,-17.551,.911,1.398,.119,steel)
		for k in 4:
			for n in 3:
				var mat=alarm if k==i+n else dark
				box(-2.953+i*1.351+n*.246,1.043+.261*k,-17.453,.119,.089,.086,mat)
	box(-1.393,3.271,-17.55,4.193,.439,.148,accent)
	p.sign_text("СВЯЗЬ",Vector3(-1.393,3.27,-17.439),.31)
	room.task_light(Vector3(-6.721,3.328,-13.855))
	box(-6.721,3.804,-13.855,2.065,.221,.327,room.glow)
	box(-8.161,4.697,-13.862,1.142,.814,1.141,brick)
	box(-8.161,5.17,-13.862,1.338,.139,1.336,steel)
	p.tube(Vector3(-8.161,6.43,-13.862),.34,2.487,dark)
	p.tube(Vector3(-8.161,7.73,-13.862),.453,.231,accent)

func gate(parent):
	var body=StaticBody3D.new()
	parent.add_child(body)
	body.name="GarageGate"
	body.position=Vector3(BAY_X,0,0)
	body.set_meta("surface","metal")
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(5.99,3.994,.135)
	shape.position.y=2.005
	body.add_child(shape)
	var panel=Props.new()
	body.add_child(panel)
	panel.setup(z)
	panel.box(Vector3(0.,2.004,0.),shape.shape.size,dark)
	for s in [-1.,1.]:
		for i in 12:
			panel.box(Vector3(0.,.172+i*.333,.077*s),Vector3(5.958,.309,.051),white if i in [3,4] else accent)
		for x in [-2.401,-1.203,0.,1.203,2.401]:
			panel.box(Vector3(x,2.502,.111*s),Vector3(1.068,.501,.032),steel)
			panel.box(Vector3(x,2.502,.134*s),Vector3(.957,.394,.021),dark)
		panel.box(Vector3(0.,.776,.139*s),Vector3(.908,.074,.093),steel)
	panel.finish()
