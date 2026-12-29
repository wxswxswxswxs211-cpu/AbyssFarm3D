extends "res://cutlery.gd"

const EXTRA=["lug","tool_baseball_bat","tool_fire_axe","hengdao"]
func long_set(z,fallback,bake=true):
	mount(z,fallback)
	for key in EXTRA:
		match key:
			"lug":wheel_key()
			"tool_baseball_bat":slugger()
			"tool_fire_axe":fire_pick()
			"hengdao":ring_sabre()
		finish(z,key,bake)

# Six-sided recessed socket. Continue the circular outer ring into
# six planar faces and a dark stop at the bottom of the recess.
func socket(o):
	var prev=[]
	var face=Vector3.ZERO
	for i in 25:
		var j=i%24
		var a=Vector3(.0,cos(TAU*j/24.),sin(TAU*j/24.))
		var apothem=10.4/cos((j%4-2)*TAU/24.)
		var ring=[o+a*19.96-X*1.53,o+a*18.21,o+a*(apothem+1.87),o+a*apothem-X*1.93,o+a*apothem-X*23.1]
		if i:
			var d=(a+face).normalized()
			for k in 4:
				var normal=[X+d,X,X-d,-d][k]
				quad(prev[k],ring[k],ring[k+1],prev[k+1],normal,[BRIGHT,BLADE,POLISH,STEEL][k],METAL)
			facet(prev[4],ring[4],o-X*23.1,O3,U3,V3,X,Color(OX),OXIDE)
		prev=ring
		face=a

func wheel_key():
	start(517.)
	var rows=[[.0,.0],[.0,16.13,EBONY],[1.94,19.,OX],[6.,19.,NAVY],[8.65,18.21,OX],
		[11.,17.64,"383e42"],[13.17,17.41,OX],[14.41,16.72,EBONY],[16.,17.41,NAVY]]
	for j in 7:
		var y=22.+j*22.
		var r=16.5+cos(j*.87)*1.08
		rows.append_array([[y,r,"26383e"],[y+9.2,r-.23,"31464d",BARK],[y+11.,r-.6,NAVY],
			[y+12.,r-1.67,"1c2327"],[y+15.2,r-1.69,EBONY],[y+16.64,r-.4,"243238"]])
	rows.append_array([[177.,17.16,"2e4349"],[182.,17.85,NAVY],[185.,17.97,OX],
		[186.,17.97,"946e34",GOLD],[191.,17.46,"c79c59",GOLD],[194.,16.12,ANCHOR,GOLD],
		[196.,12.94,OX,METAL],[196.,11.51,BLADE,METAL],[201.,11.49,POLISH,METAL],
		[202.,11.,STEEL,METAL],[204.,11.,STEEL,METAL],[205.,11.43,BLADE,METAL],
		[451.,11.43,BLADE,PLATE],[468.5,11.43,"b1b6b8",METAL]])
	roll(O,Y,rows,16,TIRE)
	# Bent bar, tangents continuous at both ends.
	var prev=[]
	var vectors=[]
	for j in 9:
		var angle=PI*.5*j/8.
		var side=X.rotated(Z,-angle)
		var c=Vector3(28.5,468.5,.0)-side*28.5
		var ring=[]
		var basis=[]
		for i in 16:
			var r=side*cos(TAU*i/16.)+Z*sin(TAU*i/16.)
			ring.append(c+r*11.43)
			basis.append(r)
		if j:
			for i in 16:
				smooth_panel(prev[i-1],prev[i],ring[i],ring[i-1],vectors[i-1],vectors[i],basis[i],basis[i-1],BLADE,METAL)
		prev=ring;vectors=basis
	var head=Y*497.
	roll(head,X,[[28.5,11.43],[72.,11.43,BLADE],[78.,12.,POLISH],[85.,14.3,STEEL],[91.63,19.91,SILVER],
		[93.,20.,POLISH],[96.,20.,OX],[96.1,19.2,NAVY],[100.,19.2,STEEL],
		[100.41,20.,BLADE],[118.,20.,SILVER,HONE],[120.47,19.96,POLISH]],24)
	socket(head+X*122.)
	for s in [-1.,1.]:
		round_box(Vector3(.0,252.,10.98*s),Vector3(10.,73.,1.03),2.1,"929998",METAL,.22)
		punch(Vector3(.0,252.,11.6*s),Y*67.,X*s*9.6,8,STEEL)
		punch(Vector3(109.,497.,20.11*s),Y*9.,X*s*5.,17,STEEL)

func ribbon(rows,turns,width,thickness,material,color):
	# Narrow helical edge stitched over a tapered wrap. The seam rides
	# the changing radius of the grip so there are no free-floating rings.
	var prev=[]
	var ray=Vector3.ZERO
	var steps=turns*16
	for i in steps+1:
		var t=float(i)/steps
		var a=t*turns*TAU
		var b=Vector3(cos(a),0.,sin(a))
		var low=rows[0][0]
		var high=rows[-1][0]
		var y=lerpf(low,high,t)
		var j=1
		while j<rows.size()-1 and rows[j][0]<y:j+=1
		var u=rows[j-1];var v=rows[j]
		var f=inverse_lerp(u[0],v[0],y)
		var center=Vector3(lerpf(u[1],v[1],f),y,.0)
		var rx=lerpf(u[2],v[2],f)
		var rz=lerpf(u[3],v[3],f)
		var p=center+Vector3(b.x*rx,.0,b.z*rz)
		var here=[p-Y*width*.5,p+b*thickness,p+Y*width*.5]
		if i>0:
			for k in 2:
				quad(prev[k],prev[k+1],here[k+1],here[k],ray+b+Y*(k*2.-1.)*.46,color,material)
		prev=here;ray=b

# A label conformed to the cylinder, as a succession of keepsake stamps.
func curve_mark(y,r,wx,h,mark,ink,sign_=1.):
	var u=(mark%2+.004)*.5
	var v=(mark/2+.012)/12.
	for j in 10:
		var a=(j/10.-.5)*h/r
		var b=((j+1)/10.-.5)*h/r
		var f=Z.rotated(Y,a)*sign_
		var t=Z.rotated(Y,b)*sign_
		var p=Y*y+f*r
		var q=Y*y+t*r
		quad(p-Y*wx*.5,p+Y*wx*.5,q+Y*wx*.5,q-Y*wx*.5,f+t,ink,17,u,v+j*.0976/12.,u+.496,v+(j+1)*.0976/12.)

func slugger():
	start(824.)
	roll(O,Y,[[.0,.0],[.0,20.6,OIL,SAWN],[2.9,24.18,SADDLE],[5.9,25.47,"825338"],
		[10.7,25.47,"764d31"],[13.64,24.18,"925b3c"],[17.91,16.43,SADDLE],[20.13,14.12,OIL],
		[24.,14.,NAVY,TIRE],[28.,15.59,OX,HIDE],[33.,15.53,GRIP,TIRE],[85.,14.63,"302c2a",HIDE],
		[149.,14.33,"332c2b",HIDE],[216.,15.12,"302b29",HIDE],[245.,15.81,GRIP,TIRE],
		[248.3,16.16,"292626",TIRE],[256.,16.16,NAVY,TIRE],[258.3,15.26,OX,TIRE],
		[267.,14.84,"ab7852"],[327.,15.44,"a87956"],[389.,17.62,"b98356"],[469.,20.84,"b9845a"],
		[530.,25.62,"b37c55"],[585.,30.01,"ad7955"],[625.,32.83,"b58159"],
		[635.,33.11,"a06d46"],[639.,33.24,"5d3022",PAINT],[644.,33.26,"ba865b"],
		[651.,33.3,"6a3428",PAINT],[655.,33.39,"ac7953"],[671.,33.86,"704530"],
		[735.,34.61,"804c35"],[794.,34.6,"794932"],[804.,34.24,"885739"],
		[813.,32.58,"74452e"],[818.,29.8,"734428"],[822.,24.91,"815138"],
		[824.,20.21,"906344"],[824.,16.18,OIL,SAWN],[818.,14.95,"75492d",SAWN],
		[817.,11.42,"5e3925",SAWN],[816.,.0,"45271c",SAWN]],20,GRAIN)
	ribbon([[33.,.0,15.52,15.52],[85.,.0,14.61,14.61],[149.,.0,14.31,14.31],[216.,.0,15.1,15.1],
		[242.,.0,15.77,15.77]],12,3.24,.61,TIRE,"191817")
	for s in [-1.,1.]:
		curve_mark(733.,35.11,111.,46.,18,"dfc797",s)
		curve_mark(573.,31.42,43.,13.,11,"42251c",s)

# Eye, beard, polished bit and tapered pick are one forged cheek from
# the cutting edge on -X to the spike on +X, with a curved edge profile.
func poll():
	var rows=[
		[-147.,641.,803.,.51,7.82,"e2e1d7",EDGE],
		[-143.,644.,801.,1.48,7.25,BRIGHT,EDGE],
		[-125.,659.,794.,5.36,5.75,"afb6b6",HONE],
		[-121.51,662.,792.,5.96,5.1,"676c68",METAL],
		[-118.66,663.,791.6,6.45,4.8,"6a2a22",DULL],
		[-98.,679.,785.,8.69,2.41,"923426",PAINT],
		[-82.,687.,781.2,10.25,1.41,"95382b",PAINT],
		[-61.71,691.,778.4,12.64,.0,"9a3827",PAINT],
		[-42.,691.2,778.1,18.65,.0,"903225",PAINT],
		[-34.,689.4,778.,21.21,.0,"903225",PAINT],
		[-24.,688.,778.,23.59,.0,"9c3829",PAINT],
		[-7.86,686.43,778.,24.02,.0,"923225",PAINT],
		[5.76,688.1,778.,21.56,.0,"8d3223",PAINT],
		[19.76,694.,777.42,16.81,.0,"8a3426",PAINT],
		[33.,705.,771.62,15.09,.0,"923629",PAINT],
		[61.,712.,761.14,12.43,.0,"893228",PAINT],
		[90.,713.32,750.09,10.19,.0,"87312a",PAINT],
		[108.,713.,742.33,8.6,.0,"843327",PAINT],
		[111.,712.74,740.61,8.27,.0,"4e4840",METAL],
		[128.,711.3,729.6,4.32,.0,"888b8a",HONE],
		[147.,709.,715.02,1.17,.0,"b0b4b4",HONE]]
	var prev=[]
	for row in rows:
		var ring=[]
		var h=row[2]-row[1]
		var w=row[3]
		for pair in [[.0,-.58],[.0,.58],[.046,1.],[.27,1.],[.55,1.],[.78,1.],[.959,1.],[1.,.54],[1.,-.54],[.959,-1.],[.78,-1.],[.55,-1.],[.27,-1.],[.046,-1.]]:
			var t=pair[0]
			var x=row[0]+row[4]*(pow(t*2.-1.,2.)-.96)
			ring.append(Vector3(x,row[1]+h*t,w*pair[1]))
		var c=Vector3(row[0],row[1]+.5*h,.0)
		for j in ring.size():
			if prev:
				edge_value=.14 if j in [0,2,7,9] else .0
				var normal=ring[j-1]+ring[j]-c*2.
				normal.x=.0
				if j in [3,4,5,6,10,11,12,13]:normal=Z*signf(normal.z)
				quad(prev[j-1],prev[j],ring[j],ring[j-1],normal,row[5],row[6])
				edge_value=.0
			if row==rows[0] or row==rows[-1]:
				facet(c,ring[j-1],ring[j],O3,U3,V3,X*signf(row[0]),Color(SILVER),EDGE)
		prev=ring

func fire_pick():
	start(805.)
	# The right palm stays on -21,118. Support slides along the clear
	# centre section. A slight crook leads into the wedged axe head.
	grip([[.0,-49.,-12.,-10.,10.],[4.,-54.,-8.,-14.21,14.21],
		[14.,-54.,-7.,-15.47,15.47],[26.,-49.34,-6.,-15.7,15.7],
		[38.,-45.2,-5.,-15.69,15.69],[47.,-41.9,-4.6,-15.1,15.1],
		[60.,-40.8,-3.1,-14.64,14.64,"72462f"],[128.,-38.72,-2.66,-14.1,14.1],
		[217.,-36.62,-.32,-14.18,14.18],[320.,-33.8,.9,-13.53,13.53],
		[421.,-32.,2.41,-13.45,13.45],[521.,-29.96,6.3,-14.09,14.09],
		[573.,-29.69,9.82,-15.6,15.6],[620.,-34.41,9.43,-16.11,16.11],
		[675.,-38.17,9.11,-17.94,17.94],[721.,-35.66,6.35,-15.24,15.24],
		[776.,-33.42,5.3,-15.85,15.85],[782.14,-32.72,4.57,-15.22,15.22],
		[785.,-30.12,2.31,-13.11,13.11,"9f7a4b",SAWN]],"ab7044",GRAIN,.839,20)
	grip([[43.,-45.2,-3.1,-16.,16.],[46.,-45.4,-2.9,-16.27,16.27],
		[62.,-43.,-2.,-15.98,15.98],[137.,-40.1,-1.,-15.48,15.48],[219.,-38.,1.,-15.67,15.67],
		[224.,-37.9,1.34,-15.64,15.64],[229.,-37.44,.84,-15.17,15.17,OX]],"37312e",HIDE,.92,16)
	ribbon([[48.,-24.15,21.24,16.15],[62.,-22.5,20.46,15.99],[137.,-20.55,19.56,15.49],
		[220.,-18.52,19.56,15.71]],13,3.21,.68,TIRE,"221e1c")
	grip([[571.,-31.41,10.26,-16.42,16.42],[575.,-32.17,11.28,-17.11,17.11],
		[579.,-32.36,11.21,-17.35,17.35,POLISH,METAL],[584.,-32.2,11.45,-17.3,17.3],
		[620.,-36.7,11.98,-18.05,18.05],[668.,-39.64,11.87,-19.46,19.46],
		[674.,-40.21,11.62,-19.86,19.86,STEEL],[679.,-40.11,11.92,-19.31,19.31],[697.,-41.,12.24,-19.74,19.74]],"5a564c",METAL,.757)
	for s in [-1.,1.]:
		screw(Vector3(-13.1,603.,s*17.91),Z*s,4.44,"918a73",.34,false)
		screw(Vector3(-14.6,662.7,s*19.61),Z*s,4.4,"8e8d7d",-.6,false)
		# Darkened manufacturer strip recessed into the hickory.
		round_box(Vector3(-15.83,385.17,s*13.49),Vector3(12.2,78.,1.12),3.9,"744425",GRAIN,.39)
		punch(Vector3(-15.83,385.17,s*14.14),Y*69.5,X*s*10.91,22 if s>0. else 2,"37271b")
	poll()
	block(Vector3(-14.32,785.,.0),Vector3(27.43,.96,3.39),STEEL,METAL,Basis(Y,.079))
	for s in [-1.,1.]:
		var u=Vector3(1.,.0,s*.118)
		punch(Vector3(-89.,735.5,9.97*s),u*58.*s,-Y*31.62,12 if s>0. else 18,"dbbd88",true)

func ring_sabre():
	start(992.)
	# Narrow, full-length fuller and a short, asymmetric chisel point.
	bevel([[227.,-18.16,21.91,4.51],[247.,-18.53,22.,4.53],
		[272.,-18.1,21.97,4.38],[489.,-17.34,21.18,4.09],[711.,-16.69,20.14,3.8],
		[865.,-16.21,18.94,3.33],[925.,-15.6,17.95,3.2],[955.,-15.21,9.2,2.81],
		[961.,-15.08,5.5,2.44],[992.,-14.,-14.,.0]],"899295","c4d0d1",.702,false,true)
	# Ring pommel, inset carved shoulders and dark braided grip.
	bezel(Y*27.,Vector2(22.4,27.),Vector2(12.16,17.4),5.62,"b78b49",GOLD,28)
	bezel(Y*27.,Vector2(20.1,24.82),Vector2(17.54,22.13),5.94,"70512c",GOLD,24)
	grip([[43.,-12.,12.,-7.21,7.21],[48.,-16.9,16.9,-10.,10.],[51.,-18.3,18.3,-12.1,12.1],
		[56.,-18.3,18.3,-12.2,12.2,"7b522b"],[57.,-17.81,17.81,-11.91,11.91,"deac71"],
		[60.8,-17.31,17.31,-11.63,11.63],[62.,-15.66,15.66,-11.06,11.06]],"c79853",GOLD,.821,16)
	grip([[61.,-15.28,15.28,-11.,11.],[78.,-15.4,15.4,-11.4,11.4],
		[117.,-15.15,15.15,-11.66,11.66],[177.,-16.32,16.32,-11.87,11.87],
		[201.,-17.08,17.08,-12.1,12.1]],"222323",CORD,1.,16)
	var path=[[62.,.0,15.27,11.],[78.,.0,15.4,11.4],[117.,.0,15.15,11.66],[177.,.0,16.32,11.87],[200.,.0,17.,12.1]]
	ribbon(path,9,11.63,1.12,CORD,"343432")
	stamp=Transform3D(Basis(Y,PI),O)
	ribbon(path,9,11.63,1.24,CORD,"423832")
	stamp=ID
	grip([[198.8,-18.2,18.2,-13.3,13.3],[201.,-18.93,18.93,-13.81,13.81],
		[206.,-19.73,19.73,-14.51,14.51,"8b542b"],[208.,-21.38,21.38,-16.51,16.51],
		[211.,-26.,26.,-18.7,18.7,"594229"],[213.,-54.,54.,-24.27,24.27],
		[216.3,-58.,58.,-26.5,26.5,"76522d"],[218.62,-58.,58.,-26.5,26.5,"d2a263"],
		[220.41,-56.2,56.2,-25.,25.,"72502d"],[222.1,-47.48,47.48,-22.6,22.6],
		[224.,-25.44,25.44,-15.77,15.77,OX,METAL],[226.,-24.04,24.04,-12.14,12.14]],"b98c4e",GOLD,.61,24)
	grip([[225.3,-24.,25.,-11.31,11.31],[227.,-23.55,24.11,-11.06,11.06],[229.,-23.55,24.11,-11.07,11.07,"60422b"],
		[247.,-21.77,23.81,-9.2,9.2],[249.,-21.55,23.72,-9.11,9.11,"d6ac6e"],
		[251.,-21.,23.45,-8.79,8.79]],"98723d",GOLD,.42,20)
	for s in [-1.,1.]:
		punch(Vector3(2.13,294.,s*4.62),Y*59.,X*s*9.61,17,OX)
		screw(Vector3(.0,238.5,10.16*s),Z*s,4.54,"b99852",.68,false)
		for x in [-36.,36.]:
			screw(Vector3(x,216.94,s*24.06),Z*s,2.7,"cea666",.69,false)
