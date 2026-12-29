extends "res://guard_product.gd"
# Separate profiles for a high-cut helmet, rolled steel, police
# shield, off-road helmet and a fire service helmet with a long nape.
const MODELS=["ng_mich","ng_steel","ng_riot","ng_cross","ng_fire"]
const MICH=0
const STEEL_POT=1
const POLICE=2
const MOTO=3
const FIRE=4
const N=40
const MOSS="525c46"
const STEEL_GREEN="60694e"
const PATROL="303944"
const ROCK="373634"
const MARINE="233b52"
const LACER="944334"
const OCHRE="ca9c3c"
var style
var hull
func make(z,key,bake):
	style=MODELS.find(key)
	hull=[MOSS,STEEL_GREEN,PATROL,"303338",OCHRE][style]
	start(282.,Y*56.)
	harness()
	close_piece("Lining")
	begin()
	crown_shell()
	match style:
		MICH:mount_plate()
		STEEL_POT:parade()
		POLICE:police()
		MOTO:ride()
		FIRE:firehouse()
	pack_model(z,key,bake)
func edge_height(a):
	var sn=absf(sin(a));var c=cos(a)
	var front=smoothstep(.24,.87,c)
	var pole=1.-smoothstep(-.90,-.46,c)
	match style:
		MICH:return -20.+43.*front+20.*smoothstep(.87,.96,sn)-4.*pole
		STEEL_POT:return -21.+44.*smoothstep(.16,.99,c)-9.*pole-3.*sn
		POLICE:return -53.+75.*smoothstep(.26,.67,c)-7.*pole
		MOTO:return -92.+128.*smoothstep(.35,.62,c)+35.*pole
		FIRE:return -2.+25.*front-14.*pole
	return .0
func contour(a,t,inset=.0):
	var c=cos(a);var s=sin(a)
	var rise=sin(t*PI*.5)
	var roundness=pow(maxf(.0,cos(t*PI*.5)),.90)
	var top=[153.,151.,151.,155.,163.][style]
	var shift=lerpf(.0,-8.,rise)
	var x=[107.,103.,112.,119.,115.][style]
	var z=[134.,137.,136.,147.,149.][style]
	var e=edge_height(a)
	var w=1.-smoothstep(.0,.46,t)
	if style==MICH:
		z+=w*(3.2+6.*smoothstep(.67,.993,c))
		x+=4.*w*smoothstep(.74,.99,absf(s))
	elif style==STEEL_POT:
		var lip=1.-smoothstep(.0,.211,t)
		x+=lip*15.4
		z+=lip*(15.+8.*smoothstep(.6,1.,c))
	elif style==MOTO:
		x-=w*(smoothstep(.2,.62,c)*8.+7.)
		z+=9.*w*maxf(.0,-c)
	elif style==FIRE:
		var lip=1.-smoothstep(.0,.135,t)
		x+=lip*(17.+9.*smoothstep(.0,.8,-c))
		z+=lip*(25.+31.*smoothstep(.0,.8,-c))
		shift-=lip*11.
	var base=e*pow(1.-rise,2.1)
	return Vector3(s*roundness*(x-inset),base+rise*(top-inset),c*roundness*(z-inset)+shift)
func slope(a,t):
	if t>.998:return Y
	var q=contour(a+.01,t)-contour(a-.01,t)
	var up=contour(a,minf(t+.002,1.))-contour(a,maxf(.0,t-.002))
	return q.cross(up).normalized()
func skirt(a,at,inset,drop):
	return contour(a,at,inset)-Y*drop
func crown_shell():
	var rows=[.0,.032,.079,.148,.25,.366,.51,.648,.764,.869,.949]
	var last=[]
	for row in rows.size():
		var t=rows[row]
		var now=[]
		for i in N:
			var a=i*TAU/N
			now.append([contour(a,t),slope(a,t)])
		if row:
			for i in N:
				var a=last[i-1];var b=last[i]
				var c=now[i];var d=now[i-1]
				var tone=hull
				if style==MOTO:
					if row==3:tone=LACER
					if row==4:tone=MARINE
					if row>=6 and (i<=2 or i>=N-1 or i in [19,20,21,22]):tone=FOG
				if style==FIRE and row==3:tone="eee3be"
				smooth_panel(a[0],b[0],c[0],d[0],a[1],b[1],c[1],d[1],tone,REFLECT if style==FIRE and row==3 else FILM)
		last=now
	for i in N:facet(last[i-1][0],last[i][0],Vector3(0.,[153.,151.,151.,155.,163.][style],-8.),O3,U3,V3,Y,Color(FOG if style==MOTO else hull),FILM)
	# The shell, gasket, binding, padded sweat band, and inner cavity
	# are closed rings. The inside remains visible on a bench.
	var edge=STEEL_GREEN if style==STEEL_POT else INSET
	var gather=[
		[.035,0.,.0,hull,FILM],[.031,-2.5,.0,edge,RUB],
		[.0,-2.,2.,edge,FILM if style==STEEL_POT else RUB],
		[.0,1.,4.,HDWARE if style==STEEL_POT else edge,STUD if style==STEEL_POT else RUB],
		[.0,8.,3.1,edge,RUB],[.025,10.,2.,INSET,RUB],
		[.083,11.,.0,ROCK,LINER],[.176,12.,.0,ROCK,VENT],[.384,12.,.0,BUCKLE,LINER],
		[.671,14.,.0,INSET,LINER],[.883,14.,.0,INSET,LINER]]
	last=[]
	for k in gather.size():
		var row=gather[k]
		var now=[]
		for i in N:now.append(skirt(i*TAU/N,row[0],row[1],row[2]))
		if k:
			for i in N:
				var a=last[i-1];var b=last[i];var c=now[i];var d=now[i-1]
				var norm=(c-a).cross(b-d).normalized()
				quad(a,b,c,d,norm,row[3],row[4])
		last=now
	for i in N:facet(last[i-1],last[i],Y*134.-Z*8.,O3,U3,V3,-Y,Color(INSET),LINER)
func harness():
	var steel=style==STEEL_POT
	var tone="684938" if steel else DRAB if style==MICH else GREASE
	var skin=LTH if steel else WEAVE
	for s in [-1.,1.]:
		var w=X*s
		var at=contour(s*1.38,.103)
		var rear=contour(s*2.40,.123)
		var level=-58. if steel else -66.
		var anchor=w*(80. if steel else 78.)+Y*level+Z*47.
		var leg=w*59.-Y*101.+Z*61.
		# A rear stay joins the strap in front of the ear, keeping
		# the head opening clear. The loose items stow the chin cup.
		if style!=MOTO:
			tape([at-w*15.,w*83.+Y*(level*.35)+Z*37.,anchor,leg],16.,Z*s,tone,skin,3.1)
			if not steel:tape([rear-w*15.,w*91.-Y*52.-Z*16.,anchor],17.,Y*s,tone,skin,2.9)
			stamp=Transform3D(Basis(Y,s*1.21)*Basis(Z,s*.26),anchor+w*1.6)
			frame_buckle(O,24.,19.,4.,HDWARE,3.)
			stamp=ID
			if not steel:boss(contour(s*2.4,.095),Vector3(s*.72,.0,-.694).normalized(),5.,STEEL_GREY)
		for j in [-1.,1.]:
			var a=s*(1.4+j*.48)
			stamp=Transform3D(Basis(Y,a)*Basis(X,-.216),contour(a,.161,18.7))
			trim(O,67.,45.,"343635" if not steel else "624e3b",LINER,11.,1.91,12.,3)
			stamp=ID
	if style!=MOTO:
		var cup=[]
		var widths=[]
		for j in range(-8,9):
			var t=j/8.
			var a=t*1.267
			cup.append(Vector3(61.85*sin(a),-132.+31.*pow(t,2.),77.-16.*pow(t,2.)))
			widths.append(16.+11.*(1.-smoothstep(.0,.86,absf(t))))
		tape(cup,widths,Z,tone,skin,4.1)
		stamp=Transform3D(Basis(Y,-1.173)*Basis(Z,.874),cup[2]+Vector3(-1.,-1.,3.))
		trim(O,25.,19.,HDWARE,MOULD,5.,1.,4.,1)
		trim(Z*2.35,12.,11.,BURNT,RUB,2.,.47,2.,1)
		stamp=ID

func mount_plate():
	# Octagonal brow bridge, three recessed lugs and side rails.
	stamp=Transform3D(Basis(X,-.469),Vector3(0,71,131))
	sheet([[-23.,-22.],[-33.,-9.],[-26.,21.],[-15.,28.],[15.,28.],[26.,21.],[33.,-9.],[23.,-22.]],-8.,.0,HDWARE,MOULD,2.)
	trim(Z*3.,35.,34.,INSET,RUB,7.,1.1,3.)
	for s in [-1.,1.]:
		trim(Vector3(s*14.,.0,8.),4.,30.,"666960",MOULD,6.,.56,1.65,1)
		boss(Vector3(s*19.,16.,.6),Z,3.3,STEEL_GREY)
		boss(Vector3(s*23.,-9.,.6),Z,3.,STEEL_GREY)
	for s in [-1.,1.]:trim(Vector3(.0,s*12.6,8.),24.,4.,HDWARE,MOULD,7.5,.5,1.61,1)
	trim(Vector3(.0,4.,7.),16.,4.,FAWN,MOULD,2.4,.43,1.,1)
	stamp=ID
	for s in [-1.,1.]:
		var path=[]
		for j in 11:
			var a=s*(.83+.142*j)
			path.append(contour(a,.162, -4.7))
		tape(path,20.,Y*s,INSET,MOULD,7.)
		welt(path,3.59,"696a59",MOULD,7)
		for j in [0,2,4,6,8,10]:
			var a=s*(.83+.142*j)
			var n=Vector3(sin(a),.0,cos(a))
			if j in [0,10]:boss(path[j]+n*4.,n,5.,STEEL_GREY)
			else:
				stamp=Transform3D(Basis(Y,a),path[j]+n*3.9)
				trim(O,7.,18.5,"51564b",MOULD,6.2,.67,2.,1)
				stamp=ID
		stamp=Transform3D(Basis(Y,s*1.575)*Basis(X,-.463),contour(s*1.57,.332,-3.))
		trim(O,71.,36.,"43483d",LOOP,6.,1.4,8.,3)
		badge(Z*4.,46.,22.,6 if s<0. else 11)
		stamp=ID
		var strap=[]
		var span_=[]
		for j in 15:
			var a=s*(.558+.138*j)
			var t=.322+.33*sin(j*PI/14.)
			strap.append(contour(a,t,-1.06))
			span_.append(slope(a,t).cross(spine_guide(a,t)))
		tape(strap,23.,span_,"404632",LOOP,1.55)
		welt(strap,1.67,"66684e",PIPING,5)
	stamp=Transform3D(Basis(Y,PI)*Basis(X,-.31),contour(PI,.247,-2.6))
	badge(O,49.,18.,4)
	stamp=ID
func spine_guide(a,t):
	return (contour(a+.02,t)-contour(a-.02,t)).normalized()

func parade():
	for s in [-1.,1.]:
		for b in [.629,1.767,2.418]:
			var a=s*b
			boss(contour(a,.172),slope(a,.172),5.62,"696f54",10)
		var a=s*1.42
		stamp=Transform3D(Basis(Y,a)*Basis(X,-.215),contour(a,.279,-1.9))
		roll(O,Z,[[.0,6.],[1.,6.,DRAB,FILM],[3.1,4.3,DRAB,FILM],[3.3,2.5,"535544",FILM],[.4,2.5,INSET,RUB],[.4,.0,INSET,RUB]],12)
		stamp=ID
	var marks=[]
	for i in N+1:marks.append(contour(i*TAU/N,.003,-1.3)-Y*1.4)
	welt(marks,2.13,"70765b",FILM,5)
	stamp=Transform3D(Basis(Y,PI)*Basis(X,-.29),contour(PI,.27,-.8))
	badge(O,36.,14.,6)
	stamp=ID

func police():
	stamp=Transform3D(Basis(X,-.305),contour(0.,.28,-3.5))
	badge(O,76.,18.,0)
	stamp=ID
	for s in [-1.,1.]:
		var o=Vector3(111.4*s,11.,51.)
		var u=X*s
		roll(o,u,[[-12.,21.],[4.,21.,INSET,RUB],[6.,18.2,HDWARE,MOULD],[6.,13.,HDWARE,MOULD],[9.,12.,BUCKLE,STUD],[10.,.0,BUCKLE,STUD]],22)
		screw(o+u*10.,u,6.2,STEEL_GREY,-.3,true)
		stamp=Transform3D(Basis(Y,1.742*s),contour(s*1.742,.20,-1.65))
		trim(O,45.,70.,INSET,MOULD,4.6,1.74,7.,3)
		trim(Z*2.9,37.,60.,HDWARE,MOULD,3.7,.76,6.,2)
		for j in 5:
			plane(Vector3(.0,-16.+j*8.,4.98),X*22.,-Y*3.,INSET,VENT)
		stamp=ID
	var rim=[]
	for i in range(-15,16):rim.append(visor_point(i/15.,.0))
	welt(rim,5.4,BUCKLE,RUB,6)
	close_piece("Body")
	begin()
	for i in range(-15,15):
		var a=i/15.
		var b=(i+1.)/15.
		for k in 5:
			var t=k/5.;var h=(k+1.)/5.
			var na=visor_normal(a);var nb=visor_normal(b)
			smooth_panel(visor_point(a,t),visor_point(b,t),visor_point(b,h),visor_point(a,h),na,nb,nb,na,WHITE,LENS)
	close_piece("Vizor")
func visor_point(f,t):
	var c=cos(f*1.279)
	return Vector3(sin(f*1.279)*(126.+t*3.),27.+9.*c-t*(126.+34.*c-29.*pow(absf(f),5.)),15.+c*(145.+t*19.))
func visor_normal(f):
	return Vector3(sin(f*1.279),.108,cos(f*1.279)).normalized()

func ride():
	var peak=[]
	var lip=[]
	for i in range(-9,10):
		var f=i/9.
		peak.append(contour(f*.982,.069,-2.))
		lip.append(Vector3(f*119.,59.-23.*pow(absf(f),2.),231.-134.*pow(absf(f),2.8)))
		if i> -9:
			var color=FOG if i in [-6,-5,6,7] else LACER if i in [-4,5] else MARINE
			var a=peak[-2];var b=peak[-1];var c=lip[-1];var d=lip[-2]
			quad(a,b,c,d,Y,color,FILM)
			quad(a-Y*4.,b-Y*4.,c-Y*4.,d-Y*4.,-Y,INSET,MOULD)
			quad(d,c,c-Y*4.,d-Y*4.,Z,ROCK,RUB)
	# Hollow jaw bridge and ventilation at the tip. The eyes stay open.
	var bridge_=[]
	for j in range(-14,15):
		var a=j*1.51/14.
		var sn=sin(a)
		var c=cos(a)
		var out=Vector3(sn,.0,c)
		var k=1.-smoothstep(.51,.996,absf(sn))
		var z=151.*c+35.*pow(c,9.)
		var p=Vector3(sn*122.,-71.+11.*c,z)
		var top=p+Y*(24.+9.*pow(c,13.)+35.*(1.-k))
		var lower=p-Y*(40.+18.*c)-Z*14.*c
		var band=top.lerp(lower,.61)+out*6.
		var row=[top-out*7.,top,top.lerp(band,.72),band,lower,lower-out*6.,top-out*7.]
		if j> -14:
			for h in 6:
				var d=[Y,out,out,out,-Y,-out][h]
				var dye=[INSET,FOG,LACER,MARINE,INSET,ROCK][h]
				quad(bridge_[h],bridge_[h+1],row[h+1],row[h],d,dye,FILM if h in [1,2,3] else RUB)
		bridge_=row
	stamp=Transform3D(Basis(X,.142),Vector3(.0,-69.,187.))
	trim(O,61.,48.,INSET,RUB,11.,1.8,12.,3)
	trim(Z*5.,54.,40.,HDWARE,MOULD,4.,.9,10.,3)
	trim(Z*7.,46.,33.,INSET,VENT,1.5,.43,7.,2)
	for k in range(-2,3):trim(X*k*8.+Z*8.,3.,32.,ROCK,RUB,4.,.4,1.12,1)
	stamp=Transform3D(Basis(X,-.29),contour(.0,.232,-1.8))
	badge(O,65.,26.,10)
	stamp=ID
	for s in [-1.,1.]:
		stamp=Transform3D(Basis(Y,s*1.578)*Basis(X,-.21),contour(s*1.56,.326,-2.7))
		badge(O,68.,52.,9)
		stamp=ID
		var panel=[]
		for j in 9:panel.append(contour(s*(1.34+.256*j),.146,-2.1))
		tape(panel,24.,Y*s,FOG,FILM,3.)
		stamp=Transform3D(Basis(Y,s*1.39),Vector3(118.*s,-30.,24.))
		trim(O,47.,57.,GREASE,RUB,11.,2.,11.,3)
		trim(Z*5.5,36.,45.,HDWARE,MOULD,5.,1.6,6.,2)
		for k in 4:
			plane(Vector3(0.,-12.+k*8.,8.2),X*23.,-Y*3.8,INSET,VENT)
		stamp=ID
		boss(contour(s*1.17,.074),slope(s*1.17,.074),5.,STEEL_GREY)

func firehouse():
	# A raised comb, a rolled flared skirt, and a flexible neck curtain.
	var seam=[]
	for i in range(-11,9):
		var a=PI if i<0 else .0
		var t=1.-absf(i)/13.
		var q=contour(a,t)
		seam.append(q+slope(a,t)*smoothstep(.15,.59,t)*(8.+10.*t))
	tape(seam,24.,X,hull,FILM,23.)
	welt(seam,3.2,"dbb365",FILM,7)
	for s in [-1.,1.]:
		var path=[]
		for j in 13:
			var x=s*(.7+j*.154)
			path.append(contour(x,.167,-2.7))
		tape(path,14.,Y*s,"efe3c3",REFLECT,2.)
		boss(contour(s*1.64,.222),slope(s*1.64,.222),7.,HDWARE)
	var old=[]
	for j in range(-10,11):
		var a=PI+j*.175
		var radial=Vector3(sin(a),.0,cos(a))
		var top=contour(a,.044,18.)
		var bottom=top-Y*(65.+69.*smoothstep(-.114,.96,-cos(a)))+radial*(11.+4.5*sin(3.*j))
		var row=[top,top.lerp(bottom,.76),top.lerp(bottom,.873),bottom]
		if old:
			for k in 3:
				quad(old[k],old[k+1],row[k+1],row[k],radial,FOG if k==1 else ROCK,REFLECT if k==1 else WEAVE)
				quad(old[k],old[k+1],row[k+1],row[k],-radial,INSET,WEAVE)
		old=row
	stamp=Transform3D(Basis(X,-.353),contour(.0,.257,-5.))
	badge(O,50.,49.,8)
	stamp=ID
