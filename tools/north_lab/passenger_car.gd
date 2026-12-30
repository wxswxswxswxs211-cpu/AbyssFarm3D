extends "res://coast_sites.gd"
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3(-9.736,.0,0.)
const ROOF=Rect2(4338.623,1653.61,3.282,20.78)
const BOARDING=8.74
const DECK=1.216
const ENDS=10.397
const STOCK={
	"pet_coach":["pet",Vector3(4339.164,-13.723,1664.-9.723)],
	"can_b_coach":["can_b",Vector3(4339.231,-13.723,1664.+9.664)]
}
var paint
var grey
var dark
var line
var old
var seam
var glass
var frame

func close():
	p=null

func open(host):
	p=host.p
	palette(p.zone,1)
	paint=p.zone.surf("465d59","enamel")
	dark=host.tar;grey=host.steel;line=host.line;glass=host.glass
	old=host.oak;seam=host.wine;frame=host.gutter
	yard()
	for s in [-1.,1.]:
		bogie(O+Z*7.59*s)
		entrance(s)
		passenger_side(s)
	body()
	for k in [-1.,1.]:
		for j in [-1.,1.]:
			for h in [-5.,.0,5.]:
				host.bench_row(O+Vector3(1.049*k,DECK,h+j*1.166),-j,1)
	engine()

func yard():
	# The siding connects to the main at its north end, then terminates
	# in a painted buffer beyond the shunter.
	for side in [-1,1]:
		var a=O+X*.76*side
		p.strut(a+Z*32.38+Y*.02,a+Z*33.91+Y*1.16,.156,iron)
		p.strut(a+Z*34.77+Y*.02,a+Z*33.91+Y*1.16,.156,iron)
		p.tube(a+Z*33.718+Y*1.038,.31,.261,dark,false,Z)
	p.box(O+Y*1.065+Z*33.91,Vector3(3.312,.372,.254),seam,"metal")
	for i in range(-3,4):p.box(O+Vector3(.485*i,1.065,33.76),Vector3(.224,.321,.081),trim)
	var track=p.zone.rails
	var rack=Node3D.new()
	rack.name="CoachRoad"
	p.add_child(rack)
	track.straight(rack,O-Z*36.,O+Z*36.,0.)
	var rows=[]
	var points=[]
	var n=89
	var last=O-Z*36.
	var across=X
	for j in range(1,n+1):
		var f=float(j)/n
		var t=smoothstep(.0,1.,f)
		var next=O-Z*(36.+f*56.)-X*O.x*t
		next.y=preload("res://coast_plan.gd").height(next.x+4350.,1664.+next.z)+15.8
		var normal=Vector3(56.,0.,-6.*O.x*f*(1.-f)).normalized()
		# Stop the tongue against the main rail instead of overlaying
		# identical steel at the toe. Leave sleepers to the through line.
		if absf(next.x)<.044:break
		track.add(rows if absf(next.x)>2.7 else points,last,next,across,normal)
		last=next;across=normal
	track.mount(rack,rows,track.Bay.SIDING)
	track.mount(rack,points,track.Bay.POINTS)

func bogie(at):
	p.box(at+Y*.813,Vector3(2.42,.264,2.866),frame)
	for i in [-1.,1.]:
		var axle=at+Z*i*.992+Y*.506
		p.tube(axle,.119,2.465,grey,false,X)
		for k in [-1.,1.]:
			p.tube(axle+X*k*.76,.409,.183,dark,false,X)
			p.tube(axle+X*k*.659,.436,.078,grey,false,X)
			p.tube(axle+X*k*.878,.298,.073,iron,false,X)
			p.box(axle+X*k*1.166,Vector3(.316,.348,.417),grey)
		for z in [-.415,.415]:
			for j in 4:p.box(at+Z*z+X*i*1.162+Y*(.483+.079*j),Vector3(.244,.038,.243),dark)
		p.box(at+Y*.463+X*i*1.172,Vector3(.204,.151,2.46),iron)

func entrance(k):
	var at=O+Z*BOARDING*k
	# Seven staggered treads with a tall hand rail on both sides.
	for i in 7:
		var top=.1065+(DECK-.1065)*(i+1)/7.
		var x=O.x+1.615+(.5+6-i)*.331
		box(x,top-.121,at.z,.331,.242,1.461,grey,"metal")
		box(x+.122,top+.007,at.z,.053,.014,1.403,line)
	for j in [-1.,1.]:
		var base=at+Z*.754*j
		var bottom=base+X*3.917+Y*.142
		var summit=base+X*1.64+Y*DECK
		p.strut(bottom,summit,.116,frame)
		p.strut(bottom+Y*.955,summit+Y*.956,.059,trim)
		for s in [bottom,summit,bottom.lerp(summit,.5)]:
			p.strut(s,s+Y*.963,.055,iron)
			p.block(s+Y*.401,Vector3(.113,.851,.107),"metal")
		# Hardware remains to the sides of the aperture.
		p.strut(base+X*1.681+Y*1.464,base+X*1.681+Y*2.815,.057,trim)
	for i in [-1,1]:
		p.box(at+Vector3(1.621,2.304,.837*i),Vector3(.124,2.196,.135),trim)
	var end=O+Z*k*(ENDS-.082)
	p.box(end+Y*2.401,Vector3(3.198,2.508,.164),paint,"metal")
	p.box(end+Y*2.396+Z*.1*k,Vector3(1.191,2.442,.166),dark)
	p.box(end+Y*2.41+Z*.199*k,Vector3(.946,2.182,.062),frame)
	p.box(end+Y*2.686+Z*.255*k,Vector3(.743,.786,.035),window)
	p.box(at-X*1.584+Y*2.356,Vector3(.114,2.547,2.69),paint,"metal")
	p.box(at-X*1.644+Y*2.399,Vector3(.09,2.35,1.398),slate)
	p.box(at-X*1.702+Y*2.604,Vector3(.073,.89,.78),window)
	p.box(end+Vector3(-1.061,1.626,-.564*k),Vector3(.742,.82,.836),dark,"wood")
	p.box(end+Vector3(-1.061,2.044,-.564*k),Vector3(.798,.066,.899),old,"wood")
	p.box(end+Vector3(1.584,2.374,-.341*k),Vector3(.148,2.336,.813),paint,"metal")


func passenger_side(s):
	var at=O+X*1.589*s
	p.box(at+Y*1.659,Vector3(.128,1.023,15.942),paint,"metal")
	p.box(at+Y*3.448,Vector3(.156,.432,15.954),paint,"metal")
	p.box(at+Y*2.701,Vector3(.059,1.085,15.906),glass,"metal")
	for k in range(-4,5):
		var z=k*1.91
		p.box(at+Z*z+Y*2.633,Vector3(.172,1.317,.337),paint)
		for j in [-1.,1.]:
			p.box(at+Z*(z+j*.159)+Y*2.672,Vector3(.188,1.149,.044),grey)
		if k==-4:continue
		p.box(at+Z*(z-.871)+Y*2.673,Vector3(.151,1.122,.043),grey)
	for y in [1.359,1.492,2.132,2.957,3.245,3.524]:
		p.box(at+Y*y,Vector3(.195,.051,15.908),grey if y>2.4 else iron)
	p.box(at+Y*1.919,Vector3(.169,.174,15.905),trim)
	p.box(at+Y*1.818,Vector3(.174,.049,15.905),seam)
	p.box(at+X*.099*s+Y*1.588,Vector3(.032,.239,2.448),paint)
	p.sign_text("017   •   48239",at+X*.128*s+Y*1.583,.203,"eee8ce",s*PI*.5)
	var ledge=O+X*1.199*s+Y*3.161
	for i in [-1.,1.]:
		p.box(ledge+X*.233*i,Vector3(.053,.058,13.916),iron)
	for i in range(-15,16):
		p.box(ledge+Z*i*.451,Vector3(.521,.033,.058),grey)
	for i in [-1,1]:
		p.box(ledge+Y*.131+Z*(i*3.93+s*1.14),Vector3(.396,.205,.776),old)
		for j in [-.199,.199]:p.box(ledge+Y*.133+Z*(i*3.93+s*1.14+j),Vector3(.414,.228,.062),iron)

func body():
	p.box(O+Y*1.035,Vector3(3.012,.246,20.961),frame)
	p.box(O+Y*(DECK-.062),Vector3(3.235,.124,20.82),old,"wood")
	p.block(O+Y*.585,Vector3(3.067,1.124,20.78),"metal")
	for z in [-4.,-.8,3.7]:
		p.box(O+Z*z+Y*.675,Vector3(2.341,.544,2.141),iron)
		for j in [-1.,1.]:p.box(O+Z*(z+j*.654)+Y*.675,Vector3(2.396,.599,.092),grey)
	for j in [-1.,1.]:
		p.tube(O+Z*(10.647*j)+Y*.871,.119,.772,iron,false,Z)
		p.box(O+Z*(10.963*j)+Y*.871,Vector3(.566,.377,.291),dark)
		for k in [-1.,1.]:
			p.tube(O+Z*(10.534*j)+X*k*1.109+Y*1.453,.105,.124,beacon_red,false,Z)
			var side=O+Z*(k*9.523)+X*j*1.659+Y*3.087
			p.box(side,Vector3(.111,.375,.455),slate)
			p.sign_text("04",side+X*.066*j,.244,"fff3d7",PI*.5*j)
	for i in range(-3,4):
		var d=i*.448
		var frame_=Basis(Z,-d*.297)
		var at=O+X*d+Y*(3.905-d*d*.152)
		p.bucket(grey).append(Transform3D(frame_.scaled_local(Vector3(.512,.223,20.831)),at))
		p.bucket(frost).append(Transform3D(frame_.scaled_local(Vector3(.458,.064,20.739)),at+Y*.151))
	box(O.x,3.64,.0,2.983,.144,20.754,grey,"metal")
	for j in range(-3,4):
		var at=O+Z*j*3.042
		p.box(at+Y*3.542,Vector3(.409,.078,1.145),bulb if j%2==0 else line)
		p.box(at+Y*4.062,Vector3(.461,.247,.669),iron)
		if j%2==0:p.lamp(at+Y*3.361,Color("ffebc8"),3.65,.921,.44)


func engine():
	# Old double-cab diesel, on the same centreline and rail gauge.
	var cab=O+Z*19.28
	for k in [-1.,1.]:
		bogie(cab+Z*k*5.287)
		var end=cab+Z*k*6.003
		p.box(end+Y*1.973,Vector3(3.124,1.759,3.496),paint)
		p.box(end+Y*2.408,Vector3(3.148,.276,3.531),trim)
		p.box(end+Y*3.263,Vector3(2.987,1.161,3.271),slate)
		p.box(end+Y*3.888,Vector3(3.217,.244,3.448),grey)
		p.box(end+Y*4.072,Vector3(3.242,.142,3.47),frost)
		for j in [-1.,1.]:
			var mask=end+Z*(1.643*k)+X*.682*j
			p.box(mask+Y*3.236,Vector3(1.291,.824,.093),trim)
			p.box(mask+Y*3.245+Z*.059*k,Vector3(1.206,.734,.055),window)
			p.strut(mask+Y*2.971+Z*.113*k,mask+Y*3.423+X*.357*j+Z*.109*k,.037,ink)
			p.box(end+X*1.513*j+Y*3.251+Z*.718*k,Vector3(.107,.748,1.411),window)
			p.box(end+X*1.584*j+Y*2.331-Z*.863*k,Vector3(.145,2.33,1.094),paint)
			p.box(end+X*1.678*j+Y*3.056-Z*.863*k,Vector3(.052,.777,.796),window)
			p.tube(end+X*j*1.109+Y*1.945+Z*1.789*k,.219,.138,iron,false,Z)
			p.tube(end+X*j*1.109+Y*1.945+Z*1.872*k,.147,.045,pearl,false,Z)
		p.box(end+Y*.996+Z*1.871*k,Vector3(3.243,.472,.29),seam)
		for i in range(-3,4):
			p.box(end+Y*.992+Z*2.019*k+X*.448*i,Vector3(.18,.357,.028),line)
	p.box(cab+Y*2.266,Vector3(2.996,3.095,9.18),paint)
	p.box(cab+Y*1.121,Vector3(3.171,.344,15.648),dark)
	p.block(cab+Y*1.991,Vector3(3.153,3.811,15.862),"metal")
	for side in [-1.,1.]:
		for j in [-1.,1.]:
			var at=cab+X*side*1.535+Z*j*2.732
			p.box(at+Y*2.786,Vector3(.141,1.538,2.79),ink)
			for i in 11:p.box(at+Y*(2.106+.132*i),Vector3(.189,.052,2.621),grey)
		var middle=cab+Y*2.558+X*1.536*side
		p.box(middle,Vector3(.152,.591,2.42),seam)
		p.sign_text("ТЭМ  •  640",middle+X*.09*side,.321,"e2dfce",PI*.5*side)
		p.tube(cab+Z*2.765*side+Y*3.946,1.135,.303,grey)
		p.tube(cab+Z*2.765*side+Y*4.108,.974,.057,ink)
		for j in range(-3,4):
			p.box(cab+Z*2.765*side+Y*4.156+X*.239*j,Vector3(.069,.056,1.812-.102*j*j),grey)
