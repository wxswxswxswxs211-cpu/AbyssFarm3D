extends "res://port_rooms.gd"
# A clear central lane connects triage, treatment and the pharmacy.
# Door and item positions stay compatible with the ambulance route.
const DELIVERY=Vector3(-2.685,.978,-5.32)
const SUPPLIES=[Vector3(2.69,.978,-5.32),Vector3(-2.69,.978,-11.65),Vector3(2.69,.978,-16.25)]
var glass
var red
var chalk
var enamel
var tile
var fabric
var lightglass

static func construct(g,unit):
	var ward=new()
	ward.z=g.zone;ward.medical=true
	ward.p=Props.new()
	unit.add_child(ward.p)
	ward.p.name="EmergencyWard";ward.p.setup(g.zone)
	ward.palette()
	ward.red=g.zone.coating("9d4736")
	ward.glass=g.zone.coating("313c40")
	ward.chalk=g.zone.coating("e4e1d2","linen")
	ward.enamel=g.zone.coating("d5d7cc")
	ward.tile=g.zone.coating("b8b8a9","lino")
	ward.fabric=g.zone.coating("698883","linen")
	ward.lightglass=g.zone.surf("efcd8c","",true)
	ward.shell()
	ward.front()
	ward.ward_floor()
	ward.p.finish()
	return ward.door(unit)

func shell():
	box(0.,-.062,-12.,38.,.146,24.,tile,"stone")
	box(0.,3.8,-12.,38.14,.3,24.1,z.coating("d5d4ca","perforated"),"stone")
	box(0.,1.825,-23.87,37.61,3.65,.26,siding,"stone")
	box(0.,.688,-23.695,37.52,1.37,.117,paint)
	for side in [-1.,1.]:
		box(side*18.89,1.825,-12.,.22,3.65,24.,siding,"stone")
		box(side*18.745,.68,-12.,.092,1.34,23.47,paint)
		box(side*18.666,1.37,-12.,.087,.088,23.41,fascia)
		box(side*18.663,.117,-12.,.083,.178,23.42,ink)
		box(side*9.796,.437,-.112,17.942,.874,.222,siding,"stone")
		box(side*9.796,3.206,-.112,17.942,.888,.222,siding,"stone")
		box(side*9.796,.346,.032,17.942,.683,.092,slab)
		for i in 5:
			var x=1.175+3.56*i
			box(side*x,1.818,-.111,.7,1.888,.222,siding,"stone")
			window_bay(side*(x+1.78),2.86)
		box(side*18.281,1.818,-.111,.952,1.888,.222,siding,"stone")
		for i in 5:
			var d=-2.67-4.51*i
			box(side*19.03,5.75,d,.157,11.48,.15,iron)
			box(side*19.024,2.05,d+1.5,.164,3.121,2.413,slab)
			for j in 3:
				box(side*19.029,5.34+j*3.23,d-1.5,.13,1.86,2.66,glass)
				box(side*19.127,4.413+j*3.23,d-1.5,.279,.109,2.76,trim)
				box(side*19.117,5.34+j*3.23,d-1.5,.061,1.887,.064,trim)
	box(0.,3.,-.106,1.65,1.3,.212,siding,"stone")
	box(0.,8.59,-12.,37.97,9.29,23.982,siding,"stone")
	for i in 3:
		var y=5.46+i*3.19
		box(0.,y-1.41,.056,38.1,.273,.183,slab)
		for j in 12:
			var x=-16.995+j*3.09
			for s in [-1.,1.]:
				var d=-12.+s*12.02
				box(x,y,d,2.147,1.887,.129,iron)
				var lit=(i*13+j*5+int(s))%17==3
				box(x,y,d+s*.072,1.99,1.733,.039,lightglass if lit else glass)
				box(x,y+.425,d+s*.103,2.035,.067,.033,trim)
				box(x-.253,y,d+s*.108,.071,1.77,.042,trim)
				box(x,y-.985,d+s*.134,2.32,.097,.412,slab)
				if j%3==i and not lit:box(x+.285,y-.222,d+s*.098,1.273,1.219,.014,ink)
			if (i+j)%7==1:
				box(x+.279,y-1.29,.21,.795,.55,.483,iron)
				for n in 4:box(x+.265,y-1.45+n*.098,.465,.634,.042,.04,ink)
	for i in 5:
		var x=-18.62+i*9.31
		if absf(x)<1.:continue
		box(x,6.62,.176,.212,13.19,.234,rust)
		for j in 6:box(x,1.872+j*2.075,.199,.267,.109,.26,iron)
	box(0.,13.394,-12.,38.65,.342,24.77,iron)
	box(0.,13.627,-12.,38.67,.132,24.79,snow)
	for x in [-11.,7.]:
		box(x,14.586,-10.5,4.3,1.92,7.1,slab)
		box(x,15.602,-10.5,4.54,.157,7.34,iron)
		for i in 6:box(x,14.074+.184*i,-6.902,3.472,.087,.168,ink)
	# A steel roof sign with painted returns and opaque stanchions.
	for x in [-7.1,-3.55,0.,3.55,7.1]:
		box(x,14.722,-.57,.139,2.23,.145,iron)
		p.strut(Vector3(x,15.39,-.54),Vector3(x,13.684,-2.44),.093,iron)
	box(0.,14.983,-.395,16.4,1.91,.29,red)
	p.sign_text("Б О Л Ь Н И Ц А",Vector3(0.,14.97,-.234),1.241,"f2e3c1")

func front():
	box(0.,3.64,.87,9.54,.346,2.03,ink,"metal")
	box(0.,3.785,1.905,9.66,.775,.153,fascia)
	box(0.,4.213,1.002,9.736,.123,2.06,snow)
	p.sign_text("ПРИЁМНЫЙ   ПОКОЙ",Vector3(0.,3.788,1.998),.43)
	for s in [-1.,1.]:
		box(4.445*s,1.758,1.354,.317,3.507,.358,slab,"stone")
		for y in [.381,.713,.999]:box(4.445*s,y,1.354,.331,.145,.374,red)
		box(1.525*s,3.439,.842,1.721,.07,.18,glow)
		box(.882*s,1.222,.084,.103,2.436,.173,iron)
		box(1.362*s,1.754,.097,.636,.708,.128,fascia)
		p.sign_text("03",Vector3(1.362*s,1.75,.169),.295)
		box(3.57*s,1.56,1.999,1.056,1.018,.138,red)
		p.sign_text("03",Vector3(3.57*s,1.56,2.08),.427)
		box(3.53*s,2.577,1.835,.078,1.64,.075,iron)
	for x in [-5.379,5.379]:
		box(x,2.245,.124,.881,1.46,.172,fascia)
		box(x,2.42,.243,.55,.185,.089,glow)
		box(x,2.42,.24,.181,.563,.098,glow)
		p.sign_text("24 ч",Vector3(x,1.859,.223),.178)
	p.lamp(Vector3(.526,3.083,1.003),"f0d8b0",8.,2.483)
	# Faded ambulance bay. No collision on the centreline.
	for s in [-1.,1.]:
		for i in 7:box(s*3.483,.025,2.4+1.201*i,.118,.022,.934,trim)
		for i in 6:box(s*(.361+i*.561),.024,10.03,.463,.021,.523,trim)
		# Dry waiting benches, with a low cast-iron barrier at the edge.
		for i in 2:
			var x=s*(8.01+i*3.56)
			for k in [-1.,1.]:
				box(x+k*.953,.455,.643,.082,.876,.077,iron)
				box(x+k*.953,.197,1.158,.082,.394,.077,iron)
			for k in 3:
				box(x,.419,.774+.183*k,2.448,.069,.161,wood)
				box(x,.609+.134*k,.699,2.448,.11,.045,wood)
			p.block(Vector3(x,.432,.945),Vector3(2.458,.864,.65),"wood")
		for n in 8:
			var x=s*(7.14+1.413*n)
			box(x,.419,3.43,.094,.826,.091,iron)
			box(x,.74,3.43,.105,.119,.1,trim)
		for y in [.329,.811]:box(12.082*s,y,3.43,9.971,.068,.069,iron)
		p.block(Vector3(12.082*s,.417,3.43),Vector3(9.962,.834,.093),"metal")
		for i in 3:
			box((7.37+3.327*i)*s,.025,5.922,.09,.018,3.758,trim)
		box(s*15.431,2.71,.128,2.527,.539,.17,fascia)
		p.sign_text("СКОРАЯ",Vector3(s*15.431,2.718,.224),.302)

func ward_floor():
	# Keep the full width from the public doors to the service exit, including
	# the four existing hand-off points. All dimensions in this file are metres.
	corridor()
	reception()
	waiting()
	dressing()
	nurses()
	pharmacy()
	observation()
	# Line up pools with the six fittings. The fourth ballast has
	# only one good tube. Keep emergency lighting on even at noon.
	for j in 6:
		var at=Vector3(0.,2.881,-2.703-j*3.636)
		p.corridor_lamp(at,"e3ded0" if j==0 else "d1e3da",.34 if j==3 else .88 if j%2 else 1.085,.31 if j%2 else .72)
	p.opening(Vector3(0.,2.172,-.411),Vector3.FORWARD,2.52)
	for x in [-17.31,17.31]:
		box(x,3.413,-12.,.14,.134,22.93,iron)
		for k in 6:box(x,3.477,-1.78-k*3.71,.176,.266,.086,rust)

# Lower the centre ceiling only. Lighting, ducts and signs have separate
# fasciae, so the old structural slab stays clear of the new ceiling.
func corridor():
	var ceiling=z.coating("dedccf","perforated")
	box(0.,3.373,-12.029,6.774,.471,23.48,ceiling)
	for s in [-1.,1.]:
		box(3.416*s,3.381,-12.,.107,.512,23.48,slab)
		box(3.416*s,3.126,-12.,.144,.088,23.478,iron)
		# Inlaid edges stop at the rubber threshold mat.
		box(1.412*s,.017,-12.744,.081,.009,20.02,paint)
		box(1.502*s,.017,-12.746,.022,.009,20.02,fascia)
	for i in 6:
		var d=-2.703-i*3.636
		var x=0. if i!=3 else .018
		box(x,3.095,d,1.481,.106,.441,iron)
		for u in [-1.,1.]:
			box(x,3.022,d+u*.104,1.328,.052,.129,glow if i!=3 or u<0. else chalk)
		for a in [-.564,-.196,.193,.566]:box(x+a,2.991,d,.025,.02,.412,enamel)
		if i%2==0:
			box(-2.06,3.113,d-.694,.728,.058,.357,iron)
			for k in 6:box(-2.06,3.079,d-.824+.052*k,.693,.027,.018,ink)
	box(0.,.024,-1.56,1.847,.023,1.907,ink)
	for i in 11:box(0.,.037,-.763-.158*i,1.811,.006,.025,iron)
	# The warm transfer line turns left to reception. The cool one returns
	# from triage to pharmacy. They never cross a pick-up.
	box(-1.867,.018,-4.58,1.125,.009,.105,red)
	box(1.918,.018,-15.579,1.003,.009,.105,fascia)
	box(0.,1.836,-23.561,3.44,.685,.101,fascia)
	p.sign_text("ХИРУРГИЯ   →",Vector3(0.,1.83,-23.497),.302)
	box(0.,1.123,-23.541,1.492,.32,.081,red)
	p.sign_text("ЗАКРЫТО",Vector3(0.,1.112,-23.486),.155)
	for s in [-1.,1.]:
		box(s*.759,2.624,-19.561,.032,.966,.028,iron)
	box(0.,2.575,-19.546,1.954,.389,.113,fascia)
	p.sign_text("ВЫХОД   ↑",Vector3(0.,2.579,-19.62),.194,"efe8ce",PI)

func divider(x,d,length,across=true,half=false):
	var w=length if across else .163
	var l=.163 if across else length
	var h=1.183 if half else 3.622
	box(x,h*.5+.01,d,w,h,l,plaster,"stone")
	for s in [-1.,1.]:
		var v=Vector3(0,0,s) if across else Vector3(s,0,0)
		var sz=Vector3(length,0,.039) if across else Vector3(.039,0,length)
		for row in [[.575,1.112,.093,paint],[1.133,.086,.115,fascia],[.087,.154,.118,iron]]:
			p.box(Vector3(x,row[0],d)+v*row[2],sz+Vector3.UP*row[1],row[3])
		if length>2.6:
			var rail=Vector3(length-.164,.068,.076) if across else Vector3(.076,.068,length-.164)
			p.box(Vector3(x,.877,d)+v*.172,rail,trim)
			for g0 in [-.414,0.,.414]:
				var support=Vector3(g0*length,.84,0) if across else Vector3(0,.84,g0*length)
				p.box(Vector3(x,0,d)+support+v*.137,Vector3(.073,.092,.071),iron)
	if half:box(x,1.218,d,w+.095,.072,l+.095,trim)

func header(x,d,label,colour,w=2.126):
	# Signs readable in both directions on the central route.
	var y=2.454
	for a in [-1.,1.]:
		box(x+a*(w*.5-.143),2.901,d,.024,.523,.037,iron)
	box(x,y,d,w+.088,.503,.113,iron)
	for s in [-1.,1.]:
		box(x,y,d+s*.055,w,.438,.034,colour)
		box(x,y-.18,d+s*.077,w-.058,.021,.021,trim)
		p.sign_text(label,Vector3(x,y+.017,d+s*.089),.218,"faf2d6",PI if s<0. else 0.)

func reception():
	# One L-shaped desk with a hand-off pad at the old delivery anchor.
	counter(-4.358,DELIVERY.z,4.12)
	box(-6.117,.457,-6.259,.68,.9,1.027,paint,"wood")
	box(-6.117,.939,-6.28,.762,.071,1.079,slab,"wood")
	box(-4.365,.926,-4.848,4.16,.102,.045,wood)
	box(-4.37,.524,-4.862,1.87,.488,.095,red)
	p.sign_text("ПРИЁМ   •   11",Vector3(-4.364,.524,-4.798),.176,"f6ead4")
	header(-3.293,-4.819,"РЕГИСТРАЦИЯ",red,2.41)
	var pt=DELIVERY
	box(pt.x,.978,pt.z,.631,.004,.602,fascia)
	for a in [-1.,1.]:
		box(pt.x+.28*a,.981,pt.z,.023,.007,.411,trim)
		box(pt.x,.981,pt.z+.21*a,.57,.007,.021,trim)
	p.sign_text("11",Vector3(pt.x,.543,pt.z+.461),.208)
	p.prop("computer_monitor",Vector3(-4.539,.978,-5.289),.469,.33,false)
	p.prop("desk_phone",Vector3(-5.837,.978,-5.376),.141,.215,false)
	p.prop("paper_stack",Vector3(-3.627,.978,-5.227),.084,-.148,false)
	p.prop("conference_chair",Vector3(-4.08,.013,-6.334),1.034,PI-.23,false)
	divider(-5.232,-7.861,4.836)
	divider(-3.03,-7.051,1.604,false)
	notice(-5.337,-7.691,2.836)
	p.prop("wall_clock",Vector3(-3.715,1.984,-7.678),.413,0.,false)
	box(-4.912,2.711,-7.68,2.143,.172,.186,iron)
	box(-4.912,2.65,-7.534,2.026,.098,.086,glow)
	task_light(Vector3(-4.64,2.907,-5.72))
	# An enamel blade is visible past the glass entrance from the ambulance.
	box(-2.906,1.857,-7.139,.235,.58,.8,red)
	for sz in [Vector3(.137,.394,.091),Vector3(.144,.093,.4)]:
		p.box(Vector3(-2.745,1.856,-7.135),sz,chalk)

func bench(x,d,count,face):
	var w=.603*count
	p.block(Vector3(x,.449,d),Vector3(w,.88,.632),"metal")
	box(x,.321,d,w-.073,.096,.116,iron)
	for s in [-1.,1.]:
		box(x+s*(w*.5-.216),.177,d,.079,.331,.133,iron)
		box(x+s*(w*.5-.216),.06,d,.159,.1,.58,iron)
	for i in count:
		var a=x+(i-(count-1)*.5)*.603
		var fabric0=fabric if i%3!=1 else paint
		box(a,.411,d,.564,.122,.501,fabric0)
		box(a,.67,d-.25*face,.551,.444,.08,fabric0)
		box(a,.908,d-.251*face,.54,.033,.064,fascia)
		if i in [0,count-1]:
			var k=a+(.27 if i else -.27)
			box(k,.551,d,.043,.217,.063,iron)
			box(k,.669,d,.056,.052,.391,wood)

func waiting():
	# A waiting alcove against the windows. Open route to the queue in
	# front and a second route past the return of the registration desk.
	divider(-13.735,-7.861,9.833)
	bench(-9.82,-1.177,4,-1.)
	bench(-14.43,-1.177,5,-1.)
	bench(-12.459,-3.837,4,1.)
	bench(-15.506,-5.942,3,-1.)
	p.prop("water_cooler",Vector3(-7.036,.011,-1.133),1.472)
	p.prop("metaltrashcan_beaten_filled",Vector3(-7.862,.012,-1.182),.654,-.128)
	p.prop("books",Vector3(-12.732,.473,-3.781),.163,.183,false)
	notice(-12.537,-7.705,3.12)
	box(-9.566,1.895,-7.707,1.76,.511,.078,fascia)
	p.sign_text("ОЖИДАНИЕ",Vector3(-9.566,1.91,-7.654),.194)
	for x in [-9.96,-15.51]:
		strip_light(x,-4.157,.887)
	# Glazed, narrow room entrance and a stretcher bay opposite the queue.
	bench(10.64,-1.127,4,-1.)
	divider(13.255,-6.997,10.57)
	divider(7.88,-5.795,2.539,false)
	cot(10.681,-5.321,1.)
	cot(15.676,-5.211,1.)
	strip_light(12.131,-4.375,.812)
	p.prop("Metal_cabinet_1",Vector3(17.54,.015,-6.403),1.769)

func dressing():
	# The pack of dressings remains in front of the screen. The path on
	# its right leads into a private treatment bay rather than a second till.
	header(3.84,-4.454,"ПЕРЕВЯЗКА",fascia)
	var pt=SUPPLIES[0]
	box(3.206,.447,pt.z,1.557,.864,.747,enamel,"metal")
	box(3.207,.927,pt.z,1.743,.096,.889,iron,"metal")
	for i in 4:
		box(3.206,.233+i*.183,-4.924,1.47,.162,.049,paint)
		box(3.206,.259+i*.183,-4.881,.242,.032,.045,iron)
	box(3.469,1.499,-5.673,1.014,.986,.097,enamel)
	box(3.469,1.724,-5.615,.66,.294,.077,red)
	for sz in [Vector3(.208,.054,.032),Vector3(.057,.206,.031)]:p.box(Vector3(3.463,1.729,-5.565),sz,chalk)
	p.prop("paper_stack",Vector3(3.548,.978,-5.157),.064,-.041,false)
	divider(3.411,-7.354,1.814)
	divider(6.117,-5.931,2.934,false,true)
	curtain(6.127,-5.872,2.778,true)
	curtain(2.749,-6.544,1.487)
	task_light(Vector3(4.552,2.627,-5.472))
	box(5.578,1.788,-7.348,1.86,.583,.094,fascia)
	p.sign_text("01   →",Vector3(5.568,1.786,-7.286),.248)
	for x in [4.78,6.361]:box(x,1.039,-7.346,.057,1.966,.065,iron)

func curtain(x,d,length,short=false):
	var low=1.24 if short else .343
	var w=ceili(length/.132)
	box(x,2.498,d,.091,.083,length+.113,enamel)
	for offset in [-1.,1.]:
		box(x,3.062,d+offset*(length*.5-.109),.026,1.088,.027,iron)
	for j in w:
		var v=d+(float(j)/w-.5)*length
		box(x+.036*(j%2),.5*(2.39+low),v,.061,2.39-low,length/w+.002,fabric if j%2 else paint)
		box(x+.034*(j%2),low+.113,v,.074,.035,length/w+.003,fascia)
	if not short:p.block(Vector3(x,1.228,d),Vector3(.119,2.456,length+.049))

func nurses():
	var pt=SUPPLIES[1]
	# Side-facing nurse station with an open staff side, paperwork and
	# low kick-plate. Nothing crosses the ray to the medical kit.
	box(-2.724,.443,pt.z,.789,.865,3.058,paint,"wood")
	box(-2.72,.931,pt.z,.878,.088,3.166,wood,"wood")
	box(-2.669,.156,pt.z,.737,.151,3.132,iron)
	for i in 3:
		var d=pt.z+.979*(i-1)
		box(-2.314,.543,d,.046,.571,.86,fascia)
		box(-2.279,.54,d,.028,.497,.775,paint)
		box(-2.237,.69,d,.072,.04,.231,iron)
	divider(-4.558,-10.197,3.748,true,true)
	box(-4.598,1.647,-10.197,3.416,.764,.039,window,"glass")
	for x in [-6.318,-4.922,-2.856]:box(x,1.67,-10.199,.054,.816,.06,iron)
	box(-4.604,2.074,-10.192,3.563,.083,.123,iron)
	box(-4.474,1.678,-10.147,1.328,.422,.044,fascia)
	p.sign_text("ДЕЖУРНАЯ",Vector3(-4.477,1.682,-10.107),.164)
	header(-2.761,-10.243,"ПОСТ  02",fascia,1.654)
	p.prop("computer_monitor",Vector3(-2.741,.977,-10.716),.432,1.367,false)
	p.prop("paper_stack",Vector3(-2.731,.977,-12.609),.11,-.44,false)
	p.prop("conference_chair",Vector3(-3.954,.013,-11.02),1.017,1.382,false)
	p.prop("file_cabinet_large_open",Vector3(-6.049,.016,-10.945),1.095,PI*.91)
	task_light(Vector3(-4.518,2.72,-11.052))

func pharmacy():
	# Secure dispensing window. The medication sits on the corridor side
	# and remains retrievable even from the shortest character's eye level.
	var pt=SUPPLIES[2]
	divider(6.582,-13.774,8.143)
	divider(10.614,-16.35,5.288,false)
	divider(5.426,-19.573,5.913)
	for row in [[-14.522,1.373],[-18.414,2.251]]:divider(2.591,row[0],row[1],false)
	box(2.589,2.739,-16.244,.159,1.7,2.136,plaster,"stone")
	box(2.665,.448,pt.z,.524,.876,2.237,paint,"stone")
	box(2.665,.932,pt.z,1.054,.086,2.477,iron,"metal")
	box(2.659,1.898,pt.z,.577,.093,2.248,fascia)
	for i in 4:box(2.917,1.458,pt.z-.999+i*.136,.036,.943,.028,iron)
	for i in 4:box(2.917,1.458,pt.z+.591+i*.136,.036,.943,.028,iron)
	box(2.484,1.476,pt.z+.976,.033,.443,.291,trim)
	for k in 4:box(2.459,1.553-.059*k,pt.z+.976,.024,.018,.222,ink)
	header(2.791,-13.638,"АПТЕКА",fascia,1.77)
	box(4.672,1.725,-13.593,2.242,.646,.133,paint)
	for w in [Vector3(.405,.119,.042),Vector3(.12,.415,.041)]:p.box(Vector3(3.91,1.72,-13.487),w,chalk)
	p.sign_text("24 ч",Vector3(4.956,1.727,-13.493),.244)
	for i in 3:
		p.prop("Metal_cabinet_1",Vector3(4.136+i*1.671,.014,-18.913),1.867)
	p.prop("desk1_weathered",Vector3(6.189,.015,-16.003),.811,.017)
	p.prop("desk_phone",Vector3(5.607,.833,-16.01),.138,-.264,false)
	p.prop("paper_stack",Vector3(6.324,.832,-16.029),.09,.34,false)
	strip_light(5.621,-16.47,.733)
	task_light(Vector3(3.53,2.714,-14.366))

func observation():
	# No two wings use the same layout. Drapes face the corridor. In the
	# back there is a turning space and a separate maintenance recess.
	divider(-13.119,-13.79,11.02)
	divider(-9.203,-19.537,13.08)
	divider(-7.704,-15.019,2.48,false)
	divider(14.741,-13.79,7.988)
	divider(13.886,-19.537,9.332)
	divider(8.348,-10.712,2.859,false)
	divider(-2.667,-17.73,3.68,false)
	var beds=[
		[-10.921,-9.98,-1.],[-15.36,-10.158,-1.],
		[10.672,-9.407,1.],[14.856,-9.623,1.],
		[-10.1,-15.945,-1.],[-14.739,-16.02,-1.],
		[15.647,-15.746,1.],[-5.398,-16.263,-1.]]
	for i in beds.size():
		var x=beds[i][0]
		var d=beds[i][1]
		var s=beds[i][2]
		cot(x,d,s)
		if i in [0,1,2,4,6]:curtain(x-1.571*s,d-.334,2.563)
		for k in [-1.,1.]:box(x+k*.881,3.118,d,.027,.966,.026,iron)
		box(x,2.666,d,1.934,.089,.284,iron)
		box(x,2.61,d,1.804,.066,.214,glow if i in [1,4,7] else chalk)
		if i in [1,4,7]:task_light(Vector3(x,2.392,d-.31))
	# The stretcher bay at the back remains reachable from both wings.
	for s in [-1.,1.]:
		p.prop("Metal_cabinet_1",Vector3(s*7.12,.012,-23.112),1.872)
		p.prop("file_cabinet_large_open",Vector3(s*4.559,.012,-22.909),1.173,PI)
		box(s*4.67,1.693,-19.362,1.953,.496,.098,fascia)
		p.sign_text("ПАЛАТА" if s<0. else "СКЛАД",Vector3(s*4.67,1.704,-19.296),.184)
	p.prop("water_cooler",Vector3(9.835,.012,-12.873),1.457)
	p.prop("metaltrashcan_beaten_filled",Vector3(11.302,.014,-13.102),.682,.51)
	strip_light(-8.58,-21.762,.92)
	strip_light(14.16,-21.892,.729)

func cot(x,d,s):
	p.block(Vector3(x,.423,d),Vector3(2.29,.82,.971))
	box(x,.596,d,2.271,.107,.961,iron)
	box(x,.758,d,2.162,.215,.912,enamel)
	box(x-.358*s,.891,d,1.444,.073,.907,fabric)
	box(x+.759*s,.941,d,.431,.152,.723,chalk)
	for k in [-1.,1.]:
		box(x+k*1.081,.951,d,.046,.053,.965,iron)
		for q in [-1.,1.]:
			box(x+k*1.074,.612,d+q*.437,.046,.792,.054,iron)
			box(x+k*1.074,.125,d+q*.437,.159,.222,.08,ink)
	box(x+.941*s,1.386,d-.482,.036,1.975,.036,iron)
	box(x+.828*s,2.357,d-.482,.281,.032,.032,iron)
	box(x+.732*s,2.161,d-.482,.134,.269,.082,enamel)
