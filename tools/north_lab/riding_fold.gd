extends "res://uniforms.gd"
# The same actual cut is used on shelves, in hand and in the stock cards.
# Millimetres in the garment's own frame. Tuck the sleeves UNDER the front.
const Stock=preload("res://riding_kit.gd")
const ZIP=31
const RIB=32
const SCUFF=33
const TWILL=34
const RED_PANEL="963932"
const BONE="d6c6a3"
const GUSSET="202225"
const COIN="b9b4a8"
var cut=0

func riders(z,base):
	setup(z,base)
	for key in Stock.KEY:
		cut=Stock.KEY.find(key)+1
		tone=Stock.PIECES[key][5]
		shade=Color(tone).darkened(.39).to_html(false)
		gleam=Color(tone).lightened(.077).to_html(false)
		start(374. if cut<5 else 302.,Y*48.)
		if cut==8:
			for s in [-1.,1.]:
				stamp=Transform3D(Basis(Y,-s*.093),X*(s*67.)+Z*(s*6.4))
				gauntlet(s)
			stamp=ID
		elif cut<5:blouson()
		else:jeans()
		close_piece("Body")
		var cloth_mesh=node.get_node("Body")
		var wear=pigment.duplicate()
		wear.set_shader_parameter("wet_stage",0)
		wear.set_shader_parameter("catalogue",cut+9)
		cloth_mesh.mesh=preload("res://stores.gd").levels(settle(cloth_mesh.mesh))
		cloth_mesh.lod_bias=.94
		cloth_mesh.material_override=wear
		save(z,key)

func fastener(x,y,d,r=5.6):
	var at=Vector3(x,y,d)
	shaft(at-Y*2.,at+Y*2.,r,"746d61",METAL,9)
	oval_disc(at+Y*2.2,r*.771,r*.775,COIN,METAL,10)
	oval_disc(at+Y*2.32,r*.43,r*.44,"52483a",METAL,8)

func placket(a,b):
	var delta=b-a
	var p=(a+b)*.5
	var dist=delta.length()
	var angle=atan2(delta.x,delta.z)
	horizontal(p,Vector3(16.2,3.7,dist),2.,shade,HEM,.44,2,angle)
	horizontal(p+Y*2.07,Vector3(5.6,1.13,dist-.8),.63,COIN,ZIP,.26,1,angle)
	var at=a+delta.normalized()*7.+Y*4.7
	horizontal(at,Vector3(10.5,4.6,10.),1.58,"999083",METAL,.81,2,angle)
	horizontal(at+delta.normalized()*11.+Y*1.15,Vector3(6.7,2.8,19.),2.,COIN,METAL,.76,2,angle+.105)
	horizontal(at+delta.normalized()*15.9+Y*2.68,Vector3(3.,.47,5.),1.,"493e34",HEM,.03,1,angle+.105)

func facing(points,crown,hue,edge):
	for i in points.size():
		var a=points[i-1]
		var b=points[i]
		var n=(a+b)*.5-crown
		facet(a,b,crown,O3,U3,V3,Y,Color(hue),SCUFF)
		quad(a,b,b-Y*5.1,a-Y*5.1,Vector3(n.x,0.,n.z),shade,HEM)
		if edge:tubular([a,b],1.13,gleam,HEM,5)

func patch(pos,w,d,tag,turn=.0):
	# Dark woven tag sewn inside the collar, with a chevron and size mark.
	var x=Basis(Y,turn)*X
	var z=Basis(Y,turn)*Z
	quad(pos-x*.5*w-z*.44*d,pos+x*.5*w-z*.44*d,pos+x*.5*w+z*.44*d,pos-x*.5*w+z*.44*d,Y,"434241",HEM)
	var center=pos+Y*.3
	for s in [-1.,1.]:
		tubular([center+x*(s*9.)+z*1.9,center-z*3.],.92,BONE,HEM,4)
	tubular([center-x*8.+z*4.,center+x*8.+z*4.],.61,BONE,HEM,4)

func cross_arm(h):
	# The shape and trim of the turned forearm differ with each jacket.
	var right=cut in [1,3]
	var sign_=1. if right else -1.
	var x=[.0,76.,-89.,60.,-93.][cut]
	var c=Vector3(x,h+1.,[.0,88.,85.,78.,93.][cut])
	var angle=sign_*[.0,.337,.422,.249,.1][cut]
	var yoke=Basis(Y,angle)
	var height=[.0,26.,23.,14.,21.][cut]
	var arm=[.0,177.,158.,196.,150.][cut]
	var width=[.0,78.,84.,76.,68.][cut]
	var finish=SCUFF if cut==1 else TWILL
	var cuff=GUSSET if cut in [2,4] else tone
	fold(c,Vector3(arm,height,width),angle,tone,finish,2.76,4.,11,7)
	var at=c-yoke.x*sign_*(arm*.5-19.)
	fold(at+Y*1.3,Vector3(46.,height*1.116,width*1.026),angle,cuff,SCUFF if cut==1 else CORDUROY,1.37,1.22,5,5)
	var seam=at+yoke.x*sign_*18.+Y*height*.53
	tubular([seam-yoke.z*width*.43,seam+Y*2.,seam+yoke.z*width*.41],.94,gleam,HEM,5)
	if cut==1:
		var cap=at+Y*height*.534
		fastener(cap.x,cap.y,cap.z,5.3)
		placket(seam+Y*2.+yoke.x*13.-yoke.z*9.,seam+Y*2.+yoke.x*92.-yoke.z*9.)
	elif cut==2:
		var flash=seam-yoke.x*16.-Y*1.8
		horizontal(flash,Vector3(25.,3.8,width*.786),4.,RED_PANEL,SCUFF,.84,2,angle)
		var stripe=flash-yoke.x*18.+Y*1.3
		tubular([stripe-yoke.z*width*.36,stripe+Y*1.4,stripe+yoke.z*width*.36],2.21,BONE,HEM,6)
	elif cut==3:
		tubular([seam+yoke.x*3.+yoke.z*18.,seam+yoke.x*64.+yoke.z*19.,seam+yoke.x*114.+yoke.z*21.],1.23,"77777a",HEM,4)

func blouson():
	var h=[.0,83.,92.,34.,98.][cut]
	var tile=SCUFF if cut==1 else TWILL
	var spread=343. if cut!=3 else 303.
	# Angular shifts avoid identical front and return silhouettes.
	fold(Vector3(1.8,h*.166,5.6),Vector3(spread*.982,h*.327,262.),.047,shade,tile,h*.056,3.3,8,6)
	for s in [-1.,1.]:
		fold(Vector3(78.*s,h*.446,6.),Vector3(spread*.526,h*.412,243.),s*.124,tone,tile,h*.047,.9*s,6,5)
	fold(Vector3(0.,h*.758,-1.),Vector3(spread,h*.508,275.),.0,tone,tile,h*.036,cut+.33,16,11)
	cross_arm(h)
	if cut==1:
		collar(h-2.,tone,false)
		# One wide crossing lapel and a narrow return. Fasteners sit on
		# turned leather flaps and have a recessed centre.
		facing([Vector3(-53.,h+12.,-94.),Vector3(-116.,h+4.,-56.),Vector3(-83.,h+5.,-41.),Vector3(-97.,h+4.,-14.),Vector3(-6.,h+5.,58.),Vector3(9.,h+10.,-12.)],Vector3(-51.,h+16.,-23.),gleam,true)
		facing([Vector3(51.,h+10.,-89.),Vector3(110.,h+3.,-68.),Vector3(81.,h+4.,-40.),Vector3(96.,h+4.,-21.),Vector3(-5.,h+8.,68.),Vector3(5.,h+11.,-22.)],Vector3(53.,h+18.,-27.),gleam,true)
		for s in [-1.,1.]:
			fastener(90.*s,h+9.,-60.,6.7)
			fastener(77.*s,h+10.,-19.)
		placket(Vector3(84.,h+6.,-7.),Vector3(-57.,h+6.,122.))
		placket(Vector3(-132.,h+3.,15.),Vector3(-74.,h+3.,56.))
		for s in [-1.,1.]:
			horizontal(Vector3(s*122.,h+1.,-88.),Vector3(76.,7.,23.),6.,gleam,SCUFF,1.33,2,.18*s)
			fastener(94.*s,h+4.8,-82.)
	elif cut==2:
		collar(h+1.,GUSSET,false)
		for s in [-1.,1.]:
			facing([Vector3(s*71.,h+2.,-92.),Vector3(s*138.,h-1.,-103.),Vector3(s*165.,h-4.,-75.),Vector3(s*158.,h+1.,5.),Vector3(s*109.,h+3.,-18.)],Vector3(s*129.,h+9.,-61.),RED_PANEL,false)
			tubular([Vector3(s*18.,h+3.,-6.),Vector3(s*104.,h+4.,-22.),Vector3(s*155.,h+1.,10.)],2.93,BONE,HEM,6)
			for i in 3:horizontal(Vector3(s*(126.+i*7.),h+9.-i,-62.),Vector3(4.,2.4,32.),2.,GUSSET,RIB,.38,1,.34*s)
			horizontal(Vector3(110.*s,h+2.1,59.),Vector3(81.,5.,11.),4.,GUSSET,RIB,.55,2,-s*.785)
		placket(Vector3(1.,h+4.,-28.),Vector3(-2.,h+4.,123.))
		horizontal(Vector3(-74.,h+4.6,11.),Vector3(61.,3.,18.),3.,RED_PANEL,TWILL,.44,2,.101)
		for j in 3:horizontal(Vector3(-83.+j*9.,h+7.44,11.),Vector3(5.,1.,12.),1.,BONE,HEM,.2,1,-.56)
	elif cut==3:
		stamp=Transform3D(Basis.from_scale(Vector3(1.,.58,1.)),Y*(h*.42))
		collar(h-1.,GUSSET,false)
		stamp=ID
		for s in [-1.,1.]:
			tubular([Vector3(52.*s,h+1.7,-87.),Vector3(99.*s,h+2.3,-54.),Vector3(120.*s,h+2.3,12.),Vector3(90.*s,h+2.7,65.),Vector3(85.*s,h+1.,117.)],1.42,"888c90",HEM,5)
			horizontal(Vector3(121.*s,h,-31.),Vector3(32.,2.,68.),8.,GUSSET,RIB,.51,2,-s*.351)
		for i in 3:horizontal(Vector3(62.+i*6.,h+3.6,-18.),Vector3(3.,1.,14.-i*3.),1.,"b9b9b6",TWILL,.21,1,-.42)
	else:
		collar(h-1.,GUSSET,false)
		placket(Vector3(-1.,h+3.,-30.),Vector3(2.,h+3.,118.))
		horizontal(Vector3(6.,h-1.,111.),Vector3(293.,6.,28.),8.,GUSSET,RIB,.47,3)
		for s in [-1.,1.]:
			fold(Vector3(98.*s,h,53.),Vector3(94.,12.,31.),-.47*s,gleam,HEM,1.1,2.,5,3)
			fastener(96.*s,h+6.,52.)
		fold(Vector3(123.,h-1.,-49.),Vector3(58.,13.,79.),-.218,gleam,TWILL,1.44,2.,5,4)
		placket(Vector3(108.,h+7.,-82.),Vector3(122.,h+7.,-20.))

func jeans():
	var h=[88.,76.,82.][cut-5]
	var mat=SCUFF if cut==6 else TWILL
	fold(Vector3(.0,h*.165,5.),Vector3(249.,h*.348,286.),-.048,shade,mat,4.9,1.5,8,6)
	fold(Vector3(5.,h*.462,-2.),Vector3(261.,h*.341,280.),.043,tone,mat,3.93,3.7,9,6)
	fold(Vector3(1.,h*.792,1.),Vector3(273.,h*.431,286.),.0,tone,mat,3.3,2.81,14,11)
	if cut!=5:
		fold(Vector3(7.,h-1.,106.),Vector3(219.,13.,41.),.041 if cut==7 else -.069,tone,mat,2.46,2.23,11,4)
		var thread_="b7925d" if cut==7 else "615e59"
		tubular([Vector3(-83.,h+3.,110.),Vector3(17.,h+7.,107.),Vector3(100.,h+4.,103.)],1.,thread_,HEM,5)
	if cut==5:
		for s in [-1.,1.]:
			var x=s*60.
			for i in 5:
				fold(Vector3(x,h+1.,-105.+i*10.),Vector3(88.-i*2.,11.,12.),-.036*s,GUSSET,RIB,.3,2.,4,2)
			fold(Vector3(x,h+3.,26.),Vector3(107.,29.,131.),-.04*s,GUSSET,SCUFF,2.33,.31,9,7)
			fold(Vector3(x,h+16.,23.),Vector3(82.,12.,103.),-.07*s,"4d4c4a",SCUFF,1.5,2.,6,5)
			for j in 3:horizontal(Vector3(x+21.*s,h+21.,7.+j*12.),Vector3(30.,3.4,5.),1.4,GUSSET,HEM,.34,1,-.38*s)
			tubular([Vector3(112.*s,h,-8.),Vector3(121.*s,h+1.,37.),Vector3(99.*s,h+4.,78.),Vector3(74.*s,h+4.,92.)],4.5,RED_PANEL,HEM,6)
	else:
		var thread="bc9467" if cut==7 else "757575"
		fold(Vector3(.0,h+.4,-93.),Vector3(263.,13.,47.),.018,gleam,mat,2.,4.,9,4)
		for x in [-104.,-30.,49.,105.]:
			horizontal(Vector3(x,h+6.8,-95.),Vector3(15.,7.6,55.),3.,tone,mat,.87,2,x*.0006)
		# Back patch pocket, double edge and a leather ticket.
		var edge=[Vector3(-81.,h+4.,-49.),Vector3(-71.,h+4.,48.),Vector3(-12.,h+4.,77.),Vector3(48.,h+4.,47.),Vector3(58.,h+5.,-54.)]
		facing(edge,Vector3(-9.,h+6.,4.),gleam,false)
		tubular(edge,1.17,thread,HEM,5)
		tubular([Vector3(-78.,h+6.,-12.),Vector3(-13.,h+7.,15.),Vector3(53.,h+6.,-17.)],1.,thread,HEM,5)
		tubular([Vector3(-117.,h-1.,-66.),Vector3(-8.,h+4.1,-68.),Vector3(115.,h-1.,-70.)],1.33,thread,HEM,5)
		for x in [-75.,52.]:fastener(x,h+6.,-42.,3.78)
		if cut==7:
			horizontal(Vector3(-64.,h+7.6,-94.),Vector3(57.,2.5,33.),3.,"aa7249",SCUFF,.28,2,-.022)
			for j in 3:horizontal(Vector3(-65.,h+9.4,-101.+j*6.),Vector3(34.-j*6.,.8,2.7),.4,"704534",HEM,.15,1)
			horizontal(Vector3(55.,h+6.,-23.),Vector3(13.,3.,22.),1.5,RED_PANEL,HEM,.22,1)
		else:placket(Vector3(96.,h+3.,-51.),Vector3(102.,h+3.,48.))

func gauntlet(s):
	fold(Vector3(0.,15.,-7.),Vector3(94.,30.,123.),.03*s,shade,SCUFF,2.3,1.12,8,6)
	fold(Vector3(-2.*s,15.,-73.),Vector3(107.,33.,64.),.09*s,tone,RIB,2.3,3.,7,5)
	horizontal(Vector3(1.,33.,-72.),Vector3(82.,9.,28.),8.,GUSSET,SCUFF,2.,3,.06*s)
	horizontal(Vector3(31.*s,38.,-74.),Vector3(14.,3.,19.),3.,RED_PANEL,TWILL,.51,2,.09*s)
	# A continuous padded finger box cuts to the fingertips. It retains
	# the mitten silhouette used on the live hand and a separate thumb.
	fold(Vector3(-4.*s,14.,66.),Vector3(87.,26.,97.),-.104*s,GUSSET,SCUFF,1.674,1.54,8,8)
	for i in 4:
		var x=(i-1.5)*20.5*s
		var tip=[102.,112.,101.,86.][i]
		var top=Vector3(x,20.,(41.+tip)*.5)
		fold(top,Vector3(21.5,18.,tip-30.),.015*s,tone,SCUFF,.76,.6*i,4,5)
		fold(Vector3(x,28.,53.-i*1.6),Vector3(16.,7.,23.),-.065*s,gleam,RIB,.61,1.,3,3)
		var at=Vector3(x,37.,17.-x*s*.113)
		fold(at,Vector3(19.6,13.,26.),.056*s,"343638",SCUFF,.73,1.,4,4)
		fold(at+Y*6.7,Vector3(12.7,2.,9.),.09*s,shade,RIB,.14,1.,3,2)
	fold(Vector3(-36.*s,13.,1.),Vector3(37.,23.,74.),-.247*s,gleam,SCUFF,1.3,1.83,6,5)
	fold(Vector3(-54.*s,13.,23.),Vector3(27.,22.,68.),-.244*s,tone,SCUFF,1.,4.7,6,5)
	fold(Vector3(1.,27.,16.),Vector3(94.,19.,41.),.09*s,"484b4b",SCUFF,1.6,.5,8,5)
	for j in 3:horizontal(Vector3(.0,31.9,-7.-j*9.),Vector3(52.-j*9.,4.,3.),1.44,"8d8882",HEM,.4,1,.06*s)

# Folded fabric settles differently under the weight of a leather cuff,
# a pair of knee plates or a rolled stretch jersey. The diagonal bend is
# common to the seam, fasteners and shell. Keep the bottom on the counter.
func settle(m):
	if cut==8:return m
	var a=m.surface_get_arrays(0)
	var pts=a[Mesh.ARRAY_VERTEX]
	var norms=a[Mesh.ARRAY_NORMAL]
	var tan=a[Mesh.ARRAY_TANGENT]
	var breadth=[.0,.956,1.027,.933,1.035,1.017,.955,.932][cut]
	var length_=[.0,1.044,.983,1.021,.922,1.008,.948,1.05][cut]
	var twist=[.0,.028,-.049,.063,.035,-.029,.055,-.059][cut]
	var height=[.0,.083,.092,.034,.098,.088,.076,.082][cut]
	var cuff=1. if cut in [1,3,7] else -1.
	for i in pts.size():
		var p=pts[i]
		var pressure=smoothstep(.003,height*.9,p.y)
		var x=p.x
		var z=p.z
		var side=clampf(absf(x)/.164,.0,1.)
		var arc=x*cuff-z*.31
		var ridge=68.*arc+float(cut)+.54*sin(z*22.)
		var end=.093-z*.51+.009*sin(x*37.+cut)
		var tuck=1.-smoothstep(.0,.11,absf(z-.028))
		var edge=smoothstep(.019,.147,absf(x))
		var shape=sin(21.*z+cut)+.511*cos(34.*z-x*11.)
		p.x=breadth*x*(1.-edge*(.053*tuck+.016*shape))+twist*z
		p.z=length_*z-.408*twist*x+side*.005*sin(x*28.+cut)
		# Unequal shoulder returns and a shallow channel under the turn.
		var rise=.0047*shape*edge+side*.0052*cos(x*32.+cut)-.002
		rise+=.0021*sin(ridge)*(.39+edge)-.006*(1.-smoothstep(.009,.053,absf(x*cuff-end)))
		p.y+=pressure*rise*(.42+.58*edge)*(.67 if cut==3 else 1.)
		pts[i]=p
		var n=norms[i]
		var push=pressure*maxf(.0,n.y)*(.42+.58*edge)*(.602 if cut==3 else 1.)
		var across=.142*cuff*cos(ridge)*(.39+edge)-.192*side*sin(x*32.+cut)
		var fall=edge*(.109*cos(21.*z+cut)-.09*sin(34.*z-x*11.))-.04*cos(ridge)
		n=(n-Vector3(across,.0,fall)*push).normalized()
		var tangent=Vector3(tan[i*4],tan[i*4+1],tan[i*4+2]).slide(n).normalized()
		norms[i]=n
		for j in 3:tan[i*4+j]=tangent[j]
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_NORMAL]=norms
	a[Mesh.ARRAY_TANGENT]=tan
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,m.surface_get_material(0))
	return mesh
