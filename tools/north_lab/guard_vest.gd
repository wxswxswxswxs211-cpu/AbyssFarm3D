extends "res://guard_product.gd"
# Y from the waist seam, Z towards the sternum. The reference body is
# dressed in a winter coat. The worn surface is graded to the other
# garment panels before it is bound. No duplicate torso underneath.
const MODELS=["ng_plate","ng_police","ng_press"]
const ARMY=0
const DPS=1
const NEWS=2
const N=12
var style
var ink
var edge
var braid
var flap
func make(z,key,bake):
	style=MODELS.find(key)
	ink=["6c7050","353d49","314f76"][style]
	edge=["434734","20262f","1f324f"][style]
	braid=["8a835e","252b34","2c4161"][style]
	flap=["747456","424b58","41618a"][style]
	start(526.)
	for front in [-1.,1.]:sewn_plate(front)
	for s in [-1.,1.]:
		cummerbund(s)
		shoulder(s)
	match style:
		ARMY:assault()
		DPS:constable()
		NEWS:reporter()
	spine_loop()
	pack_model(z,key,bake)

# Wide lumbar band, cut-in underarms and a sunken neckline.
# A horizontal cross section keeps the sides wrapped round the body.
func layer(t,f,d):
	var v=absf(f)
	var rear=d<0.
	var h=[69.,36.,43.][style]
	var vtop=[408.,423.,416.][style]+(26. if rear else .0)
	var throat=[26.,49.,44.][style]*(.67 if rear else 1.)
	var a=h+maxf(.0,v-.78)*73.-(13. if rear else .0)
	var b=vtop-throat*(1.-smoothstep(.03,.8,v))-20.*smoothstep(.868,1.,v)
	var y=lerpf(a,b,t)
	var span_=[164.,181.,178.][style]-12.*(1.-smoothstep(.0,.093,t))
	span_-=smoothstep(.47,.83,t)*[38.,42.,38.][style]
	span_+=smoothstep(.82,.965,t)*19.
	var x=f*span_
	var soft=style!=ARMY
	var depth=(171.+19.*smoothstep(64.,301.,y)-36.*smoothstep(314.,468.,y)) if rear else (194.-17.*smoothstep(122.,314.,y)-66.*smoothstep(287.,483.,y))
	if soft:depth-=6.
	depth-=(14.+(25. if soft else 17.)*pow(v,3.))*pow(v,1.85)
	depth-=6.*smoothstep(.91,1.,v)+3.*pow(2.*t-1.,8.)
	return Vector3(x,y,depth*d)
func facing(t,f,d):
	return ((layer(t,f+.004,d)-layer(t,f-.004,d)).cross(layer(t+.004,f,d)-layer(t-.004,f,d))*d).normalized()
func sewn_plate(d):
	var old=[]
	var hem=[]
	var throat=[]
	var left=[]
	var right=[]
	var thickness=22. if style==ARMY else 14.
	var rows=[.0,.034,.144,.286,.43,.59,.705,.81,.914,.976,1.]
	for k in rows.size():
		var t=rows[k]
		var next=[]
		for j in N+1:
			var f=2.*j/N-1.
			var p=layer(t,f,d)
			var n=facing(t,f,d)
			var q=p-Z*d*thickness
			next.append([p,q,n])
			if k==0:hem.append(p)
			if k==rows.size()-1:throat.append(p)
			if j==0:left.append(p)
			if j==N:right.append(p)
			if j>0 and k>0:
				var a=old[j-1];var b=old[j];var c=next[j-1]
				smooth_panel(a[0],b[0],p,c[0],a[2],b[2],n,c[2],ink,CORDURA)
				smooth_panel(a[1],b[1],q,c[1],-a[2],-b[2],-n,-c[2],edge,VENT)
			if j>0 and k in [0,rows.size()-1]:
				quad(next[j-1][0],p,q,next[j-1][1],-Y if not k else Y,edge,PIPING)
			if k>0 and j in [0,N]:
				quad(old[j][0],p,q,old[j][1],-X if not j else X,edge,PIPING)
		old=next
	for road in [hem,right,throat,left]:welt(road,4.6,edge,PIPING)
func ribbon(t,f1,f2,w,hue,d=1.,offset=3.,kind=WEAVE):
	var chain=[]
	var width=[]
	for i in 13:
		var f=lerpf(f1,f2,i/12.)
		var p=layer(t,f,d)
		var n=facing(t,f,d)
		chain.append(p+n*offset)
		width.append(n.cross((layer(t,f+.003,d)-p).normalized()))
	tape(chain,w,width,hue,kind,4.9)
func cummerbund(s):
	var high=[242.,254.,263.][style]
	var low=[86.,61.,68.][style]
	var unit=Vector3(218.,.0,176.)
	var fabric=braid if style==ARMY else ink
	var paths=[]
	for k in [0,1,2]:
		var path=[]
		for j in 15:
			var a=.676+j*.129
			var x=unit.x*pow(sin(a),.80)
			var y=lerpf(low,high,k*.5)+3.*cos(3.*a)-19.*sin(a)
			var z=unit.z*signf(cos(a))*pow(absf(cos(a)),.73)
			path.append(Vector3(s*(x+3.*k),y,z))
		paths.append(path)
	tape(paths[1],high-low,Y*s,fabric,CORDURA,16.)
	for k in [0,2]:welt(paths[k],3.4,edge)
	for k in 3 if style==ARMY else 2:
		var path=[]
		var f=.5+(k-(1. if style==ARMY else .5))*.285
		for j in 15:
			var a=.676+j*.129
			path.append(paths[0][j].lerp(paths[2][j],f)+Vector3(s*sin(a),0.,cos(a))*4.)
		tape(path,26. if style==ARMY else 37.,Y*s,flap if style==ARMY else braid,WEAVE,5.)
	stamp=Transform3D(Basis(Y,s*1.407),Vector3(s*224.,(low+high)*.5-18.,31.))
	trim(O,56.,high-low-4.,edge,LOOP,10.,2.,9.,2)
	trim(Z*5.2,34.,high-low-13.,braid,WEAVE,6.,1.5,5.,1)
	stamp=ID
	for pair in [-1.,1.]:
		var arc=1.405+.392*pair
		stamp=Transform3D(Basis(Y,s*arc),Vector3(s*226.*pow(sin(arc),.8),(low+high)*.5-18.,180.*signf(cos(arc))*pow(absf(cos(arc)),.73)))
		trim(O,17.,high-low-5.,edge,WEAVE,7.,1.4,4.,1)
		for k in [-1.,1.]:boss(Y*(high-low-28.)*.5*k+Z*5.,Z,4.37,HDWARE,8)
		stamp=ID
func shoulder(s):
	var v=[58.,72.,69.][style]
	var path=[]
	for p in [[106.,339.,151.],[112.,375.,124.],[121.,418.,101.],[128.,469.,77.],[129.,504.,49.],[129.,519.,18.],[131.,520.,-24.],[131.,514.,-79.],[128.,481.,-132.],[117.,421.,-151.],[108.,376.,-164.],[102.,334.,-173.]]:
		path.append(Vector3(p[0]*s,p[1],p[2]))
	tape(path,v,-X,edge,LINER,17.)
	var raised=[]
	for i in path.size():raised.append(path[i]+spine(path,i).cross(-X)*5.)
	tape(raised,v-9.,-X,ink,CORDURA,6.5)
	var band=[]
	for k in range(2,10):band.append(raised[k]+spine(raised,k).cross(-X)*4.)
	tape(band,v*.66,-X,braid,WEAVE,4.1)
	for i in [2,4,7,9]:
		var dir_=spine(raised,i)
		var n=dir_.cross(-X)
		stamp=Transform3D(Basis(X,dir_,n),raised[i]+n*6.)
		trim(O,v+5.,19.,flap,WEAVE,6.,1.28,4.,1)
		stamp=ID
	stamp=Transform3D(Basis(X,-.596)*Basis(Z,s*-.187),Vector3(s*113.,387.,129.))
	frame_buckle(O,v+2.,40.,8.,INSET,5.)
	trim(Z*3.,v-10.,16.,BUCKLE,MOULD,9.,1.,4.,2)
	trim(Z*8.,v-24.,9.,HDWARE,MOULD,5.,1.,3.,1)
	stamp=ID
func spine_loop():
	stamp=Transform3D(Basis(Y,PI)*Basis(X,-.37),Vector3(.0,373.,-180.))
	tape([Vector3(-87.,-21.,-7.),Vector3(-80.,9.,2.),Vector3(-65.,19.,24.),Vector3(65.,19.,24.),Vector3(80.,9.,2.),Vector3(87.,-21.,-7.)],22.,Y,edge,WEAVE,8.)
	for s in [-1.,1.]:
		trim(Vector3(s*79.,-12.,-3.),29.,39.,braid,LOOP,11.,2.,5.)
	stamp=ID
func carry(o,width,height,depth,col,clasp=true):
	var base=stamp
	stamp=stamp*Transform3D(Basis.IDENTITY,o)
	var w=width;var h=height
	trim(Z*(depth*.43),w,h,col,CORDURA,depth+7.,5.5,11.,2)
	trim(Vector3(.0,h*.24,depth),w+4.,h*.53,edge,CORDURA,8.,3.,8.,2)
	trim(Vector3(.0,h*.252,depth+4.),w-1.,h*.476,flap,CORDURA,6.,2.,8.,2)
	tape([Vector3(.0,h*.46,-2.),Vector3(.0,h*.512,depth*.5),Vector3(.0,h*.49,depth+.0),Vector3(.0,h*.34,depth+8.)],w*.87,X,col,WEAVE,5.)
	var belt=minf(w*.5,31.)
	trim(Vector3(.0,-h*.084,depth+8.),belt,h*.699,braid,WEAVE,6.,2.,4.,1)
	if clasp:
		trim(Vector3(.0,-h*.153,depth+12.),belt+9.,39.,INSET,MOULD,9.,2.,5.,2)
		trim(Vector3(.0,-h*.104,depth+17.),belt-5.,19.,BUCKLE,MOULD,7.,1.,4.,1)
		for j in [-1,0,1]:trim(Vector3(.0,-h*.113+j*4.,depth+21.),belt-9.,1.9,HDWARE,RUB,1.7,.17,.5,1)
	else:
		boss(Vector3(.0,-h*.146,depth+10.),Z,6.7,HDWARE,10)
	trim(Vector3(.0,-h*.378,depth+3.5),w-1.,13.,edge,WEAVE,6.,1.,3.,1)
	stamp=base
func assault():
	for d in [-1.,1.]:
		for t in [.143,.306,.47,.637,.776]:
			ribbon(t,-.985,.985,24.,braid,d)
			for j in range(-3,4):
				var f=j*.239
				var p=layer(t,f,d)
				var n=facing(t,f,d)
				var up=Vector3.UP.slide(n).normalized()
				var across=up.cross(n).normalized()
				plane(p+n*5.1,across*3.,-up*23.,"5d5d44",WEAVE)
	for s in [-1.,.0,1.]:
		stamp=Transform3D(Basis(Y,s*.211)*Basis(X,-.082)*Basis(Z,s*.038),Vector3(s*94.,142.+s*4.,199.-s*s*11.))
		carry(O,88.,156.,46.+s*4.,["6b6548","6a6a50","69674a"][int(s+1)],s<=.5)
		stamp=ID
	stamp=Transform3D(Basis(X,-.235),Vector3(.0,303.,181.))
	trim(O,189.,85.,edge,LOOP,12.,2.8,9.,2)
	trim(Z*6.,180.,76.,"55583e",LOOP,6.,2.,7.,2)
	badge(Vector3(-29.,6.,11.),94.,43.,2)
	badge(Vector3(56.,7.,11.),42.,29.,11)
	stamp=ID
	for s in [-1.,1.]:
		var a=Vector3(140.*s,200.,172.)
		var b=Vector3(112.*s,312.,161.)
		var path=[]
		for j in 9:
			var t=j/8.
			path.append(a.lerp(b,t)+Vector3(s*10.*cos(j*PI),.0,7.*sin(t*PI)))
		welt(path,2.4,edge)
		boss(a,Z,4.3)
	stamp=Transform3D(Basis(Y,PI)*Basis(X,-.076),Vector3(.0,273.,-196.))
	trim(O,216.,74.,edge,LOOP,9.,2.5,8.,2)
	badge(Z*4.5,127.,47.,2)
	stamp=ID
func constable():
	for t in [.19,.398]:
		ribbon(t,-1.,-.03,49.,braid)
		ribbon(t,.03,1.,49.,braid)
	for s in [-1.,1.]:
		var l=[]
		for i in 13:l.append(layer(i/12.,.051*s,1.)+Z*4.)
		welt(l,5.,edge)
		ribbon(.78,s*.814,s*.147,24.,edge,-1.)
		# Shoulder mic loop and surface bar tacks
		stamp=Transform3D(Basis(Y,s*.242)*Basis(X,-.319),Vector3(103.*s,330.,149.))
		trim(O,58.,28.,edge,WEAVE,12.,2.,4.,2)
		trim(Z*6.,37.,21.,braid,WEAVE,6.,2.,3.,1)
		stamp=ID
	for k in 39:
		var p=layer((k+.5)/39.,.0,1.)
		plane(p+Z*4.,X*13.,-Y*2.75,HDWARE,STUD)
	trim(Vector3(.0,343.,147.),14.,37.,HDWARE,STUD,9.,1.7,4.,1)
	stamp=Transform3D(Basis(Y,-.135)*Basis(X,-.207),Vector3(-78.,283.,171.))
	trim(O,121.,82.,edge,LOOP,14.,3.,10.,2)
	badge(Z*8.5,106.,31.,0)
	stamp=Transform3D(Basis(Y,.145)*Basis(X,-.207),Vector3(78.,284.,172.))
	badge(Z*6.,62.,72.,3)
	stamp=Transform3D(Basis(Y,PI)*Basis(X,-.061),Vector3(.0,297.,-187.))
	trim(O,276.,99.,edge,LOOP,15.,4.,13.,3)
	badge(Z*8.,254.,62.,0)
	stamp=ID
	ribbon(.23,-.974,.974,67.,braid,-1.)
	stamp=Transform3D(Basis(Y,-.185)*Basis(X,-.044),Vector3(-89.,146.,185.))
	carry(O,115.,121.,31.,ink,false)
	stamp=Transform3D(Basis(Y,.182),Vector3(83.,143.,186.))
	for s in [-1.,1.]:carry(X*s*26.,48.,143.,25.,ink,false)
	stamp=ID
func reporter():
	for d in [-1.,1.]:
		ribbon(.551,-.968,.968,17.,FOG,d,3.9,REFLECT)
		var b=Basis(Y,PI if d<0. else 0.)*Basis(X,-.079 if d<0. else -.229)
		stamp=Transform3D(b,Vector3(0.,292.,-187. if d<0. else 168.))
		var w=245. if d<0. else 212.
		trim(O,w+21.,96.,edge,LOOP,19.,3.6,13.,3)
		badge(Z*10.5,w,65.,1)
		stamp=ID
		for s in [-1.,1.]:
			ribbon(.42,s*.23,s*.924,31.,braid,d,3.4,LOOP)
	stamp=Transform3D(Basis(Y,.132)*Basis(X,-.032),Vector3(47.,123.,194.))
	carry(O,192.,136.,34.,ink)
	badge(Vector3(49.,30.,43.),44.,22.,6)
	stamp=Transform3D(Basis(Y,-.259),Vector3(-101.,132.,181.))
	carry(O,82.,153.,53.,ink,false)
	stamp=ID
	for s in [-1.,1.]:
		var path=[]
		for i in range(1,7):
			path.append(layer(i*.084,s*.812,-1.)-Z*3.8)
		tape(path,46.,X,flap,WEAVE,6.5)
