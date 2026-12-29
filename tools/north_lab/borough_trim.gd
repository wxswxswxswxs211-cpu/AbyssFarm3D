extends RefCounted
# Fixed fittings live in the same local coordinates as the shop counter.
# Keep a central escape path and the full width of the service side free.
const Light=preload("res://house_light.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
var p
var room
var z
var w:float
var d:float
var s:float
var tint
var zinc
var rubber
var linen
var glass
var chalk
var brass
var heavy
var ink
var face
var lead
var seed_id:int

func fit(hall,lot,pane):
	room=hall;p=hall.p;w=hall.w;d=hall.d;s=hall.s;z=room.zone
	tint=room.lacquer;zinc=z.surf("99998b","zinc")
	rubber=z.surf("38342f","rubber");linen=z.surf("bba885","linen")
	chalk=z.surf("cec7b6","oil");brass=z.surf("9c8159","zinc")
	heavy=z.surf("80593e","veneer");ink=z.surf("242d2c","oil")
	lead=room.lead;glass=pane;face=room.enamel
	seed_id=lot.seed
	var at=room.counter(lot)
	var role=room.PROGRAM[lot.type][1]
	wainscot(role)
	lightwell(lot,role)
	match role:
		"cafe":kitchen(at,lot)
		"desk":concierge(at,lot.type)
		"medical":surgery(at)
		"hardware":hardware(at,lot.type)
		"grocer":grocery(at,lot.type)
		"garage":service(at,lot.type)

func wainscot(role):
	var saloon=role in ["cafe","desk"]
	var workshop=role in ["hardware","garage"]
	var base=heavy if saloon else z.surf("85948e" if not workshop else "817c6a","tile" if not workshop else "oil")
	for side in [-1.,1.]:
		var edge=X*side*(w-.308)
		p.box(edge+U*.674,Vector3(.049,.967,2.*d-.586),base)
		p.box(edge+U*1.161,Vector3(.093,.051,2.*d-.596),zinc)
		if saloon:
			var stations=floori(2.*(d-.364)/.798)
			for i in stations:
				var q=edge+Z*((i+.5)/stations-.5)*(2.*d-.728)
				p.box(q+U*.667-X*side*.041,Vector3(.027,.918,.051),room.oak)
		p.box(edge+U*3.436,Vector3(.22,.104,2.*d-.672),base)
	var rear=Z*(-d+.302)
	p.box(rear+U*.677,Vector3(2.*w-.675,.962,.047),base)
	p.box(rear+U*1.169,Vector3(2.*w-.682,.043,.072),zinc)
	p.box(rear+U*3.439,Vector3(2.*w-.701,.116,.167),base)
	for k in [-1.,0.,1.]:
		p.box(U*3.428+Z*(k*d*.476),Vector3(w*2.-.732,.109,.217),room.stone)
	# A service riser and junction box against the far corner.
	var point=X*(w-.511)*s+rear+Z*.198
	p.box(point+U*1.733,Vector3(.072,3.464,.088),zinc)
	p.box(point+U*1.584,Vector3(.251,.319,.156),tint)
	p.box(point+U*1.63+Z*.081,Vector3(.139,.058,.019),rubber)
	p.box(point+U*2.231-X*s*.207,Vector3(.384,.052,.084),zinc)
	if not workshop:
		for side in [-1.,1.]:
			var q=X*side*(w-.456)+Z*(d-2.052)
			for n in 9:
				p.box(q+Z*((n-4)*.113)+U*.522,Vector3(.158,.633,.089),chalk)
			for y in [.293,.73]:p.box(q+U*y,Vector3(.061,.078,1.37),zinc)

func lightwell(lot,role):
	if role!="garage":
		for side in [-1.,1.]:
			var centre=X*((w-.115)*side)+U*2.157
			p.box(centre,Vector3(.018,1.376,4.207),glass)
			p.opening(centre-X*(side*.337),-X*side,3.992)
			if role in ["medical","desk"]:
				for i in range(4 if seed_id%3 else 7):
					var v=centre+U*(.614-.109*i)-X*(side*.206)
					p.box(v,Vector3(.122,.043,4.233),face)
				for col in [-1.,1.]:
					var thread=centre-X*side*.218+Z*col*1.584
					p.box(thread+U*.269,Vector3(.024,.748,.018),linen)
	var beam=U*2.868+Z*(d-.408)
	p.box(beam+U*.254,Vector3(w*2.-1.1,.067,.069),zinc)
	for side in [-1.,1.]:
		p.box(beam+X*(w*.612*side),Vector3(1.356,.43,.145),tint)
		p.sign_text("08 – 18" if side<.0 else "01 – 07",beam+X*(w*.612*side)-Z*.091,.122,"e3dac5",PI)
	if lot.type=="hotel":
		p.box(Z*.194+U*.017,Vector3(2.677,.032,d*1.344),z.surf("754b3b","linen"))
		for k in [-1.,1.]:
			p.box(X*(k*1.126)+Z*.194+U*.035,Vector3(.046,.005,d*1.343),brass)

func pendant(pos:Vector3,wide:float):
	p.strut(pos+U*.136,Vector3(pos.x,3.422,pos.z),.025,room.ash)
	Light.shade(p,pos,wide,wide*.398,.306,tint)
	Light.shade(p,pos-U*.149,wide*.836,wide*.741,.029,room.lamps)
	Light.pool(p,pos-U*.167,pos-U*1.416,"ffdaac",2.14,2.963,51.)

func panel(q:Vector3,caption:String,col,angle=0.):
	var axis=Basis(U,angle)
	p.box(q,Vector3(1.487,1.183,.073),col,"",angle)
	for a in [-1.,1.]:
		p.box(q+U*(a*.612),Vector3(1.61,.068,.106),room.oak,"",angle)
		p.box(q+axis.x*(a*.776),Vector3(.075,1.226,.106),room.oak,"",angle)
	p.sign_text(caption,q+U*.357+axis.z*.048,.161,"e1d6bb",angle)
	for i in 4:
		var row=q-U*(.151*i-.087)+axis.z*.046
		p.box(row+axis.x*.001,Vector3(1.245,.011,.014),linen,"",angle)
		p.box(row-axis.x*.263+U*.054,Vector3(.591-.064*(i%3),.027,.012),linen,"",angle)
		p.box(row+axis.x*.417+U*.045,Vector3(.133+.027*i,.036,.011),linen,"",angle)

func oven(q):
	p.box(q+U*.917,Vector3(1.738,1.837,.933),room.ash,"metal")
	p.box(q+U*1.812,Vector3(1.803,.117,1.003),zinc)
	p.box(q+U*2.053-Z*.176,Vector3(1.571,.253,.674),zinc)
	p.box(q+U*2.794-Z*.193,Vector3(.463,1.317,.511),room.ash)
	for i in 3:
		var loc=q+U*(.471+.498*i)+Z*.487
		p.box(loc,Vector3(1.537,.413,.104),zinc)
		p.box(loc+Z*.057,Vector3(1.322,.237,.025),rubber)
		p.box(loc+Z*.106+U*.152,Vector3(1.257,.055,.052),brass)
		p.tube(loc+X*.698+Z*.088,.048,.062,ink,false,Z)

func kitchen(at,lot):
	# Café, bakery, diner and fish house have different work lines.
	var q=Vector3(-s*(w-1.466),.0,-d+1.087)
	if lot.type=="bakery":
		oven(q)
	else:
		p.box(q+U*.451,Vector3(1.791,.911,.985),zinc,"metal")
		p.box(q+U*.923,Vector3(1.824,.088,1.014),face)
		p.box(q+U*2.099,Vector3(1.943,.257,1.045),zinc)
		p.box(q+U*2.844-Z*.189,Vector3(.419,1.27,.49),zinc)
		for k in [-1.,0.,1.]:
			var burner=q+X*(k*.536)+U*.981
			p.tube(burner,.189,.035,rubber)
			p.tube(burner-U*.235+Z*.52,.059,.071,room.ash,false,Z)
	panel(Vector3(s*.773,2.029,-d+.381),"МЕНЮ",ink)
	for i in 2:pendant(at+U*1.545+X*(i*1.63-.815),.302)
	for i in 2:
		pendant(Vector3(-s*(w-2.439),2.48,(float(i)-.5)*3.77),.368)
	# Pastry display or refrigerated serving case, returned at right
	# angles to the cash counter. No dummy food pickups.
	var start=Vector3(s*(w-2.211),.0,1.589)
	p.box(start+U*.416,Vector3(1.037,.832,2.917),tint,"metal")
	p.box(start+U*.863,Vector3(1.15,.075,3.017),zinc)
	p.box(start+U*1.202,Vector3(1.052,.589,2.923),glass,"metal")
	for i in [-1,0,1]:
		var tray=start+Z*(i*.914)
		p.box(tray+U*.926,Vector3(.901,.054,.843),room.ash)
		p.box(tray+U*.955,Vector3(.756,.014,.664),zinc)
		p.box(tray+U*1.192-X*(s*.53),Vector3(.043,.612,.061),room.edge)
		p.box(tray+U*.76-X*(s*.531),Vector3(.025,.089,.32),chalk)
	p.box(start+U*1.525,Vector3(1.135,.074,2.989),room.oak,"wood")
	var back=Vector3(s*(w-.427),.0,.708)
	for i in range(3):
		var z0=back+Z*(i*1.192-1.146)
		p.box(z0+U*1.371,Vector3(.134,.58,1.119),z.surf("a6a69f","tile"))
		p.box(z0+U*1.674-X*(s*.148),Vector3(.534,.061,1.145),zinc)
		p.prop("mug",z0+U*1.707-X*(s*.135)+Z*.173,.127,.37*i,false)

func concierge(at,kind):
	var origin=Z*(-d+.552)
	var pos=Vector3(-s*(w-1.55),.0,1.767)
	match kind:
		"hotel":
			# A screen and shallow waiting area isolate the guest corridor.
			var wing=Vector3(-s*(w*.52),.0,-d+3.75)
			p.box(wing+U*1.405,Vector3(w*.668,2.811,.19),z.surf("908472","plaster"),"stone")
			p.box(wing+U*2.849,Vector3(w*.696,.09,.239),heavy)
			for k in 3:
				var q=wing+X*(k-1)*2.437+Z*.156
				p.box(q+U*1.144,Vector3(1.262,2.314,.105),heavy)
				p.box(q+U*1.141+Z*.073,Vector3(1.104,2.211,.058),lead)
				p.box(q+X*.447+U*1.073+Z*.111,Vector3(.113,.19,.064),brass)
				p.sign_text(str(101+k),q+U*1.81+Z*.121,.112,"e4dab4")
			var l=Vector3(-s*(w-3.782),.0,1.712)
			p.box(l+U*.232,Vector3(.763,.475,2.303),heavy,"wood")
			p.box(l+U*.501,Vector3(.954,.072,2.594),room.oak,"wood")
			p.prop("paper_stack",l+Z*.566+U*.538,.031,-.142,false)
			p.prop("mug",l-Z*.361+U*.538,.134,1.192,false)
			p.box(at+X*s*2.608-U*.481+Z*1.29,Vector3(1.714,.96,3.752),heavy,"wood")
			p.box(at+X*s*2.608+U*.043+Z*1.29,Vector3(1.803,.102,3.796),room.oak,"wood")
			pendant(at+U*1.521,.389)
			panel(Vector3(s*(w-1.275),2.018,-d+.382),"ЛИПА",ink)
		"post":
			# Stacked post boxes. Address strips sit proud of the steel.
			for i in 5:
				for j in 3:
					var q=origin+Vector3(at.x+(i-2)*.578,.777+j*.441,.0)
					p.box(q,Vector3(.562,.417,.452),tint)
					p.box(q+Z*.236+U*.091,Vector3(.412,.055,.021),ink)
					p.box(q+Z*.242-U*.051,Vector3(.239,.067,.022),linen)
			p.box(origin+X*at.x+U*.333,Vector3(2.902,.591,.472),lead,"metal")
			p.prop("Box",pos-Z*1.789,.396,.143)
		_:
			# Guard booth and observation window over the desk.
			var c=at-U*room.TOP
			p.box(c+U*1.937-Z*.543,Vector3(3.478,1.657,.095),glass,"metal")
			for k in [-1,0,1]:
				p.box(c+U*1.874+X*(1.71*k)-Z*.513,Vector3(.091,1.852,.106),room.ash)
			p.box(c+U*2.82-Z*.518,Vector3(3.535,.112,.167),room.ash)
			panel(Vector3(-s*1.721,2.152,-d+.391),"ПОСТ  01",ink)
	Light.reading_light(z,p,at+U*1.01-Z*.382)

func surgery(at):
	var base=Vector3(-s*(w-2.821),.0,-1.06)
	for i in [-1,0,1]:
		var hinge=base+Z*(i*.916)
		var angle=.227 if i else -.227
		p.box(hinge+U*1.376,Vector3(.065,1.691,.944),z.surf("9aaea2","linen"),"metal",angle)
		for k in [-1.,1.]:
			var a=hinge+Basis(U,angle).z*(k*.487)
			p.box(a+U*1.16,Vector3(.036,2.276,.041),zinc)
			p.box(a+U*.055,Vector3(.387,.056,.098),rubber)
		p.box(hinge+U*2.245,Vector3(.088,.046,.97),zinc,"",angle)
	var a=Vector3(s*(w-.882),.0,1.213)
	p.box(a+U*.519,Vector3(.82,1.041,2.24),tint,"metal")
	p.box(a+U*1.063,Vector3(.904,.09,2.27),chalk,"metal")
	for i in 5:
		for j in 3:
			var k=a+U*(.322+i*.151)-X*(s*.424)+Z*((j-1)*.732)
			p.box(k,Vector3(.041,.135,.716),face)
			p.box(k-X*(s*.041),Vector3(.064,.039,.141),zinc)
	p.box(a+U*1.14-Z*.434,Vector3(.531,.061,.738),room.ash)
	p.box(a+U*1.17-Z*.434,Vector3(.441,.027,.633),zinc)
	panel(Vector3(-s*(w-1.326),2.12,-d+.376),"01   02   03",tint)
	Light.pool(p,at+U*2.139,at,"eaf5ff",2.572,3.472,49.)

func hardware(at,kind):
	var q=Vector3(-s*(w-2.389),.0,.602)
	if kind=="ranger":
		panel(Vector3(-s*1.135,2.031,-d+.377),"ОБХОД",ink)
		p.box(q+U*.573,Vector3(1.478,1.14,2.011),heavy,"wood")
		p.box(q+U*1.183,Vector3(1.569,.094,2.062),room.oak,"wood")
		p.prop("paper_stack",q+U*1.231-Z*.426,.029,-.118,false)
		p.prop("mug",q+U*1.231+Z*.36,.113,.193,false)
	elif kind=="tackle":
		for i in 5:
			var rod=q+Z*(i*.134)+X*(s*.406)
			p.strut(rod+U*.137,rod+U*2.663-X*(s*(.095+.164*i)),.035,heavy)
			p.tube(rod+U*.432,.077,.059,brass,false,X)
		p.box(q+Z*.237+X*(s*.41)+U*.129,Vector3(.524,.22,1.156),room.oak,"wood")
	toolbox(Vector3(s*(w-1.367),0.,.655),false)

func toolbox(a,high):
	p.box(a+U*.519,Vector3(1.514,1.002,.87),room.ash,"metal")
	p.box(a+U*1.06,Vector3(1.654,.114,.955),zinc,"metal")
	for k in 5:
		var drawer=a+U*(.196+k*.175)+Z*.47
		p.box(drawer,Vector3(1.367,.149,.069),tint)
		p.box(drawer+Z*.052,Vector3(.897,.043,.049),zinc)
	if high:
		var back=a+U*1.763-Z*.403
		p.box(back,Vector3(1.623,1.381,.12),z.surf("7a7670","perforated"))
		for i in range(6):
			var clip=back+Z*.124+X*(i*.214-.51)
			p.box(clip,Vector3(.047,.44+.057*i,.055),room.ash)
			p.box(clip+U*.132,Vector3(.087,.228,.098),tint)

func grocery(at,kind):
	var length=2.74 if w<9.51 else 3.69
	var low=kind in ["fruit","farm"]
	var row_x=[-s*(w*.421),s*(w*.41)]
	if w>9.51:row_x.append(-s*(w*.69))
	for i in row_x.size():
		var loc=Vector3(row_x[i],.0,1.344 if i==1 else -.822)
		if i==1:
			# This end is behind the till. Never occlude the hand line.
			loc.z=-d*.546
		var height=1.115 if low else 1.835
		p.block(loc+U*(height*.5),Vector3(.074,height,length),"metal")
		p.box(loc+U*(height*.5),Vector3(.06,height,length),tint)
		for j in (3 if low else 5):
			var shelf=loc+U*(.151+j*.382)
			p.box(shelf,Vector3(.959,.078,length),face,"metal")
			for side in [-1.,1.]:
				p.box(shelf+X*(side*.457)+U*.048,Vector3(.061,.069,length),tint)
				for k in range(3):
					if i==0 and side==s and j in [1,2]:continue
					if (seed_id+19*i+13*j+31*k+int(side))%5>1:continue
					var bin=shelf+X*(side*.248)+Z*(k-1)*.721
					var size=Vector3(.344,.259,.574)
					p.box(bin+U*.174,size,room.oak if low else linen)
					p.box(bin+U*.178+X*(side*.178),Vector3(.023,.118,.165),chalk)
		for end in [-1.,1.]:
			var post=loc+Z*(end*(length*.5-.039))
			p.box(post+U*(height*.5),Vector3(.958,height,.078),tint)
			p.box(post+U*(height-.16)+Z*end*.047,Vector3(.712,.124,.024),face)
	var pos=Vector3(-s*(w-.986),.0,1.545)
	p.box(pos+U*.49,Vector3(.981,.967,2.857),zinc,"metal")
	p.box(pos+U*.982,Vector3(1.01,.11,2.948),tint)
	for side in [-1.,1.]:
		p.box(pos+U*1.055+Z*side*.687,Vector3(.884,.059,1.296),room.ash,"metal")

func service(at,kind):
	var back=Vector3(-s*w*.461,.0,d-.38)
	var shutter=Vector3(-s*w*.46,.0,-d+.345)
	# A closed roller shutter and grease strip beside the hoist.
	p.box(shutter+U*1.562,Vector3(4.351,3.114,.121),room.ash)
	for i in range(23):
		p.box(shutter+U*(.12+i*.13)+Z*.069,Vector3(4.198,.122,.045),room.edge)
	p.box(shutter+U*3.171+Z*.073,Vector3(4.49,.185,.308),tint)
	toolbox(Vector3(s*(w-1.419),0.,.722),true)
	if kind=="workshop":
		for side in [-1.,1.]:
			var anchor=back+X*(1.074*side)-Z*(d-.673)
			p.box(anchor+U*.021,Vector3(.53,.04,5.032),rubber)
			p.box(anchor+U*.044+X*(side*.288),Vector3(.086,.012,5.05),brass)
		panel(Vector3(1.747*s,2.018,-d+.446),"ПРИЁМ",ink)
	for i in [-1.,1.]:
		var pos=Vector3(-s*w*.464,3.199,i*1.846)
		p.box(pos,Vector3(2.774,.129,.208),zinc)
		p.box(pos-U*.072,Vector3(2.674,.046,.141),room.lamps)
		Light.pool(p,pos-U*.088,pos-U*1.882,"fff4de",2.41,4.754,53.)
