extends "res://field_mesh.gd"
# A twin turboprop grounded during the evacuation. Local metres, nose -Z.
# No separate first-person replica: the aft bay is a walkable part of the hull.
const BLUE="476070"
const TEAL="497573"
const LIGHT="c5c3ae"
const SHELL="babbae"
const RUBBER="313232"
const ENGINE="515858"
const SMOKE="76817d"
const BRIGHT="e2dbc1"
const DARK="353d40"
const STEEL="94998c"
const EDGE="696e67"
const BRICK="934e3c"
const CARGO="6d745b"
const CRATE="a48759"
const RINGS=[
	[-12.68,2.814,.18,.19],[-12.45,2.842,.733,.609],[-12.02,2.915,1.207,.935],
	[-11.17,3.069,1.51,1.316],[-10.303,3.397,1.69,1.686],[-9.316,3.54,1.86,1.913],
	[-8.01,3.565,1.937,2.061],[-5.94,3.565,1.958,2.084],[-3.81,3.565,1.958,2.084],
	[-1.64,3.565,1.958,2.084],[.55,3.565,1.958,2.084],[2.632,3.565,1.958,2.084],
	[4.76,3.565,1.958,2.084],[6.36,3.617,1.887,2.032],[8.41,3.711,1.76,1.941],
	[9.224,4.686,1.355,1.009],[11.89,5.165,.65,.622],[14.468,5.68,.294,.32],
	[15.325,5.87,.117,.14]]
const N=24
var crashed=false

func construct(z,damaged=false):
	prepare(z)
	crashed=damaged
	node=Node3D.new()
	node.name="Airbridge"
	var paint="808075" if crashed else LIGHT
	begin()
	fuselage(paint)
	foil(paint)
	close_piece("Hull")
	begin()
	for s in [-1.,1.]:
		engine(s,paint)
		gear(s,paint)
	nose()
	close_piece("Hardware")
	begin()
	inside()
	close_piece("Cargo")
	return node

func bar(a,b,width,c,t=METAL):
	pad((a+b)*.5,Vector3(width,a.distance_to(b),width),c,t,Basis(Quaternion(Y,a.direction_to(b))))

func tube(a,b,r,c,k=8,end=-1.,tex=METAL):
	shaft(a*1000.,b*1000.,r*1000.,c,tex,k,end*1000.)

func pad(at,d,c,t=METAL,rot=Basis.IDENTITY):
	block(at*1000.,d*1000.,c,t,rot)

func sheet(a,b,c,d,out,col,t=METAL):
	quad(a*1000.,b*1000.,c*1000.,d*1000.,out,col,t)

func hull(i,t,s=.0):
	var r=RINGS[i]
	return Vector3((r[2]+s)*sin(t*TAU/N),r[1]+(r[3]+s)*cos(t*TAU/N),r[0])

func patch(i,t0,t1,u0,u1,tint,offset=.013,tile=METAL):
	# Interpolate along a hull facet so the glass never floats away from
	# the cockpit. All four vertices follow the changing nose width.
	var a=hull(i,t0,offset);var b=hull(i,t1,offset)
	var d=hull(i+1,t0,offset);var c=hull(i+1,t1,offset)
	var out=Vector3(sin((t0+t1)*PI/N),cos((t0+t1)*PI/N),0)
	sheet(a.lerp(d,u0),b.lerp(c,u0),b.lerp(c,u1),a.lerp(d,u1),out,tint,tile)

func fuselage(paint):
	var accent=BRICK if crashed else TEAL
	for i in RINGS.size()-1:
		for j in range(-12,12):
			if i==14 and j>=5 or i==14 and j< -5:continue
			var k=mini(abs(j),abs(j+1))
			var tint=paint if k<7 else SMOKE
			if k==6:tint=accent
			if k==7:tint=DARK
			if i<2:tint=ENGINE
			if i==2 and k<4:tint=BLUE
			if i==3 and k<4:tint="41545e"
			if i>=15:tint=paint
			if crashed and i in [6,7,8,9] and j<0:tint="4e4b43" if k<4 else "3c3f3c"
			patch(i,j,j+1,0.,1.,tint,0.)
			if i in [3,4] and k<5:
				patch(i,j,j+1,.016,.977,DARK,.019)
				patch(i,j+.061,j+.939,.081,.897,"324854" if i==3 else "27393c",.039,GLASS)
			if i>=5 and i<14:
				patch(i,j,j+1,.0,.011,STEEL,.005)
			if k==6 and i>=5 and i<=13:patch(i,j+.42,j+.52,.0,1.,BRIGHT)
	# Whites of port holes, inset dark glazing and a small reflected sky.
	for s in [-1.,1.]:
		for i in [5,6,7,8,9,10,11,12]:
			var r=RINGS[i]
			if i==6:continue
			var z=(r[0]+RINGS[i+1][0])*.5
			var center=Vector3(s*(r[2]-.054),4.03,z)
			var axis=Vector3(s,.218,0.).normalized()
			tube(center-axis*.094,center+axis*.061,.254,STEEL,10)
			tube(center+axis*.061,center+axis*.074,.211,DARK,10)
			tube(center+axis*.074,center+axis*.084,.18,"44585d",10,-1.,GLASS)
			bar(center+axis*.095+Vector3(0,.12,-.052),center+axis*.095+Vector3(0,.09,.103),.023,"9baea7")
		# Hinged side hatch; it stays shut, the loading ramp is open.
		for t in range(4,9):
			patch(6,t*s,(t+1)*s,.174,.883,EDGE,.023)
			patch(6,t*s,(t+1)*s,.192,.865,paint,.04)
		patch(6,4.61*s,5.43*s,.37,.718,DARK,.085,GLASS)
		pad(Vector3(2.018*s,3.48,-6.54),Vector3(.04,.069,.252),BRICK)
		# Limiting stripe and door arrows.
		for j in range(3):
			patch(12,(4.22+.41*j)*s,(4.42+.41*j)*s,.23,.86,accent,.09)
		for i in [7,8,11,12]:
			var r=RINGS[i]
			for j in 5:
				var a=(4.+j*.773)*TAU/N
				var v=Vector3(s*sin(a),cos(a),0)
				var pt=Vector3(v.x*r[2],r[1]+v.y*r[3],r[0]+.13)
				tube(pt-v*.013,pt+v*.021,.031,EDGE,6)
	tube(Vector3(0,2.814,-12.725),Vector3(0,2.814,-12.668),.181,DARK,12)
	tube(Vector3(-.702,2.69,-12.428),Vector3(-.801,2.614,-13.377),.033,STEEL)
	bar(Vector3(0,5.058,-7.485),Vector3(0,6.491,-6.756),.136,ENGINE)
	bar(Vector3(0,5.571,4.295),Vector3(0,6.106,4.622),.095,BRIGHT)
	tube(Vector3(0,6.492,-6.756),Vector3(0,9.106,13.718),.014,DARK,5)
	for j in range(-5,5):
		var a=hull(14,j);var b=hull(14,j+1)
		bar(a,b,.142,ENGINE)
		sheet(a,b,Vector3(0,4.66,9.323),Vector3(.001,4.66,9.323),Z,EDGE)
	# Fin curves into the tailplane, with a painted rudder and tip.
	var tail=[Vector2(6.93,5.18),Vector2(10.08,6.18),Vector2(13.41,10.306),Vector2(15.132,10.13),Vector2(14.833,5.49)]
	for s in [-1.,1.]:
		var arr=[]
		for p in tail:arr.append(Vector3(.153*s,p.y,p.x))
		sheet(arr[0],arr[1],arr[3],arr[4],X*s,paint)
		sheet(arr[1],arr[2],arr[3],arr[1].lerp(arr[3],.4),X*s,paint)
		sheet(arr[1].lerp(arr[2],.78),arr[2],arr[3],arr[4].lerp(arr[3],.76),X*s,accent)
		sheet(Vector3(.164*s,5.995,13.932),Vector3(.164*s,9.05,14.151),Vector3(.164*s,9.032,14.981),Vector3(.164*s,5.83,14.8),X*s,SMOKE)
		pad(Vector3(.168*s,7.47,13.008),Vector3(.015,.389,1.42),accent)
		pad(Vector3(.17*s,7.47,13.008),Vector3(.018,1.378,.389),accent)
	for i in range(tail.size()):
		var a=Vector3(.153,tail[i-1].y,tail[i-1].x);var b=Vector3(.153,tail[i].y,tail[i].x)
		sheet(a,b,b-X*.306,a-X*.306,(a+b)*.5-Vector3(0,7.4,12.6),EDGE)

func foil(paint):
	for s in [-1.,1.]:
		for is_tail in [false,true]:
			var sections=[[.03,5.98,10.38,14.093,.326],[4.65,6.343,11.958,14.409,.186],[6.14,6.543,12.666,14.224,.114]] if is_tail else [[.0,5.334,-4.329,1.336,.453],[4.67,5.386,-4.087,1.352,.413],[10.26,5.331,-3.508,1.185,.288],[15.858,5.679,-2.64,.973,.158],[17.59,5.857,-2.231,.416,.094]]
			for i in sections.size()-1:
				var a=sections[i];var b=sections[i+1]
				var line=Vector3(a[0]*s,a[1],a[2]);var end=Vector3(b[0]*s,b[1],b[2])
				var prior=[];var last=[]
				for pt in [[0.,0.],[.04,.638],[.27,1.],[.731,.455],[1.,-.122],[.77,-.512],[.22,-.825],[.033,-.536]]:
					prior.append(line+Vector3(0,pt[1]*a[4],pt[0]*(a[3]-a[2])))
					last.append(end+Vector3(0,pt[1]*b[4],pt[0]*(b[3]-b[2])))
				for j in prior.size():
					var top=j>=1 and j<=4
					var color=paint if top else STEEL
					if j==1 or j==0:color=ENGINE
					if j==4:color=SMOKE
					if i==sections.size()-2 and not is_tail:color=BRICK if crashed else BLUE
					sheet(prior[j-1],prior[j],last[j],last[j-1],Y if top else -Y,color)
					if i==sections.size()-2:
						sheet(last[j-1],last[j],end.lerp(last[4],.32),end.lerp(last[4],.32),X*s,color)
				for j in [3,5]:
					bar(prior[j],last[j],.056,EDGE)
				if not is_tail:
					var start=Vector3(a[0]*s,a[1],a[3])
					bar(start-Y*.46,start-Z*1.319,.114,DARK)
					bar(start-Y*.46,start+Z*.289,.076,ENGINE)
		var tip=Vector3(s*17.55,5.857,-1.49)
		tube(tip-Z*.336,tip,.134,BRICK if s<0. else "688a79")

func engine(s,c):
	var pt=Vector3(5.414*s,3.994,-5.344)
	var dir=Z
	var stripe=BRICK if crashed else BLUE
	var lost=crashed and s<0.
	tube(pt,pt+Z*4.89,1.109,ENGINE if lost else c,14,.89)
	tube(pt+Z*4.89,pt+Z*6.03,.89,SMOKE,14,.317)
	tube(pt+Z*.161,pt+Z*1.777,1.126,stripe,14,1.051)
	tube(pt+Z*.023,pt+Z*.31,1.16,STEEL,14)
	tube(pt-Z*.167,pt+Z*.024,1.056,DARK,14)
	tube(pt-Z*.182,pt-Z*.165,.876,"191e21",14)
	tube(pt-Z*.273,pt-Z*.166,.449,STEEL,12)
	tube(pt-Z*.462,pt-Z*.24,.289,ENGINE,10)
	for dx in [-1.,1.]:
		pad(pt+Vector3(dx*.768,.586,1.944),Vector3(.221,.97,3.106),ENGINE if lost else c)
		tube(pt+Vector3(dx*.933,-.408,1.76),pt+Vector3(dx*1.132,-.589,2.85),.212,ENGINE)
		for j in 7:
			var q=pt+Vector3(dx,.0,.4+j*.15)
			pad(q+X*.076*dx,Vector3(.139,.404,.083),DARK)
	if lost:return
	var hub=pt-Z*.498
	tube(hub,hub-Z*.679,.491,SMOKE,12,.102)
	for j in 4:
		var axis=Vector3(0,1,0).rotated(dir,j*PI*.5+(.602 if s>0. else .221))
		var face=axis.cross(dir)
		var b=hub+axis*.311
		var e=hub+axis*2.263+face*.176
		var tip=e+axis*.136
		var m=b.lerp(e,.386)+face*.115
		for side in [-1.,1.]:
			var v=face*.188+Z*.082
			sheet(b-v*.53,m-v,m+v,b+v*.53,dir*side,RUBBER)
			sheet(m-v,e-v*.438,e+v*.521,m+v,dir*side,RUBBER)
			sheet(e-v*.438,tip-v*.41,tip+v*.411,e+v*.521,dir*side,"ccb474")
		bar(b,hub,.153,ENGINE)

func wheel(center,r):
	var t=r*.32
	tube(center-X*t,center+X*t,r,RUBBER,14)
	for s in [-1.,1.]:
		var at=center+X*t*s
		tube(at,at+X*s*.055,r,GRIP_INK,14,r*.88,HIDE)
		tube(at,at+X*s*.084,r*.616,SLATE_INK,10,r*.569)
		tube(at,at+X*s*.117,r*.312,EDGE,10)
		tube(at,at+X*s*.147,r*.179,STEEL,8)
const GRIP_INK="242622"
const SLATE_INK="868478"

func gear(s,c):
	var pt=Vector3(s*1.967,.689,.961)
	tube(pt+Vector3(-.456*s,1.757,-1.644),pt+Vector3(-.456*s,1.757,1.65),.485,SMOKE,10)
	tube(pt+Vector3(-.456*s,1.757,1.65),pt+Vector3(-.766*s,1.732,2.916),.492,c,10,.183)
	tube(pt+Vector3(-.456*s,1.757,-1.644),pt+Vector3(-.716*s,1.693,-2.816),.492,c,10,.102)
	bar(pt,pt+Vector3(-.43*s,1.808,-.153),.248,ENGINE)
	tube(pt,pt+Vector3(-.55*s,1.882,.86),.107,STEEL)
	tube(pt,pt-X*.81*s,.199,SMOKE)
	for z in [-.707,.707]:
		wheel(pt+Z*z,.688)
		wheel(pt+Z*z-X*.524*s,.688)
		bar(pt,pt+Z*z,.248,SMOKE)
	pad(Vector3(1.456*s,1.854,.936),Vector3(.79,.096,3.25),ENGINE)
func nose():
	var pt=Vector3(0,.465,-8.56)
	for s in [-1.,1.]:
		wheel(pt+X*.232*s,.461)
		tube(pt+X*.37*s,pt+Vector3(0,1.475,.437),.113,STEEL)
		pad(pt+Vector3(.461*s,.879,.114),Vector3(.072,.551,1.318),LIGHT,METAL,Basis(Z,s*.28))
	tube(pt+Y*.061,pt+Vector3(0,1.428,-.733),.072,ENGINE)
func inside():
	# Actual open hold, with walkable ramp, tie downs and jump seats.
	for s in [-1.,1.]:
		var c=Vector3(1.336*s,3.251,5.34)
		pad(c,Vector3(.212,2.87,6.009),SMOKE)
		for j in 10:
			var at=Vector3(1.192*s,3.251,2.473+j*.629)
			pad(at,Vector3(.112,2.852,.121),ENGINE)
			if s<0. and j%2==1:
				pad(at+Vector3(.112,-.53,0),Vector3(.115,.715,.484),CARGO,WEB)
				pad(at+Vector3(.288,-.91,0),Vector3(.391,.108,.474),CARGO,WEB)
				bar(at+Vector3(.052,-1.36,0),at+Vector3(.313,-.955,0),.076,ENGINE)
		var pt=Vector3(1.082*s,1.91,8.298)
		bar(pt,pt+Vector3(.216*s,2.419,.075),.101,DARK)
		bar(pt,pt+Vector3(0,-1.811,6.143),.116,SMOKE)
		bar(pt+Vector3(.216*s,2.419,.075),pt+Vector3(0,-.948,3.33),.033,RUBBER)
	pad(Vector3(0,1.819,5.334),Vector3(2.94,.126,6.18),DARK,GRILL)
	pad(Vector3(0,4.545,5.334),Vector3(2.94,.155,6.272),EDGE)
	pad(Vector3(0,3.189,2.438),Vector3(2.656,2.902,.168),ENGINE)
	for i in 4:pad(Vector3(.0,4.444,3.141+i*1.47),Vector3(.434,.088,.12),BRIGHT,GLASS)
	var frame=Basis(X,.2869)
	pad(Vector3(0,.906,11.453),Vector3(2.18,.126,6.46),ENGINE,GRILL,frame)
	for i in 14:
		pad(Vector3(0,.99,11.448)+frame*Z*(i*.444-2.884),Vector3(2.041,.043,.106),STEEL,METAL,frame)
	for i in 4:
		var q=Vector3(.591*(1 if i%2 else -1),2.376+(i/2)*.968,3.298)
		pad(q,Vector3(1.079,.929,1.064),CRATE if i!=2 else CARGO,GRAIN)
		for dx in [-.359,.361]:pad(q+X*dx,Vector3(.065,.977,1.083),DARK,WEB)
		pad(q+Z*.565,Vector3(.374,.258,.018),BRIGHT,CARE)
