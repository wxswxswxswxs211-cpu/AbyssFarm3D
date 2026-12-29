extends "res://outfit_mesh.gd"
# A folded top is a set of soft fabric layers. Each rolled hem, collar
# and sleeve keeps a visible return. No rectangular chest proxies.
const SET=["fold_red","fold_green","fold_blue","fold_pants","wraps","fold_tee","fold_winter"]
const FEET=["wraps_L","wraps_R"]
var tone="892f27"
var shade="65251d"
var gleam="b95032"
var grade=0
var starter=false
var lined=false

func prepare_batch(z,base,bake=true):
	setup(z,base)
	for key in SET:
		starter=key=="fold_tee"
		lined=key=="fold_winter"
		grade=0 if starter else 3 if lined else SET.find(key)
		if key=="wraps":
			start(284.,Y*62.)
			for s in [-1.,1.]:
				stamp=Transform3D(Basis.IDENTITY,X*(s*69.))
				foot(s)
			stamp=ID
		else:
			start(368. if grade<3 else 301.,Y*51.)
			garment(grade)
		lay(z,key,bake)
	for key in FEET:
		start(277.,Y*62.)
		foot(1. if key=="wraps_L" else -1.)
		lay(z,key,bake)

# Stagger seams, curl the rolled edge, tuck the corners and vary the
# weave direction between garment panels. Height is in the folded state.
func fold(o,dim,angle,hue,tile,ridge,seed_,nx=11,nz=8):
	var rot=Basis(Y,angle)
	var prev=[]
	var ex=dim.x*.5
	var ez=dim.z*.5
	var core=o-Y*(dim.y*.486)
	for j in nz+1:
		var v=j*2./float(nz)-1.
		var row=[]
		for i in nx+1:
			var u=i*2./float(nx)-1.
			var edge_x=pow(absf(u),6.)
			var edge_y=pow(absf(v),6.)
			var hem=maxf(edge_x,edge_y)
			var curl=sin(v*4.9+u+seed_)
			var lump=sin(7.*u+seed_)*sin(v*4.1+u*1.13)
			var x=ex*(u*(1.-edge_y*.107)+.0164*v*curl+.018*v)
			var z=ez*(v*(1.-edge_x*.126)+u*.017+.024*sin(u*5.81+seed_))
			var top=dim.y*(.5-.233*hem)+ridge*(lump*.607+.31*curl+sin(v*3.7+seed_)*edge_x*.78)
			# Compression folds radiate from the outside corners, leaving
			# a relatively quiet centre for pockets and the woven label.
			if nx>=11 and ridge>1.:
				var shoulder=exp(-pow((v+.55+.19*cos(5.*u))/.31,2.))
				var fall=sin((v+.65-absf(u)*.557)*16.+u+.45*seed_)
				top+=ridge*(.971*pow(absf(u),2.)*fall+.52*shoulder*sin(13.*u))
			var bottom=dim.y*(-.5+.21*hem)+ridge*(.26*lump-.33*curl)
			var xy=Vector3(x,.0,z)
			var mid=Vector3(x*(1.+edge_x*.022)+.52*ridge*curl,ridge*.21*lump,z*(1.+edge_y*.028))
			var normal=(rot*Vector3(u*edge_x*.82+.07*lump,1.,v*edge_y*.72+.088*curl)).normalized()
			var facing=(rot*Vector3(u*edge_x*.81,-1.,v*edge_y*.84)).normalized()
			row.append([o+rot*(xy+Y*top),o+rot*mid,o+rot*(xy+Y*bottom),normal,facing])
			if not i or not j:continue
			var a=prev[i-1]
			var b=prev[i]
			var c=row[i]
			var d=row[i-1]
			smooth_panel(a[0],b[0],c[0],d[0],a[3],b[3],c[3],d[3],hue,tile)
			# Keep the return all the way round but do not pay for
			# a second grid where two fabric layers touch.
			if nx*nz<16:
				smooth_panel(a[2],b[2],c[2],d[2],a[4],b[4],c[4],d[4],shade,tile)
			else:
				if j==1:facet(a[2],b[2],core,O3,U3,V3,-Y,Color(shade),tile)
				if j==nz:facet(c[2],d[2],core,O3,U3,V3,-Y,Color(shade),tile)
				if i==1:facet(a[2],d[2],core,O3,U3,V3,-Y,Color(shade),tile)
				if i==nx:facet(b[2],c[2],core,O3,U3,V3,-Y,Color(shade),tile)
			if j==1:selvedge(a,b,-rot.z,hue,tile)
			if j==nz:selvedge(c,d,rot.z,hue,tile)
			if i==1:selvedge(a,d,-rot.x,hue,tile)
			if i==nx:selvedge(b,c,rot.x,hue,tile)
		prev=row

func selvedge(a,b,n,hue,tile):
	smooth_panel(a[0],b[0],b[1],a[1],(a[3]+n).normalized(),(b[3]+n).normalized(),n,n,hue,tile)
	smooth_panel(a[1],b[1],b[2],a[2],n,n,(b[4]+n).normalized(),(a[4]+n).normalized(),hue,tile)

func patch(pos,w,d,tag,turn=.0):
	var ox=Basis(Y,turn)*X*(w*.5)
	var oz=Basis(Y,turn)*Z*(d*.5)
	quad(pos-ox-oz,pos+ox-oz,pos+ox+oz,pos-ox+oz,Y,WHITE,tag,.004,.004,.996,.996)

func collar(ground,color,jacket):
	var base=Vector3(1.,ground,-66.)
	var n=24
	var height_=19.1 if jacket else 18.12
	var rows=[[.0,1.08],[.37,1.06],[.88,.947],[1.,.889],[.97,.766],[.74,.724],[.09,.738],[.0,1.08]]
	var last=[]
	for k in rows.size():
		var h=rows[k][0]*height_
		var r=rows[k][1]
		var line=[]
		for j in n:
			var a=j*TAU/n
			var x=sin(a)*54.*r
			var z=cos(a)*36.*r
			var y=h*(1.-(.31 if jacket else .125)*cos(a)*.806)
			var pos=base+Vector3(x,y,z)
			var normal=Vector3(sin(a),.0,cos(a)).normalized()
			line.append([pos,normal])
		if k:
			var slope=rows[k-1][1]-r
			var drift=rows[k][0]-rows[k-1][0]
			for j in n:
				var a=last[j-1]
				var b=last[j]
				var c=line[j]
				var d=line[j-1]
				var up=(a[1]*drift+Y*slope*2.).normalized()
				var right=(b[1]*drift+Y*slope*2.).normalized()
				smooth_panel(a[0],b[0],c[0],d[0],up,right,right,up,color if k<=4 else shade,CORDUROY)
		last=line
	oval_disc(base+Y*6.,45.,29.,shade,CHINO,n)
	patch(base+Y*6.31-Z*4.,34.,21.,28)
	if jacket:
		for s in [-1.,1.]:
			var a=base+Vector3(54.*s,14.,-8.)
			var b=base+Vector3(81.*s,9.4,32.)
			var c=base+Vector3(31.*s,9.7,66.)
			var d=base+Vector3(8.*s,15.,34.)
			var bump=base+Vector3(40.*s,18.23,28.)
			for pair in [[a,b],[b,c],[c,d],[d,a]]:
				facet(pair[0],pair[1],bump,O3,U3,V3,Y,Color(gleam),CHINO)
				quad(pair[0],pair[1],pair[1]-Y*2.92,pair[0]-Y*2.92,(pair[0]+pair[1])*.5-bump,shade,HEM)

func pin(at,r,metal):
	var tone_="917556" if metal else "d5c9a8"
	roll(at,Y,[[.0,.0],[.0,r,"322b1c"],[2.,r,tone_],[2.47,r*.71,PLATED],[2.22,r*.596,"695138"],
		[2.22,.0,tone_]],9)

func garment(k):
	tone=["944432","485e4f","39566c","464b49"][k]
	shade=["5e2923","2c3930","223648","2a302f"][k]
	gleam=["aa5940","536b58","526b81","525a56"][k]
	if starter:
		tone="435b65";shade="25353c";gleam="799195"
	if k==3:
		if lined:
			tone="414d44";shade="272e28";gleam="64705f"
		trouser()
		return
	var cotton=grade==0
	fold(Vector3(-2.,14.,-1.),Vector3(322.,28.,216.),.011,shade,CHINO,.0,.77)
	fold(Vector3(.0,37.,1.),Vector3(335.,31.,218.),-.014,tone,CHINO,2.36,1.17)
	for s in [-1.,1.]:
		var center=Vector3(s*(115. if cotton else 124.),60.,3.)
		fold(center,Vector3(87.,28.,206.),s*.124,tone,CHINO,2.37,2.+s,5,8)
		fold(center+Vector3(s*8.,1.,65.),Vector3(89.,29.4,47.),s*.147,shade,CORDUROY,1.1,1.,5,3)
	fold(Vector3(.0,70.7,2.),Vector3(275.,28.,218.),-.009,tone,CHINO,2.43,2.37,14,11)
	collar(80.,shade if cotton else tone,not cotton)
	if starter:
		# Thin turned hem and narrow neck tape of the starter jersey.
		fold(Vector3(.0,83.,88.1),Vector3(263.,6.24,21.),-.005,tone,HEM,.741,.774,13,2)
		return
	if not cotton:
		fold(Vector3(1.,86.,47.),Vector3(21.,7.6,128.),.015,shade,CORDUROY,.57,.95,3,6)
		if k==1:
			horizontal(Vector3(.0,90.,47.),Vector3(6.81,1.69,121.),1.12,PLATED,FILED,.14,1)
			round_box(Vector3(1.,93.57,12.),Vector3(9.,4.,19.),1.27,PLATED,METAL,.57,1)
		else:
			for i in 3:pin(Vector3(.0,89.62,i*40.+6.),5.7,false)
		for s in [-1.,1.]:
			if s<0 and k==2:continue
			fold(Vector3(77.*s,86.7,49.),Vector3(85.,7.92,85.),.031*s,tone,CHINO,.89,1.,5,4)
			fold(Vector3(76.*s,91.,22.),Vector3(87.,6.37,31.),.027*s,gleam,HEM,.63,2.,5,3)
			pin(Vector3(s*77.,94.1,26.),5.11,k==1)
	var size=Vector3(46.,2.2,30.) if k==1 else Vector3(36.,2.1,24.)
	var logo=Vector3(73.,92.1,60.) if not cotton else Vector3(78.,87.39,-12.)
	horizontal(logo,size,2.,shade,HEM,.531,1,-.047)
	patch(logo+Y*1.34,size.x-.8,size.z-.73,27,-.047)

func trouser():
	for k in 3:
		fold(Vector3(-2.+2.*k,14.+k*27.,1.-k),Vector3(267.+k*1.21,28.+k*3.,218.),
			[.021,-.012,.027][k],tone,CHINO,k*1.69,.824*k+1.5,13,10)
	fold(Vector3(.0,84.,-82.),Vector3(268.,15.81,47.),.006,gleam,HEM,1.47,.64,11,3)
	for x in ([-108.,-37.,93.] if lined else [-96.,88.]):
		fold(Vector3(x,91.25,-82.),Vector3(16.,12.,52.),.018,tone,HEM,1.07,.18,3,3)
	if not lined:
		# One open patch pocket and a soft double rise separate the
		# lightweight shorts from the two fleece cargo pockets.
		fold(Vector3(52.,86.,21.),Vector3(114.,8.2,108.),.014,tone,CHINO,.537,.424,8,5)
		fold(Vector3(52.,90.,-22.),Vector3(116.,6.21,18.),.013,gleam,HEM,.646,.238,7,2)
		var tab=Vector3(-64.,93.3,-79.)
		horizontal(tab,Vector3(53.,2.1,33.),2.4,shade,HEM,.712,2,.029)
		patch(tab+Y*1.38,48.,29.,27,.029)
		return
	for j in 2:
		fold(Vector3(-69.,86.+j*4.,96.),Vector3(91.,6.57,14.),-.069,["c4b79a","726347"][j],CORDUROY,.42,1.,6,2)
	fold(Vector3(53.,86.,26.),Vector3(124.,8.81,109.),.02,tone,CHINO,.84,1.,9,7)
	fold(Vector3(53.,91.,-12.),Vector3(126.,8.47,44.),.017,gleam,HEM,1.74,1.8,6,4)
	pin(Vector3(51.,94.24,-12.),7.,true)
	fold(Vector3(-79.,84.,16.),Vector3(77.,7.4,66.),-.069,shade,CHINO,.65,.42,5,3)
	patch(Vector3(-77.,88.22,21.),55.,38.,27,-.069)

# One continuous last. The forefoot shifts towards the big toe, the
# instep climbs the shin and the heel tapers back in. Each band rolls
# over its predecessor, including the return into the open ankle.
func foot(s):
	var hemp="b49d77"
	var flax="c0a980"
	var linen="cec09a"
	var welt="8a7357"
	var dirt="5a4e3d"
	var profile=[
		[.0,56.,122.,2.,dirt,.0],[4.,62.,132.,1.,dirt,.0],[10.,64.,137.,.0,welt,.0],
		[16.,65.,136.,.0,hemp,.2],[23.,62.,131.,.0,hemp,1.],
		[25.,65.,133.,.0,welt,1.],[34.,63.,131.,-.5,linen,1.],
		[42.,59.,125.,-3.,flax,1.],[44.,57.,123.,-3.,welt,1.],
		[46.,60.,125.,-3.,flax,1.],[56.,56.,116.,-7.,flax,.2],
		[60.,52.,110.,-10.,flax,-.3],[61.,55.,112.,-10.,welt,-.3],
		[71.,53.,96.,-25.,linen,-1.],[79.,52.,89.,-33.,linen,-1.],
		[81.,51.,86.,-36.,hemp,-.97],[83.,54.,89.,-36.,welt,-.97],
		[93.,55.,80.,-48.,hemp,-.2],[98.,55.,77.,-53.,hemp,.43],
		[100.,52.,74.,-55.,welt,.54],[102.,56.,76.,-55.,flax,.54],
		[115.,57.,72.,-62.,linen,.37],[120.,55.,72.,-62.,linen,.15],
		[123.,52.,71.,-62.,flax,.0],[124.,50.,69.,-63.,hemp,.0],
		[122.,45.,63.,-65.,welt,.0],[114.,43.,61.,-65.,dirt,.0],
		[84.,42.,57.,-64.,"302d24",.0]]
	var n=24
	var previous=[]
	var center=Vector3(.0,.0,2.)
	for j in profile.size():
		var section=profile[j]
		var ring=[]
		for k in n:
			var a=k*TAU/n
			var u=sin(a)
			var v=cos(a)
			var t=sin(3.*a+s*1.74+section[0]*.061)
			var lift=section[5]*(8.2*s*u+1.75*t+3.5*v)
			var y=section[0]+lift
			if j>0 and j<22:y=maxf(previous[k].y+.65,y)
			var x=u*section[1]*(1.+.125*absf(v)-.062*u*s*v)+minf(v,.0)*2.7*s-s*pow(maxf(.0,v),4.)*6.4
			var z=section[3]+section[2]*v*(1.+u*u*.104)
			if j<4:y+=pow(maxf(.0,v),9.)*5.87
			ring.append(Vector3(x,y,z))
		if not j:
			for k in n:facet(center,ring[k-1],ring[k],O3,U3,V3,-Y,Color(dirt),HEM)
		else:
			for k in n:
				var a=previous[k-1]
				var b=previous[k]
				var c=ring[k]
				var d=ring[k-1]
				var ta=ring[k]-ring[k-2]+previous[k]-previous[k-2]
				var tb=ring[(k+1)%n]-ring[k-1]+previous[(k+1)%n]-previous[k-1]
				var na=ta.cross(d-a).normalized()
				var nb=tb.cross(c-b).normalized()
				var die=CORDUROY if j in [2,5,8,12,16,19,23] else CHINO
				smooth_panel(a,b,c,d,na,nb,nb,na,section[4],die)
		previous=ring
	center=Vector3(.0,82.,-64.)
	for k in n:facet(center,previous[k-1],previous[k],O3,U3,V3,Y,Color("26221d"),CHINO)
