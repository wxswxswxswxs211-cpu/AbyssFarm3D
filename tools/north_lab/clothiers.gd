extends "res://coast_props.gd"
# Quay clothiers. The concrete apartment, address plaque, canopy and drain
# belong to PortBlocks, this node replaces only its first four metres.
const PROPS=preload("res://coast_props.gd")
var brick
var wall
var green
var tile
var iron
var black
var oak
var trim
var gold
var red
var white
var glass
var silver
var coats=SurfaceTool.new()
var fabric

func palette():
	brick=zone.coating("a87d63","lime")
	wall=zone.coating("e2d6be","lime")
	green=zone.coating("56766f","oil")
	tile=zone.coating("ada591","lino")
	iron=zone.coating("375653","oil")
	black=zone.coating("2c3433")
	oak=zone.coating("976c4e","veneer")
	trim=zone.coating("4f3b2f","veneer")
	gold=zone.coating("c9a16a")
	red=zone.coating("893832","oil")
	white=zone.coating("eddaba","linen")
	glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.32,.5,.49,.17)
	silver=zone.coating("8a9d9f").duplicate()
	silver.roughness=.32
	silver.metallic=.26
	glass.roughness=.32
	glass.cull_mode=BaseMaterial3D.CULL_DISABLED

func build(store):
	palette()
	envelope()
	store.door=entrance()
	var till=new()
	add_child(till)
	till.name="CashDesk"
	till.setup(zone)
	till.transform=store.TILL
	till.palette()
	till.counter(store)
	till.finish()
	till.set_process(false)
	shop_floor()
	fitting_rooms()
	alterations()
	store.rear_door=preload("res://clothiers_receiving.gd").new().build(self)
	lighting()
	fabric=zone.surf("ffffff","cloth").duplicate()
	fabric.vertex_color_use_as_albedo=true
	for i in range(store.RAIL_START,store.STOCK.size()):
		var id=store.STOCK[i]
		var at=store.AT[i]+Vector3.UP*.545
		var yaw=1.225+.043*i if at.x>7. else .1*cos(i*2.)
		store.rails[id]=coat(at,int(id.right(1)),yaw)
		store.rails[id].name=id
	finish()

func panel(x,y,z,w,h,d,mat,solid:=""):
	box(Vector3(x,y,z),Vector3(w,h,d),mat,solid)

func envelope():
	panel(0,-.052,8.5,17.,.158,17.,tile,"stone")
	panel(0,3.8,8.5,17.,.363,17.,zone.coating("e8e3ce","perforated"),"stone")
	panel(0,3.88,8.5,17.16,.172,17.16,zone.surf("a59984","concrete"))
	panel(0,3.775,8.5,17.09,.061,17.09,black)
	for s in [-1.,1.]:
		panel(8.38*s,1.82,8.5,.24,3.64,17.,brick,"stone")
		panel(8.236*s,2.42,5.55,.09,2.43,10.56,wall)
		panel(8.23*s,.641,5.55,.11,1.25,10.56,green)
		panel(8.139*s,1.29,5.55,.091,.075,10.56,iron)
		panel(8.14*s,.123,5.55,.092,.21,10.56,trim)
		var x=4.83*s
		panel(7.95*s,1.83,.13,.64,3.66,.26,brick,"stone")
		panel(1.458*s,1.82,.13,1.176,3.64,.263,wall,"stone")
		panel(x,.287,.132,5.58,.574,.262,green,"stone")
		panel(x,.565,.448,5.58,.113,1.13,trim,"wood")
		panel(x,3.14,.134,5.59,1.15,.267,wall,"stone")
		panel(x,1.6,.137,5.6,2.,.041,glass,"glass")
		for j in 6:
			panel(x+(j-2.5)*1.097,1.58,.13,.086,2.04,.164,iron)
		for y in [.654,2.226,2.555]:
			panel(x,y,.126,5.564,.086,.174,iron)
		panel(x,3.128,-.072,5.82,.98,.19,black)
		panel(x,3.14,-.185,5.76,.91,.064,red)
		for y in [2.726,3.55]:panel(x,y,-.228,5.68,.034,.061,gold)
		sign_text("ОДЕЖДА" if s<0 else "ОБУВЬ",Vector3(x,3.136,-.224),.606,"ffe8b5",PI)
		# A slim enamel hood over the lettering catches the last light,
		# with much shorter falloff than the lamp over the entrance.
		panel(x,3.687,-.261,5.808,.066,.57,iron)
		panel(x,3.627,-.52,5.858,.128,.056,black)
		panel(x,3.635,-.411,2.089,.042,.127,zone.surf("d3c59e","",true))
		for dx in [-2.63,-1.544,1.544,2.63]:
			panel(x+dx,3.481,-.226,.041,.039,.036,black)
		lamp(Vector3(x,3.341,-.892),Color("ffd9ad"),2.972,1.367)
		panel(x,.172,-.04,5.612,.233,.116,zone.coating("656455","aggregate"))
		panel(x,.534,-.091,5.63,.081,.236,iron)
		# Glazed display window with a wooden riser.
		panel(x,.81,.975,5.46,.42,.243,oak,"wood")
		panel(x,1.048,.95,5.53,.093,.453,trim)
		panel(x,2.32,.637,5.29,.046,.044,gold)
		if s>0:
			# Shoe window. Empty boxes are part of the display.
			for i in 5:
				for j in [2,1,3,2,1][i]:
					carton(Vector3(x-.998+i*.502,1.096+j*.178,.801),i+j)
			promo(Vector3(x+.52,2.335,.519),.783,"−30%")
		else:
			for h in [-6.402,-4.7,-3.273]:hanger(Vector3(h,2.32,.65),.16)
		for dx in [-2.18,2.18]:
			panel(x+dx,.745,.666,.648,.247,.42,oak)
			panel(x+dx,.902,.666,.61,.087,.419,white)
	panel(0,3.067,.14,1.76,1.2,.28,green,"stone")
	panel(0,.034,1.146,2.38,.012,1.59,zone.coating("514b3e","linen"))
	for j in 12:panel(0,.043,.46+j*.127,2.29,.007,.032,trim)
	for s in [-1.,1.]:panel(.868*s,1.263,.15,.086,2.47,.31,iron)
	panel(0,2.48,.154,1.8,.081,.317,iron)
	panel(0,.057,.14,1.69,.054,.347,black)
	panel(-1.329,1.645,-.034,.629,.439,.036,iron)
	sign_text("9 — 19",Vector3(-1.329,1.659,-.06),.118,"f5ddae",PI)

func entrance():
	var door=zone.collide(self,Vector3(-.824,.037,.171),Vector3(1.648,2.383,.096))
	door.name="ShopDoor"
	door.set_meta("surface","wood")
	door.get_child(0).position=Vector3(.824,1.195,0)
	var p=PROPS.new()
	door.add_child(p);p.setup(zone)
	p.box(Vector3(.824,.454,0),Vector3(1.64,.91,.097),iron)
	p.box(Vector3(.824,1.591,0),Vector3(1.494,1.415,.043),glass)
	for x in [.067,.837,1.582]:
		p.box(Vector3(x,1.212,0),Vector3(.117,2.39,.124),iron)
	for h in [.106,.853,2.306]:
		p.box(Vector3(.824,h,0),Vector3(1.642,.136,.15),black)
	for s in [-1.,1.]:
		p.box(Vector3(1.37,1.015,.141*s),Vector3(.068,.468,.059),gold)
		for h in [.82,1.21]:p.box(Vector3(1.37,h,.087*s),Vector3(.058,.05,.112),gold)
		for x in [.453,1.211]:p.box(Vector3(x,.471,.064*s),Vector3(.537,.441,.04),green)
	p.finish();p.set_process(false)
	return door

func counter(store):
	# Carcass and rails leave the entire travel of both drawers empty.
	panel(0,.297,7.751,4.024,.55,.94,trim,"wood")
	panel(0,.932,7.746,4.072,.102,1.012,oak,"wood")
	panel(0,.989,7.746,4.148,.038,1.065,trim)
	panel(0,.727,8.175,4.024,.393,.106,iron,"wood")
	panel(0,.728,7.738,.126,.398,.921,oak,"wood")
	panel(0,.952,7.224,4.07,.035,.029,gold)
	for s in [-1.,1.]:
		panel(s*1.816,.729,7.742,.399,.39,.919,oak,"wood")
		panel(s*1.817,.51,7.267,.37,.681,.067,iron)
		panel(s*.846,.346,7.262,1.52,.344,.066,oak)
		panel(s*.846,.345,7.221,1.38,.253,.041,trim)
		var i=store.trays.size()
		var front=zone.collide(self,Vector3((store.TILL.affine_inverse()*store.AT[i]).x,0.,7.27),Vector3(1.532,.301,.073))
		front.name="Drawer"+str(i)
		front.get_child(0).position.y=.725
		front.set_meta("surface","wood")
		var p=PROPS.new()
		front.add_child(p);p.setup(zone)
		p.box(Vector3(0,.725,0),Vector3(1.532,.301,.078),oak)
		p.box(Vector3(0,.72,-.043),Vector3(1.457,.214,.022),iron)
		p.box(Vector3(0,.74,-.066),Vector3(.345,.104,.036),gold)
		p.box(Vector3(0,.735,-.092),Vector3(.291,.068,.02),black)
		p.box(Vector3(0,.789,-.099),Vector3(.35,.029,.07),gold)
		p.box(Vector3(0,.586,.394),Vector3(1.506,.034,.732),oak)
		p.box(Vector3(0,.714,.756),Vector3(1.491,.272,.042),trim)
		for end in [-.74,.74]:p.box(Vector3(end,.713,.4),Vector3(.041,.269,.722),trim)
		p.finish();p.set_process(false)
		store.trays.append(front)
	# Register, customer display and telephone.
	panel(1.598,1.108,7.716,.664,.2,.584,iron)
	panel(1.598,1.255,7.615,.619,.12,.322,white)
	panel(1.603,1.356,7.591,.557,.118,.235,black)
	sign_text("  0.00",Vector3(1.582,1.365,7.466),.093,"c2dbb3",PI)
	for i in 6:
		for j in 3:panel(1.38+i*.087,1.229,7.821+.068*j,.064,.057,.051,red if i==0 else white)
	prop("desk_phone",Vector3(-1.626,1.008,7.656),.202,.54,false)
	prop("books",Vector3(-1.148,1.008,7.78),.18,1.47,false)
	for x in [-1.93,1.93]:
		strut(Vector3(x,3.61,7.718),Vector3(x,2.594,7.718),.023,black)
	panel(0,2.66,7.716,4.064,.59,.085,iron)
	for y in [2.421,2.9]:panel(0,y,7.654,4.,.026,.053,gold)
	sign_text("КАССА",Vector3(0,2.66,7.66),.385,"f5d697",PI)
	# Shelved brown-paper parcels behind the till.
	for x in [-1.893,0.,1.893]:
		panel(x,1.39,10.777,1.868,2.72,.069,trim,"wood")
		for h in [.158,.717,1.283,1.805,2.32,2.753]:
			panel(x,h,10.466,1.859,.066,.58,oak,"wood")
			for j in 3:
				if h>2.5 or (j+int(h*10)+floori(x))%4==0:continue
				var at=x+(j-1)*.568
				var ht=.211+.063*((int(h*10)+j)%3)
				panel(at,h+ht*.5+.037,10.437,.522,ht,.439,wall if j==1 else oak)
				panel(at,h+ht+.05,10.431,.544,.06,.459,iron if j==2 else trim)
				panel(at+.088,h+.167,10.214,.188,.075,.015,wall)
	for x in [-2.844,-.95,.95,2.844]:panel(x,1.39,10.498,.084,2.82,.574,trim,"wood")


func carton(at,index):
	var mat=[wall,iron,oak,green][index%4]
	box(at+Vector3.UP*.076,Vector3(.406,.152,.321),mat)
	box(at+Vector3.UP*.152,Vector3(.416,.049,.333),red if index%3==0 else trim)
	box(at+Vector3(.086,.071,-.165),Vector3(.127,.062,.009),white)

func promo(at,w,title):
	box(at,Vector3(w,.398,.038),red)
	sign_text(title,at+Vector3.FORWARD*.023,.242,"f2dfb3",PI)
	sign_text(title,at+Vector3.BACK*.023,.242,"f2dfb3")

func hanger(at,yaw):
	var base=Transform3D(Basis(Vector3.UP,yaw),at)
	strut(at,base*Vector3(0,-.116,0),.017,gold)
	for s in [-1.,1.]:strut(base*Vector3(0,-.111,0),base*Vector3(.238*s,-.224,0),.019,oak)
	strut(base*Vector3(-.237,-.224,0),base*Vector3(.237,-.224,0),.012,trim)

func island(x,d,w,l):
	panel(x,.765,d,w,.129,l,oak,"wood")
	panel(x,.661,d,w-.111,.135,l-.092,trim)
	for dx in [-1.,1.]:
		for dz in [-1.,1.]:panel(x+(w*.5-.147)*dx,.316,d+(l*.5-.103)*dz,.117,.603,.111,trim,"wood")

func shop_floor():
	# Footwear at the east window, with a space to sit and a low sloping mirror.
	island(4.78,2.548,2.884,1.014)
	carton(Vector3(4.72,.831,2.34),0)
	carton(Vector3(4.672,1.009,2.378),2)
	panel(5.098,.458,5.481,1.824,.159,.637,zone.coating("713e31","linen"),"wood")
	for x in [4.392,5.784]:panel(x,.225,5.481,.104,.423,.572,trim,"wood")
	panel(7.466,1.735,2.036,1.053,2.4,.083,trim,"wood")
	looking_glass(Vector3(7.466,1.745,2.094),.934,2.259,1.)
	# Single sorting table, with a walkable aisle either side.
	island(.233,5.127,1.197,2.563)
	prop("paper_stack",Vector3(.488,.831,6.019),.071,.29,false)
	promo(Vector3(.224,1.228,5.91),.821,"−50%")
	panel(.227,1.01,5.916,.041,.366,.047,iron)
	# The wall rail and the free-standing rail run perpendicular to each other.
	for end in [2.91,6.8]:panel(7.48,1.135,end,.049,2.253,.05,iron)
	panel(7.48,2.244,4.846,.08,.072,3.99,gold)
	panel(7.48,.22,4.846,.94,.38,4.056,oak,"wood")
	for d in [3.97,4.129,5.556,5.713]:hanger(Vector3(7.48,2.24,d),1.29)
	for x in [-4.038,.379]:
		panel(x,1.147,8.42,.059,2.251,.057,iron)
		panel(x,.119,8.42,.139,.139,1.057,black)
	panel(-1.826,2.242,8.42,4.477,.06,.068,gold)
	panel(-1.826,.228,8.42,4.526,.329,.751,trim,"wood")
	for x in [-2.828,-2.597,-1.354,-.878]:hanger(Vector3(x,2.24,8.42),.283)
	panel(5.012,.035,7.528,5.452,.013,1.551,zone.coating("734639","linen"))
	for z in [6.921,8.129]:panel(5.012,.046,z,5.238,.007,.051,zone.surf("bd9f78","cloth"))

# Painted reflection bands keep the PSX surface readable without a second
# camera in each booth. No aged sheet metal on the glass faces.
func looking_glass(at,width,height,side):
	var glint=zone.coating("b4c7c6")
	box(at,Vector3(width,height,.041),silver)
	for shift in [-1.,1.]:
		box(at+Vector3(shift*width*.489,0.,side*.028),Vector3(.019,height,.021),gold)
		box(at+Vector3(.0,shift*height*.493,side*.028),Vector3(width,.022,.021),gold)
	for k in 3:
		var a=at+Vector3(-width*.453,.138+k*.129,side*.028)
		strut(a,a+Vector3(width*.886,.511,0.),.051 if k==1 else .023,glint)
	for x in [-.32,.32]:
		for y in [-.861,.861]:box(at+Vector3(x,y,side*.029),Vector3(.053,.047,.03),iron)

func fitting_rooms():
	# Two adjoining bays share one mirror wall. Only the far one is curtained off.
	for x in [2.04,4.92,7.897]:
		panel(x,1.43,9.636,.116,2.809,2.339,oak,"wood")
		panel(x,2.88,9.636,.142,.094,2.373,trim)
	panel(4.968,2.863,8.463,5.964,.097,.087,black)
	panel(4.968,3.137,8.466,5.969,.455,.111,green)
	sign_text("ПРИМЕРОЧНЫЕ",Vector3(4.966,3.112,8.387),.309,"fff0d7",PI)
	var strip=OmniLight3D.new()
	strip.position=Vector3(4.085,2.901,7.56)
	strip.light_energy=.82
	strip.omni_range=2.981
	strip.light_color=Color("ffe1bb")
	strip.distance_fade_enabled=true
	strip.distance_fade_begin=14.
	strip.distance_fade_length=8.
	add_child(strip)
	for x in [3.48,6.4]:
		var velvet=zone.coating("813e32" if x<4. else "604636","linen")
		var n=5 if x<4. else 16
		for j in n:
			var pt=Vector3(x+1.277-j*.167,1.573,8.464+.05*(j%2))
			box(pt,Vector3(.233,2.411,.066),velvet,"",.61 if j%2 else -.61)
			box(pt+Vector3.UP*1.217,Vector3(.052,.101,.059),gold)
		block(Vector3(x+1.361-n*.0835,1.276,8.465),Vector3(n*.167,2.516,.185),"wood")
		panel(x,1.43,10.751,1.191,2.316,.093,trim)
		looking_glass(Vector3(x,1.43,10.691),1.099,2.194,-1.)
		panel(x+.997,.283,10.318,.602,.49,.648,trim,"wood")
		panel(x+.997,.52,10.318,.633,.079,.668,oak)
		for h in [1.39,1.956]:panel(x-1.293,h,9.789,.118,.074,.101,gold)

func alterations():
	# Small alterations bench on the staff side, next to the return shelves.
	panel(-5.927,.751,10.16,3.576,.146,1.036,oak,"wood")
	for x in [-7.451,-4.401]:panel(x,.395,10.16,.422,.726,.892,trim,"wood")
	prop("conference_chair",Vector3(-5.82,.037,9.24),.918,PI-.27)
	prop("circular_desklamp",Vector3(-5.211,.824,10.25),.465,-.44,false)
	prop("books",Vector3(-6.91,.824,10.12),.245,.1,false)
	panel(-6.13,1.998,10.742,2.656,1.471,.053,trim)
	for i in 4:
		var x=-7.06+.601*i
		var y=1.971+.139*sin(i*1.957)
		panel(x,y,10.686,.534,.883,.043,wall if i else green)
		for j in 6:panel(x,y+.266-j*.093,10.657,.281 if j%2 else .382,.031,.023,iron)
	for i in 5:
		tube(Vector3(-7.898+i*.247,.708+sin(i*2.)*.11,8.411),.121,1.35+sin(i*2.)*.22,[red,green,trim,white,iron][i],true)
	panel(-2.063,1.562,10.736,3.109,.866,.065,iron)
	sign_text("АТЕЛЬЕ",Vector3(-2.061,1.56,10.688),.347,"eddccd",PI)
	prop("wall_clock",Vector3(-1.297,2.618,10.744),.496,PI,false)

func lighting():
	var tube_mat=zone.surf("d8c9a8","",true)
	for z in [3.46,8.911]:
		for x in [-5.269,.222,4.414]:
			var at=Vector3(x,3.327,z)
			for d in [-.71,.71]:box(at+Vector3(d,.15,0),Vector3(.023,.293,.025),black)
			box(at,Vector3(1.931,.071,.33),iron)
			var lit=x<.5 or z>4.
			for d in [-.081,.081]:box(at+Vector3(0,-.045,d),Vector3(1.814,.034,.059),tube_mat if lit else white)
			if lit:
				var light=OmniLight3D.new()
				light.position=at-Vector3.UP*.433
				light.light_color=Color("ffdcac") if z>4. else Color("dee4cf")
				light.light_energy=2.032
				light.omni_range=6.9
				light.distance_fade_enabled=true
				light.distance_fade_begin=36.
				light.distance_fade_length=18.
				add_child(light)
	lamp(Vector3(.23,2.344,-.723),Color("ffcc88"),4.31,2.6)

# Each rail item has a single removable mesh. Empty hangers stay behind.
func coat(at,index,yaw):
	var dye=Color(["354f70","475d43","884330"][index])
	coats.begin(Mesh.PRIMITIVE_TRIANGLES)
	hanger(at,yaw)
	var base=Transform3D.IDENTITY
	var hem=.948+.067*index
	garment(base,dye,[[0,-.117,.091,.078],[0,-.175,.118,.102],[0,-.239,.245,.134],
		[0,-.512,.204,.118],[0,-hem+.087,.231,.111],[0,-hem,.221,.111]])
	for s in [-1.,1.]:
		garment(base,dye.darkened(.123),[[.217*s,-.225,.036,.092],[.233*s,-.277,.087,.121],
			[.273*s,-.539,.075,.092],[.251*s,-.816,.062,.075],[.238*s,-.878,.056,.067]])
		for z in [-.122,.122]:
			var a=Vector3(.109*s,-.178,z)
			var b=Vector3(.019*s,-.326,z)
			var c=Vector3(.129*s,-.231,z)
			facet(a,b,c,dye.darkened(.44))
			facet(c,b,a,dye.darkened(.44))
	garment(base,dye.darkened(.6),[[0,-.319,.012,.131],[0,-hem+.02,.011,.119]])
	var rack=MeshInstance3D.new()
	rack.mesh=coats.commit()
	rack.material_override=fabric
	rack.visibility_range_end=60.
	add_child(rack)
	rack.position=at
	rack.rotation.y=yaw
	return rack

func garment(base,dye,rings):
	var previous=[]
	for row in rings:
		var loop=[]
		for i in 8:
			var a=(i+.5)*PI*.25
			loop.append(base*Vector3(row[0]+cos(a)*row[2],row[1],sin(a)*row[3]))
		for i in 8:
			var j=(i+1)%8
			if previous:
				facet(previous[i],loop[i],loop[j],dye)
				facet(previous[i],loop[j],previous[j],dye)
			if row==rings[0]:facet(base*Vector3(row[0],row[1],0),loop[i],loop[j],dye)
			if row==rings[-1]:facet(base*Vector3(row[0],row[1],0),loop[j],loop[i],dye.darkened(.31))
		previous=loop

func facet(a,b,c,dye):
	coats.set_color(dye)
	coats.set_normal((c-a).cross(b-a).normalized())
	for point in [a,b,c]:coats.add_vertex(point)
