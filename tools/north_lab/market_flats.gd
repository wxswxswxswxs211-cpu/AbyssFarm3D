extends RefCounted
# Two households in the same 17 m footprint. The kitchen and washroom
# share a service wall. The smaller studio occupies the space behind the cafe.
var r
var p
var wardrobe
var quilt
var soft
var patina

func furnish(room):
	r=room;p=r.p
	wardrobe=r.z.coating("8d6552","veneer")
	quilt=r.z.coating("536863","linen")
	soft=r.z.coating("b5a67b","linen")
	patina=r.z.coating("66847f","oil")
	studio()
	family()

func cut(x,d,w,mat):
	r.box(x,1.686,d,w,3.38,.159,mat,"stone")
	r.box(x,.118,d,w-.04,.196,.205,r.cedar)
	r.box(x,3.206,d,w-.026,.095,.212,r.linen)

func arch(at,d,left,right):
	var a=at-.848
	var b=at+.848
	cut((left+a)*.5,d,a-left,r.plaster)
	cut((right+b)*.5,d,right-b,r.plaster)
	for x in [a,b]:r.box(x,1.164,d,.089,2.328,.243,wardrobe,"wood")
	r.box(at,2.873,d,1.698,1.016,.182,r.plaster,"stone")
	r.box(at,2.358,d,1.814,.123,.249,wardrobe,"wood")

func table(x,d,w,h,depth):
	r.box(x,h-.043,d,w,.086,depth,r.board,"wood")
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			r.box(x+s*(w*.5-.087),(h-.045)*.5,d+t*(depth*.5-.063),.085,h-.065,.084,r.cedar,"wood")
	r.box(x,h-.125,d,w-.151,.134,depth-.172,r.cedar)

func run(x,d,w,face):
	r.box(x,.443,d,w,.842,.798,wardrobe,"wood")
	r.box(x,.87,d,w+.079,.084,.876,r.linen,"wood")
	r.box(x,.113,d,w-.079,.14,.828,r.cedar)
	var n=roundi(w/.651)
	for i in n:
		var px=x+w*((float(i)+.5)/n-.5)
		r.box(px,.513,d+.414*face,w/n-.043,.63,.055,patina)
		r.box(px,.738,d+.462*face,.164,.041,.053,r.brass)
		r.box(px,1.94,d-.158*face,w/n-.018,.712,.49,wardrobe)
		r.box(px,1.94,d+.112*face,w/n-.047,.628,.093,r.trim)
		r.box(px,1.752,d+.173*face,.109,.043,.046,r.iron)
	var sink=x-.254*w*face
	r.box(sink,.924,d,.8,.03,.583,r.iron)
	r.box(sink,.942,d,.695,.025,.491,r.ink)
	r.box(sink,1.097,d-.327*face,.041,.338,.063,r.iron)
	r.box(sink,1.253,d-.198*face,.062,.042,.263,r.iron)

func bed(x,d,width,cover):
	r.box(x,.204,d,width,.358,2.148,r.cedar,"wood")
	r.box(x,.491,d,width+.058,.284,2.11,r.linen,"wood")
	r.box(x,.656,d+.219,width+.092,.081,1.672,cover)
	r.box(x,.703,d-.491,width+.114,.065,.231,soft)
	r.box(x,.61,d-1.091,width+.103,1.115,.112,wardrobe,"wood")
	var n=2 if width>1.59 else 1
	for i in n:
		var px=x+(i-(n-1)*.5)*.805
		r.box(px,.723,d-.817,.733,.159,.378,r.linen)
	for f in [-1.,1.]:
		r.box(x+f*(width*.5+.046),.519,d+.223,.067,.297,1.659,cover)
	for k in 3:r.box(x,.703,d+.488+.119*k,width+.093,.021,.051,soft)

func basin(x,d,face):
	r.box(x,.479,d,1.255,.894,.631,patina,"metal")
	r.box(x,.974,d,1.311,.12,.668,r.linen)
	r.box(x,1.044,d,.974,.021,.522,r.iron)
	r.box(x,1.196,d-.263*face,.049,.302,.061,r.iron)
	r.box(x,1.32,d-.171*face,.05,.057,.231,r.iron)
	r.box(x,1.963,d-.316*face,1.133,1.107,.089,r.cedar)
	r.box(x,1.963,d-.25*face,1.024,.981,.075,patina)

func shower(x,d,side):
	r.box(x,.151,d,1.289,.251,1.573,r.linen,"stone")
	r.box(x,.288,d,1.197,.035,1.471,patina)
	r.box(x+.54*side,1.377,d,.052,2.26,.062,r.iron)
	r.box(x+.33*side,2.506,d,.472,.045,.053,r.iron)
	p.tube(Vector3(x+.153*side,2.444,d),.142,.069,r.iron)
	r.box(x-.608*side,2.53,d,.042,.049,1.752,r.iron)
	for i in 8:
		r.box(x-side*(.55+.081*(i%2)),1.491,d-.764+i*.121,.105,2.054,.125,r.linen if i%2==0 else r.trim)

func drapes(x,d,width,col):
	r.box(x,2.973,d,width+.231,.046,.064,r.cedar)
	for f in [-1.,1.]:
		for i in 6:
			var depth=d+.044*(i%2)
			var h=2.213+.026*sin(i*4.)
			r.box(x+f*(width*.5-i*.123),2.974-h*.5,depth,.139,h,.058,col if i%2 else soft)

func runner(x,d,width,length,col):
	r.box(x,.044,d,width,.027,length,col)
	for s in [-1.,1.]:
		r.box(x+s*(width*.5-.094),.061,d,.073,.012,length-.124,soft)
		r.box(x,.062,d+s*(length*.5-.101),width-.15,.013,.08,soft)
	for j in 5:
		p.box(Vector3(x,.066,d+(j-2)*length*.166),Vector3(.223,.016,.223),soft,"",PI*.25)

func fridge(x,d,face,finish,height):
	# A single 75 cm cabinet. The grocery coolers include entire display
	# cases and doors in their mesh, too deep for the apartment party wall.
	r.box(x,.088,d,.694,.132,.638,r.ink)
	r.box(x,.031+height*.5,d,.774,height,.703,finish,"metal")
	r.box(x,height*.5,d+face*.351,.751,height-.037,.035,r.ink)
	var rim=height-.526
	for pair in [[.121,rim],[rim+.026,height+.008]]:
		var h=pair[1]-pair[0]
		var y=pair[0]+h*.5
		r.box(x,y,d+face*.382,.767,h,.058,finish)
		r.box(x,y,d+face*.415,.715,h-.039,.032,finish)
		r.box(x,y,d+face*.437,.629,h-.097,.019,finish)
		var at=pair[0]+.161 if y>rim else pair[1]-.154
		for side in [-1.,1.]:r.box(x-face*.232+side*.08,at,d+face*.455,.041,.043,.079,r.iron)
		r.box(x-face*.232,at,d+face*.489,.194,.036,.041,r.iron)
	for n in 3:r.box(x,.056+n*.026,d+face*.368,.553,.009,.026,r.iron)
	r.box(x+face*.219,height-.157,d+face*.448,.123,.055,.021,r.brass)
	if face>0.:
		r.box(x+.103,.992,d+.452,.19,.252,.022,r.paper)
		for j in 4:r.box(x+.101,1.041-.034*j,d+.468,.135-.013*j,.009,.019,r.tea)
		r.box(x+.104,1.108,d+.472,.042,.043,.047,r.cloth)
	else:
		r.box(x-.163,.818,d-.451,.214,.108,.021,patina)
		r.box(x-.178,.819,d-.47,.132,.012,.023,r.linen)

func toilet(x,d,face):
	var seat=d+.426*face
	r.box(x,.668,d,.503,.508,.24,r.linen,"stone")
	r.box(x,.934,d,.545,.071,.27,r.linen)
	r.box(x,.974,d,.085,.021,.043,r.iron)
	r.box(x,.225,d+face*.193,.352,.384,.514,r.linen)
	p.block(Vector3(x,.261,seat),Vector3(.456,.46,.565),"stone")
	for ring in [[.194,.157,.268,r.linen,1.23],[.258,.349,.145,r.linen,1.19],[.266,.443,.059,patina,1.192],[.184,.465,.026,r.ink,1.207]]:
		p.tube(Vector3(x,ring[1],seat),ring[0],ring[2],ring[3])
		p.get_child(-1).scale.z=ring[4]
	# A small wall-mounted roll on the service side.
	r.box(x-.416,.686,d-.063*face,.211,.181,.131,wardrobe)
	p.tube(Vector3(x-.413,.702,d+.045*face),.088,.148,r.linen,false,Vector3.RIGHT)

func studio():
	run(-5.647,-8.206,3.414,-1.)
	# Point the working face north, away from the shared cafe wall.
	fridge(-3.446,-8.201,-1.,r.linen,1.682)
	# The washroom opens away from the fold-out bed.
	for d in [-11.768,-14.873]:cut(-2.845,d,2.968,r.plaster)
	for d in [-12.143,-14.498]:r.box(-4.301,1.68,d,.188,3.334,.694,r.plaster,"stone")
	r.box(-4.301,2.857,-13.32,.182,1.039,1.778,r.plaster,"stone")
	r.box(-2.858,.037,-13.314,2.814,.023,2.925,r.tile)
	shower(-2.092,-14.,1.)
	basin(-3.361,-12.242,-1.)
	toilet(-1.995,-12.02,-1.)
	# A real path runs from the doorway to the counter and the foot of the bed.
	bed(-7.064,-15.172,1.075,quilt)
	table(-7.43,-11.788,1.077,.767,1.703)
	p.prop("paper_stack",Vector3(-7.512,.77,-11.505),.031,.116,false)
	p.prop("circular_desklamp",Vector3(-7.469,.769,-12.318),.394,.114,false)
	p.prop("conference_chair",Vector3(-6.338,.028,-11.688),.915,PI*.5)
	p.prop("Metal_cabinet_1",Vector3(-1.981,.027,-15.788),1.831,PI*.5)
	p.prop("Bags_1",Vector3(-3.427,.029,-15.626),.508,-.43)
	runner(-5.463,-14.16,1.316,3.457,r.cloth)
	drapes(-5.075,-16.481,5.233,quilt)
	r.task_light(Vector3(-5.446,2.761,-9.681))
	r.task_light(Vector3(-5.183,2.714,-14.791))
	r.task_light(Vector3(-2.79,2.822,-13.237))

func family():
	arch(3.17,-8.441,1.33,8.233)
	arch(3.17,-12.62,1.33,8.233)
	for wall in [[-9.074,1.147],[-11.985,1.147]]:r.box(4.501,1.712,wall[0],.179,3.424,wall[1],r.plaster,"stone")
	r.box(4.501,2.862,-10.528,.174,1.043,1.877,r.plaster,"stone")
	r.box(6.331,.044,-10.513,3.493,.027,3.995,r.tile)
	basin(5.585,-12.178,1.)
	shower(7.39,-11.462,1.)
	toilet(7.214,-8.724,-1.)
	r.task_light(Vector3(6.084,2.814,-10.609))
	runner(2.817,-10.486,1.713,3.559,quilt)
	# A floor-to-ceiling entry cupboard and a breakfast table by the windows.
	p.prop("book_case",Vector3(1.819,.03,-1.793),1.962,PI*.5)
	p.prop("books",Vector3(1.85,.462,-1.799),.318,PI*.5,false)
	table(3.951,-2.219,1.875,.795,1.043)
	p.prop("mug",Vector3(4.566,.796,-2.138),.146,.394,false)
	for s in [-1.,1.]:p.prop("conference_chair",Vector3(3.946+.192*s,.03,-2.217+s*1.083),.979,0. if s<0 else PI)
	r.pendant_lamp(3.928,-2.222,r.tea)
	drapes(4.628,-.544,5.003,r.cloth)
	runner(6.651,-3.932,2.29,4.215,r.cloth)
	p.prop("couch_green",Vector3(7.513,.086,-3.752),1.069,-PI*.5)
	table(5.236,-4.478,.921,.453,1.664)
	p.prop("paper_stack",Vector3(5.226,.455,-4.762),.026,.251,false)
	# Kitchen run shares the bath wet wall.
	run(6.,-7.921,3.659,1.)
	fridge(1.844,-7.946,1.,patina,1.847)
	r.task_light(Vector3(5.712,2.838,-6.747))
	p.prop("Metal_cabinet_1",Vector3(7.546,.027,-13.611),1.873,-PI*.52)
	bed(4.854,-15.224,1.773,r.cloth)
	table(6.557,-15.768,1.057,.71,.738)
	p.prop("circular_desklamp",Vector3(6.799,.713,-15.907),.419,.6,false)
	drapes(5.021,-16.526,5.186,soft)
	runner(2.569,-14.784,1.347,3.679,quilt)
	r.task_light(Vector3(5.326,2.772,-14.313))
