extends RefCounted

# Local coordinates from the ground-floor threshold. The walkable surfaces
# follow the same individual-tread physics as the shop's outside stairs.
const Y=3.2
const X=-1.12
const START=-5.05
const END=-10.05
const COUNT=16
const RISE=Y/COUNT
const RUN=(START-END)/COUNT
const HALF=.75
const GREEN="44605c"
const PAINT="b8b39d"
const RAIL="3d423c"
const WOOD="79513a"
const GATE=Vector3(2.2,Y,-8.9)

static func build(f):
	var up=new()
	up.slabs(f)
	up.steps(f)
	up.walls(f)
	up.details(f)

func slab(f,left,right,back,front):
	f.panel((left+right)*.5,Y-.076,(back+front)*.5,right-left,.152,front-back,"928b7c","concrete")

func slabs(f):
	# Deliberately leave the opening clear in both the mesh and collision.
	slab(f,-12.,X-HALF,END,START)
	slab(f,X+HALF,12.,END,START)
	slab(f,-12.,12.,START,0.)
	slab(f,-12.,12.,-12.,END)
	for z in [.037,-12.037]:
		f.b.piece(0,Y-.074,z,24.2,.146,.122,"8b7a69","concrete")
	for x in [-12.036,12.036]:
		f.b.piece(x,Y-.074,-6.,.124,.146,12.11,"8b7a69","concrete")

func steps(f):
	var b=f.b
	for i in COUNT:
		var h=(i+1)*RISE
		var z=START-i*RUN
		b.piece(X,h-.058,z-RUN*.5,HALF*2,.116,RUN,"999485","concrete")
		b.piece(X,h-.139,z-.044,HALF*2,.122,.088,"837e71","concrete")
		b.piece(X,h-.026,z+.002,HALF*2,.045,.018,"c5b89d","concrete")
		var tread=b.zone.collide(b.shell,Vector3(X,h-.057,z-RUN*.5),Vector3(HALF*2,.114,RUN))
		tread.set_meta("stairs",true)
		tread.set_meta("surface","stone")
	var theta=atan2(RISE,RUN)
	var length=Vector2(Y,START-END).length()
	var mz=(START+END)*.5
	# Concrete stringer, painted iron banisters and worn timber handrails.
	b.piece(X,Y*.5-.081,mz,HALF*2,.16,length,"7f7868","concrete",theta)
	for x in [X-HALF+.027,X+HALF-.027]:
		for i in COUNT:
			var z=START-(i+.5)*RUN
			var y=(i+1)*RISE
			b.piece(x,y+.465,z,.041,.998,.041,RAIL)
			b.piece(x,y+.048,z,.068,.074,.068,GREEN)
		b.piece(x,Y*.5+.539,mz,.041,.049,length,RAIL,"steel",theta)
		b.piece(x,Y*.5+1.027,mz,.084,.079,length,WOOD,"wood",theta)
		var guard=b.zone.collide(b.shell,Vector3(x,Y*.5+.47,mz),Vector3(.06,.895,length))
		guard.rotation.x=theta
		guard.set_meta("surface","metal")
	# Upper guard returns round the south end of the void.
	var east=X+HALF+.049
	for i in 17:
		b.piece(east,Y+.475,START-i*RUN,.049,.96,.049,GREEN)
	b.piece(east,Y+.482,mz,.049,.053,5.04,RAIL)
	b.piece(east,Y+.993,mz,.087,.078,5.156,WOOD,"wood")
	b.solid(east,Y+.501,mz,.076,1.002,5.03,"metal")
	for i in 7:
		b.piece(east-.288*i,Y+.475,START+.044,.05,.96,.049,GREEN)
	b.piece(-1.216,Y+.993,START+.044,1.855,.081,.093,WOOD,"wood")
	b.solid(-1.216,Y+.501,START+.044,1.85,1.002,.076,"metal")
	# Close the narrow gap at the left wall along the well.
	b.piece(X-HALF-.115,Y+.28,mz,.244,.56,5.03,GREEN,"plaster")
	b.solid(X-HALF-.115,Y+.28,mz,.24,.56,5.)

func walls(f):
	# Narrow hall windows at both ends. The east flat looks onto the yard.
	for z in [-11.9,-.1]:
		var start=-2.2
		for x in [0.,3.63,6.84,10.05]:
			var w=x-.94-start
			f.panel(start+w*.5,Y+1.57,z,w,3.14,.2,PAINT)
			f.panel(x,Y+.44,z,1.88,.88,.2,PAINT)
			f.panel(x,Y+2.825,z,1.88,.63,.2,PAINT)
			f.sash(x,z,x==6.84 and z> -1.,Y)
			start=x+.94
		f.panel((start+12.)*.5,Y+1.57,z,12.-start,3.14,.2,PAINT)
	f.panel(11.9,Y+1.57,-6.,.2,3.14,11.6,PAINT)
	for span in [[-11.8,-9.8],[-8.,-.2]]:
		var z=(span[0]+span[1])*.5
		var d=span[1]-span[0]
		f.panel(2.2,Y+1.57,z,.17,3.14,d,PAINT)
		wainscot(f,2.09,z,d)
	f.panel(2.2,Y+2.78,GATE.z,.17,.72,1.8,PAINT)
	wainscot(f,-2.17,-6.,11.6)
	for end in [-9.797,-8.003]:f.b.piece(2.2,Y+1.21,end,.265,2.42,.092,WOOD,"wood")
	f.b.piece(2.2,Y+2.44,GATE.z,.255,.105,1.89,WOOD,"wood")

func wainscot(f,x,z,d):
	f.b.piece(x,Y+.68,z,.056,1.36,d,GREEN,"plaster")
	for h in [.068,1.37]:f.b.piece(x,Y+h,z,.072,.092,d,RAIL,"wood")

func details(f):
	var b=f.b
	# The red landing number is visible from below between the two rails.
	b.piece(-1.542,4.92,-11.758,.845,.907,.072,"763927")
	b.sign_text("2",-1.542,4.92,-11.713,.721)
	b.piece(2.044,Y+1.71,-10.125,.076,.309,.43,WOOD,"wood")
	b.sign_text("04",1.998,Y+1.71,-10.125,.237,-PI*.5)
	b.piece(-2.076,Y+1.183,-2.56,.152,2.366,1.44,RAIL)
	b.piece(-1.993,Y+1.154,-2.56,.061,2.308,1.296,"704937","wood")
	b.sign_text("03",-1.951,Y+1.72,-2.56,.246,PI*.5)
	for s in [-1,1]:
		b.piece(-1.931,Y+.946,-2.56,.07,.165,1.63,WOOD,"wood",.62*s)
	# Radiator, pipework and the tenement's faded notice board.
	for i in 12:
		b.piece(-.638+.117*i,Y+.394,-.386,.086,.571,.18,"917962")
	for h in [.158,.634]:b.piece(.497,Y+h,-.39,2.54,.056,.066,"745336")
	b.piece(1.775,Y+1.57,-.39,.091,3.14,.091,"7c6451")
	b.piece(2.034,Y+1.652,-4.047,.077,1.214,1.98,WOOD,"wood")
	for i in 6:
		var y=Y+1.216+.413*(i%2)+.032*i
		var z=-4.702+floori(i/2)*.588
		b.piece(1.987,y,z,.025,.348,.423,"bfb68b" if i%2 else "d5cfc0","",.017*(i-3))
		for j in 3:b.piece(1.968,y+.087-j*.061,z,.016,.018,.331-j*.045,"554c3d","")
	for z in [-3.37,-9.04]:
		b.piece(.872,6.278,z,.423,.105,1.252,RAIL)
		b.piece(.872,6.204,z,.214,.078,1.142,b.LIGHT,"")
	f.glow(.872,5.94,-9.04,1.41,5.57,"ffd3a0")
	f.glow(.872,5.94,-3.37,1.06,4.26,"c4d8d7")
	f.glow(-1.22,3.49,-6.36,.86,3.7,"ffdea5")
