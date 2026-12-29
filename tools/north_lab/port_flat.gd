extends RefCounted
# Block 18. The threshold is the local origin. The high-rise mesh, awning,
# downpipe and enamel number are part of the exterior assembly.
const Rooms=preload("res://port_rooms.gd")
const Cabinets=preload("res://port_cabinets.gd")
var room
var p
var z
var plaster
var brick
var teal
var dark
var timber
var cream
var cloth
var red
var tile

static func build(g,parent:Node3D)->Node3D:
	var flat=new()
	return flat.furnish(g.zone,parent)

func start_room(zone,parent):
	z=zone
	room=Rooms.new()
	room.z=z
	room.medical=false
	room.palette()
	p=Rooms.Props.new()
	p.name="HarbourFlat"
	parent.add_child(p)
	p.setup(z)
	room.p=p
	plaster=z.surf("d1c5ae","plaster")
	brick=z.surf("be9c7f","brick")
	teal=z.surf("65837c","plaster")
	dark=z.surf("443831","wood")
	timber=z.surf("926343","wood")
	cream=z.surf("d5c9a8","wood")
	cloth=z.surf("c5bba2","cloth")
	red=z.surf("853d35","cloth")
	tile=z.surf("a69c86","tile")
	room.fascia=z.surf("415e5c","steel")
	room.paint=z.surf("60817d","steel")

func furnish(zone,parent):
	start_room(zone,parent)
	envelope()
	hall()
	sitting_room()
	kitchen()
	bedroom()
	stairwell()
	p.finish()
	var leaf=room.door(parent)
	leaf.name="FlatDoor"
	return leaf

func panel(x,y,d,w,h,l,mat,solid:=""):
	p.box(Vector3(x,y,d),Vector3(w,h,l),mat,solid)

func envelope(through:=false):
	# Clear the yard surface (+.009) without creating a raised threshold.
	panel(0.,-.053,-8.5,17.,.15,17.,tile,"stone")
	panel(0.,3.79,-8.5,17.,.35,17.,plaster,"stone")
	panel(0.,3.87,-8.5,17.2,.211,17.2,room.slab)
	panel(0.,3.746,-8.5,17.124,.054,17.124,room.ink)
	for s in [-1.,1.]:
		panel(8.38*s,1.815,-8.5,.24,3.63,17.,brick,"stone")
		panel(8.223*s,1.816,-8.5,.078,3.608,16.52,plaster)
		panel(8.161*s,.125,-8.5,.066,.206,16.49,dark)
		panel(.893*s,1.18,-.079,.136,2.36,.392,room.fascia)
		panel(1.034*s,1.18,-.1,.142,2.36,.296,cream)
		for reverse in [false,true]:
			var d=-16.88 if reverse else -.12
			var start=0. if reverse and not through else .825
			var center=s*(8.26+start)*.5
			var width=8.26-start
			panel(center,.546,d,width,1.092,.24,brick,"stone")
			panel(center,3.239,d,width,.762,.24,brick,"stone")
			panel(center,.304,d,width,.603,.307,room.slab)
			# Twin casements separated by solid masonry piers.
			for span in [[start,2.02],[4.,5.23],[7.21,8.26]]:
				panel(s*(span[0]+span[1])*.5,1.975,d,span[1]-span[0],1.766,.24,brick,"stone")
			for x in [3.01*s,6.22*s]:casement(x,d)
	if through:
		panel(0,2.989,-16.88,1.65,1.278,.24,brick,"stone")
		panel(0,2.421,-16.895,2.047,.143,.428,room.fascia)
		for s in [-1.,1.]:panel(s*.87,1.201,-16.86,.108,2.404,.391,room.fascia)
	panel(0,2.989,-.12,1.65,1.278,.24,brick,"stone")
	panel(0,2.421,-.105,2.047,.143,.428,room.fascia)
	panel(0,.034,-.948,1.848,.022,1.364,room.ink)
	for j in 11:panel(0,.051,-.376-.112*j,1.76,.012,.026,room.iron)

func casement(x,d):
	var inside=1. if d<-8. else -1.
	panel(x,1.975,d,1.98,1.766,.032,room.window,"glass")
	for off in [-.958,-.318,.958]:panel(x+off,1.975,d,.064,1.764,.177,cream)
	for y in [1.138,2.456,2.814]:panel(x,y,d,1.979,.09,.189,cream)
	panel(x,1.065,d+.079*inside,2.184,.092,.49,room.slab)
	# Cast-iron ribs and return pipe below the inner sill.
	var offset=d+.219*inside
	for j in 10:panel(x-.585+.13*j,.576,offset,.101,.612,.124,room.iron)
	for y in [.312,.853]:panel(x,y,offset,1.471,.063,.081,room.iron)
	panel(x+.719,.486,offset,.074,.935,.074,room.iron)
	if x<0.:
		var rod=d+.314*inside
		panel(x,3.016,rod,2.708,.045,.041,dark)
		for s in [-1.,1.]:
			for j in 5:
				var h=1.902+.041*sin(x+j)
				panel(x+s*(.802+.103*j),3.018-h*.5,rod+.046*(j%2),.108,h,.073,red if d<-8. else cloth)

func hall():
	# A pair of small flats shares a tiled vestibule and the rear stair.
	for s in [-1.,1.]:
		# The washing machine backs onto the wet wall. The stair landing
		# has its own entrance from the common hall, past the kitchen.
		var rear=-7.016 if s<0. else -9.268
		for ends in [[.242,2.212],[4.24,-rear-.987],[-rear+.988,11.34]]:
			var d=-(ends[0]+ends[1])*.5
			var length=ends[1]-ends[0]
			panel(1.517*s,1.817,d,.148,3.593,length,plaster,"stone")
			panel(1.517*s,.746,d,.186,1.444,length-.017,teal)
			panel(1.517*s,1.47,d,.199,.06,length-.031,room.fascia)
			panel(1.517*s,.116,d,.217,.185,length-.021,dark)
		for d in [-3.226,rear]:
			panel(1.517*s,3.02,d,.143,1.202,2.048 if d>-4. else 1.997,plaster,"stone")
			panel(1.517*s,2.431,d,.212,.098,2.086,dark)
			for edge in [-.963,.963]:panel(1.517*s,1.214,d+edge,.224,2.387,.089,timber)
		var start=2.9 if s<0. else 1.591
		panel((8.184+start)*.5*s,1.814,-8.109,8.184-start,3.589,.184,plaster,"stone")
		panel((8.184+start)*.5*s,.108,-8.109,8.163-start,.164,.227,dark)
		if s<0.:panel((1.591+start)*.5*s,3.014,-8.109,start-1.591,1.207,.184,plaster,"stone")
		if s<0.:sideboard(2.534*s,-4.895,1.717)
		else:
			# Wall hooks instead of a chest leave room to pull back the hatch.
			panel(1.633,1.72,-5.03,.089,.178,1.45,timber)
			for j in 4:
				panel(1.718,1.747,-5.57+.36*j,.111,.063,.061,room.iron)
			panel(1.765,1.293,-5.22,.068,.928,.309,cloth)
			panel(1.769,.952,-5.22,.076,.081,.313,teal)
	panel(0,1.816,-11.431,3.186,3.594,.182,plaster,"stone")
	panel(0,.743,-11.318,3.146,1.446,.062,teal)
	sideboard(0.,-10.931,2.214)
	p.prop("desk_phone",Vector3(.726,.976,-10.946),.155,-.21,false)
	p.prop("wall_clock",Vector3(.204,2.819,-11.288),.421,0.,false)
	panel(0,1.907,-11.301,1.974,1.066,.091,dark)
	for i in 4:
		var x=-.68+i*.448
		panel(x,1.927+.08*cos(3.*i),-11.241,.382,.736,.041,plaster)
		for k in 6:panel(x,2.15+.08*cos(3.*i)-k*.086,-11.214,.266 if k%2 else .194,.018,.016,room.iron)
	for d in [-1.85,-9.144]:
		panel(0.,3.489,d,.93,.226,.294,room.iron)
		panel(0.,3.326,d,.808,.116,.249,room.glow)
		room.task_light(Vector3(0.,3.05,d))
	for i in 5:
		var d=-.5-.331*i
		panel(-1.361,1.411,d,.156,.438,.304,room.fascia)
		panel(-1.271,1.478,d,.032,.041,.244,room.ink)
		panel(-1.268,1.312,d,.041,.093,.118,cream)
	for x in [-5.3,5.3]:
		panel(x,.031,-4.17,5.637,.016,7.625,timber if x<0. else tile)
		panel(x,.031,-12.431,5.637,.016,8.362,timber if x<0. else room.slab)

func sideboard(x,d,w):
	panel(x,.461,d,w-.107,.87,.703,timber,"wood")
	panel(x,.932,d,w,.086,.788,dark,"wood")
	for j in 3:
		var y=.219+.256*j
		panel(x,y,d+.358,w-.191,.223,.054,cream)
		for s in [-1.,1.]:panel(x+s*w*.263,y,d+.403,.179,.042,.053,room.iron)

func pendant(x,d):
	panel(x,3.29,d,.033,.671,.034,room.ink)
	panel(x,2.986,d,.612,.144,.617,room.fascia)
	panel(x,2.882,d,.448,.094,.453,room.glow)
	room.task_light(Vector3(x,2.62,d))

func rug(x,d):
	panel(x,.053,d,3.451,.018,3.002,red)
	for s in [-1.,1.]:
		for i in 2:
			panel(x+s*(1.613-.12*i),.065,d,.041,.011,2.827,cloth)
			panel(x,.067,d+s*(1.369-.12*i),3.31,.011,.052,cloth)
	for j in 7:
		for k in 4:
			var pos=Vector3(x+(j-3)*.401,.068,d+(k-1.5)*.48)
			p.box(pos,Vector3(.198,.012,.198),cloth if (j+k)%3 else dark,"",PI*.25)

func sitting_room():
	pendant(-5.33,-4.19)
	rug(-5.27,-4.193)
	p.prop("couch_green",Vector3(-5.712,.041,-7.256),1.069)
	p.prop("armchair_red",Vector3(-7.275,.041,-4.714),.986,1.221)
	p.prop("book_case",Vector3(-7.897,.041,-2.056),1.931,PI*.5)
	p.prop("books",Vector3(-7.871,.444,-2.359),.296,PI*.5,false)
	p.prop("books",Vector3(-7.871,.826,-1.759),.331,PI*.5,false)
	# A faded woven wall hanging, kept separate from the sofa upholstery.
	panel(-5.719,2.11,-7.976,3.537,1.778,.064,red)
	for s in [-1.,1.]:
		panel(-5.719+1.627*s,2.11,-7.938,.049,1.669,.031,cloth)
		panel(-5.719,2.11+.771*s,-7.931,3.402,.051,.031,cloth)
	for j in 7:
		for k in 3:
			var at=Vector3(-5.719+(j-3)*.431,2.11+.448*(k-1),-7.932)
			p.bucket(dark).append(Transform3D(Basis(Vector3.FORWARD,PI*.25).scaled_local(Vector3(.281,.281,.021)),at))
			if (j+k)%2:panel(at.x,at.y,-7.912,.139,.139,.02,cloth)
	panel(-5.214,.34,-1.168,2.114,.601,.817,dark,"wood")
	p.prop("crt",Vector3(-5.114,.642,-1.218),.624,PI-.149,false)
	panel(-5.318,.509,-4.452,1.712,.122,.742,timber,"wood")
	for s in [-1.,1.]:panel(-5.318+s*.681,.256,-4.452,.119,.386,.617,dark,"wood")
	p.prop("paper_stack",Vector3(-5.547,.571,-4.45),.034,.27,false)
	p.prop("mug",Vector3(-4.767,.572,-4.473),.127,1.,false)

func kitchen():
	pendant(5.916,-2.643)
	# Narrow domestic enamel refrigerator, with a separate freezer panel.
	panel(7.369,.937,-7.418,1.034,1.792,1.008,room.iron,"metal")
	for pair in [[.677,1.147],[1.534,.509]]:
		panel(7.369,pair[0],-6.878,1.014,pair[1],.165,room.trim,"metal")
		panel(7.044,pair[0],-6.761,.067,pair[1]*.545,.084,room.iron)
	panel(7.594,1.636,-6.771,.338,.107,.049,room.fascia)
	panel(7.49,.922,-6.772,.298,.382,.044,plaster)
	panel(7.486,1.102,-6.743,.097,.081,.034,room.fascia)
	sideboard(4.747,-7.492,3.34)
	panel(4.738,1.502,-7.973,3.487,1.238,.071,tile)
	panel(4.363,.992,-7.494,1.073,.036,.528,room.iron)
	panel(4.363,1.014,-7.494,.887,.023,.393,room.ink)
	panel(4.363,1.198,-7.822,.059,.407,.063,room.iron)
	panel(4.363,1.377,-7.694,.059,.059,.288,room.iron)
	Cabinets.build(self)
	preload("res://port_washer.gd").build(self)
	# Breakfast nook at the windows. A bench replaces one of the chairs,
	# leaving the route from the landing to the sink unobstructed.
	panel(6.211,.837,-2.621,1.704,.087,1.163,cream,"wood")
	for s in [-1.,1.]:
		for k in [-1.,1.]:panel(6.211+s*.727,.427,-2.621+k*.473,.104,.764,.102,timber,"wood")
	panel(6.223,.451,-1.486,2.234,.22,.656,timber,"wood")
	panel(6.224,.585,-1.484,2.23,.071,.664,teal)
	for x in [5.36,7.06]:panel(x,.247,-1.478,.113,.423,.611,dark,"wood")
	p.prop("conference_chair",Vector3(5.961,.041,-3.779),.917,-.283)
	p.prop("mug",Vector3(5.808,.882,-2.964),.144,.18,false)
	p.prop("paper_stack",Vector3(6.494,.882,-2.455),.048,.342,false)
	# Gas cooker and a pot rail occupy the return wall by the refrigerator.
	panel(7.61,.496,-5.378,1.035,.896,1.069,room.iron,"metal")
	panel(7.063,.467,-5.379,.108,.482,.869,room.ink)
	panel(7.032,.762,-5.369,.107,.056,.936,cream)
	for x in [7.376,7.85]:
		for d in [-5.642,-5.141]:p.tube(Vector3(x,.973,d),.179,.06,dark)
	panel(7.728,2.119,-5.35,.931,.217,1.263,room.fascia)
	panel(7.926,2.921,-5.352,.413,1.383,.467,room.iron)
	panel(8.02,1.877,-3.14,.058,.066,1.446,dark)
	for i in 4:panel(7.972,1.823,-3.704+i*.366,.142,.128,.046,room.iron)

func bedroom():
	# Different layout from the two studios at number 56. Preserve the
	# coat on the foot of the bed, keep the writing desk and add storage.
	pendant(-5.241,-12.245)
	panel(-5.67,.054,-12.312,4.036,.019,1.612,z.surf("516257","cloth"))
	for i in 5:panel(-5.668,.067,-11.673-i*.314,3.841,.011,.046,cloth)
	panel(-4.911,.341,-15.044,2.153,.604,2.424,timber,"wood")
	panel(-4.911,.721,-14.935,2.193,.166,2.067,cloth)
	panel(-4.901,.815,-14.571,2.188,.089,1.434,teal)
	for x in [-5.44,-4.366]:panel(x,.901,-15.731,.933,.206,.498,cloth)
	panel(-4.911,.573,-16.174,2.249,1.091,.128,dark,"wood")
	sideboard(-6.676,-15.239,1.014)
	p.prop("desk_phone",Vector3(-6.649,.978,-15.277),.138,-.731,false)
	panel(-2.373,1.205,-15.039,1.144,2.32,1.697,timber,"wood")
	for d in [-14.64,-15.467]:
		panel(-2.979,1.216,d,.065,2.163,.778,dark)
		panel(-3.021,1.393,d,.038,1.532,.631,cream)
		panel(-3.065,1.109,d+.231,.059,.253,.042,room.iron)
	p.prop("desk1_weathered",Vector3(-5.645,.041,-8.846),.824,PI)
	p.prop("circular_desklamp",Vector3(-6.251,.866,-8.8),.512,PI+.7,false)
	p.prop("books",Vector3(-5.279,.866,-8.81),.232,PI,false)
	p.prop("conference_chair",Vector3(-5.241,.041,-9.946),.874,-.329)
	p.prop("book_case",Vector3(-7.865,.041,-10.868),1.899,PI*.5)

func stairwell():
	# The stair is closed for repairs. A barred gate stops movement before
	# the treads and the landing remains behind the ground-floor ceiling.
	panel(1.447,1.816,-14.146,.178,3.591,5.244,teal,"stone")
	panel(4.714,1.816,-13.411,.179,3.584,6.682,teal,"stone")
	for j in 10:
		var h=.181*(j+1)
		panel(6.462,.043+h*.5,-10.432-j*.341,3.249,h,.342,room.slab)
		panel(6.462,h+.056,-10.309-j*.341,3.26,.04,.137,room.iron)
	panel(6.463,1.709,-15.061,3.261,.289,2.753,room.slab)
	for x in [4.986,7.997]:
		p.strut(Vector3(x,1.198,-10.387),Vector3(x,2.831,-13.472),.089,dark)
		for j in 5:panel(x,.739+.362*j,-10.432-.682*j,.051,1.061,.051,room.iron)
	p.block(Vector3(6.467,1.51,-10.072),Vector3(3.312,3.,.104))
	for j in 17:panel(4.885+j*.197,1.537,-10.072,.042,3.,.044,room.iron)
	for y in [.191,1.623,2.943]:panel(6.467,y,-10.072,3.308,.081,.101,room.iron)
	panel(6.442,1.724,-9.996,1.239,.491,.094,room.fascia)
	p.sign_text("РЕМОНТ",Vector3(6.442,1.724,-9.933),.253)
	p.prop("Box_wood",Vector3(2.276,.025,-15.869),.872,.136)
	p.prop("Box_wood",Vector3(3.327,.041,-16.004),.642,-.242)
	room.task_light(Vector3(3.637,2.823,-11.726))
