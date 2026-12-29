extends RefCounted
# Boulevard furniture and the dry fountain with three swifts.
const W=preload("res://west_layout.gd")
const Art=preload("res://west_avenue.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var p
var metal
var rail
var stone
var zinc
var brass
var dirt
var white
var foliage=[]
var weeds=[]

func edge(q):
	return Art.street(q)-preload("res://west_hall.gd").M

func frame(pos,size,paint,turn=0.):
	p.box(pos,size,paint,"",turn)

func plinth(q):
	var at=edge(q)
	p.tube(at+Y*.173,3.637,.58,stone,true)
	p.tube(at+Y*.472,3.21,.035,dirt)
	for i in 16:
		var d=i*PI/8.
		var rim=at+Z.rotated(Y,d)*3.39
		p.box(rim+Y*.519,Vector3(1.344,.32,.42),stone,"stone",d)
		frame(rim+Y*.695,Vector3(1.364,.102,.524),white,d)
		var base=at+Z.rotated(Y,d)*1.23+Y*.556
		frame(base,Vector3(.105,.244,.18),brass,d)
		frame(at+Y*.475+Z.rotated(Y,d)*(2.514+.11*cos(i)),Vector3(.17,.054,.356),metal,d*.61)
	p.tube(at+Y*.997,1.07,1.144,stone,true)
	p.tube(at+Y*1.592,1.174,.18,white)
	p.tube(at+Y*1.779,.766,.267,metal)
	for i in 3:
		var d=i*TAU/3.+.411
		var v=Z.rotated(Y,d)
		var crosswise=X.rotated(Y,d)
		var tail=at+v*.242+Y*1.89
		var elbow=at+v*(1.071+.12*i)+Y*(2.844+i*.493)
		var tip=at+v*1.926+Y*(3.374+i*.72)
		p.strut(tail,elbow,.252,brass);p.strut(elbow,tip,.188,brass)
		for side in [-1.,1.]:
			var upper=elbow+crosswise*side*.896-v*.183+Y*(1.172-.25*side)
			var point=upper+crosswise*side*.748-v*.94+Y*.613
			p.strut(elbow,upper,.284,brass);p.strut(upper,point,.146,brass)
			p.strut(upper-v*.139,point-v*.09-Y*.343,.076,rail)
	p.sign_text("1964",at+Y*1.101+Z*1.093,.362,"211f19")

func lantern(at):
	p.tube(at+Y*1.844,.077,3.96,metal,true)
	p.tube(at+Y*.472,.153,.964,metal)
	p.tube(at+Y*1.011,.123,.162,zinc)
	for d in [-1.,1.]:
		var tip=at+Y*4.087+X*d*.645
		p.strut(at+Y*3.327,tip-Y*.264,.089,rail)
		frame(tip,Vector3(.374,.668,.372),p.zone.surf("947b55","",true))
		for s in [-1.,1.]:
			frame(tip+Y*s*.353,Vector3(.477,.088,.466),metal)
			frame(tip+Z*.188+X*s*.177,Vector3(.023,.664,.041),metal)
	p.lamp(at+Y*3.833,"ffcf9b",9.37,3.651)

func poster(q):
	var at=edge(q)
	for x in [-1.13,1.13]:
		p.box(at+Vector3(x,1.288,.0),Vector3(.087,2.918,.087),metal,"metal")
	p.box(at+Y*1.662,Vector3(2.678,1.863,.122),brass,"metal")
	frame(at+Y*2.685,Vector3(2.896,.1,.748),rail)
	p.sign_text("ОБЪЯВЛЕНИЯ",at+Vector3(0.,2.337,.077),.263)
	for i in 13:
		var x=-1.08+(i%7)*.346+.113*sin(i*8.1)
		var y=1.27+.513*floori(i/7.)+.077*cos(i*3.2)
		var pos=at+Vector3(x,y,.072+i*.00175)
		var basis=Basis(Z,.168*sin(3.1391*i+.64))
		var paper=p.zone.surf(["b1af97","b3ac98","b58b70","b8bbab"][i%4],"paper")
		p.bucket(paper).append(Transform3D(basis.scaled_local(Vector3(.286,.414,.015)),pos))
		for j in 6:
			var place=pos+basis*Vector3(.034*cos(j*6.2+i),.142-j*.041,.012)
			p.bucket(metal).append(Transform3D(basis.scaled_local(Vector3(.169+.038*cos(i),.019 if not j else .009,.004)),place))

func lawn(g,from,to,width):
	var a=edge(from);var b=edge(to)
	var count=ceili(a.distance_to(b)/2.48)
	for j in count+1:
		var v=edge(from.lerp(to,float(j)/count))
		if j<count:
			var u=edge(from.lerp(to,(j+1.)/count))
			for h in [.41,.815]:p.strut(v+Y*h,u+Y*h,.053,rail)
			p.strut(v-Y*.021,u-Y*.021,.19,stone)
			for k in 5:p.strut(v.lerp(u,.095+.2*k)+Y*.103,v.lerp(u,.095+.2*k)+Y*.812,.04,metal)
			p.block(v.lerp(u,.5)+Y*.337,Vector3(absf(u.x-v.x)+.078,.88,absf(u.z-v.z)+.077),"metal")
		frame(v+Y*.417,Vector3(.102,.952,.102),metal)
		frame(v+Y*.9,Vector3(.143,.086,.143),brass)
		var stem=v+(b-a).normalized().cross(Y)*width
		g.region.grove.add_pose(foliage,stem-Y*.116,.371*j,.851+.436*absf(cos(j)))
		for k in 12:
			var pt=stem+Z.rotated(Y,k*2.399+j)*(.201+k*.067)
			g.region.grove.add_pose(weeds,pt-Y*.108,k+j,.614+.362*absf(sin(k*5.43)))

func place(g,hall):
	p=hall.p
	metal=hall.bronze;rail=hall.drain;stone=hall.stone
	zinc=hall.slate;brass=hall.oxide;white=hall.lintel
	dirt=g.zone.surf("585048","aggregate")
	plinth(Vector2(88.,-28.))
	poster(Vector2(48.,-17.646))
	poster(Vector2(90.6,-41.51))
	for x in [61.88,79.09]:
		for z in [-16.77,-40.61,-54.54]:lantern(edge(Vector2(x,z)))
	for x in [41.3,55.,84.,97.]:
		for z in [-17.322,-41.688]:
			var q=Vector2(x,z)
			hall.bench(edge(q),1.,3)
			var point=edge(q+Vector2(-1.877,0.))
			p.tube(point+Y*.431,.284,.879,metal,true)
			p.tube(point+Y*.888,.312,.082,zinc)
			p.tube(point+Y*.931,.247,.027,p.zone.surf("1e2121","steel"))
	for rect in [Rect2(37.,-34.76,21.,14.2),Rect2(82.,-34.76,21.,14.2)]:
		lawn(g,rect.position,Vector2(rect.end.x,rect.position.y),1.)
		lawn(g,rect.end,Vector2(rect.position.x,rect.end.y),1.)
		lawn(g,Vector2(rect.position.x,rect.end.y),rect.position,1.)
		lawn(g,Vector2(rect.end.x,rect.position.y),rect.end,1.)
	g.region.grove.batch(p,g.region.grove.Kind.SCRUB,foliage,true)
	g.region.grove.batch(p,g.region.grove.Kind.GRASS,weeds,true)
