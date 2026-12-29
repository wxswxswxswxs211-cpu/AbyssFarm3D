extends RefCounted
# The two landings share a clear centre line from the sales floor to
# the laundry court. Store coordinates are relative to the street door.
const PROPS=preload("res://coast_props.gd")
var s
var kraft
var blue
var tape
var zinc

func build(shop):
	s=shop
	kraft=s.zone.coating("b98954","linen")
	tape=s.zone.coating("dac69b","oil")
	zinc=s.zone.coating("868880")
	blue=s.zone.coating("36495a","linen")
	partition()
	receiving()
	sorting()
	shoes()
	lighting()
	return delivery_door()

func partition():
	# Leave the mirror bays and alteration bench against the old wall.
	for ends in [[-8.262,-.07],[1.87,8.262]]:
		var x=(ends[0]+ends[1])*.5
		var w=ends[1]-ends[0]
		s.panel(x,1.82,10.973,w,3.64,.219,s.wall,"stone")
		s.panel(x,.65,10.85,w,1.23,.06,s.green)
		s.panel(x,1.29,10.814,w,.082,.076,s.iron)
		s.panel(x,.133,10.8,w,.231,.091,s.trim)
		s.panel(x,.623,11.103,w,1.175,.068,s.green)
		s.panel(x,1.25,11.121,w,.078,.083,s.iron)
		s.panel(x,1.82,16.88,w,3.64,.24,s.brick,"stone")
		s.panel(x,2.383,16.74,w,2.452,.072,s.wall)
		s.panel(x,.617,16.735,w,1.18,.084,s.green)
		s.panel(x,1.246,16.688,w,.081,.094,s.iron)
		for y in [.32,1.42,2.52]:s.panel(x,y,17.028,w,.093,.061,s.trim)
	for x in [-8.218,8.218]:
		s.panel(x,2.395,13.916,.115,2.427,5.67,s.wall)
		s.panel(x,.626,13.915,.137,1.195,5.66,s.green)
		s.panel(x,1.245,13.915,.184,.086,5.66,s.iron)
	for z in [10.973,16.88]:
		for edge in [-.026,1.826]:
			s.panel(edge,1.258,z,.112,2.481,.33,s.iron,"metal")
			for face in [-.176,.176]:s.panel(edge,1.286,z+face,.176,2.513,.039,s.trim)
		s.panel(.9,3.053,z,1.94,1.143,.237,s.wall,"stone")
		s.panel(.9,2.477,z,1.97,.114,.374,s.iron,"metal")
	for axis in [.084,1.716]:
		for i in 9:s.panel(axis,.035,11.429+i*.57,.054,.009,.312,s.gold)
	s.panel(.9,2.924,10.811,1.749,.48,.12,s.iron)
	s.sign_text("СКЛАД",Vector3(.9,2.922,10.743),.283,"ffeaca",PI)
	s.panel(.9,2.91,11.138,1.775,.48,.116,s.red)
	s.sign_text("В МАГАЗИН",Vector3(.9,2.912,11.204),.222,"ffedcf")
	s.panel(.9,2.87,16.702,1.673,.443,.119,s.green)
	s.sign_text("ВЫХОД",Vector3(.9,2.875,16.636),.267,"fbeacf",PI)

func receiving():
	s.panel(.9,2.841,17.053,2.172,.448,.135,s.iron)
	s.sign_text("ПРИЁМ ТОВАРА",Vector3(.9,2.847,17.127),.239,"fee4ae")
	s.panel(-.655,1.694,17.057,.788,.634,.114,s.red)
	s.sign_text("55",Vector3(-.655,1.69,17.123),.44,"f2dda6")
	s.panel(.9,3.364,17.689,3.56,.128,1.43,s.iron,"metal")
	s.panel(.9,3.315,18.383,3.605,.219,.093,s.black)
	for x in [-.72,2.52]:
		s.strut(Vector3(x,2.704,17.026),Vector3(x,3.31,18.18),.062,s.iron)
		s.panel(x,3.247,17.662,.078,.116,1.347,s.black)
		s.panel(x,.637,17.057,.314,1.19,.141,s.black)
		for y in [.843,1.099]:s.panel(x,y,17.132,.307,.134,.037,s.gold)
	s.panel(.9,3.26,17.725,1.327,.109,.259,s.black)
	s.panel(.9,3.189,17.726,1.218,.052,.19,s.zone.surf("ecd5a3","",true))
	s.lamp(Vector3(.9,2.868,17.932),Color("ffd097"),4.3,2.36)
	s.panel(.9,.036,16.882,1.755,.03,.337,s.black)
	# Faded stopping lines in the delivery apron keep the walk to 56 free.
	for x in [-.946,2.746]:
		for j in 4:s.panel(x,.025,17.408+j*.743,.076,.012,.531,s.gold)
	s.panel(.9,.025,20.048,3.74,.012,.084,s.gold)
	# Small barred stockroom window.
	s.panel(-4.404,2.19,17.079,3.239,1.34,.184,s.black)
	for i in 4:
		s.panel(-5.553+i*.768,2.189,17.168,.712,1.207,.056,s.green)
	for i in 12:s.panel(-5.938+i*.278,2.19,17.222,.021,1.296,.024,s.iron)
	s.panel(-4.404,1.498,17.128,3.388,.106,.28,zinc)

func delivery_door():
	var door=s.zone.collide(s,Vector3(.044,.033,16.878),Vector3(1.714,2.379,.115))
	door.name="ReceivingDoor"
	door.set_meta("surface","metal")
	door.set_meta("swing_width",1.714)
	door.get_child(0).position=Vector3(.857,1.192,0.)
	var p=PROPS.new()
	door.add_child(p);p.setup(s.zone)
	p.box(Vector3(.857,1.196,0.),Vector3(1.71,2.391,.116),s.iron)
	for side in [-1.,1.]:
		p.box(Vector3(.861,1.224,.068*side),Vector3(1.537,2.131,.049),s.green)
		for y in [.192,1.05,2.262]:
			p.box(Vector3(.86,y,.098*side),Vector3(1.632,.102,.046),s.iron)
		for x in [.307,.666,1.025,1.385]:
			p.box(Vector3(x,1.681,.094*side),Vector3(.059,.958,.033),s.iron)
		p.box(Vector3(.864,.432,.094*side),Vector3(1.518,.347,.042),zinc)
		p.box(Vector3(1.512,1.131,.122*side),Vector3(.119,.371,.061),s.black)
		p.box(Vector3(1.512,1.158,.182*side),Vector3(.062,.059,.134),zinc)
		p.box(Vector3(1.384,1.158,.254*side),Vector3(.318,.059,.062),s.gold)
	for y in [.253,1.94]:p.box(Vector3(.012,y,-.125),Vector3(.093,.275,.086),s.black)
	p.finish();p.set_process(false)
	return door

func parcel(x,y,z,w,h,d,i):
	var tone=[kraft,s.oak,kraft,tape][i%4]
	s.panel(x,y+h*.5,z,w,h,d,tone)
	s.panel(x,y+h*.5,z,.073,h+.006,d+.009,tape if tone!=tape else s.trim)
	for side in [-1.,1.]:
		var front=z+side*(d*.5+.007)
		s.panel(x-w*.258,y+h*.47,front,.178,.107,.011,s.white)
		for k in 2:s.panel(x-w*.258,y+h*.49+.032*k,front+.008*side,.117-.046*k,.012,.009,s.trim)

func sorting():
	# A worktable with two wearable items, bolted paper roll and measuring rail.
	s.panel(-3.519,.874,13.681,3.331,.126,1.079,s.oak,"wood")
	s.panel(-3.519,.224,13.681,3.169,.083,.954,s.trim,"wood")
	for x in [-5.,-2.041]:
		for z in [13.279,14.087]:s.panel(x,.471,z,.107,.878,.106,s.iron,"metal")
		s.panel(x,1.121,14.105,.067,.4,.067,s.iron)
	s.tube(Vector3(-3.519,1.253,14.104),.074,2.99,kraft,false,Vector3.RIGHT)
	s.panel(-3.522,.948,13.215,3.018,.018,.115,tape)
	for i in 30:s.panel(-4.97+i*.1,.963,13.187,.01,.009,.088 if i%5==0 else .04,s.black)
	for i in 3:parcel(-4.531+i*.786,.268,13.614,.698,.422,.655,i)
	# A worker can take an item from the shelves without stepping over stock.
	for z in [11.522,13.886,16.303]:
		for x in [-8.013,-7.167]:s.panel(x,1.352,z,.072,2.652,.076,s.iron)
	for j in 4:
		var rise=.212+.742*j
		s.panel(-7.587,rise,13.922,.976,.097,4.914,s.trim)
		s.panel(-7.092,rise,13.92,.03,.098,4.938,s.iron)
		for i in 6:
			if (2*i+3*j)%7<2:continue
			parcel(-7.532,rise+.05,11.934+i*.784,.729,.379+.111*((i+j)%3),.671,i+j)
	s.block(Vector3(-7.563,1.398,13.922),Vector3(.986,2.756,4.936),"metal")
	s.panel(-3.598,1.641,16.597,3.865,1.452,.095,s.trim)
	for i in 5:
		var x=-5.069+i*.735
		var y=1.64+sin(3.*i+.72)*.193
		s.panel(x,y,16.525,.557,.796,.071,s.white if i!=1 else tape)
		s.panel(x,y+.294,16.48,.412,.079,.027,s.red if i%2 else s.iron)
		for j in 5:s.panel(x-.043,y+.14-.096*j,16.48,.324 if j!=3 else .16,.016,.023,s.iron)
	# Repaired garments on a short rail, with room for the door swing.
	for x in [-5.961,-1.311]:
		s.panel(x,1.064,11.556,.071,2.075,.072,s.iron)
	s.panel(-3.637,2.105,11.556,4.704,.076,.064,s.iron)
	for i in 9:
		var x=-5.631+.448*i
		s.hanger(Vector3(x,2.101,11.556),.984)
	for i in 4:
		s.tube(Vector3(-1.45-.24*i,.699+.053*i,16.144),.112,1.33+.106*i,[s.red,s.green,blue,kraft][i],true)

func shoes():
	# Tall shoe racks face the rear approach. Keep the middle shelf clear.
	for x in [3.181,5.267,7.536]:
		for z in [11.292,11.963]:s.panel(x,1.442,z,.074,2.818,.074,s.iron)
	for j in 4:
		var y=.197+.747*j
		s.panel(5.359,y,11.619,4.433,.063,.756,s.oak)
		s.panel(5.36,y,12.008,4.476,.085,.059,s.iron)
		for col in 9:
			if (j==1 and col in [2,3,4]) or (j+col*3)%7==3:continue
			var x=3.452+.476*col
			for h in 1+posmod(j*2+3*col,4):
				s.carton(Vector3(x,y+.035+h*.177,11.735),col+h)
	# Keep the boot shelf reachable; a single solid block would hide the
	# boots inside the shelf collider even when they are plainly visible.
	s.block(Vector3(5.39,.5,11.63),Vector3(4.488,.95,.801),"metal")
	s.block(Vector3(5.39,2.246,11.63),Vector3(4.488,1.174,.801),"metal")
	s.block(Vector3(5.39,1.3,11.302),Vector3(4.488,.8,.108),"metal")
	for x in [3.66,5.89]:s.block(Vector3(x,1.322,11.763),Vector3(.86,.71,.432),"wood")
	s.panel(4.768,.887,12.053,.683,.17,.044,s.red)
	s.sign_text("42   43",Vector3(4.768,.892,12.08),.127,"ffe3bf")
	# A hand truck with a sloped handle and axle, waiting at the wall.
	for x in [2.869,3.575]:
		s.tube(Vector3(x,.199,15.915),.175,.134,s.black,false,Vector3.RIGHT)
		s.tube(Vector3(x,.199,15.915),.072,.149,zinc,false,Vector3.RIGHT)
		s.strut(Vector3(x,.179,15.908),Vector3(x,1.531,16.267),.067,s.red)
	s.panel(3.224,1.531,16.266,.757,.067,.068,s.red)
	s.panel(3.224,.136,15.645,.871,.106,.753,zinc)
	s.block(Vector3(3.227,.728,15.826),Vector3(.88,1.42,1.041),"metal")
	parcel(3.23,.191,15.572,.639,.494,.559,0)
	for i in 2:
		var x=5.127+1.529*i
		s.panel(x,.136,15.483,1.325,.213,1.23,s.trim,"wood")
		for j in 5:s.panel(x-.554+.277*j,.257,15.483,.214,.059,1.243,s.oak)
		for k in 2+i:parcel(x,.287+k*.507,15.483,1.131,.504,1.042,k+i)
		s.block(Vector3(x,.782+.253*i,15.482),Vector3(1.143,1.026+.506*i,1.057),"wood")

func lighting():
	for x in [-3.694,.906,5.037]:
		var top=Vector3(x,3.225,13.719)
		for side in [-.737,.737]:s.box(top+Vector3(side,.205,0.),Vector3(.032,.41,.03),s.black)
		s.box(top,Vector3(1.796,.122,.305),zinc)
		s.box(top-Vector3.UP*.084,Vector3(1.683,.054,.226),s.zone.surf("e5e5d6","",true))
		var light=OmniLight3D.new()
		s.add_child(light)
		light.position=top-Vector3.UP*.26
		light.omni_range=5.137
		light.light_energy=1.527 if x<0. else 1.234
		light.light_color=Color("ffe2bf" if x<0. else "e3f2ec")
		light.distance_fade_enabled=true
		light.distance_fade_begin=29.
		light.distance_fade_length=13.
