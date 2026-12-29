extends "res://port_rooms.gd"
# A rural first-aid post. Local -Z is indoors. The door and three table
# tops use the port conventions, while the stove belongs to the life cycle.
var boards
var roof
var brick
var blanket
var lamp_glass
const SEAT=Vector3(5.375,.49,-10.91)

static func construct(g,unit)->Node3D:
	var room=new()
	room.medical=true;room.z=g.zone
	room.p=Props.new()
	room.p.name="CedarAidPost"
	unit.add_child(room.p);room.p.setup(g.zone)
	room.palette()
	room.boards=g.zone.surf("84958a","wood")
	room.fascia=g.zone.surf("3c6463","wood")
	room.roof=g.zone.surf("545953","roof")
	room.brick=g.zone.surf("995b45","brick")
	room.blanket=g.zone.surf("758581","cloth")
	room.lamp_glass=g.zone.surf("ffce8a","",true)
	room.timber_shell()
	room.ridge()
	room.porch()
	room.dispensary()
	room.p.finish()
	return room.door(unit)

func timber_shell():
	box(0.,-.061,-6.,18.,.144,12.,z.surf("ac9c80","wood"),"wood")
	box(0.,3.74,-6.,18.,.18,12.,plaster,"wood")
	box(0.,1.825,-11.89,17.56,3.65,.22,boards,"wood")
	box(0.,2.378,-11.747,17.56,2.542,.06,plaster)
	box(0.,.562,-11.743,17.56,1.1,.074,paint)
	box(0.,1.12,-11.7,17.56,.07,.041,fascia)
	for s in [-1.,1.]:
		box(s*8.89,1.825,-6.,.22,3.65,12.,boards,"wood")
		box(s*8.743,2.378,-6.,.07,2.542,11.56,plaster)
		box(s*8.737,.562,-6.,.08,1.1,11.56,paint)
		box(s*8.684,1.12,-6.,.06,.074,11.56,fascia)
		box(s*8.657,.081,-6.,.091,.139,11.56,ink)
		box(s*4.8025,.46,-.11,7.955,.92,.22,boards,"wood")
		box(s*4.8025,3.165,-.11,7.955,.97,.22,boards,"wood")
		box(s*4.8025,.238,.039,7.955,.476,.083,slab)
		for span in [[.825,2.18],[4.22,5.62],[7.66,8.78]]:
			box(s*(span[0]+span[1])*.5,1.8,-.11,span[1]-span[0],1.76,.22,boards,"wood")
		for x in [3.2,6.64]:casement(x*s)
		for k in 18:
			var y=.216+k*.194
			box(s*9.014,y,-6.,.042,.025,11.92,fascia)
			if (y>.51 and y<.85) or y>2.81:box(s*4.8025,y,.011,7.95,.025,.031,fascia)
		box(8.892*s,1.848,.037,.227,3.696,.181,trim)
		box(8.461*s,1.823,.14,.134,3.64,.134,rust)
		for y in [.51,2.14,3.39]:box(8.461*s,y,.162,.209,.072,.145,iron)
		p.strut(Vector3(8.461*s,.251,.14),Vector3(8.461*s,.085,.435),.127,rust)
	box(0.,3.,-.11,1.65,1.3,.22,boards,"wood")
	for j in 17:box(0.,.221+.199*j,-12.012,17.948,.028,.04,fascia)

func casement(x):
	box(x,1.8,-.127,2.04,1.76,.026,window,"glass")
	for side in [-1.,1.]:
		box(x+side*1.035,1.8,-.061,.136,1.936,.353,trim)
		box(x+side*1.126,1.808,.069,.062,1.915,.103,fascia)
		box(x+side*.355,1.8,-.097,.062,1.747,.19,trim)
	for y in [.935,2.17,2.665]:box(x,y,-.094,2.06,.078,.224,trim)
	box(x,.863,-.024,2.414,.099,.49,trim)
	box(x,2.784,.05,2.449,.168,.174,fascia)
	box(x,2.887,.058,2.524,.053,.215,trim)
	for k in range(-3,4):box(x+.302*k,2.797,.15,.084,.079,.054,trim)
	# Short inside privacy blinds, leaving the upper panes transparent.
	box(x,1.247,-.229,1.944,.526,.012,blanket)
	for k in 11:box(x-.889+.176*k,1.247,-.242,.029,.528,.023,boards)

func ridge():
	# Folded sheet roof and matching seasonal snow caps share the slope.
	for side in [-1.,1.]:
		var run=6.54
		var rise=2.55
		var centre=Vector3(0.,5.057,-6.+side*run*.5)
		var frame=Basis(Vector3.RIGHT,side*atan2(rise,run))
		var slope=Vector2(run,rise).length()
		for layer in [[roof,.0,.154],[snow,.125,.099]]:
			var panel=frame.scaled_local(Vector3(18.98,layer[2],slope+.029))
			p.bucket(layer[0]).append(Transform3D(panel,centre+frame.y*layer[1]))
		for i in 24:
			var rib=frame.scaled_local(Vector3(.061,.084,slope))
			p.bucket(iron).append(Transform3D(rib,centre+frame.y*.078+Vector3.RIGHT*(-9.315+i*.81)))
		box(0.,3.694,-6.+6.496*side,19.02,.155,.153,iron)
		for i in 19:
			var y=3.839+i*.131
			box(9.016*side,y,-6.,.102,.131,(6.343-y)*5.13,boards if i%3 else wood)
		for s in [-1.,1.]:
			p.strut(Vector3(side*9.235,6.325,-6.),Vector3(side*9.235,3.737,-6.+s*6.54),.173,trim)
		box(9.081*side,4.83,-6.,.047,.75,1.18,ink)
		for k in 5:box(9.117*side,4.518+k*.151,-6.,.069,.054,1.223,iron)
	box(0.,6.414,-6.,19.08,.163,.327,iron)
	box(5.,6.481,-6.,.698,1.514,.686,brick)
	box(5.,7.254,-6.,.857,.148,.838,slab)
	box(5.,7.359,-6.,.88,.079,.86,snow)
	box(5.,7.486,-6.,.456,.339,.444,ink)
	box(5.,7.701,-6.,.711,.099,.696,iron)
	# TV aerial over the treatment room.
	box(-6.42,7.031,-5.699,.058,2.447,.058,iron)
	box(-6.42,8.249,-5.699,1.755,.058,.058,iron)
	for i in 5:box(-7.257+i*.418,8.299,-5.699,.051,.047,1.09-i*.152,ink)

func porch():
	for s in [-1.,1.]:
		box(.902*s,1.175,-.034,.154,2.35,.392,fascia)
		box(1.017*s,1.196,.102,.065,2.394,.125,trim)
		p.strut(Vector3(2.607*s,1.975,.063),Vector3(2.607*s,2.579,1.419),.095,wood)
		box(2.607*s,2.51,.766,.099,.109,1.499,wood)
	box(0.,2.413,-.054,2.071,.126,.313,fascia)
	box(0.,2.647,.83,5.6,.146,1.66,roof,"metal")
	box(0.,2.765,.83,5.594,.094,1.654,snow)
	box(0.,2.624,1.625,5.614,.188,.1,trim)
	box(0.,2.526,.885,.745,.095,.226,lamp_glass)
	p.lamp(Vector3(0.,2.364,.856),"ffce8a",6.6,1.9)
	box(0.,3.23,.139,5.782,.862,.237,trim)
	box(0.,3.23,.267,5.676,.748,.061,fascia)
	p.sign_text("М Е Д П У Н К Т",Vector3(.394,3.226,.32),.526)
	for size in [Vector3(.582,.185,.079),Vector3(.185,.588,.084)]:
		p.box(Vector3(-2.262,3.23,.323),size,glow)
	box(-1.561,1.62,.063,.818,.573,.114,ink)
	p.sign_text("08",Vector3(-1.561,1.62,.135),.408)
	box(1.528,1.64,.045,.759,.881,.082,wood)
	box(1.528,1.64,.098,.676,.805,.031,plaster)
	p.sign_text("ПРИЁМ",Vector3(1.528,1.866,.122),.157,"3b514a")
	p.sign_text("8–18",Vector3(1.528,1.618,.122),.185,"3b514a")
	for k in 3:box(1.528,1.441-k*.058,.126,.384+.074*(k%2),.017,.019,ink)
	# The low rack sits under the sill, away from both door leaves.
	p.block(Vector3(-6.71,.426,.644),Vector3(2.15,.851,.923),"wood")
	box(-6.71,.126,.644,2.134,.143,.887,wood)
	for s in [-1.,1.]:box(-6.71+s*1.019,.445,.643,.088,.791,.884,iron)
	for j in 4:
		for k in (11-j):
			var x=-7.561+.169*k+.0845*j
			var d=.571+.048*sin(j*5.23+k*22.98)
			box(x,.285+.158*j,d,.163,.149,.753,wood)
			box(x,.285+.158*j,d+.381,.145,.137,.026,trim if (k+j)%3 else slab)
	box(6.71,1.074,1.06,.152,2.148,.137,wood,"wood")
	box(6.71,1.875,1.064,1.693,.742,.114,ink,"wood")
	box(6.71,1.875,1.141,1.607,.666,.058,fascia)
	box(6.71,2.299,1.062,1.835,.084,.341,roof)
	box(6.71,2.37,1.062,1.824,.067,.337,snow)
	p.sign_text("←  АЗС",Vector3(6.71,1.986,1.19),.247)
	p.sign_text("500 м",Vector3(6.71,1.727,1.19),.162)

func dispensary():
	# The east bay stays open for the independent stove and its seating.
	for d in [-4.85,-7.85]:
		counter(-3.697,d,2.798)
		for s in [-1.,1.]:box(-3.697+s*.933,3.174,d,.032,.937,.032,iron)
		box(-3.697,2.583,d,2.788,.488,.092,fascia)
		box(-3.697,2.353,d+.028,2.806,.044,.071,trim)
		p.sign_text("ПРИЁМ" if d> -5. else "ПЕРЕВЯЗКА",Vector3(-3.697,2.588,d+.059),.255)
		box(-3.697,2.27,d,1.255,.066,.149,glow)
		task_light(Vector3(-3.31,2.167,d+.226))
	counter(0.,-10.85,3.786)
	box(0.,2.675,-11.637,3.168,.55,.092,fascia)
	p.sign_text("АПТЕКА",Vector3(0.,2.685,-11.568),.351)
	box(0.,1.787,-11.585,3.068,1.12,.16,wood)
	for k in 8:box(0.,1.322+k*.129,-11.489,2.934,.108,.049,boards)
	box(0.,1.446,-11.422,1.17,.443,.104,ink)
	box(0.,1.193,-11.352,1.288,.089,.252,trim)
	task_light(Vector3(.24,3.03,-9.863))
	p.prop("desk_phone",Vector3(-4.469,.976,-4.952),.143,-.256,false)
	p.prop("paper_stack",Vector3(-4.013,.976,-4.637),.061,.148,false)
	p.prop("circular_desklamp",Vector3(-4.498,.976,-7.921),.521,.267,false)
	p.prop("paper_stack",Vector3(1.251,.976,-10.922),.055,.138,false)
	p.prop("wall_clock",Vector3(2.503,2.353,-11.654),.461,0.,false)
	p.prop("Metal_cabinet_1",Vector3(-4.406,.013,-11.181),1.919)
	p.prop("file_cabinet_large_open",Vector3(-3.367,.013,-11.071),1.062,PI)
	# Examination couch and sliding curtain on the west side.
	box(-7.027,.711,-8.942,2.24,.137,.912,iron)
	box(-7.027,.838,-8.942,2.204,.176,.878,blanket)
	box(-7.791,.997,-8.942,.523,.151,.812,plaster)
	for s in [-1.,1.]:box(-7.027+s*.979,.329,-8.942,.091,.641,.804,iron)
	p.block(Vector3(-7.027,.467,-8.942),Vector3(2.24,.916,.912))
	box(-7.069,2.421,-7.677,3.05,.051,.051,iron)
	for x in [-8.389,-5.688]:box(x,3.018,-7.677,.031,1.233,.031,iron)
	for i in 12:box(-8.43+.142*i,1.454,-7.677+.045*(i%2),.148,1.819,.048,blanket if i%2 else paint)
	p.block(Vector3(-7.651,1.443,-7.674),Vector3(1.725,1.859,.099),"wood")
	for j in 3:
		var d=-2.009-j*3.89
		box(0.,3.495,d,1.682,.221,.322,iron)
		box(0.,3.337,d,1.603,.098,.248,glow if j!=1 else trim)
	box(5.466,2.739,-11.597,3.253,.53,.083,rust)
	p.sign_text("ОБОГРЕВ",Vector3(5.466,2.743,-11.537),.337)
	waiting_corner()

func waiting_corner():
	# One clear seat below the warming-room sign. The folded wool stays at
	# the right end. Separate seat and back volumes leave the leg space free.
	var x=SEAT.x
	var d=SEAT.z
	for i in 4:
		box(x,.455,d-.21+.14*i,3.254,.07,.134,wood if i!=1 else boards)
	for i in 3:
		box(x,.598+.146*i,d-.308,3.253,.135,.064,boards if i==2 else wood)
	for side in [-1.,1.]:
		var support=x+1.332*side
		box(support,.41,d,.087,.067,.65,iron)
		box(support,.212,d+.217,.072,.4,.084,iron)
		box(support,.501,d-.359,.077,.978,.071,iron)
		for j in 3:box(support,.593+.146*j,d-.269,.027,.031,.016,ink)
	p.block(Vector3(x,.251,d),Vector3(3.254,.478,.574),"wood")
	p.block(Vector3(x,.73,d-.33),Vector3(3.254,.51,.12),"wood")
	for i in 3:
		var dz=d+.011*i
		var dx=x+1.092-.014*i
		var y=.525+.071*i
		box(dx,y,dz,.779-.022*i,.069,.469,blanket)
		box(dx,y,dz+.24,.647,.032,.018,ink)
		for s in [-1.,1.]:
			box(dx+s*.279,y,dz+.252,.04,.066,.015,trim)
			if i==2:box(dx+s*.279,y+.038,dz,.04,.01,.492,trim)
	p.block(Vector3(x+1.077,.598,d+.011),Vector3(.797,.216,.508),"cloth")
	# A row of pegs, a lost door key and a faded vaccination notice.
	box(6.514,1.879,-11.647,1.693,.181,.087,wood)
	for i in 4:
		var px=5.898+.409*i
		box(px,1.843,-11.506,.036,.035,.19,iron)
		box(px,1.896,-11.427,.041,.1,.038,iron)
	box(6.716,1.687,-11.509,.018,.313,.021,iron)
	box(6.716,1.513,-11.496,.167,.163,.044,rust)
	p.sign_text("3",Vector3(6.716,1.513,-11.463),.12)
	box(4.269,1.823,-11.639,2.186,1.013,.089,wood)
	box(4.269,1.823,-11.584,2.036,.907,.032,ink)
	for i in 3:
		var px=3.608+i*.659
		var y=1.826-.057*(i%2)
		box(px,y,-11.556,.554,.753,.018,plaster if i!=1 else trim)
		box(px,y+.281,-11.537,.476,.102,.023,rust if i==2 else fascia)
		for k in 5:
			box(px,y+.108-.085*k,-11.536,.348+.089*((i+k)%2),.022,.015,iron)
		box(px,y+.344,-11.525,.035,.031,.026,rust)
	box(5.466,3.192,-11.531,1.338,.148,.318,iron)
	box(5.466,3.132,-11.386,1.132,.113,.166,lamp_glass)
	task_light(Vector3(5.466,2.967,-10.138))
	# Twin supply/return pipes turn into the adjacent wall. A cast-iron
	# radiator below the chart is unlit and not an additional heat source.
	for y in [.235,.814]:
		box(6.144,y,-11.547,4.376,.069,.068,iron)
		box(8.332,y,-8.714,.07,.067,5.738,iron)
		for z0 in [-10.715,-9.27,-6.761]:
			box(8.488,y,z0,.379,.113,.081,rust)
	box(8.332,1.837,-5.875,.076,3.626,.079,iron)
	box(8.334,1.468,-5.876,.137,.24,.148,rust)
	box(8.183,1.468,-5.87,.175,.057,.058,iron)
	box(8.067,1.468,-5.87,.069,.261,.067,rust)
	for i in 13:
		box(8.308,.523,-8.934+i*.148,.272,.74,.099,paint if i!=3 else iron)
	p.block(Vector3(8.314,.503,-8.063),Vector3(.318,.812,1.913))
	box(8.639,2.104,-8.031,.086,1.579,1.26,wood)
	box(8.58,2.104,-8.031,.046,1.455,1.126,plaster)
	p.sign_text("ЗРЕНИЕ",Vector3(8.536,2.697,-8.031),.119,"773d2a",-PI*.5)
	for i in 5:
		p.sign_text(["Ш Б","М Н К","Ы М Б Ш","Б К Ш М Н","Н Ш Ы К Б М"][i],Vector3(8.54,2.416-i*.214,-8.031),.221-.035*i,"282d27",-PI*.5)
