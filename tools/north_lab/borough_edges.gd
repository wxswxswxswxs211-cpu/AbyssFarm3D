extends RefCounted
# Remnants of farm boundaries, roadside shelters and timber railings.
# Static detail is collected in shared material batches. The collision
# follows the whole slope of a run, rather than each individual batten.
const U=Vector3.UP
const NAMES=["ЛИПОВО","КЕДРОВО","СОСНОВКА","КАРЬЕР","МОСТОВОЕ","ВЯЗЫ","ПЕРЕВАЛ","РЫБАЦКОЕ"]
var stone
var cap
var metal
var pine
var tar
var board
var paint
var pale
var blue
var brass

func install(v,p):
	stone=p.zone.surf("90877a","concrete")
	cap=p.zone.surf("beb7a6","concrete")
	metal=p.zone.surf("434d54","steel")
	pine=p.zone.surf("89745a","wood")
	tar=p.zone.surf("5a4a3e","wood")
	board=p.zone.surf("a29378","wood")
	paint=p.zone.surf("647369","steel")
	pale=p.zone.surf("d4d1bd","steel")
	blue=p.zone.surf("324d66","steel")
	brass=p.zone.surf("a08356","steel")
	var j=0
	for line in v.rows:
		var a=line[0]
		var b=line[1]
		var start=Vector3(a.x,v.spot(a).y,a.y)
		var end=Vector3(b.x,v.spot(b).y,b.y)
		span(p,start,end,line[2],v.index*401+j)
		j+=1
	for rect in v.stops:shelter(v,p,rect.get_center())

func plank(p,a:Vector3,b:Vector3,h:float,w:float,mat):
	var axis=(b-a).normalized()
	var normal=axis.cross(U).normalized()
	var basis=Basis(axis,normal.cross(axis),normal)
	p.bucket(mat).append(Transform3D(basis.scaled_local(Vector3(a.distance_to(b),h,w)),(a+b)*.5))

func span(p,a:Vector3,b:Vector3,style:int,n:int):
	var length=b.distance_to(a)
	var x=(b-a)/length
	var z=x.cross(U).normalized()
	var bays=ceili(length/(2.73 if style!=2 else 3.45))
	var sz=length/bays
	var h=[1.021,1.09,.971,1.22][style]
	var wood=pine if n%4 else board
	var w=.211 if style==0 else .114
	var offset=(a+b)*.5+U*(h*.5-.079)
	p.block(offset,Vector3(length,h+.145,w),"stone" if style==0 else "wood",Basis(x,z.cross(x),z))
	for i in bays+1:
		var f=a+x*sz*i
		if style==0:
			p.box(f+U*.438,Vector3(.276,1.287,.276),stone)
			p.box(f+U*1.08,Vector3(.313,.073,.313),cap)
		else:
			p.box(f+U*(h*.5-.061),Vector3(.123,h+.217,.123),tar if style!=3 else metal)
			if style==3:p.box(f+U*(h+.027),Vector3(.137,.057,.136),paint)
		if i==bays:break
		var g=f+x*sz
		if style==0:
			for k in [[.14,.656,.19,stone],[.491,.066,.224,cap],[.631,.055,.041,metal],[.946,.045,.044,metal]]:
				plank(p,f+U*k[0],g+U*k[0],k[1],k[2],k[3])
			var steps=ceili(sz/.236)
			for j in range(1,steps):p.box(f+x*sz*j/steps+U*.764,Vector3(.031,.48,.031),metal)
		elif style==1:
			for high in [.392,.867]:plank(p,f+U*high,g+U*high,.11,.065,tar)
			var count=ceili(sz/.187)
			for j in range(1,count):
				var code=(j*31+n+i*17)%127
				if code==6:continue
				var step=h-(.21 if code==5 else (code%6)*.014)
				var foot=f+x*sz*j/count+z*.053
				plank(p,foot-x*.062+U*step*.5,foot+x*.062+U*step*.5,step-.073,.043,board if code%7==1 else wood)
		elif style==2:
			for high in [.329,.807]:
				plank(p,f+U*high,g+U*high,.136,.071,wood)
			if (n+i)%6==1:plank(p,f+U*.323,g+U*.805,.078,.068,tar)
		else:
			for j in 6:
				var high=.184+j*.174
				var tint=board if n%3==2 else wood
				plank(p,f+U*high,g+U*high,.158,.052,tar if j==(n+i)%13 else tint)
			plank(p,f+U*1.151,g+U*1.151,.053,.103,paint)

func shelter(v,p,c:Vector2):
	var back=signf(c.y)
	var yaw=PI if back>.0 else .0
	var r=Basis(U,yaw)
	var x=r.x
	var z=r.z
	var at=Vector3(c.x,v.spot(c).y,c.y)
	var thick=.182
	for delta in [Vector2(2.47,1.14),Vector2(-2.47,1.14),Vector2(-2.47,-1.14),Vector2(2.47,-1.14)]:
		thick=maxf(thick,absf(v.spot(c+delta).y-at.y)+.178)
	p.box(at+U*(.071-thick*.5),Vector3(5.149,thick,2.907),stone,"stone")
	p.box(at+U*.078,Vector3(5.192,.069,2.91),cap)
	var m=at+U*.112-x*.135
	var roof=paint if v.index%2 else blue
	for s in [-1.,1.]:
		var side=m+x*(1.94*s)
		for d in [-1.,1.]:
			var b=side+z*.824*d
			p.box(b+U*1.097,Vector3(.098,2.514,.096),metal,"metal")
			p.box(b+U*.22,Vector3(.127,.455,.127),roof)
		p.box(side+U*2.236,Vector3(.143,.087,1.88),metal)
		p.box(side+U*.441-z*.131,Vector3(.084,.75,1.39),roof,"metal")
		p.box(side+U*1.436-z*.519,Vector3(.077,1.288,.638),roof,"metal")
		p.strut(side+U*.836-z*.181,side+U*2.181+z*.79,.058,metal)
		for j in 4:p.box(side+U*(.183+j*.17)-z*.134,Vector3(.089,.025,1.369),metal)
	p.box(m+U*1.133-z*.832,Vector3(3.89,2.225,.13),roof,"metal")
	for i in 12:
		p.box(m+x*(-1.768+i*.32)+U*.641-z*.757,Vector3(.303,1.149,.041),metal if i%7==0 else roof)
	for high in [1.255,2.084]:
		p.box(m+U*high-z*.743,Vector3(3.828,.078,.063),pale)
	p.box(m+U*2.367,Vector3(4.37,.134,2.285),metal)
	p.box(m+U*2.449,Vector3(4.393,.059,2.316),roof)
	for i in 14:
		p.box(m+x*(-2.041+.314*i)+U*2.49,Vector3(.045,.041,2.311),roof)
	p.box(m+U*2.35+z*1.141,Vector3(4.32,.207,.051),roof)
	p.box(m+U*2.263+z*1.171,Vector3(4.344,.032,.024),pale)
	p.box(m+U*1.722-z*.741-x*.408,Vector3(2.409,.44,.05),pale)
	p.sign_text(NAMES[v.index-23],m+U*1.725-z*.705-x*.408,.238,"1e2f41",yaw)
	preload("res://seat_map.gd").row(p,m-x*.326-z*.312,yaw,"halt")
	var ad=m+x*1.343-z*.723+U*1.523
	p.box(ad,Vector3(.636,.962,.069),metal)
	p.box(ad+z*.04,Vector3(.571,.886,.017),pale)
	p.box(ad+z*.054+U*.323,Vector3(.536,.131,.014),blue)
	p.sign_text("РЕЙСЫ",ad+z*.069+U*.323,.078,"efead7",yaw)
	for i in 6:
		p.box(ad+z*.056+U*(.167-.093*i),Vector3(.434-i%3*.061,.017,.013),metal)
	var signpost=at+z*1.09+x*2.356
	p.box(signpost+U*1.256,Vector3(.066,2.53,.066),metal,"metal")
	for dir in [-1.,1.]:
		var panel=signpost+x*dir*.046+U*2.31
		p.box(panel,Vector3(.044,.674,.487),blue)
		p.box(panel+x*.027*dir,Vector3(.017,.431,.389),pale)
		var icon=panel+x*.043*dir+U*.017
		p.box(icon,Vector3(.021,.151,.316),metal)
		for k in 3:p.box(icon+x*.012*dir+z*(k-1)*.088+U*.024,Vector3(.016,.062,.063),pale)
		for k in [-1.,1.]:p.box(icon+z*k*.101-U*.089,Vector3(.023,.049,.047),metal)
	var light=m+U*2.227+z*.348
	p.box(light,Vector3(1.012,.12,.264),metal)
	p.box(light-U*.068,Vector3(.921,.052,.228),pale)
	if v.town:p.lamp(light-U*.188,"ffe3bd",4.677,1.983)
