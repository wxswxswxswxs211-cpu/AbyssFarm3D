extends "res://port_rooms.gd"
# Coordinates start at the hinge opening. The two cross aisles at -3.6 and
# -7.5 share a central aisle wide enough for a pursuit in either direction.
const SEAT=Vector3(-4.4,.49,-10.92)
const SUPPLIES=[
	Vector3(-3.1,.975,-4.82),Vector3(-5.05,.975,-4.82),
	Vector3(3.1,.801,-4.82),Vector3(0.,.975,-10.4)]
var enamel
var mustard
var teal
var check

static func construct(g,unit)->Node3D:
	var room=new()
	room.medical=false
	room.z=g.zone
	room.p=Props.new()
	room.p.name="WorkersCanteen"
	unit.add_child(room.p)
	room.p.setup(g.zone)
	room.palette()
	room.enamel=g.zone.surf("d9d1b4","enamel")
	room.mustard=g.zone.surf("ce9143","enamel")
	room.teal=g.zone.surf("457474","oil")
	room.check=g.zone.surf("a34b3a","cloth")
	room.wood=g.zone.surf("9f7652","ash")
	room.siding=g.zone.surf("925941","brick")
	room.paint=g.zone.surf("87a198","plaster")
	room.fascia=g.zone.surf("205659","enamel")
	room.envelope()
	room.marquee()
	room.serving_line()
	preload("res://crate_art.gd").landing(room.p,Vector3(-1.492,.022,-5.04))
	room.dining_hall()
	room.kitchen()
	room.wall_bench()
	room.p.finish()
	var hinge=room.door(unit)
	hinge.name="CanteenDoor"
	return hinge

func marquee():
	# Slung canopy with a single weather cap and a recessed bulkhead lamp.
	for s in [-1.,1.]:
		box(.9*s,1.176,-.049,.144,2.352,.329,fascia)
		box(1.017*s,1.192,.104,.073,2.384,.091,trim)
		p.strut(Vector3(2.48*s,2.009,.054),Vector3(2.48*s,2.551,1.438),.073,iron)
	box(0.,2.418,-.05,2.106,.136,.327,fascia)
	box(0.,2.649,.83,5.6,.176,1.66,iron,"metal")
	box(0.,2.781,.83,5.6,.088,1.66,snow)
	box(0.,2.646,1.664,5.66,.19,.11,fascia)
	box(0.,2.604,1.728,5.61,.036,.028,mustard)
	box(0.,2.506,.871,1.08,.108,.271,ink)
	box(0.,2.395,.871,.923,.13,.219,glow)
	for i in 5:box((i-2)*.194,2.413,.877,.024,.166,.237,iron)
	p.lamp(Vector3(0.,2.235,.95),"ffd191",7.,2.63)
	# Enamel fascia bracketed by a fork and spoon, visible from the avenue.
	box(0.,3.401,.307,9.291,1.09,.301,iron)
	box(0.,3.401,.476,9.161,.997,.057,fascia)
	for y in [2.969,3.833]:box(0.,y,.514,9.05,.041,.024,mustard)
	for s in [-1.,1.]:
		box(s*3.602,3.401,.524,.033,.802,.025,trim)
		box(s*4.052,3.301,.533,.062,.432,.036,enamel)
		for y in [3.044,3.749]:box(s*4.462,y,.535,.053,.053,.034,iron)
	for i in 4:box(-4.172+.08*i,3.601,.533,.036,.234,.037,enamel)
	box(-4.052,3.488,.533,.277,.059,.037,enamel)
	p.tube(Vector3(4.052,3.588,.538),.148,.046,enamel,false,Vector3.BACK)
	p.sign_text("СТОЛОВАЯ",Vector3(0.,3.409,.553),.829,"ffe4ad")
	p.lamp(Vector3(.68,3.823,1.326),"ffd897",5.67,1.34)
	# Distinctive apricot and green bands below the windows.
	for s in [-1.,1.]:
		for j in 2:
			var x=s*(3.325+3.251*j)
			box(x,.662,.071,2.716,.235,.068,fascia)
			for k in 11:
				box(x-1.193+.239*k,.668,.113,.212,.144,.034,mustard if k%2 else enamel)
			box(x,2.849,.176,2.84,.118,.554,iron)
			box(x,2.95,.17,2.865,.084,.552,snow)
	box(-1.463,1.645,.064,.791,.921,.106,ink)
	box(-1.463,1.645,.136,.717,.84,.051,enamel)
	p.sign_text("ОБЕД",Vector3(-1.463,1.846,.17),.179,"304a42")
	p.sign_text("11–15",Vector3(-1.463,1.588,.17),.207,"7e4029")
	for j in 3:box(-1.463,1.421-.048*j,.172,.451-.064*j,.017,.017,ink)
	box(0.,.021,-.924,1.741,.02,1.193,z.surf("242824","rubber"))
	for i in 9:box(0.,.037,-.45-i*.117,1.674,.015,.053,z.surf("535550","rubber"))

func pendant(x,d):
	for side in [-1.,1.]:
		box(x+.653*side,3.39,d,.026,.533,.026,iron)
	box(x,3.088,d,1.863,.117,.278,fascia)
	for side in [-1.,1.]:box(x,2.994,d+.07*side,1.742,.081,.061,glow)
	task_light(Vector3(x,2.833,d))

func serving_line():
	counter(-4.973,-5.035,5.555)
	# Cleared display case. The sneeze guard stands behind the two pickups.
	for x in [-7.534,-2.406]:
		box(x,1.277,-5.301,.041,.612,.046,iron)
		box(x,1.599,-5.016,.049,.046,.629,iron)
	box(-4.97,1.389,-5.301,5.081,.421,.016,window)
	box(-4.97,1.647,-5.063,5.319,.056,.644,enamel)
	box(-4.97,1.605,-4.753,5.32,.069,.04,fascia)
	for i in 5:
		var x=-7.21+.468*i
		box(x,1.709,-5.078,.403,.067,.339,iron)
		box(x,1.739,-5.078,.352,.032,.281,ink)
	for i in 5:
		box(-6.677+i*.015,.992+i*.034,-4.89,.894,.033,.482,teal if i%2 else enamel)
	for x in [-5.785,-3.262]:box(x,3.112,-4.818,.022,1.041,.022,iron)
	box(-4.522,2.549,-4.818,3.109,.522,.097,fascia)
	p.sign_text("РАЗДАЧА",Vector3(-4.522,2.554,-4.755),.343,"ffdead")
	pendant(-4.011,-3.722)
	# Cash desk at the rear, with a work lamp above the small lighter.
	counter(0.,-10.614,3.718)
	p.prop("desk_phone",Vector3(1.187,.976,-10.704),.134,-.28,false)
	p.prop("paper_stack",Vector3(-1.271,.976,-10.697),.079,.12,false)
	box(0.,2.431,-11.61,2.326,.559,.089,fascia)
	p.sign_text("КАССА",Vector3(0.,2.434,-11.55),.351)
	p.prop("wall_clock",Vector3(-1.744,2.459,-11.63),.464,0.,false)
	pendant(.137,-9.823)

func table(x,d,runner):
	box(x,.764,d,2.292,.074,1.117,enamel,"wood")
	box(x,.681,d,2.137,.093,.921,teal)
	for side in [-1.,1.]:
		var px=x+.947*side
		box(px,.338,d,.075,.661,.088,iron)
		box(px,.057,d,.103,.092,.859,iron)
		p.block(Vector3(px,.362,d),Vector3(.102,.709,.851))
	# An empty place setting on the far half leaves the bottle in reach.
	if runner:
		box(x+.514,.809,d,.712,.016,1.111,check)
		for s in [-1.,1.]:
			box(x+.514,.752,d+.565*s,.712,.134,.015,check)
			box(x+.514,.822,d+.446*s,.696,.012,.033,trim)
	var plate=x+.514
	p.tube(Vector3(plate,.844,d-.104),.171,.042,trim)
	p.tube(Vector3(plate,.867,d-.104),.126,.015,iron)
	box(plate-.218,.836,d-.083,.029,.022,.293,iron)

func stool(x,d):
	box(x,.463,d,.47,.074,.463,wood)
	box(x,.237,d,.061,.465,.068,iron)
	box(x,.049,d,.443,.079,.436,iron)
	p.block(Vector3(x,.25,d),Vector3(.469,.497,.463),"wood")

func dining_hall():
	for x in [3.813,6.799]:
		table(x,-5.036,x<5.)
		for side in [-1.,1.]:stool(x+side*.593,-6.047)
	for x in [-5.545,5.903]:
		table(x,-1.368,x<0.)
		for side in [-1.,1.]:stool(x+.683*side,-2.249)
	pendant(4.845,-4.874)
	# The east wall retains a chalkboard, with faded menu prices.
	box(8.62,1.989,-4.703,.114,1.768,2.812,wood)
	box(8.548,1.991,-4.703,.038,1.621,2.667,ink)
	p.sign_text("МЕНЮ",Vector3(8.506,2.561,-4.703),.274,"eed495",-PI*.5)
	for k in 4:
		var line=["БОРЩ    20","КАША    15","ЧАЙ      5","ХЛЕБ     3"][k]
		p.sign_text(line,Vector3(8.51,2.204-.249*k,-4.703),.195,"e6ddba",-PI*.5)
	box(8.498,1.176,-4.703,.184,.054,2.67,wood)

func kitchen():
	# Tiled wall, twin stock pots, extraction hood and an enamel sink.
	box(5.315,1.711,-11.536,6.217,2.709,.126,z.surf("c4c5ac","tile"))
	box(5.315,2.961,-11.459,6.208,.079,.034,teal)
	box(5.338,.477,-10.965,5.881,.938,1.036,iron,"metal")
	box(5.338,.968,-10.965,5.993,.072,1.139,enamel,"metal")
	for i in 6:
		var x=2.921+.973*i
		box(x,.435,-10.427,.911,.626,.047,teal if i>2 else ink)
		box(x,.652,-10.388,.48,.047,.061,trim)
		box(x,.838,-10.412,.132,.098,.071,rust)
	for x in [3.225,4.503]:
		p.tube(Vector3(x,1.028,-10.911),.426,.048,ink)
		p.tube(Vector3(x,1.334,-10.911),.358,.563,iron,true)
		p.tube(Vector3(x,1.626,-10.911),.392,.041,enamel)
		for s in [-1.,1.]:
			box(x+s*.401,1.451,-10.911,.14,.055,.189,ink)
		box(x,1.678,-10.911,.181,.075,.061,ink)
	box(3.868,2.619,-10.844,3.247,.289,1.431,iron,"metal")
	box(3.868,2.473,-10.821,2.963,.036,1.153,ink)
	for i in 17:box(2.506+i*.17,2.449,-10.822,.067,.031,1.104,iron)
	box(3.868,3.196,-10.959,1.046,.912,.813,iron)
	# Edge-grain board, clear of the right pot handle and sink surround.
	box(5.34,1.018,-10.863,.638,.028,.546,wood)
	for x in [5.082,5.603]:box(x,1.032,-10.863,.019,.002,.538,mustard)
	box(5.341,1.018,-11.181,.133,.028,.111,wood)
	box(6.393,1.028,-10.959,1.318,.058,.796,iron)
	box(6.393,1.061,-10.959,1.147,.013,.681,ink)
	box(6.393,1.283,-11.358,.056,.558,.068,iron)
	box(6.393,1.547,-11.189,.067,.068,.375,iron)
	box(6.393,1.471,-11.035,.067,.165,.072,iron)
	for j in 6:p.tube(Vector3(7.641,1.029+j*.047,-10.948),.216,.044,trim if j%2 else enamel)
	pendant(5.731,-9.337)

func wall_bench():
	var x=SEAT.x
	var d=SEAT.z
	for i in 4:box(x,.455,d-.21+.14*i,2.823,.07,.133,wood)
	for i in 3:box(x,.608+.145*i,d-.336,2.823,.132,.069,teal if i==2 else wood)
	for s in [-1.,1.]:
		var foot=x+1.113*s
		box(foot,.396,d,.086,.076,.623,iron)
		box(foot,.209,d+.199,.074,.401,.076,iron)
		box(foot,.499,d-.348,.083,.978,.079,iron)
	p.block(Vector3(x,.251,d),Vector3(2.823,.478,.574),"wood")
	p.block(Vector3(x,.73,d-.337),Vector3(2.823,.51,.112),"wood")
	# Painted sunset and a coaster above the bench, built out of enamel panels.
	box(x,2.141,-11.638,4.231,1.907,.111,wood)
	box(x,2.141,-11.566,4.089,1.78,.057,teal)
	p.tube(Vector3(x+.771,2.32,-11.52),.48,.044,mustard,false,Vector3.BACK)
	for i in 8:box(x,1.363+i*.077,-11.481,4.056,.069,.032,paint if i%3==0 else fascia)
	box(x-.401,1.987,-11.416,1.804,.212,.058,ink)
	for i in 5:box(x-.401,2.113+.044*i,-11.414,1.883+.116*i,.044,.057,rust)
	box(x-.811,2.43,-11.412,.653,.248,.061,enamel)
	box(x-.874,2.623,-11.414,.15,.14,.055,ink)
	box(x+.103,2.53,-11.408,.044,.483,.062,ink)
	for i in 3:box(x-.995+.188*i,2.449,-11.37,.097,.076,.035,fascia)
	pendant(x,-9.849)
