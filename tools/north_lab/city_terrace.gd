extends "res://borough_yards.gd"
# Distance along the facade and away from the front of the actual building.
# Keep the doorway, the threshold landing and pedestrian space continuous.
const PROGRAM={
	"hotel":[["urn",-2.51,.931],["urn",2.51,.931],["bench",6.724,1.14],["hours",-5.19,1.92]],
	"bar":[["cafe",-4.648,2.671],["shade",4.21,2.683],["hours",-2.337,1.01]],
	"grocer":[["cage",4.061,1.662],["cage",5.207,1.593],["hawker",-6.262,1.65]],
	"hardware":[["pipes",4.59,1.573],["pallets",-4.76,1.513]],
	"pharmacy":[["bench",3.721,.868],["urn",-4.73,1.269],["hours",-2.969,1.032]],
	"post":[["mailbox",3.827,.933],["hours",-4.142,.871]],
	"bakery":[["shade",-4.482,2.518],["hours",2.525,1.003],["bench",4.816,.913]],
	"canteen":[["cafe",4.821,2.319],["cafe",-4.61,2.673],["urn",2.206,.817]],
	"tackle":[["net",-4.213,1.373],["bench",4.214,.947]],
	"market":[["hawker",-7.735,1.813],["hawker",-4.178,1.734],["pallets",6.941,1.524],["cage",4.528,1.273]]}
const ENVELOPE={"cafe":Vector3(2.424,.89,1.445),"shade":Vector3(2.627,.87,1.657),
	"urn":Vector3(.677,.718,.677),"hours":Vector3(.704,1.183,.667),"bench":Vector3(1.741,.737,.576),
	"hawker":Vector3(2.773,.992,1.352),"cage":Vector3(.864,1.131,.848),"net":Vector3(2.49,1.297,1.104),
	"pallets":Vector3(2.817,1.067,1.45),"pipes":Vector3(2.906,1.291,1.128),"mailbox":Vector3(1.53,1.424,.786)}
const BRICK=Color("914f3e")
const ASH=Color("7c776b")
const TEAL=Color("30484d")
const OLIVE=Color("6c7255")
const DARK=Color("403832")
const GREEN=Color("3a5448")
const BLUE=Color("354e62")

static func survey(v):
	for lot in v.stores:
		var x=Vector2(lot.front.y,-lot.front.x)
		var serial=0
		for spec in PROGRAM[lot.type]:
			var size=ENVELOPE[spec[0]]
			var dim=Vector2(size.x,size.z) if lot.q%2==0 else Vector2(size.z,size.x)
			var at=lot.entry+lot.front*spec[2]+x*spec[1]
			var rect=Rect2(at-dim*.5,dim)
			v.yard_boxes.append(rect)
			v.aprons.append([lot,spec[0],at,(lot.seed+serial)%4])
			serial+=1

func furnish(v,p,g,finish):
	var leaves=[]
	for row in v.aprons:
		var lot=row[0]
		var kind=row[1]
		var q=row[2]
		var k=row[3]
		var size=ENVELOPE[kind]
		var pos=Vector3(q.x,v.spot(q).y,q.y)
		var yaw=lot.q*PI*.5
		var transform=Transform3D(Basis(U,yaw),pos)
		m=Bits.new()
		match kind:
			"shade","cafe":coffee(k,kind=="shade")
			"urn":
				vase(k)
				g.region.grove.add_pose(leaves,pos+U*.523,k*.075,.791)
			"hours":chalk(k)
			"bench":bench(0 if k==1 else k)
			"cage":trolley(k)
			"pallets":pallets(k)
			"pipes":workrack()
			"mailbox":postboxes()
			"hawker":awning_cart(k)
			"net":net_hooks()
		var node=m.submit(p,"Entry_"+kind,107. if kind in ["shade","hawker"] else 79.)
		node.material_override=finish
		node.transform=transform
		if kind=="bench":preload("res://seat_map.gd").planks(p,transform,0 if k==1 else k,"shop")
		if kind in ["cafe","shade"]:
			for side in [-1.,1.]:
				var chair=chair_anchor(side,k)
				var rot=transform.basis*Basis(U,side*(1.326+.137*k))
				p.block(transform*(chair+U*.413),Vector3(.509,.865,.511),"metal",rot)
				preload("res://seat_map.gd").mark(p,transform*(chair+U*.477),-rot.z,"cafe",true)
			p.block(pos+U*.382,Vector3(.89,.827,.887),"wood",transform.basis)
			if kind=="shade":
				p.block(pos+U*1.525,Vector3(.07,1.513,.07),"metal",transform.basis)
		else:
			p.block(pos+U*(size.y*.5-.033),size+U*.095,"metal" if kind in ["pipes","cage","mailbox"] else "wood",transform.basis)
		if kind=="hours":
			p.sign_text("08 – 19" if lot.type!="bar" else "11 – 23",transform*Vector3(.0,.931,.089),.123,"d3d2bd",yaw)
		if kind=="mailbox":p.sign_text("ПОЧТА",transform*Vector3(.353,.968,.312),.119,"dddcca",yaw)
	for lot in v.stores:directory(v,p,g,lot)
	g.region.grove.batch(p,g.region.grove.Kind.SCRUB,leaves,true)
	m=null

func directory(v,p,g,lot):
	var t=v.pose(lot)
	var w=lot.dim.x*.5
	var d=lot.dim.y*.5
	var r=t.basis
	var z=r.z
	var a=lot.q*PI*.5
	var logo=lot.type
	var iron=g.zone.surf("494842","steel")
	var dark=g.zone.surf("41443f","oil")
	var brass=g.zone.surf("aa976b","steel")
	var shade=g.zone.surf("d1c6aa","oil")
	var glow=g.zone.surf("eed5b3","",true)
	var frame=t*Vector3(-w+.547,3.597,d+.592)
	for side in [-1.,1.]:
		var head=t*Vector3(side*w*.735,3.534,d+.076)
		p.strut(head,head+z*.497+U*.079,.039,iron)
		p.box(head+z*.485+U*.049,Vector3(.479,.079,.274),dark,"",a)
		p.box(head+z*.487,Vector3(.421,.029,.202),glow,"",a)
	if logo=="hotel":
		var mid=frame+U*1.652
		p.box(mid,Vector3(.274,3.345,1.351),dark,"",a)
		for i in [-1.,1.]:
			p.box(mid+U*1.692*i,Vector3(.325,.05,1.406),brass,"",a)
			p.box(mid+z*.695*i,Vector3(.312,3.361,.057),brass,"",a)
			for k in 5:
				p.sign_text("ОТЕЛЬ"[k],mid+r.x*i*.153+U*(2-k)*.604,.511,"e6cda0",a+i*PI*.5)
	elif logo=="pharmacy":
		var center=frame+U*.334
		for dim in [Vector3(.247,.327,1.174),Vector3(.246,1.178,.332)]:
			p.box(center,dim+Vector3(.081,.081,.081),iron,"",a)
			p.box(center,dim+X*.105,glow,"",a)
	elif logo in ["post","tackle","hardware","canteen"]:
		var labels={"tackle":"РЫБА","hardware":"ЦЕХ","canteen":"ОБЕД"}
		var center=frame+U*.234
		p.box(center,Vector3(.146,.846,1.346),dark,"",a)
		for side in [-1.,1.]:
			p.box(center+U*side*.402,Vector3(.189,.061,1.37),shade,"",a)
			if logo=="post":
				var b=center+r.x*side*.094
				p.box(b,Vector3(.023,.481,.81),shade,"",a)
				for dir in [-1.,1.]:p.strut(b+z*dir*.392+U*.219+r.x*side*.027,b-U*.086+r.x*side*.027,.046,dark)
			else:p.sign_text(labels[logo],center+r.x*(.091*side),.287,"ddceaf",a+PI*.5*side)
	var plaque=t*Vector3(w-.529,1.997,d+(.291 if logo in ["hotel","market","post","pharmacy"] else .026))
	p.box(plaque,Vector3(.584,.39,.044),iron,"",a)
	p.sign_text(str(10+lot.seed%79),plaque+z*.031,.274,"e7dac5",a)

func vase(k):
	var body=[BRICK,ASH,TEAL,Color("966945")][k]
	m.arc(-U*.073,.214,.237,U*.197,DARK,12,true)
	m.arc(U*.109,.207,.346,U*.481,body,14,true)
	m.arc(U*.59,.35,.339,U*.105,body,14,true)
	m.arc(U*.68,.302,.292,U*.036,UMBER_T,14,true)

const UMBER_T=Color("665341")
func chair_anchor(side,k):
	return X*side*(.831+.037*k)+Z*(.144*side-.084*k)

func coffee(k,covered):
	var tint=BRICK if k%2 else GREEN
	m.arc(-U*.03,.34,.314,U*.109,TEAL,16,true)
	m.arc(U*.076,.056,.057,U*.7,TEAL,12)
	m.arc(U*.716,.472,.472,U*.093,UMBER_T,18,true)
	m.arc(U*.792,.459,.452,U*.022,Bits.KRAFT,18,true)
	for side in [-1.,1.]:
		var anchor=chair_anchor(side,k)
		var r=Basis(U,side*(1.326+.137*k))
		var x=r.x;var z=r.z
		for sign_ in [-1.,1.]:
			var base=anchor+x*.203*sign_
			m.strap(base-z*.189-U*.061,base-z*.193+U*.425,.042,.039,TEAL)
			m.strap(base+z*.192-U*.061,base+z*.244+U*.891,.038,.047,TEAL)
		for j in 3:
			m.box(anchor+U*.452+z*((j-1)*.137),Vector3(.51,.051,.127),tint,r)
			m.box(anchor+U*(.626+.102*j)+z*(.208+.011*j),Vector3(.519,.073,.053),tint,r)
	m.receipt(U*.814+X*.159+Z*.135,.226,k,.791)
	if not covered:return
	m.arc(U*.811,.027,.024,U*2.055,UMBER_T,9,true)
	var peak=U*2.748
	for j in 12:
		var a=Basis(U,j*PI/6.).x
		var b=Basis(U,(j+1)*PI/6.).x
		var end=U*2.264+a*1.344
		var next=U*2.264+b*1.344
		var canvas=tint if j%3 else Bits.IVORY
		m.quad(peak+a*.092,peak+b*.092,next,end,canvas,.928)
		m.quad(end,next,next-U*.104,end-U*.104,canvas)
		m.strap(U*2.547,end-U*.034,.022,.022,UMBER_T)
	m.arc(peak-U*.025,.126,.09,U*.077,tint,12,true)

func chalk(k):
	for side in [-1.,1.]:
		var rot=Basis(X,-.223*side)
		for s in [-1.,1.]:m.box(X*.288*s+U*.562+Z*.145*side,Vector3(.074,1.28,.072),UMBER_T,rot)
		m.box(U*.712+Z*.101*side,Vector3(.532,.867,.052),TEAL,rot)
		for i in [-1.,1.]:m.box(U*(.695+.436*i)+Z*(.117-.095*i)*side,Vector3(.615,.066,.061),Bits.CORK,rot)
		for j in 5:
			m.sheet(U*(.746-.076*j)+Z*(.157+.017*j)*side,X*(.279+.063*sin(j+k)),rot.y*.014,Bits.IVORY)
	m.box(U*1.182,Vector3(.697,.074,.121),UMBER_T)

func workrack():
	for x in [-.996,.996]:
		var base=X*x
		for side in [-1.,1.]:
			m.strap(base+Z*.503*side-U*.068,base+Z*.174*side+U*1.24,.069,.082,TEAL)
			m.box(base+U*.242,Vector3(.097,.051,1.123),TEAL)
		m.box(base+U*.852,Vector3(.117,.081,.749),TEAL)
	for i in 5:
		var a=-X*(1.336+.068*sin(i))+U*.966+Z*(i-2)*.132
		m.arc(a,.064,.064,X*2.693,ASH if i%2 else OXIDE_T,12)
		for x in [0.,2.675]:m.arc(a+X*x,.072,.072,X*.027,TEAL,10)
	m.carton(U*.023,.146,2,true,.681)

const OXIDE_T=Color("824d39")
func postboxes():
	for s in [-1.,1.]:
		var base=X*s*.356
		var tint=BLUE if s>0. else BRICK
		m.box(base+U*.318,Vector3(.125,.711,.121),TEAL)
		m.box(base+U*.074,Vector3(.393,.211,.382),ASH)
		m.box(base+U*1.022,Vector3(.674,.819,.572),tint)
		m.box(base+U*1.439,Vector3(.732,.102,.666),TEAL,Basis(X,.133))
		m.box(base+U*1.214+Z*.294,Vector3(.528,.076,.018),Bits.BLACK)
		m.box(base+U*1.302+Z*.342,Vector3(.556,.046,.165),ASH,Basis(X,.237))
		m.sheet(base+U*.805+Z*.296,X*.343,U*.113,Bits.IVORY)
		for j in 3:m.sheet(base+U*(.833-.031*j)+Z*.302,X*.259,U*.011,BLUE)

func awning_cart(k):
	var tint=GREEN if k%2 else BRICK
	for s in [-1.,1.]:
		for x in [-1.,1.]:
			var a=X*x*1.224+Z*s*.511
			m.arc(a-X*.046+U*.106,.122,.122,X*.096,TEAL,10,true)
			m.box(a+U*1.249,Vector3(.062,2.19,.06),UMBER_T)
		for y in [.237,.767]:
			m.box(Z*.493*s+U*y,Vector3(2.542,.117,.078),Bits.CORK)
	m.box(U*.826,Vector3(2.684,.123,1.185),UMBER_T)
	for i in 3:m.carton(U*.899+X*(i-1)*.846,i*.081,(i+k)%4,i!=0,.813)
	for i in 9:
		var x=X*(i-4)*.313
		for side in [-1.,1.]:
			var a=U*2.493+x
			var b=a-U*.251+Z*.737*side
			var col=tint if i%2 else Bits.IVORY
			m.quad(a-X*.157,a+X*.157,b+X*.157,b-X*.157,col)
			m.sheet(b-U*.076,X*.314,U*.161,col)

func net_hooks():
	for s in [-1.,1.]:
		var a=X*s*.969
		m.box(a+U*.681,Vector3(.091,1.497,.083),UMBER_T)
		m.box(a+U*.077,Vector3(.162,.18,.834),DARK)
	for i in 3:m.box(U*(.232+i*.529),Vector3(2.386,.097,.113),Bits.CORK)
	for i in 9:
		var a=X*(i-4)*.215+U*.287+Z*.109
		m.strap(a,a+X*.171+U*(1.754+.313*sin(i))-Z*.211,.019,.019,ASH)
		m.arc(a+U*.183,.037,.036,U*.209,DARK,8)
	m.bucket(X*.451+Z*.315,Bits.INK,.973)
