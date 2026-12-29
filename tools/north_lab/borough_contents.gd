extends RefCounted
const Tray=preload("res://borough_stock.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK

const Details=preload("res://street_bits.gd")
var m=Details.new()
var w:float
var d:float
var s:float
var k:int
var role:String
var at:Vector3
var shift

func stock(h,lot):
	var p=h.p
	w=h.w;d=h.d;s=h.s;k=lot.seed;role=lot.type;at=h.counter(lot)
	shift=h.layout(lot,true)
	cart(h,lot)
	if role in Tray.FOOD+Tray.GROCER+Tray.TOOLS+["pharmacy"]:
		m.cabinet(at+Vector3(s*1.303,.003,-.091),Basis(U,PI+.076*s),Details.SAGE if k%3 else Details.STEEL)
	else:
		var inner=at-X*s*.72-Z*.364
		if not reserved(inner,.37):folders(inner,3)
	m.receipt(at+Vector3(-s*.975,.012,.286),.33,k,.841)
	for i in (1+k%4):
		m.receipt(at+Vector3(-s*(.783+i*.124),.012-h.TOP,.868+i*.266),k*.007+i*1.65,i,.937)
	if role in Tray.FOOD:dining(h,lot)
	elif role in Tray.GROCER:grocer(h)
	elif role in Tray.MEDIC:medicine(h)
	elif role in Tray.TOOLS+Tray.BAY:delivery(h)
	else:office(h)
	var hinge=Vector3(-s*(w-.607),.0,d-.731)
	m.bucket(hinge,Details.SAGE if k%2 else Details.STEEL)
	m.strap(hinge+U*.09,hinge+U*1.441+X*s*.247,.027,.025,Details.KRAFT)
	preload("res://borough_rooms.gd").new().dress(self,h,lot)
	m.submit(p,"CounterDetails")

func reserved(test:Vector3,radius:float):
	for id in shift.selected:
		if shift.selected[id][0].distance_to(test)<radius+Tray.LONG.get(id,.097):return true
	return false

func cart(h,lot):
	if lot.type in Tray.FOOD+Tray.GROCER:return
	var p=h.p
	var top=Tray.tray(lot.type,h.w,h.d,h.s)
	var heavy=lot.type in Tray.BAY+Tray.TOOLS
	var tin=h.edge if heavy else h.enamel
	p.box(top-U*.039,Vector3(1.526,.078,.846),tin,"metal")
	p.box(top-U*(top.y-.217),Vector3(1.419,.081,.714),h.lacquer,"metal")
	for sx in [-1.,1.]:
		for sz in [-1.,1.]:
			var leg=top+X*sx*.667+Z*sz*.308
			p.box(leg-U*(top.y*.483),Vector3(.072,top.y-.123,.072),h.ash)
			p.tube(leg-U*(top.y-.071),.071,.075,h.lead,false,X)
		var edge=top+X*sx*.724
		p.box(edge+U*.113,Vector3(.044,.043,.687),h.ash)
		for s in [-1.,1.]:p.box(edge+U*.052+Z*s*.319,Vector3(.047,.119,.049),h.ash)
	p.prop("Box",Vector3(top.x+.25,.259,top.z),.295,.159,false)

func folders(pos,n):
	var color=[Details.SAGE,Details.IVORY,Details.INK,Details.CORK,Details.RUST]
	for i in n:
		var yaw=.075 if (k+i)%4==1 else .0
		var b=Basis(Z,yaw)
		var c=pos+X*(i*.064-.031*n)+U*.149
		m.box(c,Vector3(.059,.298,.225),color[(i+k)%5],b)
		m.sheet(c+b.z*.115+b.y*.051,b.x*.044,b.y*.137,Details.IVORY)
		m.sheet(c+b.z*.118+b.y*.067,b.x*.037,b.y*.016,Details.BLACK)
		m.arc(c+b.z*.114-b.y*.067,.012,.012,b.z*.006,Details.FONT,6,true)

func dining(h,lot):
	var p=h.p
	for q in Tray.tables(lot,s):
		var top=q+U*.852
		m.receipt(top-X*.132-Z*.201,.323,k,.6)
		for j in 3:
			m.arc(top+X*.014+U*.012*j+Z*.127,.068,.099,U*.014,Details.IVORY,12,true)
		m.box(top-X*.473-Z*.199+U*.057,Vector3(.134,.108,.079),Details.STEEL)
		m.sheet(top-X*.473-Z*.182+U*.138,X*.098,U*.085-Z*.04,Details.IVORY)
	var corner=Vector3(s*(w-1.025),1.049,-.891)
	m.bucket(corner,Details.STEEL,.613)
	if role=="bakery":
		# Wood trays return through the side hatch.
		var q=Vector3(s*(w-2.21),.0,3.752)
		for i in 3:
			var t=q+U*(.06+i*.179)
			m.box(t,Vector3(.972,.045,.622),Details.CORK)
			for u in [-1.,1.]:
				m.box(t+X*.459*u+U*.084,Vector3(.043,.132,.595),Details.KRAFT)
				m.box(t+Z*.298*u+U*.068,Vector3(.956,.085,.038),Details.KRAFT)
			m.sheet(t+Z*.319+U*.068,X*.277,U*.059,Details.IVORY)
		p.block(q+U*.294,Vector3(.965,.587,.642),"wood")
	elif role=="fish":
		m.carton(Vector3(-s*1.548,0.,-d+1.186),-.163,k,true,1.17)
		p.prop("Bags_1",Vector3(-s*2.413,0.,-d+1.018),.53,.05,true)
	else:
		var q=Vector3(-s*2.167,.0,-d+.988)
		m.carton(q,.183,k,false,1.227)
		m.carton(q+U*((.294+.027*(k%4))*1.227+.007),-.151,k,true,.763)
		p.block(q+U*.257,Vector3(.75,.504,.57),"wood")
	sink(h,Vector3(s*(w-4.697),.0,-d+.837))

func sink(h,q):
	var p=h.p
	p.box(q+U*.446,Vector3(1.363,.892,.904),h.enamel,"metal")
	m.box(q+U*.904,Vector3(1.411,.066,.936),Details.STEEL)
	m.box(q+U*.943,Vector3(.886,.032,.622),Details.INK)
	m.box(q+U*.961,Vector3(.771,.015,.519),Details.FONT)
	for x in [-1.,1.]:
		var a=q+U*.456+Z*.461+X*x*.322
		m.box(a,Vector3(.623,.708,.045),Details.SAGE)
		m.box(a+U*.246+Z*.029,Vector3(.173,.032,.022),Details.IVORY)
	var bottom=q+U*.944-Z*.376
	var last=bottom
	for i in 8:
		var t=(float(i)/7.-.5)*PI
		var next=bottom+U*.193+Z*.127+U*cos(t)*.149+Z*sin(t)*.127
		m.arc(last,.018,.018,next-last,Details.STEEL,7)
		last=next
	for i in [-1.,1.]:
		var knob=bottom+X*i*.191
		m.arc(knob,.033,.035,U*.066,Details.STEEL,8,true)
		m.box(knob+U*.069,Vector3(.093,.017,.034),Details.INK if i<.0 else Details.RUST)

func grocer(h):
	var q=Vector3(-s*(w-.986),1.037,1.545)
	m.scale_head(q,s)
	var o=Vector3(-s*(w*.421),0.,-.822)
	for i in 3:
		var pos=o+Z*(i-1)*.802+U*.195+X*.258*s
		m.carton(pos,PI*.5+.007*(i-1),i+k,i%3==0,.546)
	var center=Vector3(s*(w-1.647),.0,2.124)
	# Crumpled stockroom return cartons, below the sightline of the till.
	m.carton(center,-.173,k,false,1.135)
	m.carton(center+Z*.538,.158,k+1,true,1.021)
	m.carton(center+U*((.294+.027*(k%4))*1.135+.019),.081,k+2,true,.638)
	h.p.block(center+U*.184+Z*.221,Vector3(.689,.37,.94),"wood")
	var old=Vector3(-s*(w-.986),.0,-.831)
	m.bucket(old,Details.SAGE,1.13)
	# Crooked shelf-edge tickets fixed to the rail.
	for level in (3 if role in ["fruit","farm"] else 5):
		for j in 3:
			var b=o+U*(.194+.382*level)+Z*((j-1)*.691)+X*(s*.496)
			var along=-Z*s
			m.sheet(b,along*.197,U*.067,Details.IVORY)
			m.sheet(b+X*s*.004,along*.112,U*.021,Details.RUST)

func medicine(h):
	var q=Vector3(s*(w-.882),1.109,1.213)
	var tray=q-Z*.436
	m.bucket(tray+U*.078,Details.STEEL,.507)
	m.receipt(q-Z*.035,.033,k,.947)
	# Records in a wall rack beside the queue. The folders are fixed,
	# distinct from playable medicine on the counter and trolley.
	var wall=Vector3(-s*1.625,1.446,-d+.488)
	for i in 2:
		m.box(wall+U*(i*.484),Vector3(1.826,.078,.4),Details.STEEL)
		folders(wall+U*(i*.484+.041)-X*.306,9+i)
	var bin_at=Vector3(s*(w-1.042),0.,3.347)
	m.bucket(bin_at,Details.IVORY,1.271)
	var kit=Vector3(s*(w-.757),1.819,1.383)
	for j in [-1.,1.]:m.box(kit+Z*j*.73,Vector3(.179,.496,.036),Details.SAGE)
	for i in 2:
		var a=kit+U*(i*.306)
		m.box(a,Vector3(.289,.036,1.533),Details.STEEL)
		for j in 7:
			if (i+j+k)%4==0:continue
			var z=a+Z*(j-3)*.197+U*.106
			m.box(z,Vector3(.156,.171,.143),Details.IVORY if j%3 else Details.KRAFT)
			m.sheet(z-X*(s*.084),Z*s*.115,U*.024,Details.INK if j%2 else Details.RUST)

func delivery(h):
	var p=h.p
	var corner=Vector3(s*(w-1.449),.0,-d+2.087)
	m.carton(corner,.177,k,true,1.125)
	m.bucket(corner-X*s*.658-Z*.136,Details.STEEL,1.058)
	if role in Tray.BAY:
		var q=Vector3(s*(w-2.163),.0,3.084)
		for j in 3:
			var origin=q+U*.229*j
			m.arc(origin,.394,.401,U*.224,Details.BLACK,22)
			m.arc(origin+U*.224,.401,.213,U*.007,Details.BLACK,22)
			m.arc(origin+U*.232,.211,.208,-U*.223,Details.FONT,22)
			m.close_up=true
			for i in 25:
				var r=Basis(U,TAU*i/25.)
				m.box(origin+U*.118+r.x*.398,Vector3(.021,.157,.062),Details.INK,r)
			m.close_up=false
		p.block(q+U*.343,Vector3(.805,.685,.805),"metal")
		var a=Vector3(s*(w-2.56),.0,-d+3.276)
		m.bucket(a,Details.RUST,.974)
		p.prop("GarbageBag",a+X*s*.517,.572,-.341,false)
	else:
		var q=Vector3(-s*(w-2.364),.0,d-1.544)
		m.carton(q,-.213,k,false,.969)
		m.carton(q+X*s*.734,.374,k+3,true,.904)

func office(h):
	var p=h.p
	var q=Vector3(s*(w-.881),.0,.416)
	m.carton(q,.085,k,false,.986)
	m.carton(q-Z*.491,-.277,k+1,true,.946)
	if role=="hotel":
		var table=Vector3(s*(w*.5+2.456),1.055,.475)
		p.prop("crt",table,.487,PI*.5*-s,false)
		p.prop("computer_keyboard",table+Z*.486,.04,-.173,false)
		folders(table+Z*1.74,6)
	elif role=="watch":
		p.prop("computer_monitor",at+X*s*1.251-Z*.298,.432,PI-.252,false)
		m.carton(Vector3(-s*1.716,.0,-d+1.131),.31,k,true,.99)
	else:
		p.prop("paper_stack",at+Vector3(.617*s,.001,.183),.027,.175,false)
		var z=Vector3(-s*(w-2.931),.0,-1.543)
		for j in 3:
			var c=z+X*(j-1)*.716
			m.carton(c,.089*j,k+j,j==1,1.051)
		p.block(z+U*.201,Vector3(2.108,.402,.565),"wood")
