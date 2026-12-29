extends "res://coast_sites.gd"
# The low platform is on the orchard side of the main. A single curb
# supports the player, while the slab joints, frost and rim are cosmetic.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const A=Vector3(-4180.,16.,3830.)
const COVER=Rect2(-4186.5,3833.3,13.,4.67)
const SEATS=[A+Vector3(-4.373,.577,6.726),A+Vector3(-3.31,.577,6.726),A+Vector3(-2.247,.577,6.726),A+Vector3(2.247,.577,6.726),A+Vector3(3.31,.577,6.726),A+Vector3(4.373,.577,6.726)]
var blue
var cream
var pine
var sill
var flag
var tar
var shingles
var hands=[]
var last_minute=-1
var soot

func stream(g,at:Vector2):
	var d=at.distance_to(Vector2(A.x,A.z))
	if d>667. and p:p.free();p=null;hands.clear()
	if d>542. or p:return
	var z=g.zone
	p=Props.new();p.name="StonebridgeHalt";z.add_child(p)
	p.position=A;p.setup(z);palette(z,2)
	blue=z.surf("486072","enamel")
	cream=z.surf("e0d6b8","enamel")
	pine=z.surf("8b6950","wood")
	sill=z.surf("536765","wood")
	flag=z.surf("9b9284","flags")
	tar=z.surf("393635","wood")
	shingles=z.surf("544b45","slip")
	hands.clear();last_minute=-1
	soot=z.surf("302f2e","oil")
	platform()
	house()
	clock_face()
	for k in [-1,1]:
		sign_board(17.64*k)
		seat(3.31*k)
		basket(k*5.57)
		for j in [10.72,23.45]:lantern(k*j)
	bike(8.66,6.31)
	lane()
	p.finish()
	for body in p.find_children("*","StaticBody3D",true,false):body.force_update_transform()

func roofs(bounds,at):
	if p and COVER.grow(118.).has_point(at):bounds.append(COVER)

func bench(foot):
	if not p:return null
	var nearest=null
	var gap=1.184
	for seat_at in SEATS:
		var d=seat_at-foot
		if d.z>.36 and d.z<1.72 and absf(d.x)<gap:
			nearest=seat_at;gap=absf(d.x)
	return nearest

func platform():
	p.block(Vector3(0.,.038,5.277),Vector3(60.,.156,6.284),"stone")
	for i in 30:
		var x=-29.+i*2.
		box(x,.026,5.278,1.994,.174,6.277,flag if i%7 else slab)
		box(x,.06,2.246,1.986,.132,.253,slab)
		box(x,.116,2.531,1.92,.012,.117,cream)
		box(x,.124,4.359,1.721,.023,2.919,frost)
		if absf(x)>12.:
			box(x,.122,7.173,1.839,.037,2.19,frost)
			if i%3==0:box(x,.169,8.294,1.985,.142,.148,slab)
	for k in [-1,1]:
		for i in 7:
			var x=k*(10.6+i*2.92)
			box(x,.678,8.12,.107,1.173,.107,sill,"wood")
			box(x,1.288,8.12,.16,.063,.16,tar)
			if i<6:
				for h in [.423,1.154]:box(x+1.46*k,h,8.126,2.92,.103,.077,sill)
		# Number plates can be read from the track and from the shelter.
		box(k*7.13,2.847,3.973,.091,1.365,.091,ink)
		box(k*7.13,2.696,3.973,.605,.712,.112,blue)
		p.sign_text("1",Vector3(k*7.13,2.692,3.91),.452,"ebe9da",PI)
		p.sign_text("1",Vector3(k*7.13,2.692,4.036),.452,"ebe9da")
		box(k*7.13,1.611,3.973,.084,2.817,.083,slate,"metal")

func house():
	# Open timber shelter with a ridged metal roof, plated joints and
	# two enclosed ends. The gap to the south looks down the farm track.
	for k in [-1,1]:
		for j in 13:
			box(3.668*k,.354+j*.18,7.41,5.076,.173,.14,pine if j>3 else sill)
		p.block(Vector3(3.668*k,1.404,7.41),Vector3(5.076,2.44,.155),"wood")
		box(3.677*k,.201,7.41,5.218,.179,.262,slab)
		box(3.677*k,2.706,7.41,5.24,.23,.195,sill)
		for j in 10:box(k*6.124,.912,4.43+.297*j,.167,1.523,.283,sill)
		p.block(Vector3(k*6.124,.877,5.71),Vector3(.179,1.526,3.183),"wood")
		box(k*6.124,1.684,5.756,.224,.085,3.224,cream)
		for j in range(1,6):box(k*6.124,2.217,4.087+.554*j,.128,1.037,.108,pine)
		box(k*6.124,2.674,5.741,.179,.199,3.27,pine)
		for x in [1.054*k,6.096*k]:
			for z in [4.02,7.385]:
				box(x,1.437,z,.172,2.752,.172,sill,"wood")
				box(x,.437,z,.245,.652,.245,slate)
				box(x,2.60,z,.274,.257,.275,cream)
				p.strut(Vector3(x,1.907,z),Vector3(x+(.81 if absf(x)<3. else -.81)*k,2.837,z),.104,pine)
			for z in [3.285,8.005]:p.strut(Vector3(x,2.823,z),Vector3(x,3.84,5.645),.121,tar)
			p.strut(Vector3(x,2.797,3.54),Vector3(x,2.797,7.684),.113,sill)
			p.strut(Vector3(x,3.803,5.645),Vector3(x,2.837,5.645),.138,pine)
		var plane=Basis(X,k*.3938)
		var edge=Vector3(.0,3.389,5.645+1.191*k)
		p.bucket(shingles).append(Transform3D(plane.scaled_local(Vector3(13.481,.145,2.611)),edge))
		p.bucket(frost).append(Transform3D(plane.scaled_local(Vector3(13.502,.061,2.593)),edge+Y*.116))
		for i in range(-14,15):
			p.bucket(iron).append(Transform3D(plane.scaled_local(Vector3(.041,.058,2.619)),edge+X*i*.467+Y*.094))
		p.block(edge,Vector3(13.43,.128,2.569),"metal",plane)
		box(0.,2.833,5.645+2.398*k,13.599,.189,.139,slate)
		box(.0,2.824,5.645+1.682*k,12.774,.228,.199,sill)
		for x in [-3.43,3.43]:
			box(x,2.674,5.646+1.657*k,.886,.086,.149,bulb)
			box(x,2.734,5.646+1.657*k,.947,.058,.194,ink)
		p.lamp(Vector3(k*3.43,2.581,5.03),Color("ffddaa"),6.3,1.88)
	box(.0,3.938,5.645,13.625,.111,.207,slate)
	for k in [-1,1]:
		var z=5.645+2.458*k
		box(.0,3.036,z,5.305,.689,.126,trim)
		box(.0,3.036,z+.061*k,5.204,.59,.023,blue)
		p.sign_text("КАМЕННЫЙ  МОСТ",Vector3(.0,3.032,z+.079*k),.411,"efe6cf",.0 if k>0 else PI)
	# Enamel route diagram and hand-posted notices at shoulder height.
	box(-3.434,1.847,7.288,3.049,.905,.112,cream)
	box(-3.434,1.72,7.226,2.644,.037,.021,rust)
	for i in 5:
		box(-4.716+i*.64,1.72,7.212,.115,.112,.027,blue if i!=2 else rust)
		for j in 4:box(-4.72+i*.64,1.591-.043*j,7.224,.352-.042*((j+i)%3),.013,.022,slate)
	p.sign_text("ПОРТ    •    АЭРОПОРТ    •    ЗАПАД",Vector3(-3.439,2.017,7.221),.119,"343b3b",PI)
	box(3.403,1.724,7.297,2.415,1.132,.105,tar)
	for i in 5:
		var at=Vector3(2.509+i*.441,1.731+sin(i*2.14)*.095,7.226-i*.004)
		var b=Basis(Z,.13*cos(i*4.13))
		p.bucket(cream if i%3 else trim).append(Transform3D(b.scaled_local(Vector3(.428,.721,.043)),at))
		for j in 6:
			p.bucket(ink if j or i%2 else rust).append(Transform3D(b.scaled_local(Vector3(.314 if j!=5 else .163,.052 if j==0 else .014,.012)),at+b*Vector3(0.,.245-j*.083,-.025)))

func seat(x):
	for i in 5:box(x,.527,6.463+.129*i,3.341,.09,.121,pine)
	for i in 3:box(x,.754+.156*i,7.045,3.332,.14,.102,pine)
	for j in [-1.,1.]:
		var end=x+j*1.33
		for z in [6.52,6.97]:box(end,.313,z,.098,.388,.111,ink)
		box(end,.786,7.064,.113,.761,.071,ink)
		box(end,.465,6.715,.081,.102,.723,ink)
	p.block(Vector3(x,.319,6.721),Vector3(3.354,.516,.661),"wood")
	p.block(Vector3(x,.855,7.06),Vector3(3.354,.573,.141),"wood")

func basket(x):
	p.tube(Vector3(x,.437,5.636),.263,.643,sill,true)
	p.tube(Vector3(x,.762,5.636),.291,.067,slate)
	p.tube(Vector3(x,.799,5.636),.218,.016,ink)

func sign_board(x):
	for i in [-1,1]:
		box(x+i*1.792,1.51,6.209,.114,2.816,.125,slate,"metal")
		box(x+i*1.792,.38,6.209,.25,.548,.262,slab)
	box(x,2.474,6.209,4.022,.86,.194,cream)
	for k in [-1,1]:
		box(x,2.474,6.209+.103*k,3.916,.753,.021,blue)
		p.sign_text("КАМЕННЫЙ МОСТ",Vector3(x,2.474,6.209+.12*k),.373,"f6efd7",PI if k<0 else .0)

func clock_face():
	var at=Vector3(1.736,2.159,4.056)
	p.strut(at-X*.705,at,.094,iron)
	p.tube(at,.305,.171,slate,false,Z)
	p.tube(at-Z*.092,.277,.048,cream,false,Z)
	for i in 12:
		var angle=TAU*i/12.
		var b=Basis(Z,angle)
		p.bucket(ink).append(Transform3D(b.scaled_local(Vector3(.023,.06,.018)),at-Z*.126+b*Y*.236))
	for length in [.139,.201]:
		var hand=Props.new();p.add_child(hand);hand.setup(p.zone)
		hand.position=at-Z*(.139+hands.size()*.014)
		hand.strut(Vector3.ZERO,Y*length,.026,ink)
		hand.finish();hand.set_process(false)
		hands.append(hand)
	p.tube(at-Z*.145,.027,.021,rust,false,Z)

func time_at(clock):
	if not p or floori(clock)==last_minute:return
	last_minute=floori(clock)
	hands[0].rotation.z=TAU*fmod(clock,720.)/720.
	hands[1].rotation.z=TAU*fmod(clock,60.)/60.
	p.update_weather()

func lantern(x):
	box(x,2.47,5.693,.126,4.712,.124,slate,"metal")
	box(x,.536,5.693,.272,.896,.274,iron)
	box(x,4.708,5.443,.111,.136,.795,slate)
	box(x,4.562,5.122,.458,.149,.474,ink)
	box(x,4.441,5.122,.377,.102,.391,bulb)
	p.lamp(Vector3(x,4.138,5.12),Color("ffe0b1"),8.512,1.651)

func bike(x,z):
	var o=Vector3(x,.126,z)
	for k in [-1,1]:
		var hub=o+Y*.357+X*k*.624
		for i in 18:
			var a=Basis(Z,i*TAU/18.)*Y
			var b=Basis(Z,(i+1)*TAU/18.)*Y
			p.strut(hub+a*.335,hub+b*.335,.056,soot)
			if i%2==0:p.strut(hub,hub+a*.322,.015,iron)
	var crank=o+Vector3(-.14,.342,0.)
	var front=o+Vector3(.431,.921,0.)
	var back=o+Vector3(-.229,.943,0.)
	for pair in [[crank,back],[crank,front],[front,back],[back,o+Vector3(-.624,.357,0.)],[crank,o+Vector3(-.624,.357,0.)],[o+Vector3(.624,.357,0.),front+Y*.236-X*.082]]:
		p.strut(pair[0],pair[1],.056,rust)
	p.strut(crank,o+Vector3(-.27,.017,.207),.029,ink)
	p.box(front+Y*.226-X*.083,Vector3(.057,.048,.543),iron)
	p.box(back+Y*.082,Vector3(.277,.094,.176),soot)
	p.block(o+Y*.507,Vector3(1.622,.948,.284),"metal")

func lane():
	# The rail-side path bends east, then meets the existing orchard lane.
	var pts=LANE
	lane_posts(pts)

const LANE=[Vector3(.0,.012,8.39),Vector3(.0,.012,18.21),Vector3(14.,.014,27.),Vector3(51.71,.015,48.),Vector3(60.,.016,58.37),Vector3(60.,.021,65.72)]

func lane_posts(pts):
	for i in range(1,pts.size()):
		var a=pts[i-1];var b=pts[i]
		var frame=Basis.looking_at(b-a)
		for k in [-1,1]:
			for j in ceili(a.distance_to(b)/4.4):
				var point=a.lerp(b,j*4.4/a.distance_to(b))+frame.x*(2.541+.143*sin(j*3.37))*k
				if i>3 and j%3==2:continue
				p.box(point+Y*.334,Vector3(.138,.76,.134),sill,"wood")
				p.box(point+Y*.653,Vector3(.15,.115,.153),cream)
