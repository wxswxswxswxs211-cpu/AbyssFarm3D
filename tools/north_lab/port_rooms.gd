extends RefCounted
# All local positions are relative to the centre of the threshold. The
# interaction code owns the hinge angle, loot and shelter, including reloads.
const Props=preload("res://coast_props.gd")
const STOCK=[Vector3(-2.4,.975,-4.85),Vector3(2.4,.975,-4.85),Vector3(0,.975,-10.85)]
var p
var z
var medical
var plaster
var siding
var ink
var iron
var paint
var fascia
var rust
var trim
var wood
var snow
var slab
var glow
var window

static func build(g,parent:Node3D,clinic:bool)->Node3D:
	var room=new()
	room.z=g.zone
	room.medical=clinic
	room.p=Props.new()
	room.p.name="Clinic" if clinic else "Grocer"
	parent.add_child(room.p)
	room.p.setup(g.zone)
	room.palette()
	room.envelope()
	room.entrance()
	room.interior()
	if clinic:room.surgery()
	else:room.market()
	room.p.finish()
	return room.door(parent)

func palette():
	plaster=z.coating("dfdbcb","lime")
	siding=z.coating("c5c5b8","aggregate") if medical else z.surf("a7664c","brick")
	ink=z.coating("28302d")
	iron=z.coating("666b67")
	paint=z.coating("77988a" if medical else "ba915b","oil")
	fascia=z.coating("2d5b56" if medical else "814136")
	rust=z.coating("944d33")
	trim=z.coating("d9cdb3")
	wood=z.coating("875d40","veneer")
	snow=z.surf("d2d6cf","snow")
	slab=z.coating("a9a69b","aggregate")
	glow=z.surf("b7d3bb" if medical else "e0b77c","",true)
	window=StandardMaterial3D.new()
	window.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	window.albedo_color=Color("4e625f69")
	window.roughness=.33

func box(x,y,d,w,h,l,mat,solid:=""):
	if solid=="glass" and mat==window:
		z.windows.glass(z,p,Vector3(x,y,d),w,h)
		p.block(Vector3(x,y,d),Vector3(w,h,l),solid)
		return
	p.box(Vector3(x,y,d),Vector3(w,h,l),mat,solid)

func envelope():
	# The floor meets the road mesh at grade. No sill collider spans the door.
	box(0,-.061,-6.,18.,.144,12.,z.coating("b2b9b0" if medical else "b3a58a","lino"),"stone")
	box(0,3.76,-6.,18.55,.22,12.49,z.coating("d8d7c9","perforated"),"stone")
	box(0,3.952,-6.,18.65,.18,12.61,ink)
	box(0,4.089,-6.,18.63,.094,12.59,snow,"stone")
	box(0,1.825,-11.887,17.56,3.65,.226,siding,"stone")
	box(0,2.37,-11.75,17.56,2.56,.062,plaster)
	box(0,.551,-11.739,17.56,1.084,.084,paint)
	box(0.,1.115,-11.69,17.423,.081,.039,fascia)
	box(0.,.081,-11.67,17.423,.148,.071,ink)
	box(0.,3.511,-11.562,17.49,.278,.23,slab)
	for s in [-1.,1.]:
		box(s*8.89,1.825,-6.,.22,3.65,12.,siding,"stone")
		box(s*8.75,2.37,-6.,.061,2.56,11.57,plaster)
		box(s*8.745,.551,-6.,.074,1.083,11.57,paint)
		box(s*8.696,1.115,-6.,.036,.081,11.56,fascia)
		box(s*8.681,.081,-6.,.059,.148,11.56,ink)
		box(s*8.637,3.511,-6.,.172,.278,11.517,slab)
		# Shopfront glazing is inset behind the return walls and transoms.
		box(s*4.8025,.437,-.106,7.955,.874,.212,siding,"stone")
		box(s*4.8025,3.206,-.106,7.955,.888,.212,siding,"stone")
		box(s*4.8025,.271,.038,7.955,.542,.082,slab)
		for pair in [[1.4125,1.175],[4.965,.63],[8.326,.908]]:
			box(s*pair[0],1.818,-.106,pair[1],1.888,.212,siding,"stone")
		window_bay(s*3.325,2.65)
		window_bay(s*6.576,2.592)
		box(s*8.567,1.903,.106,.141,3.718,.139,rust)
		for y in [.38,1.84,3.56]:box(s*8.567,y,.109,.205,.081,.19,iron)
		for j in 3:
			# Insulated conduits and eaves on exposed gable ends.
			box(s*9.057,2.704+j*.115,-6.,.106,.095,11.58,iron)
			box(s*9.069,2.815,-2.15-j*3.81,.157,.498,.078,rust)
		p.prop("Ventilation_2",Vector3(s*9.043,2.075,-8.72),.608,s*PI*.5,false)
	box(0,3.,-.106,1.65,1.3,.212,siding,"stone")
	box(0,3.622,.127,18.158,.177,.212,trim)
	for x in [-6.248,3.822]:
		box(x,4.484,-8.25,1.13,.912,1.092,siding)
		box(x,5.029,-8.25,1.32,.188,1.243,iron)
		for k in 4:box(x,4.34+.109*k,-7.685,.778,.071,.06,ink)

func window_bay(x,w):
	p.opening(Vector3(x,2.14,-.344),Vector3.FORWARD,w)
	box(x,1.818,-.124,w,1.888,.022,window,"glass")
	for y in [.916,2.351,2.722]:box(x,y,-.105,w,.084,.172,trim)
	for j in 4:box(x+(w-.081)*(j/3.-.5),1.818,-.11,.081,1.887,.179,trim)
	box(x,.851,.048,w+.144,.098,.432,slab)
	if medical:
		# A decayed steel grille with one broken section.
		for k in 9:
			if k==3 and x>6.:continue
			box(x+(k-4)*.288,1.636,.127,.021,1.518,.024,iron)
		for y in [1.084,1.947,2.288]:box(x,y,.125,w,.038,.042,iron)
	else:
		box(x,1.198,.008,w,.254,.038,fascia)
		box(x,1.352,.008,w,.029,.038,paint)

func entrance():
	for s in [-1.,1.]:
		box(s*.896,1.175,-.059,.142,2.35,.346,fascia)
		box(s*.989,1.189,.054,.049,2.38,.132,trim)
		if not medical:
			for k in 7:
				box(s*(2.36+k*.855),2.803,.363,.846,.264,.821,trim if k%2 else fascia)
			box(s*4.928,2.924,.347,6.007,.072,.865,snow)
	box(0,2.424,-.047,2.023,.148,.342,fascia)
	box(0,2.679,.786,5.592,.158,1.748,iron,"metal")
	box(0,2.798,.786,5.618,.082,1.743,snow)
	box(0,2.659,1.687,5.663,.212,.092,fascia)
	for x in [-2.314,2.314]:
		p.strut(Vector3(x,2.021,.032),Vector3(x,2.616,1.422),.071,iron)
	box(0,2.556,.871,1.014,.091,.202,glow)
	p.lamp(Vector3(0,2.432,.83),"ffcf8d",5.4,1.55)
	box(0,3.334,.292,8.35,1.021,.293,ink)
	box(0,3.334,.442,8.249,.929,.044,fascia)
	for y in [2.917,3.744]:box(0,y,.467,8.121,.034,.029,trim)
	# Broken enamel, rain streaks and bolt heads at the edge of the lettering.
	for i in 36:
		var x=3.95*sin(i*37.65)
		var top=1. if i%3 else -1.
		var len=.047+.028*(i%5)
		box(x,3.334+top*(.466-len*.5),.486,.036+.016*(i%4),len,.018,rust if i%3 else iron)
	for s in [-1.,1.]:
		for y in [3.001,3.666]:box(3.956*s,y,.477,.059,.059,.04,trim)
	if medical:
		p.sign_text("П О Л И К Л И Н И К А",Vector3(.344,3.34,.495),.573)
		box(-3.324,3.342,.488,.652,.213,.099,glow)
		box(-3.324,3.342,.49,.218,.65,.103,glow)
	else:
		p.sign_text("П Р О Д У К Т Ы",Vector3(0,3.336,.495),.653,"ffe6b2")
	box(1.474,1.656,.047,.722,.489,.084,fascia)
	p.sign_text("14" if medical else "16",Vector3(1.475,1.656,.098),.341)
	box(-1.435,1.526,.041,.639,.952,.07,iron)
	box(-1.435,1.526,.089,.596,.906,.031,trim)
	p.sign_text("ПРИЁМ" if medical else "РЕЖИМ",Vector3(-1.435,1.791,.114),.16,"363e39")
	for i in 6:box(-1.435,1.604-i*.072,.117,.31 if i%3 else .459,.021,.012,iron)
	box(0,.02,-.893,1.72,.021,1.133,ink)
	for i in 9:box(0,.036,-.41-i*.118,1.661,.012,.041,iron)

func door(parent):
	# The moving body itself is the hinge, so line-of-sight queries may
	# exclude the leaf without inheriting the doorframe's collision.
	var hinge=StaticBody3D.new()
	parent.add_child(hinge)
	hinge.position=Vector3(-.825,0.,0.)
	hinge.name="ClinicDoor" if medical else "MarketDoor"
	hinge.set_meta("surface","metal")
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(1.64,2.342,.096)
	shape.position=Vector3(.825,1.179,0.)
	hinge.add_child(shape)
	var leaf=Props.new()
	hinge.add_child(leaf)
	leaf.setup(z)
	leaf.box(Vector3(.825,1.179,0.),shape.shape.size,fascia)
	for side in [-1.,1.]:
		leaf.box(Vector3(.825,1.468,.053*side),Vector3(1.293,1.227,.041),iron)
		leaf.box(Vector3(.825,1.468,.078*side),Vector3(1.162,1.084,.028),ink)
		for i in 6:leaf.box(Vector3(.825,.141+i*.1,.065*side),Vector3(1.397,.037,.044),paint)
		leaf.box(Vector3(1.498,1.118,.094*side),Vector3(.121,.424,.085),iron)
		leaf.box(Vector3(1.396,1.214,.148*side),Vector3(.298,.047,.081),trim)
		for y in [1.79,1.335]:leaf.box(Vector3(.825,y,.107*side),Vector3(1.201,.053,.048),paint)
	leaf.finish()
	return hinge

func interior():
	# Door, central aisle, and stock anchors are shared with old saves. The
	# grocer is self-service. The clinic has a protected staff side.
	if medical:
		for q in [Vector2(-4.28,-3.98),Vector2(4.71,-6.68),Vector2(-6.68,-8.95),Vector2(.1,-9.44)]:
			strip_light(q.x,q.y,.61 if q.x< -6. else 1.)
	else:
		for q in [Vector2(-5.82,-2.28),Vector2(3.34,-4.76),Vector2(-2.382,-7.39),Vector2(.41,-10.556)]:
			strip_light(q.x,q.y,.84 if q.y< -6. else 1.)
	for side in [-1.,1.]:
		box(7.941*side,3.403,-5.973,.084,.121,11.42,iron)
		for j in 3:box(7.941*side,3.489,-1.48-j*4.19,.141,.321,.059,iron)

func strip_light(x,d,factor):
	box(x,3.508,d,2.092*factor,.188,.382,iron)
	for k in [-1.,1.]:box(x,3.387,d+.096*k,1.956*factor,.075,.072,glow)
	task_light(Vector3(x,3.085,d))

func overhead(x,d,title,w=2.486):
	for k in [-1.,1.]:box(x+k*(w*.5-.19),3.163,d,.027,.98,.033,iron)
	box(x,2.568,d,w,.471,.08,fascia)
	box(x,2.359,d+.046,w-.055,.031,.041,trim)
	p.sign_text(title,Vector3(x,2.568,d+.058),.265)

func notice(x,d,w=2.68):
	box(x,1.964,d,w,1.526,.066,wood)
	for i in 4:
		var px=x+w*(i-1.5)*.236
		var y=1.871+.179*sin(i*1.732)
		box(px,y,d+.053,w*.202,.93,.039,paint if i==2 else plaster)
		box(px,y+.29,d+.081,w*.163,.105,.025,fascia)
		for k in 5:box(px,y-.174+k*.069,d+.082,w*(.132 if k%2 else .154),.021,.019,iron)

func task_light(pos:Vector3):
	# Fluorescents still run in daylight. Keep their reach and draw range local.
	var light=OmniLight3D.new()
	p.add_child(light)
	light.position=pos
	light.light_color=Color("d2ddbd" if medical else "edc492")
	light.light_energy=1.46
	light.omni_range=4.82
	light.distance_fade_enabled=true
	light.distance_fade_begin=23.
	light.distance_fade_length=9.

func counter(x,d,w):
	# Clipped to the counter top height used by the three real pickups.
	box(x,.449,d,w-.126,.874,.801,paint if medical else wood,"wood")
	box(x,.928,d,w,.094,.914,slab if medical else iron,"metal")
	box(x,.085,d+.404,w-.132,.146,.041,ink)
	for i in 5:
		var px=x+w*(i-2)*.19
		box(px,.464,d+.41,w*.174,.531,.027,fascia)
		box(px,.467,d+.43,w*.154,.436,.021,paint if medical else wood)
		box(px,.764,d+.418,w*.098,.043,.051,iron)

func surgery():
	# Intake to the left of the door. The L return and a glazed transom
	# separate the reception desk from the public waiting chairs.
	counter(-3.731,-5.046,4.589)
	box(-5.683,.487,-3.608,.685,.949,1.987,paint,"wood")
	box(-5.683,.95,-3.605,.737,.064,2.032,slab)
	overhead(-3.278,-4.601,"ПРИЁМ")
	for x in [-5.82,-3.11,-1.627]:box(x,1.679,-4.923,.052,1.417,.082,iron)
	box(-3.721,2.386,-4.923,4.252,.067,.088,iron)
	box(-4.473,1.686,-4.924,2.66,1.351,.048,window,"glass")
	box(-2.364,2.019,-4.924,1.441,.665,.049,window,"glass")
	p.prop("computer_monitor",Vector3(-4.514,.976,-5.249),.413,PI-.28,false)
	p.prop("computer_keyboard",Vector3(-4.274,.976,-5.354),.03,PI,false)
	p.prop("paper_stack",Vector3(-3.58,.976,-4.692),.037,.147,false)
	p.prop("desk_phone",Vector3(-5.696,.983,-3.86),.145,.75,false)
	p.prop("conference_chair",Vector3(-4.294,.012,-6.173),.95,PI+.32)
	# Exam room on one side of the spine. A full-height partition blocks
	# sightlines to the couch from the street and leaves a 1.7 m doorway.
	box(6.399,1.832,-4.924,4.641,3.634,.179,plaster,"stone")
	box(6.41,.703,-4.815,4.613,1.363,.063,paint)
	box(6.409,1.412,-4.779,4.613,.06,.058,fascia)
	notice(6.718,-4.789,2.527)
	box(1.307,1.824,-6.062,.151,3.628,2.325,plaster,"stone")
	box(1.307,1.824,-10.346,.151,3.628,2.797,plaster,"stone")
	box(1.306,3.026,-8.089,.146,1.194,1.735,plaster,"stone")
	box(1.204,2.175,-6.732,.054,.422,.39,fascia)
	counter(2.698,-5.032,2.765)
	# Pass-through with a raised sill. Staff can use the side entrance,
	# patients cannot see directly to the examination couch from the door.
	box(2.697,2.942,-5.148,2.785,1.402,.142,plaster,"stone")
	for x in [1.56,3.797]:box(x,1.604,-5.148,.553,1.267,.142,paint,"stone")
	box(2.69,2.219,-5.047,1.772,.095,.096,fascia)
	box(2.69,1.912,-5.135,1.697,.506,.047,window,"glass")
	box(2.69,1.631,-5.076,1.741,.065,.091,iron)
	p.prop("circular_desklamp",Vector3(2.598,.834,-10.817),.451,.589,false)
	overhead(2.694,-4.759,"ПРОЦЕДУРЫ",2.69)
	for i in 3:
		var d=-6.383-i*.94
		box(5.624,1.14,d,.071,1.53,.93,z.surf("a2ae94","cloth"),"wood")
		box(5.624,1.941,d,.106,.081,.952,iron)
		box(5.624,.917,d+.419,.064,1.81,.061,iron)
		box(5.624,.062,d+.419,.49,.114,.093,iron)
	box(7.446,.703,-7.289,.839,.172,2.334,iron,"metal")
	box(7.446,.883,-7.289,.81,.203,2.275,fascia,"metal")
	box(7.45,1.052,-6.528,.767,.154,.524,trim)
	for s in [-1.,1.]:box(7.443,.35,-7.287+s*.923,.64,.696,.092,iron,"metal")
	p.prop("Metal_cabinet_1",Vector3(6.912,.012,-11.228),1.943)
	p.prop("desk1_weathered",Vector3(3.325,.012,-10.977),.819)
	p.prop("conference_chair",Vector3(3.592,.012,-9.864),.91,.151)
	p.prop("paper_stack",Vector3(3.636,.834,-10.866),.045,.152,false)
	# Bank of chairs faces reception. The pharmacy hatch is deliberately
	# narrow, with a separate archive and no second copy of the front desk.
	for j in 4:
		var x=5.145+j*.872
		box(x,.52,-3.15,.753,.122,.671,fascia,"metal")
		box(x,.869,-3.404,.734,.614,.087,paint,"metal")
		for k in [-1.,1.]:box(x+k*.302,.273,-3.139,.069,.456,.465,iron)
	box(6.46,.296,-3.131,3.514,.108,.1,iron)
	p.prop("armchair_red",Vector3(-7.537,.011,-1.856),1.028,2.152)
	p.prop("wall_clock",Vector3(4.947,2.571,-4.806),.369,0.,false)
	box(-.613,.451,-11.154,3.628,.884,.828,paint,"wood")
	box(-.617,.93,-11.14,3.656,.09,.882,slab,"stone")
	box(-.576,1.988,-11.627,3.464,1.936,.137,fascia)
	p.sign_text("АПТЕКА",Vector3(-.571,2.648,-11.527),.312)
	for i in 7:box(-.568,1.549+i*.115,-11.537,3.266,.062,.049,paint)
	box(-.231,1.349,-11.451,1.053,.482,.08,ink)
	p.prop("file_cabinet_large_open",Vector3(-3.579,.011,-11.001),1.059,PI)
	p.prop("book_case",Vector3(-6.217,.012,-11.231),2.16)
	p.prop("books",Vector3(-6.431,.488,-11.158),.282,0.,false)

func market():
	# Register beside the window where staff can see the entrance and both
	# aisles. Produce scales sit opposite it. Bottled water is at the cold case.
	counter(-5.699,-2.231,3.698)
	overhead(-5.61,-2.105,"КАССА",2.012)
	box(-4.822,1.123,-2.217,.806,.283,.626,ink)
	box(-4.822,1.345,-2.268,.71,.173,.378,trim)
	box(-4.822,1.36,-2.064,.593,.093,.046,ink)
	for i in 7:box(-5.114+i*.095,1.272,-2.03,.063,.044,.078,paint)
	p.prop("desk_phone",Vector3(-7.151,.976,-2.181),.143,.25,false)
	box(-6.073,.991,-2.218,1.382,.021,.616,ink)
	p.prop("conference_chair",Vector3(-4.892,.012,-1.284),.84,-.104)
	# Parallel gondolas have different lengths. Endcaps leave the main
	# passage clear even when a customer stands in front of the tinned goods.
	for row in [[-2.4,-6.485,4.017,4],[-5.776,-6.181,2.935,3]]:
		var x=row[0];var d=row[1];var length=row[2]
		p.block(Vector3(x,.904,d-.448),Vector3(1.132,1.797,length-.896),"metal")
		box(x,1.041,d,1.114,1.918,.087,iron)
		for j in row[3]:
			var h=.213+j*.367
			box(x,h,d,1.136,.056,length,paint if j!=2 else iron)
			for s in [-1.,1.]:
				box(x+.574*s,h-.02,d,.031,.099,length,fascia)
				for k in 4:
					if (k+2*j)%5==1:continue
					box(x+.596*s,h-.016,d+length*(k-1.5)*.234,.018,.052,.184,trim)
		for end in [-1.,1.]:
			box(x,.229,d+end*(length*.5-.375),1.139,.411,.497,wood)
			for side in [-.518,.518]:box(x+side,.995,d+end*(length*.5-.055),.083,1.973,.077,iron)
		box(x,.941,d+length*.5-.443,1.142,.068,.894,wood,"wood")
		box(x,1.607,d+length*.5-.47,1.142,.072,.936,iron)
		box(x,1.621,d+length*.5,.985,.114,.055,fascia)
	overhead(-2.413,-5.437,"КОНСЕРВЫ",2.683)
	# The source coolers are multi-bay meshes. A shallow freezer leaves a
	# walkable aisle instead of a second bank intersecting the gondola.
	box(-8.108,.474,-6.08,1.026,.907,3.674,trim,"metal")
	box(-8.108,.956,-6.08,1.043,.081,3.714,iron)
	for j in 4:
		var d=-4.724-j*.904
		box(-8.119,1.002,d,.908,.033,.844,ink)
		box(-8.119,1.032,d,.911,.017,.849,window)
		box(-7.755,1.073,d,.044,.084,.361,trim)
	for j in 9:box(-7.587,.351,-4.419-j*.052,.023,.286,.027,ink)
	box(-8.621,1.59,-6.096,.108,.422,3.57,fascia)
	for j in 6:box(-8.549,1.57,-4.688-j*.536,.048,.251,.386,trim)
	# Receiving bay with a short partition, pallets and a return route to
	# the water point. No storage crates in the checkout queue.
	box(-6.463,1.589,-8.85,4.48,3.118,.142,wood,"wood")
	notice(-6.153,-8.74)
	p.prop("Palet_stack",Vector3(-6.659,.011,-10.637),.542,.033)
	p.prop("Box_wood",Vector3(-6.659,.554,-10.637),.719,-.119)
	p.prop("Box_wood",Vector3(-4.684,.011,-10.521),.803,.28)
	p.prop("Ventilation_2",Vector3(-5.222,2.541,-11.724),.586,0.,false)
	box(0,.466,-11.133,1.301,.891,.901,iron,"metal")
	box(0,.934,-11.123,1.343,.082,.909,trim,"metal")
	box(0,1.463,-11.611,1.374,.956,.084,fascia)
	box(0,1.934,-11.104,1.363,.105,1.026,iron)
	p.sign_text("ВОДА",Vector3(0,2.341,-11.549),.312)
	# Wall bakery shelves, a produce island and two-tiered wooden bins.
	for k in 3:
		var d=-2.772-k*2.637
		box(8.534,1.176,d,.096,2.312,2.511,wood,"wood")
		for j in 4:
			box(8.123,.444+j*.416,d,.767,.068,2.519,wood)
			box(7.72,.492+j*.416,d,.051,.149,2.508,trim)
		p.block(Vector3(8.151,1.046,d),Vector3(.837,2.088,2.512),"wood")
	counter(3.524,-5.043,3.644)
	overhead(3.754,-4.949,"ОВОЩИ",2.446)
	for i in 3:
		var x=2.287+i*1.271
		box(x,.486,-6.39,1.221,.942,1.763,wood,"wood")
		for k in 2:
			var d=-6.002-k*.828
			box(x,1.+k*.17,d,1.203,.126+k*.34,.794,ink)
			for side in [-1.,1.]:
				box(x+side*.567,1.065+k*.346,d,.061,.261,.772,wood)
				box(x,1.085+k*.346,d+side*.391,1.188,.208,.048,wood)
			box(x,1.108+k*.346,d+.423,.268,.139,.033,trim)
	overhead(7.42,-8.634,"ХЛЕБ",1.678)
	for i in 2:p.prop("Box_wood",Vector3(5.684+i*1.187,.011,-10.564),.697+i*.233,-.21*i)
	box(4.383,1.041,-5.,.705,.117,.56,iron)
	box(4.383,1.365,-5.,.51,.456,.399,paint)
	box(4.383,1.624,-5.,.768,.065,.57,trim)
	box(4.383,1.365,-4.79,.433,.318,.024,plaster)
	for i in 9:box(4.203+i*.045,1.477,-4.767,.014,.047 if i%2 else .078,.024,iron)
	p.strut(Vector3(4.383,1.259,-4.762),Vector3(4.465,1.405,-4.761),.021,rust)
