extends RefCounted
# Place customer circulation before filling the floor. The centre line
# remains a way out. No cabinets sit behind the village checkouts.
const Light=preload("res://house_light.gd")
const Stock=preload("res://borough_stock.gd")
const Bits=preload("res://street_bits.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var m
var p
var h
var d:float
var w:float
var s:float
var k:int
var at:Vector3
var role:String
var brass
var green
var canvas
var copper
var leather
var white

func dress(a,room,lot):
	p=room.p;h=room;m=a.m;s=a.s;d=a.d;w=a.w;role=a.role;k=a.k;at=a.at
	brass=h.zone.surf("957951","zinc")
	green=h.zone.surf("455e55","oil")
	canvas=h.zone.surf("afa383","linen")
	copper=h.zone.surf("844c38","veneer")
	leather=h.zone.surf("674335","leather")
	white=h.zone.surf("e6dfbc","",true)
	if role in Stock.GROCER:market()
	if role in Stock.MEDIC:practice()
	if role in Stock.FOOD:dine()
	if role in ["hotel","post","watch"]:reception()
	if role in Stock.TOOLS+Stock.BAY:depot()
	var pale=role in Stock.MEDIC+Stock.TOOLS+["workshop","quarry"]
	var tone="dee6ec" if pale else "ffe8bd"
	var rail=h.ash if pale else h.oak
	for sign_ in [-1.,1.]:
		var front=Vector3(w*.456*sign_,3.313,-d+.992)
		p.box(front,Vector3(1.044,.119,.214),rail)
		p.box(front-U*.067,Vector3(.986,.042,.178),h.lamps)
		var hit=front-U*2.147+Z*.43
		Light.pool(p,front-U*.113,hit,tone,.999 if role in Stock.FOOD else 1.475,4.141,63.)
	var emergency=Vector3(.0,2.779,d-.418)
	m.box(emergency,Vector3(1.005,.321,.136),Bits.SAGE)
	p.sign_text("ВЫХОД",emergency-Z*.086,.149,"eeedce",PI)

func header(q,width,text,tone):
	for i in [-1.,1.]:
		var hanger=q+X*i*(width*.5-.235)
		p.strut(hanger,Vector3(hanger.x,3.489,hanger.z),.029,h.ash)
	p.box(q,Vector3(width,.419,.087),tone)
	p.box(q-U*.204,Vector3(width+.054,.037,.097),brass)
	for side in [-1.,1.]:
		p.sign_text(text,q+Z*side*.052,.161,"e5ddcc",PI if side<0 else 0.)

func stand(q:Vector3,label:String,angle:float):
	var r=Basis(U,angle)
	for side in [-1.,1.]:
		var panel=r*Basis(X,-side*.232)
		var ax=panel.x
		var rise=panel.y
		var front=panel.z*side
		var mid=q+U*.723+r.z*.133*side
		m.box(mid,Vector3(.745,1.017,.043),Bits.INK,panel)
		for sg in [-1.,1.]:
			m.box(mid+ax*.378*sg-rise*.111,Vector3(.051,1.368,.052),Bits.CORK,panel)
			m.box(mid+rise*.524*sg,Vector3(.761,.054,.052),Bits.CORK,panel)
		var point=mid+front*.03
		for i in 4:
			var a=point+rise*(.143-.141*i)
			m.sheet(a-ax*.094,ax*(.393-.033*(i%3)),rise*.019,Bits.IVORY)
			m.sheet(a+ax*.231,ax*.114,rise*.033,Bits.MANILA)
		if side>0:p.sign_text(label,point+rise*.362+front*.037,.089,"d5c393",angle)
	p.block(q+U*.604,Vector3(.82,1.207,.527),"wood",r)

func market():
	var kind=role in ["fruit","farm"]
	header(Vector3(-s*w*.421,2.497,1.011),2.102,"ФРУКТЫ" if kind else "ПРОДУКТЫ",green)
	if w>8.5:header(Vector3(s*w*.431,2.537,.612),1.723,"КАССА",h.lacquer)
	var q=Vector3(s*(w*.443),.0,d-2.222)
	# Shallow empty baskets at the end of the queue. One has slipped
	# across the stack. Keep both sides reachable from the tiled aisle.
	var key=Bits.CORK if kind else Bits.SAGE
	for i in 2:
		var base=q+X*(i-.5)*.686
		for j in (5 if i==0 else 3):
			var c=base+U*(.048+j*.107)
			var r=Basis(U,-.093 if i==1 else .167 if j==4 else .035)
			m.box(c,Vector3(.521,.045,.362),key,r)
			for side in [-1.,1.]:
				m.box(c+r.x*side*.261+U*.096,Vector3(.03,.214,.377),key,r)
				m.box(c+r.z*side*.178+U*.111,Vector3(.531,.197,.023),key,r)
				m.box(c+r.z*side*.189+U*.194,Vector3(.558,.051,.04),Bits.IVORY,r)
				var u=c+r.z*side*.193+U*.081
				for col in 7:m.sheet(u+r.x*(col-3)*.061,r.x*.031,U*.086,Bits.BLACK)
	p.block(q+U*.318,Vector3(1.279,.631,.513),"wood")
	stand(Vector3(s*2.157,.0,d-3.339),"ОВОЩИ" if kind else "АКЦИЯ",.298*s)
	var width=3.77 if role=="market" else 2.65
	var a=Vector3(-s*w*.458,.0,d-2.171)
	# Produce counter, work side towards the weigh station.
	p.box(a+U*.478,Vector3(width,.926,1.044),h.oak if kind else h.enamel,"wood")
	p.box(a+U*.153,Vector3(width+.074,.119,1.067),h.ash)
	p.box(a+U*.927,Vector3(width+.067,.098,1.092),brass)
	var pieces=4 if width>3. else 3
	for i in pieces:
		var span=width/pieces
		var box=a+X*((i-(pieces-1)*.5)*span)+U*.991
		m.box(box,Vector3(span-.081,.044,.764),Bits.TAR)
		for j in [-1.,1.]:
			m.box(box+X*(span-.096)*j*.5+U*.145,Vector3(.044,.261,.782),Bits.KRAFT)
			for k1 in 2:
				m.box(box+Z*.407*j+U*(.069+.124*k1),Vector3(span-.063,.089,.038),Bits.CORK)
		m.sheet(box+U*.119+Z*.434,X*.212,U*.148,Bits.IVORY)
		m.sheet(box+U*.144+Z*.441,X*.159,U*.021,Bits.RUST)
	if role=="market":p.prop("GarbageBag",a+X*2.581,.633,.278,false)
	var pivot=Vector3(-s*(w*.421),2.981,-.814)
	Light.pool(p,pivot,pivot-U*2.+X*.411*s,"f7e4ca",1.581,3.997,54.)
	h.p.box(pivot+U*.144,Vector3(.262,.087,d*.535),h.edge)
	h.p.box(pivot+U*.073,Vector3(.223,.053,d*.514),h.lamps)

func practice():
	# Screened consultation, an open service hatch and a pair of visitor
	# chairs along the waiting room wall rather than loose institutional beds.
	var q=at-U*h.TOP
	var clinic=role!="pharmacy"
	if not clinic:
		header(q+U*2.697+Z*.981,2.289,"ВЫДАЧА",green)
		for side in [-1.,1.]:
			var flank=q+X*(side*1.708)
			p.box(flank+U*2.17,Vector3(.087,2.499,.212),green,"metal")
		p.box(q+U*2.938,Vector3(3.488,.972,.227),h.enamel)
		p.box(q+U*2.423,Vector3(3.702,.093,.313),green)
		p.sign_text("А П Т Е К А",q+U*3.123+Z*.131,.222,"29453f")
		var wing=q-X*s*.916+Z*3.923
		p.box(wing+U*.521,Vector3(.835,1.042,1.624),green,"wood")
		p.box(wing+U*1.041,Vector3(.866,.065,1.717),h.enamel)
		for i in range(4):
			var bin=wing+Z*(i-1.5)*.34+U*1.137
			m.box(bin,Vector3(.748,.101,.321),Bits.SAGE)
			for j in range(3):
				if (j+i)%5==0:continue
				var card=bin+X*(j-1)*.161+U*.162
				var r=Basis(X,-.316)
				m.box(card,Vector3(.144,.268,.053),Bits.IVORY,r)
				m.sheet(card+r.z*.029+r.y*.036,X*.134,r.y*.078,Bits.SAGE if j!=1 else Bits.RUST)
	else:
		header(Vector3(-s*2.746,2.817,.447),2.067,"ОСМОТР",green)
		var wing=Vector3(-s*(w-1.672),.0,.747)
		p.box(wing+U*1.277,Vector3(2.514,2.511,.145),h.enamel,"stone")
		p.box(wing+U*2.579,Vector3(2.546,.151,.176),green)
		p.box(wing+U*.81+Z*.081,Vector3(2.458,1.389,.032),green)
		var spot=wing+U*1.943+Z*.11
		m.box(spot,Vector3(.743,.998,.04),Bits.IVORY)
		for j in 6:
			var start=spot+Z*.028+U*(.342-j*.128)
			var wide=.083-.008*j
			for i in j+2:
				var at1=start+X*(i-(j+1)*.5)*wide*2.121
				var r=Basis(Z,PI*.5*((j+i)%4))
				m.sheet(at1,r.x*wide,r.y*wide,Bits.BLACK)
				m.sheet(at1+Z*.006+r.x*wide*.13,r.x*wide*.818,r.y*wide*.467,Bits.IVORY)
	# Open patient records rail and a warm queue marker.
	var table=Vector3(-s*2.219,1.04,d-1.83)
	m.box(table+U*.306,Vector3(.798,.586,.067),Bits.SAGE)
	m.sheet(table+U*.306-Z*.039,X*.69,U*.484,Bits.IVORY)
	for i in 4:m.sheet(table+U*(.422-i*.089)-Z*.047,X*(.425+.108*(i%2)),U*.039,Bits.INK)
	m.strap(table-U*.219,table+U*.061,.048,.052,Bits.STEEL)

func dine():
	var booth=role in ["bar","fish"]
	var tint=h.lacquer if booth else copper
	# The low return and brass rail separate tables from the service queue.
	var x0=-s*(w-4.566)
	var length=d*.863
	var mid=Vector3(x0,.0,d*.44)
	p.box(mid+U*.444,Vector3(.176,.889,length),tint,"wood")
	p.box(mid+U*.922,Vector3(.265,.076,length+.139),h.oak)
	for i in [-1.,1.]:
		p.box(mid+U*1.058+Z*i*(length*.5-.077),Vector3(.048,.246,.05),brass)
	p.box(mid+U*1.201,Vector3(.046,.046,length-.079),brass)
	if role=="bar":
		header(Vector3(.0,2.663,.052),2.409,"ЗАЛ   02",copper)
	if role=="fish" or role=="canteen":
		header(at+U*1.586+Z*.759,2.408,"РАЗДАЧА" if not booth else "УХА",tint)
	# An apron rail on the actual customer side of the pastry case.
	var glass=Vector3(s*(w-2.82),1.082,1.566)
	for k1 in [-1.,1.]:
		var a=glass+Z*.779*k1
		m.box(a,Vector3(.047,.147,.42),Bits.SAGE)
		m.sheet(a-X*s*.027,Z*.348,U*.096,Bits.IVORY)
		m.sheet(a-X*s*.032,Z*.244,U*.018,Bits.INK)
	# A chalk board beside the queue. Leave the quiet side clear at
	# closing time for the single apple rolling against the window.
	if w>7.51:
		stand(Vector3(s*2.369,.0,d-2.279),"МЕНЮ",-.339*s)
	else:
		var q=Vector3(-s*2.771,.0,d-1.236)
		var r=Basis(U,s*.263)
		stand(q,"МЕНЮ",s*.263)
	p.box(Vector3(-s*(w-2.366),3.334,-.075),Vector3(.13,.178,d*1.71),h.oak)
	# A board of evacuation notices has been left above the tables.
	var post=Vector3(-s*(w-2.93),1.877,-d+.328)
	m.box(post,Vector3(1.424,.948,.098),Bits.TAR)
	m.sheet(post+Z*.058,X*1.282,U*.779,Bits.KRAFT)
	for i in 5:
		var notice=post+Z*(.066+i*.011)+X*(i-2)*.199+U*sin(i*3.813)*.12
		var r=Basis(Z,(i-2)*.123)
		m.sheet(notice,r.x*.287,r.y*.343,Bits.IVORY)
		m.sheet(notice+Z*.003+r.y*.091,r.x*.217,r.y*.041,Bits.RUST if i%3 else Bits.SAGE)
		for j in range(3):m.sheet(notice+Z*.004-r.y*(.003+j*.026),r.x*.192,r.y*.008,Bits.TAR)

func reception():
	if role=="post":
		header(at+U*1.794+Z*.616,2.061,"ОТПРАВКА",h.lacquer)
		var drop=at-X*s*1.331-Z*.134
		m.scale_head(drop,s)
		var face=Vector3(-s*(w-2.447),.0,2.146)
		p.box(face+U*.503,Vector3(1.174,.989,.777),copper,"wood")
		p.box(face+U*1.02,Vector3(1.216,.084,.822),h.oak)
		m.carton(face+U*1.071,.008,2,false,.877)
	elif role=="watch":
		# Interior observation booth. Unblocked on the staff approach.
		var flank=at+X*s*1.774-U*h.TOP
		p.box(flank+U*1.498-Z*1.342,Vector3(.113,2.943,2.711),h.ash,"metal")
		for i in 2:
			p.box(flank-X*i*s*.144+U*1.666-Z*1.33,Vector3(.123,1.181,1.747),green)
		var queue=Vector3(-s*(w*.518),.0,d-1.684)
		p.prop("busstop_bench",queue,.801,PI*.5)
		header(at+U*1.593+Z*.886,1.853,"ВХОД  01",green)
	else:
		# Dark wood columns mark the turn into the guest corridor.
		for side in [-1.,1.]:
			var a=Vector3(side*2.47,.0,d*.451)
			p.box(a+U*1.744,Vector3(.431,3.482,.441),h.oak,"wood")
			for high in [.16,3.238]:
				p.box(a+U*high,Vector3(.549,.298,.568),copper)
				p.box(a+U*(high+.166),Vector3(.561,.048,.591),brass)
		p.box(Vector3(.0,3.216,d*.451),Vector3(w*2.-.581,.421,.466),copper)
		p.sign_text("Л   И   П   А",Vector3(.0,3.219,d*.451+.251),.24,"deccac")
		var gate=Vector3(s*(w-3.721),.0,d-3.384)
		p.box(gate+U*.177,Vector3(2.417,.343,1.139),leather,"wood")
		p.box(gate+U*.352,Vector3(2.446,.044,1.203),brass)
		for j in range(3):
			var box=gate+X*(j-1)*.72+U*.364
			var r=Basis(U,(j-1)*-.254)
			var col=Bits.TAR if j==0 else Bits.SAGE if j==2 else Bits.CORK
			m.box(box+U*.252,Vector3(.617,.507,.264),col,r)
			for i in [-1.,1.]:m.box(box+r.x*i*.192+U*.254,Vector3(.034,.523,.278),Bits.KRAFT,r)
			m.box(box+U*.577,Vector3(.199,.041,.046),Bits.BLACK,r)
			for i in [-1.,1.]:m.box(box+r.x*.083*i+U*.538,Vector3(.037,.084,.033),Bits.BRASS,r)
		p.block(gate+U*.589,Vector3(2.128,.43,.518),"wood")
		var a=Vector3(s*(w-3.548),1.621,-d+.388)
		m.box(a,Vector3(1.959,.888,.121),Bits.TAR)
		for i in range(8):
			var where=a+X*(i%4-1.5)*.446+U*(i/4-.5)*.389+Z*.062
			m.box(where,Vector3(.387,.321,.021),Bits.CORK)
			m.sheet(where+U*.06+Z*.016,X*.172,U*.077,Bits.IVORY)
		var lamp=Vector3(.0,2.729,.164)
		Light.shade(p,lamp,.53,.331,.256,brass)
		Light.shade(p,lamp-U*.141,.466,.429,.054,white)
		p.strut(lamp,Vector3(lamp.x,3.45,lamp.z),.041,h.ash)
		Light.pool(p,lamp-U*.177,lamp-U*2.098,"ffdbac",2.086,4.311,59.)

func depot():
	var shop=role in Stock.TOOLS
	var length=w*2.-.727
	for high in [-d*.498,d*.512]:
		var beam=Z*high+U*3.239
		p.box(beam,Vector3(length,.314,.071),h.lacquer)
		for side in [-1.,1.]:p.box(beam+U*.149*side,Vector3(length,.052,.231),h.ash)
	var grip=Vector3(s*2.161,.0,-d*.048)
	if shop:
		var post=grip-X*.181*s+Z*.157
		p.box(post+U*1.598,Vector3(.177,3.196,.176),h.ash,"metal")
		p.box(post+U*.821,Vector3(.221,1.629,.222),brass)
		var header_text={"hardware":"КРЕПЁЖ","ranger":"ЛЕС  04","tackle":"РЫБА"}
		header(post+X*s*.987+U*2.518,2.003,header_text[role],h.lacquer)
		var lift=Vector3(-s*w*.5,.0,-d+3.242)
		if role!="ranger":
			p.box(lift+U*.849,Vector3(2.471,1.699,.421),h.lacquer,"metal")
			for i in 3:
				p.box(lift+U*(i*.636+.472)+Z*.389,Vector3(2.541,.052,.521),h.edge)
				for j in range(7):
					if (k+i*3+j)%5==2:continue
					var where=lift+U*(i*.636+.501)+X*(j-3)*.346+Z*.399
					m.carton(where,j*.053,k+j,false,.379)
		return
	for i in [-1.,1.]:
		var rail=Vector3(-w*s*.463+i*2.232,3.047,-d*.418)
		p.box(rail,Vector3(.101,.238,d*1.024),h.ash)
		for j in 4:
			var anchor=rail+Z*(j-1.5)*1.241
			p.box(anchor+U*.216,Vector3(.041,.441,.041),brass)
	# Wall mounted hoses, a rolling tyre rack, yellow black tread marks
	# and a drop lamp. Never occupy the two climbing pads of the lift.
	var hose=Vector3(s*(w-3.846),1.555,-d+.518)
	for j in 3:
		var radius=.381+j*.063
		var a=hose+U*radius
		for i in range(16):
			var where=hose+Basis(Z,TAU*(i+1)/16.)*U*radius
			m.strap(a,where,.047,.042,Bits.BLACK if j<2 else Bits.RUST)
			a=where
	m.strap(hose+X*.498,hose+X*.52-U*1.117,.032,.031,Bits.RUST)
	var q=Vector3(s*(w-4.692),.0,2.353)
	p.box(q+U*.118,Vector3(1.81,.153,.869),h.edge,"metal")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var base=q+X*.818*x+Z*.394*z
			p.box(base+U*.821,Vector3(.065,1.664,.064),brass)
		p.box(q+U*.931+Z*.394*x,Vector3(1.705,.072,.068),h.lacquer)
	for i in range(4):
		var center=q+X*((i-1.5)*.366)+U*.64
		m.arc(center-X*.132,.411,.42,X*.255,Bits.BLACK,21)
		for sign_ in [-1.,1.]:
			m.arc(center+X*.127*sign_,.418,.219,X*.024*sign_,Bits.BLACK,21)
			m.arc(center+X*.149*sign_,.221,.177,X*-.13*sign_,Bits.FONT,21)
	p.block(q+U*.619,Vector3(1.762,.925,.894),"metal")
