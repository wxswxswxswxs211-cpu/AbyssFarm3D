extends "res://coast_sites.gd"
# East face looks along the street to the harbour. The old parcels
# siding and a grounded evacuation coach occupy the west platform.
const A=Vector3(4350.,-15.8,1664.)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const HALL=Rect2(4360.,1648.,14.,32.)
const SHEDS=[Rect2(4354.08,1635.48,6.23,57.04),Rect2(4373.84,1658.92,5.11,10.16)]
const APRON=Rect2(4374.,1632.,26.,64.)
const ACCESS=Rect2(4405.1,1500.,9.8,171.)
const LAYBY=Rect2(4400.,1659.,5.1,10.)
const STOCK={
	"fruit2_bar":["fruit10",A+Vector3(16.615,1.166,-11.71)],
	"pet_rail":["pet",A+Vector3(17.288,1.166,-11.656)],
	"can_a_rail":["can_a",A+Vector3(18.084,1.166,-11.742)],
	"paring_rail":["paring",A+Vector3(18.776,1.166,-11.761)],
	"meds_rail":["pills",A+Vector3(16.31,1.21,11.713)],
	"kit_rail":["kit",A+Vector3(18.374,1.21,11.728)],
	"opener_rail":["opener",A+Vector3(17.522,1.21,11.756)]
}
var coach=preload("res://passenger_car.gd").new()
var seats=[]
var clock=[]
var check_minute=-1
var brass
var sandstone
var steel
var canopy
var tar
var teal
var line
var gutter
var board
var oak
var dark
var wine
var ceramic
var glass
var seatcloth
var lane

func stream(g,at:Vector2):
	var d=at.distance_to(Vector2(A.x,A.z))
	if d>792. and p:
		p.free();p=null;seats.clear();clock.clear();coach.close()
	if p or d>664.:return
	var z=g.zone
	p=Props.new()
	z.add_child(p);p.position=A;p.setup(z);p.name="PortTerminus"
	p.set_meta("parking_offset",Vector2(A.x,A.z))
	palette(z,1)
	brass=z.surf("917659","steel")
	sandstone=z.surf("c9b79c","limestone")
	steel=z.surf("5c6265","zinc")
	canopy=z.surf("424946","roof")
	tar=z.surf("39373a","oil")
	teal=z.surf("415456","enamel")
	line=z.surf("d6ceb5","slip")
	gutter=z.surf("393d42","zinc")
	board=z.surf("36404e","enamel")
	oak=z.surf("765744","veneer")
	dark=z.surf("4c4136","wood")
	wine=z.surf("774139","enamel")
	ceramic=z.surf("9c9786","tile")
	seatcloth=z.surf("775045","leather")
	lane=z.surf("666562","aggregate")
	glass=StandardMaterial3D.new()
	glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color=Color(.23,.346,.39,.263)
	glass.roughness=.213;glass.metallic=.243
	facade()
	passage()
	wings()
	counters()
	platform()
	court(g)
	coach.open(self)
	remnants()
	greenbelt(g)
	p.finish()
	check_minute=-1
	weather(z.shift)
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,pos):
	if not p or pos.distance_squared_to(Vector2(A.x,A.z))>156.*156.:return
	bounds.append(HALL)
	for rect in SHEDS:bounds.append(rect)
	bounds.append(coach.ROOF)

func indoors(feet):
	if not p:return false
	var at=Vector2(feet.x,feet.z)
	return (HALL.has_point(at) and feet.y<A.y+4.) or (coach.ROOF.has_point(at) and feet.y<A.y+3.9)

static func paved(feet):
	var at=Vector2(feet.x,feet.z)
	return ACCESS.has_point(at) or LAYBY.has_point(at) or APRON.has_point(at)

func bench(g):
	var foot=g.pawn.position
	if not p:return null
	var best=null;var score=.775
	var view=-g.cam.global_basis.z
	for item in seats:
		var d=foot-item[0]
		if d.z*item[1]<.351 or d.z*item[1]>1.714 or absf(d.y+.5)>.244 or absf(d.x)>.944:continue
		var rating=view.dot(g.cam.position.direction_to(item[0]+Y*.15))
		if rating>score:
			score=rating;best=item
	return best

func weather(shift):
	if not p:return
	p.update_weather()
	if check_minute==floori(shift.minute):return
	check_minute=floori(shift.minute)
	for i in clock.size():
		var axis=-1. if i<2 else 1.
		clock[i].rotation.x=axis*TAU*shift.minute/(720. if i%2==0 else 60.)

func facade():
	# The centre hall rises above the eaves. Arch spandrels are
	# stepped back from the glass and have their own stone keystones.
	box(17.,.025,.0,14.,.215,32.,ceramic,"tile")
	for side in [-1,1]:
		var x=17.+side*6.897
		for k in [-1,1]:
			var j=k*3.128
			box(x,1.64,j,.277,3.21,2.99,brick,"brick")
			box(x,3.146,j,.796,.236,3.15,sandstone)
			box(x,1.665,4.581*k,.653,3.173,.58,sandstone,"stone")
			box(x,1.606,1.746*k,.603,3.122,.294,slab,"stone")
			box(x+side*.143,1.339,j,.106,.858,1.252,teal)
			box(x+side*.207,1.34,j,.064,.729,1.132,line)
			var angle=side*PI*.5
			p.sign_text("01" if side>0 else "02",Vector3(x+side*.244,1.348,j),.46,"283238",angle)
			box(x+side*.34,2.59,4.587*k,.375,.492,.302,iron)
			box(x+side*.544,2.604,4.587*k,.101,.364,.231,bulb)
		box(x,3.368,0,.333,.585,9.17,sandstone,"stone")
		for k in [-1,1]:
			box(x,5.07,4.106*k,.311,3.038,1.214,brick,"brick")
			box(x,4.979,4.674*k,.722,3.373,.433,sandstone)
		# Arched clerestory. Narrow mullions hide the seams in the glazing.
		var last=Vector3.ZERO
		for i in 25:
			var z=(i-12)*.28
			var y=4.429+1.737*sqrt(maxf(.0,1.-pow(z/3.495,2.)))
			box(x,(y+6.687)*.5,z,.26,6.687-y+.039,.283,brick)
			box(x,(3.614+y)*.5,z,.03,y-3.614,.281,glass)
			if i%3==0:box(x,(3.614+y)*.5,z,.137,y-3.581,.071,teal)
			var here=Vector3(x+side*.161,y,z)
			if i:p.strut(last,here,.287,sandstone)
			last=here
		box(x,4.374,.0,.128,.083,7.21,teal)
		box(x,3.734,0,.433,.18,7.16,teal)
		box(x,6.705,0.,.684,.259,10.13,sandstone)
		box(x,6.911,0.,.839,.164,10.28,teal)
		var axis=X*side
		var center=Vector3(x,5.412,0.)+axis*.429
		p.tube(center,1.144,.241,teal,false,X)
		p.tube(center+axis*.127,1.057,.088,brass,false,X)
		p.tube(center+axis*.181,.989,.057,line,false,X)
		for i in 12:
			var d=Y.rotated(X,i*PI/6.)
			p.strut(center+axis*.221+d*.77,center+axis*.221+d*.921,.059,ink)
		for length in [.55,.766]:
			var hand=Props.new();p.add_child(hand);hand.setup(p.zone)
			hand.position=center+axis*(.283+.041*length)
			hand.strut(-Y*.13,Y*length,.059,ink)
			hand.finish();hand.set_process(false)
			clock.append(hand)
		p.tube(center+axis*.355,.091,.077,wine,false,X)
		box(x+side*.377,3.629,.0,.193,.706,6.814,trim)
		box(x+side*.476,3.629,.0,.046,.593,6.696,board)
		p.sign_text("ПРИМОРСК  •  ПОРТ",Vector3(x+side*.517,3.628,.0),.458,"f3e6cb",side*PI*.5)
	for k in [-1.,1.]:
		box(17.,5.617,k*4.681,13.785,2.666,.225,brick,"brick")
		box(17.,4.467,k*4.587,13.786,.316,.353,sandstone)
	box(17.,6.95,0.,14.161,.219,9.639,canopy,"metal")
	box(17.,7.141,0.,14.173,.163,9.721,frost)
	for x in [12.,22.]:
		for k in [-1,1]:
			p.strut(Vector3(x,4.323,4.51*k),Vector3(x,6.581,.0),.137,gutter)
			p.strut(Vector3(x,5.521,2.415*k),Vector3(x,4.166,.0),.074,gutter)
		p.strut(Vector3(x,4.166,-4.5),Vector3(x,4.166,4.5),.121,gutter)
		p.tube(Vector3(x,4.067,.0),.56,.195,ink)
		p.tube(Vector3(x,3.941,.0),.444,.179,bulb)
		p.lamp(Vector3(x,3.828,.0),Color("ffe5c6"),7.8,2.21,.14)

func wings():
	for k in [-1.,1.]:
		# Office and buffet each have three full-height windows per side.
		for side in [-1.,1.]:
			var x=17.+side*6.89
			box(x,.633,10.317*k,.284,1.257,11.36,brick,"brick")
			box(x,.362,10.317*k,.45,.531,11.336,sandstone)
			box(x,3.779,10.317*k,.272,.911,11.36,brick,"brick")
			box(x,1.239,10.317*k,.477,.131,11.36,sandstone)
			box(x,4.079,10.317*k,.433,.264,11.549,sandstone)
			for j in 4:
				var z=(4.91+j*3.563)*k
				box(x,2.284,z,.42,2.154,.678,brick)
				box(x,3.273,z,.475,.149,.823,sandstone)
			for j in 3:
				var z=(6.686+j*3.563)*k
				box(x,2.277,z,.04,2.063,2.961,glass)
				box(x,2.646,z,.112,.094,3.083,teal)
				for n in [-1.,1.]:box(x,2.209,z+n*.53,.123,2.136,.073,teal)
			p.block(Vector3(x,2.31,10.317*k),Vector3(.264,2.293,11.34),"metal")
		box(17.,2.17,15.842*k,14.,4.269,.316,brick,"brick")
		box(17.,.386,15.842*k,14.172,.664,.468,sandstone)
		for j in 4:
			box(10.36+j*4.408,2.08,15.924*k,.417,4.168,.416,sandstone)
		box(17.,4.294,10.367*k,14.764,.229,11.697,canopy,"metal")
		box(17.,4.445,10.367*k,14.764,.125,11.697,frost)
		box(17.,4.086,16.163*k,14.72,.216,.153,teal)
		for x in [13.,21.]:
			for z in [6.942,13.513]:
				box(x,3.952,z*k,1.283,.093,.284,ink)
				box(x,3.902,z*k,1.119,.066,.227,bulb)
		p.lamp(Vector3(17.,3.49,8.631*k),Color("f5d4ae"),8.57,2.39,.27)
		p.lamp(Vector3(19.61,3.17,13.71*k),Color("ffd2a0"),4.7,1.161)

func passage():
	# Double doors remain pinned back by their stops. The through path
	# keeps the open sky in view from both sides of the building.
	for side in [-1,1]:
		var x=17.+side*6.88
		for k in [-1.,1.]:
			var frame=Vector3(x+side*.896,.0,1.644*k)
			p.box(frame+Y*.61,Vector3(1.423,.829,.084),teal)
			p.box(frame+Y*1.933,Vector3(1.423,1.841,.057),glass)
			for y in [1.047,2.876]:p.box(frame+Y*y,Vector3(1.577,.108,.118),teal)
			for j in [-1,1]:p.box(frame+Y*1.541+X*j*.748,Vector3(.104,2.762,.097),teal)
			p.box(frame+X*side*.52+Y*1.154-Z*k*.086,Vector3(.069,.36,.093),brass)
			p.block(frame+Y*1.578,Vector3(1.507,2.822,.118),"metal")
		box(17.+side*2.769,.138,.0,.147,.011,30.529,oak)
		box(17.+side*2.447,.138,.0,.057,.01,30.522,oak)
		for k in [-1,1]:
			bench_row(Vector3(17.+side*4.172,.137,5.559*k),-k,3)
		box(17.,.144,1.783*side,13.669,.014,.168,teal)
	# Lantern canopy and columns protecting the square-side doors.
	for k in [-1.,1.]:
		box(28.295,1.713,k*4.346,.26,3.208,.266,teal,"metal")
		box(28.295,.483,k*4.346,.508,.75,.528,sandstone)
		p.strut(Vector3(28.296,2.136,k*4.346),Vector3(27.18,3.117,k*4.346),.092,gutter)
		box(26.43,2.886,k*3.164,.773,.113,.34,bulb)
	box(26.387,3.067,.0,5.128,.213,10.271,canopy,"metal")
	box(26.392,3.211,.0,5.136,.12,10.248,frost)
	p.lamp(Vector3(26.619,2.734,.0),Color("fce0b8"),6.77,2.11)

func bench_row(at,face,num):
	var length=num*.833
	for i in num:
		var x=(i-(num-1)*.5)*.833
		var c=at+X*x
		seats.append([A+c+Y*.464,face])
		p.box(c+Y*.398,Vector3(.809,.132,.63),seatcloth)
		p.box(c+Y*.748-Z*face*.316,Vector3(.805,.671,.105),seatcloth)
		p.box(c+Y*.751-Z*face*.377,Vector3(.798,.702,.047),dark)
	for k in [-1.,1.]:
		var foot=at+k*X*(length*.5-.137)
		p.box(foot+Y*.171,Vector3(.116,.349,.469),teal)
		p.box(foot+Y*.578,Vector3(.064,.115,.601),dark)
	p.block(at+Y*.216,Vector3(length,.448,.624),"wood")
	p.block(at+Y*.773-Z*face*.336,Vector3(length,.682,.169),"wood")

func counters():
	for k in [-1.,1.]:
		var body=wine if k<0 else teal
		var deck=1.166 if k<0 else 1.21
		box(17.,.593,11.917*k,6.882,.928,.779,body,"wood")
		box(17.,deck-.085,11.9*k,7.111,.17,.985,oak,"wood")
		box(17.,.255,11.494*k,6.982,.176,.048,dark)
		for j in 17:box(13.713+j*.411,.648,11.493*k,.053,.669,.074,oak)
		for j in [-1.,1.]:
			box(17.+3.386*j,1.932,12.046*k,.142,1.747,.162,body)
		box(17.,2.928,12.046*k,7.079,.646,.368,body)
		box(17.,3.267,12.044*k,7.165,.112,.496,trim)
		box(17.,2.566,12.044*k,7.188,.102,.465,trim)
		p.sign_text("ДОРОЖНЫЙ  БУФЕТ" if k<0 else "КАССЫ   •   1   2",Vector3(17.,2.906,11.852*k),.387,"ffebce",PI if k>0 else .0)
		for i in 3:
			var x=14.411+i*2.572
			box(x,1.266,k*15.536,2.09,2.214,.233,oak,"wood")
			for j in 4:box(x,.437+j*.602,15.262*k,2.028,.084,.527,dark)
			for side in [-1.,1.]:
				box(x+side*.98,1.27,15.30*k,.077,2.08,.443,dark)
		for x in [11.11,22.91]:
			box(x,.633,12.592*k,1.216,.91,.812,sandstone,"stone")
			box(x,1.128,12.592*k,1.39,.144,.931,oak,"wood")
		for i in 5:
			var x=13.316+i*1.828
			box(x,3.411,15.615*k,1.278,1.065,.161,dark)
			box(x,3.411,15.513*k,1.14,.965,.116,line)
			for j in 5:
				box(x,3.71-.14*j,15.449*k,.84-.046*((j+i)%4),.063 if j==0 else .025,.04,body)
	# Shop scales and a scratched glass till cover. The food on the
	# countertop has individual identities and is never baked into a mesh.
	box(14.374,1.296,-11.921,.853,.265,.616,trim)
	box(14.374,1.519,-11.977,.772,.197,.521,teal)
	box(14.374,1.522,-11.698,.555,.121,.051,ink)
	for i in 3:box(14.534-.143*i,1.516,-11.667,.056,.061,.017,bulb)
	p.prop("Bags_1",Vector3(21.439,.141,-15.042),.765,.25)
	for i in 5:
		var x=14.45+i*1.35
		p.prop("Box_wood",Vector3(x,.142,-14.046),.754+.153*sin(i*4.11),i*.18)
	# Grilles at the ticket windows, with two circular openings.
	box(17.,1.856,12.201,6.781,1.384,.074,glass)
	for i in 4:
		box(14.112+i*1.933,1.874,12.201,.092,1.267,.127,teal)
	for k in [-1.,1.]:
		var at=Vector3(17.+1.51*k,1.844,12.133)
		p.tube(at,.231,.069,brass,false,Z)
		p.tube(at-Z*.046,.177,.039,ink,false,Z)
		for i in 5:
			p.box(at+Y*(i-2)*.064-Z*.076,Vector3(.321,.016,.026),steel)
	p.block(Vector3(17.,1.842,12.201),Vector3(6.777,1.284,.085),"metal")
	p.prop("desk_phone",Vector3(19.776,1.219,11.885),.21,.579,false)
	p.prop("Metal_cabinet_1",Vector3(21.57,.153,15.023),1.876,PI)
	p.prop("file_cabinet_large_open",Vector3(12.926,.142,15.111),1.41,PI)
	# Freight signs above the open concourse.
	for k in [-1.,1.]:
		var x=17.+k*1.8
		box(x,4.606,.0,.044,4.61,.046,gutter)
	box(17.,3.123,0.,4.282,.875,.135,board)
	for k in [-1.,1.]:p.sign_text("ВЫХОД     /     ПУТИ",Vector3(17.,3.124,.074*k),.241,"e8d9bc",PI if k<0 else 0.)

func platform():
	# Continuous low platform and one wide crossing at the station doors.
	box(6.012,.022,.0,7.947,.169,84.,slab,"stone")
	box(-4.461,.022,.0,4.822,.169,70.,slab,"stone")
	for i in range(-20,21):
		var z=i*2.
		box(2.191,.102,z,.264,.063,1.978,sandstone)
		box(2.59,.117,z,.131,.02,1.954,line)
		if absi(i)<=16:
			box(-2.26,.111,z,.163,.037,1.899,line)
			box(-6.59,.111,z,.163,.037,1.899,line)
		if absi(i) in [6,18,20]:
			p.tube(Vector3(4.891,.506,z),.269,.813,teal,true)
			p.tube(Vector3(4.891,.934,z),.298,.091,steel)
			p.tube(Vector3(4.891,.986,z),.244,.029,ink)
	for i in range(-5,6):
		var z=i*.321
		box(.0,.041,z,1.299,.09,.31,bark)
		for j in [-1.,1.]:box(1.443*j,.048,z,1.177,.091,.309,bark)
	for x in [4.316,9.114]:
		for z in [-27.,-19.5,-12.,-4.5,4.5,12.,19.5,27.]:
			box(x,1.947,z,.164,3.741,.165,teal,"metal")
			box(x,.531,z,.273,.886,.278,gutter)
			box(x,3.697,z,.44,.18,.332,brass)
			for k in [-1.,1.]:
				p.strut(Vector3(x,2.715,z),Vector3(x,3.701,z+k*1.558),.083,teal)
			if x<5.:p.strut(Vector3(4.217,3.747,z),Vector3(9.974,3.747,z),.132,gutter)
	box(7.197,3.924,.0,6.179,.236,57.156,canopy,"metal")
	box(7.197,4.105,.0,6.178,.136,57.157,frost)
	for side in [-1.,1.]:
		box(7.197+side*3.128,3.87,.0,.168,.351,57.382,teal)
		box(7.197+side*3.128,3.733,.0,.177,.051,57.386,brass)
		for z in [7.711,15.826,23.418]:
			box(6.48,3.664,side*z,.36,.19,1.468,gutter)
			box(6.48,3.532,side*z,.285,.099,1.305,bulb)
		p.lamp(Vector3(6.48,3.373,side*9.165),Color("ffddaa"),9.,1.684)
		p.lamp(Vector3(6.48,3.373,side*23.42),Color("ffe7c2"),8.,1.536)
		bench_row(Vector3(6.72,.109,18.861*side),-side,4)
		var mid=Vector3(6.86,2.835,side*4.56)
		p.box(mid,Vector3(2.882,.773,.156),board)
		for w in [-1.,1.]:
			p.box(mid+X*1.064*w+Y*.542,Vector3(.053,.817,.056),steel)
			p.sign_text("01    ПЛАТФОРМА",mid+Z*.086*w,.257,"eadfc6",PI if w<0. else .0)
		for i in 2:
			var z=side*(24.649-2.47*i)
			p.prop("Palet_stack",Vector3(8.519,.109,z),.863,.12*i)
			p.prop("Box_wood",Vector3(7.148,.109,z),1.06-.127*i,.178*i)
	p.lamp(Vector3(6.262,3.193,.0),Color("fff0c4"),8.6,1.863)

func court(g):
	# Forecourt traffic can turn left or right around the central island,
	# meeting the old road at the foot of the ramp, before the city lights.
	box(37.,-.066,.0,25.99,.172,63.958,lane)
	box(52.552,-.061,.0,5.139,.17,10.,lane)
	box(60.,-.059,-78.51,9.799,.174,170.926,lane)
	for i in 21:
		box(60.,.034,-6.34-i*7.274,.119,.016,3.956,line)
	for i in 2:
		var x=55.222+i*9.535
		box(x,.039,-79.75,.117,.017,168.641,line)
	box(27.799,.028,.0,7.561,.173,57.842,sandstone,"stone")
	for k in [-1.,1.]:
		box(36.306,.096,k*16.058,9.441,.138,2.346,slab,"stone")
		box(36.306,.203,k*16.058,8.966,.108,1.938,brick)
		for j in 3:
			var x=32.833+3.434*j
			box(x,2.723,k*16.058,.163,5.104,.151,teal,"metal")
			box(x,.733,k*16.058,.317,1.291,.319,gutter)
			box(x,5.114,k*16.058,.153,.181,1.686,teal)
			for side in [-1.,1.]:
				box(x,4.942,k*16.058+.741*side,.494,.218,.351,ink)
				box(x,4.822,k*16.058+.741*side,.447,.094,.28,bulb)
		p.lamp(Vector3(36.377,4.69,16.058*k),Color("ffc88f"),11.,2.866)
		for j in 6:
			box(32.512+j*1.455,.039,k*2.264,1.071,.015,4.483,line)
			box(33.346+3.044*j,.039,k*26.822,.136,.019,5.29,line)
	for k in [1.,-1.]:
		for j in 3:
			var idx=(j+1 if k>0 else j)
			var x=35.+j*6.
			var z=26.*k
			var id=["quay_renault","quay_porsche","quay_bmw","car"][idx%4]
			p.prop(id,Vector3(x,.025,z),preload("res://park_skin.gd").PROFILE[id][0],(PI*.5 if id=="car" else .0)+(.0 if j!=1 else PI)+.096*sin(x*k))
	for i in 6:
		var z=-18.-23.436*i
		for k in [-1.,1.]:
			box(60.+k*5.68,2.842,z,.166,5.867,.166,iron,"metal")
			p.strut(Vector3(60.+k*5.68,5.501,z),Vector3(60.+k*3.45,6.418,z),.099,iron)
			box(60.+k*3.169,6.418,z,.927,.174,.385,gutter)
			box(60.+k*3.169,6.318,z,.812,.097,.311,bulb)
		if i%2==0:p.lamp(Vector3(60.,5.991,z),Color("ffd6a5"),12.,1.75)
	box(54.133,2.222,-133.,.112,4.328,.127,steel,"metal")
	box(54.133,3.629,-133.,3.248,1.286,.18,board)
	p.sign_text("ВОКЗАЛ",Vector3(54.127,3.639,-133.098),.473,"dedcbb",PI)
	p.sign_text("ПОРТ",Vector3(54.127,3.639,-132.902),.473,"dedcbb")

func greenbelt(g):
	var woods=preload("res://spinney.gd").new()
	woods.begin(g,p,311633)
	# Saplings mark the access road. The inner row stops before the
	# crossing lanes and is interrupted by the sign at the bend.
	for k in [-1.,1.]:
		for i in 10:
			var z=-141.37+i*12.59
			if k<0. and (z> -32. or absf(z+133.)<5.):continue
			var x=60.+k*9.55
			woods.trunk(Vector3(x,.0,z),false,10.187+2.34*sin(i*2.163+k),7)
			for j in 8:
				var a=Vector3(x+.469*sin(j*i*.329),.0,z+j*1.313)
				a.y=woods.y_of(a)
				if j%3==1:woods.shrub(a,.915)
				woods.grass(a)
		for i in 7:
			var c=Vector3(6.05+i*6.693,.0,k*(37.52+2.699*cos(i*1.783)))
			if i==0:c.x+=7.321
			woods.trunk(c,i%4==1,.0,6)
		# Tall staggered rows behind the baggage line. Leave a clear
		# corridor for walking out and sighting the signal.
		for i in 15:
			var x=-20.41-8.919*absf(sin(i*1.957))
			var z=i*6.281*k+3.799*k
			var at=woods.trunk(Vector3(x,.0,z),i%3!=1,.0,6)
			if i%3==0:woods.rock(at+X*2.516,1.341)
			if i%4:woods.trunk(Vector3(-34.15+2.81*cos(i*1.276),.0,z+3.28),true,.0,4)
			for j in 8:
				var a=Vector3(-14.773-2.226*cos(i*1.11+k),.0,z+j*.76)
				a.y=woods.y_of(a)
				woods.grass(a)
				if j==3:woods.shrub(a,1.264)
		for i in 12:
			var a=Vector3(2.866+i*4.512,.0,(55.773+5.119*sin(i*1.728))*k)
			if k<0:a.z-=16.64
			if i%3==1:continue
			woods.trunk(a,i%6==0,.0,6)
		for i in 6:
			var c=Vector3(32.63+i*1.507,.256,k*16.059)
			woods.shrub(c+Z*.631,.711)
			woods.shrub(c-Z*.646,.648)
			if i%2:woods.grass(c,.888)
	for i in 23:
		var z=-137.5+i*4.439
		var x=29.104+6.282*sin(i*7.564)
		woods.trunk(Vector3(x,.0,z),i%3==1,.0,5)
	woods.end()

func suitcase(at,angle,tone,scale_=1.):
	var frame_=Basis(Y,angle).scaled_local(Vector3.ONE*scale_)
	var cover=Vector3(.761,.468,.254)
	p.bucket(tone).append(Transform3D(frame_.scaled_local(cover),at+frame_*Y*.239))
	for i in [-1.,1.]:
		p.bucket(dark).append(Transform3D(frame_.scaled_local(Vector3(.061,.478,.275)),at+frame_*Vector3(i*.241,.24,.0)))
		p.bucket(brass).append(Transform3D(frame_.scaled_local(Vector3(.079,.091,.021)),at+frame_*Vector3(i*.24,.288,.144)))
		p.bucket(dark).append(Transform3D(frame_.scaled_local(Vector3(.044,.082,.042)),at+frame_*Vector3(i*.111,.519,.0)))
		p.bucket(line).append(Transform3D(frame_.scaled_local(Vector3(.443,.017,.024)),at+frame_*Vector3(.0,.238,.133*i)))
	p.bucket(tar).append(Transform3D(frame_.scaled_local(Vector3(.257,.041,.043)),at+frame_*Vector3(.0,.552,.0)))
	p.block(at+frame_*Y*.237,cover*scale_,"wood",Basis(Y,angle))

func remnants():
	# Station mail trolley, lockable suitcases, torn posters and an
	# improvised blanket left at one end of the evacuation carriage.
	for k in [-1.,1.]:
		for j in [-1.,1.]:
			box(8.378+.396*j,.295,22.22+.746*k,.121,.164,.18,tar)
			p.tube(Vector3(8.378+.396*j,.289,22.22+.746*k),.169,.116,gutter,false,X)
		box(8.377+k*.471,.92,21.394,.055,1.061,.055,teal)
	box(8.378,.466,22.19,1.087,.194,1.947,oak,"wood")
	box(8.377,1.439,21.395,1.,.077,.082,teal)
	suitcase(Vector3(8.362,.568,22.244),.264,wine)
	suitcase(Vector3(8.182,.571,22.674),-.116,gutter,.749)
	suitcase(Vector3(14.191,.141,-6.857),-.177,seatcloth)
	suitcase(Vector3(19.869,.141,6.716),3.389,teal)
	suitcase(Vector3(20.473,.141,6.452),2.346,gutter,.757)
	suitcase(Vector3(5.559,.12,-19.494),.39,teal)
	suitcase(Vector3(-4.566,.114,13.484),-.482,wine,.892)
	# Dense directional details are kept near the boards. The floor
	# and perimeter stay quiet at eye level while walking.
	for i in 9:
		var x=17.271+3.72*cos(1.246*i)
		var z=8.512+.611*sin(i*5.743)
		box(x,.141,z,.228,.011,.312,line,"",i*1.155)
	# A wall map for the old coastal evacuation.
	for k in [-1.,1.]:
		var at=Vector3(10.311,1.886,k*3.027)
		p.box(at,Vector3(.187,1.723,1.708),dark)
		p.box(at+X*.102,Vector3(.062,1.601,1.593),line)
		for row in 7:
			var left=at+Vector3(.139,.516-row*.168,-.62)
			var right=at+Vector3(.139,.516-row*.168,.62)
			p.strut(left,right,.017,steel)
		p.strut(at+Vector3(.15,.602,.218*k),at+Vector3(.15,-.483,-.141*k),.033,wine)
		for i in 4:
			var at_=at+X*.165+Vector3(.0,.442-i*.26,(.167-i*.086)*k)
			p.tube(at_,.052,.014,teal,false,X)
	var linen=p.zone.surf("735f50","linen")
	var canvas=p.zone.surf("6a7060","cloth")
	# Rolled cloth drapes over the backrest, clear of the seat.
	for i in 3:
		box(-11.036+i*.209,2.126+sin(i*2.512)*.04,-6.591,.217,.596,.083,linen if i==0 else canvas)
	for j in [-1.,1.]:
		for n in [-3.,-1.,1.,3.]:
			var at=Vector3(-9.736+j*1.45,2.672,n*1.914+(.19 if fmod(n+3,4.)==.0 else .0))
			for l in 4:
				var height=.87+.196*absf(sin(l*1.371+n))
				p.box(at+X*.026*sin(l*1.596)+Z*(.074*l-.091)+Y*(.496-height*.5),Vector3(.067,height,.081),canvas if l%2==0 else linen)
