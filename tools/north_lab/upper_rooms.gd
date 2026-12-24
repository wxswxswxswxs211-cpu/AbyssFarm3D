extends RefCounted

# East flat, upstairs at No. 14. Coordinates are relative to the front door.
# Keep the tabletop and its pickup point tied to the same height.
const FLOOR=3.2
const GAUZE=Vector3(3.86,4.021,-10.95)
const MEDS=Vector3(9.35,3.981,-11.05)
const PANTS=Vector3(10.61,3.955,-9.26)
const SCISSORS=Vector3(7.82,4.032,-3.85)
const CLOTH=Vector3(4.15,4.076,-1.38)
const FABRIC=preload("res://watch_room.gd")
const WASH="c6beaa"
const FADED="57756f"
const WALNUT="694931"
const OAK="855e42"
const IRON="343c39"
const OCHRE="b69268"
const FLEECE="d1cbb8"
const RED="914633"

static func build(f):
	_divide(f)
	_foyer(f)
	_sleeping(f)
	_workroom(f)

static func _divide(f):
	# East bedroom, south sewing room. The north hall stays clear for the
	# entry door to swing all the way against the west wall of the flat.
	var b=f.b
	for span in [[2.285,4.75],[6.55,11.8]]:
		var x=(span[0]+span[1])*.5
		var w=span[1]-span[0]
		f.panel(x,4.77,-6.35,w,3.14,.166,WASH)
		b.piece(x,3.84,-6.35,w,1.28,.18,FADED,"plaster")
		b.piece(x,4.48,-6.35,w,.048,.193,IRON,"wood")
		b.piece(x,3.28,-6.35,w,.16,.216,WALNUT,"wood")
	for span in [[-11.8,-9.8],[-8.,-6.433]]:
		var z=(span[0]+span[1])*.5
		var d=span[1]-span[0]
		f.panel(7.45,4.77,z,.166,3.14,d,WASH)
		b.piece(7.45,3.84,z,.18,1.28,d,FADED,"plaster")
		b.piece(7.45,4.48,z,.193,.048,d,IRON,"wood")
		b.piece(7.45,3.28,z,.216,.16,d,WALNUT,"wood")
	f.panel(5.65,5.925,-6.35,1.8,.83,.166,WASH)
	f.panel(7.45,5.925,-8.9,.166,.83,1.8,WASH)
	for s in [-1.,1.]:
		b.piece(5.65+s*.944,4.36,-6.35,.088,2.32,.245,OAK,"wood")
		b.piece(7.45,4.36,-8.9+s*.944,.245,2.32,.088,OAK,"wood")
	b.piece(5.65,5.55,-6.35,1.975,.102,.241,OAK,"wood")
	b.piece(7.45,5.55,-8.9,.241,.102,1.975,OAK,"wood")

static func _drawers(f,x,top,z,w,d,face):
	var b=f.b
	var h=top-FLOOR-.056
	f.panel(x,FLOOR+h*.5,z,w,h,d,WALNUT,"wood")
	f.panel(x,top-.028,z,w+.088,.056,d+.053,OAK,"wood")
	for i in 3:
		var y=FLOOR+h*(i+.5)/3.
		b.piece(x,y,z+face*(d*.5+.015),w-.081,h/3.-.029,.036,OAK,"wood")
		for side in [-1.,1.]:
			b.piece(x+w*.265*side,y,z+face*(d*.5+.046),.163,.04,.047,IRON)

static func _foyer(f):
	var b=f.b
	_drawers(f,4.05,GAUZE.y-.001,-11.16,2.63,.83,1.)
	f.prop("Bottles",3.09,-11.27,.274,4.021,.17)
	# Scratched enamel first aid tin, opened beside the bandage.
	b.piece(4.476,4.098,-11.195,.493,.154,.327,FLEECE)
	b.piece(4.476,4.175,-11.195,.441,.012,.293,IRON)
	b.piece(4.476,4.329,-11.386,.493,.338,.03,FLEECE,"steel",-.18)
	for wh in [[.169,.056],[.056,.169]]:
		b.piece(4.476,4.329,-11.366,wh[0],wh[1],.012,RED,"steel",-.18)
	f.prop("Metal_cabinet_1",6.32,-11.13,1.816,FLOOR,0.,true)
	f.prop("GarbageBag",6.915,-10.278,.582,FLOOR,.35,true)
	f.prop("wall_clock",3.727,-6.521,.418,5.377,PI)
	b.piece(5.2,6.247,-8.92,1.21,.119,.238,IRON)
	b.piece(5.2,6.171,-8.92,1.12,.053,.112,b.LIGHT,"")
	f.glow(5.2,5.923,-8.92,1.59,5.23,"c2d4cc")

static func _sleeping(f):
	var b=f.b
	_drawers(f,8.994,MEDS.y-.001,-11.201,1.937,.805,1.)
	f.prop("circular_desklamp",8.385,-11.225,.444,3.981,.13)
	f.prop("mug",8.918,-11.356,.106,3.981,.17)
	f.glow(8.556,4.295,-11.11,1.06,2.18,"ffb062")
	# Narrow daybed and a hand-pieced quilt beside the radiator.
	f.panel(10.924,3.427,-9.955,1.337,.454,2.647,WALNUT,"wood")
	f.panel(10.924,3.688,-11.28,1.403,.976,.103,OAK,"wood")
	b.piece(10.924,3.753,-9.917,1.327,.198,2.559,FLEECE,"cloth")
	b.piece(10.924,3.936,-10.848,1.027,.167,.49,FLEECE,"cloth",.09)
	b.piece(10.924,3.897,-9.548,1.376,.103,1.841,RED,"cloth")
	var quilt=FABRIC._fabric(b.shell,_quilt(),Vector2(1.365,1.826),Vector3(10.924,3.952,-9.548))
	quilt.rotation.x=-PI*.5
	var mat=FABRIC._fabric(b.shell,FABRIC._rug(),Vector2(1.438,2.446),Vector3(9.192,3.212,-8.933))
	mat.rotation=Vector3(-PI*.5,-.036,0.)
	f.prop("armchair_red",10.88,-7.424,.924,FLOOR,-2.32,true)
	f.prop("books",10.091,-7.027,.351,FLOOR,-.29)
	b.piece(9.91,6.182,-8.726,.067,.316,.068,IRON)
	b.piece(9.91,5.956,-8.726,.468,.173,.468,FADED)
	b.piece(9.91,5.85,-8.726,.362,.051,.36,b.LIGHT,"")
	f.glow(9.91,5.655,-8.726,1.21,4.69,"ffdab9")

static func _quilt():
	# Stitched diamonds with faded red, mustard and blue-green remnants.
	var img=Image.create(64,96,false,Image.FORMAT_RGB8)
	var cloth=[Color(RED),Color("48575a"),Color(OCHRE),Color("874432"),Color(FLEECE)]
	var rng=RandomNumberGenerator.new()
	rng.seed=1404
	for y in 96:
		for x in 64:
			var u=x%16
			var v=y%16
			var idx=(x>>4)*3+(y>>4)
			if abs(u-8)+abs(v-8)<=7:idx+=2
			if u==0 or v==0 or x==63 or y==95:idx=4
			img.set_pixel(x,y,cloth[idx%5].darkened(rng.randf_range(.02,.26)))
	return img

static func _workroom(f):
	var b=f.b
	_drawers(f,4.16,CLOTH.y-.001,-1.145,2.857,.932,-1.)
	for j in 3:
		b.piece(3.281,4.112+j*.075,-1.159,.73-.032*j,.072,.559,[FADED,FLEECE,RED][j],"cloth")
	f.prop("paper_stack",5.132,-1.227,.047,4.076,.09)
	# Long cutting table and the cast-iron treadle set into its far half.
	var top=SCISSORS.y-.002
	for x in [7.76,8.983]:
		for z in [-2.408,-4.991]:
			b.piece(x,3.587,z,.099,.774,.096,WALNUT,"wood")
		b.piece(x,3.392,-3.699,.091,.093,2.63,WALNUT,"wood")
	b.piece(8.37,top-.038,-3.7,1.58,.076,2.937,OAK,"wood")
	b.solid(8.37,3.615,-3.7,1.58,.83,2.937,"wood")
	b.piece(8.39,top+.008,-4.78,.989,.013,.57,FLEECE,"cloth")
	for j in 10:b.piece(8.311,top+.016,-5.006+j*.049,.597-.011*j,.005,.012,WALNUT,"cloth",0.)
	_machine(b,top)
	f.prop("circular_desklamp",8.596,-2.563,.502,top,.85)
	f.glow(8.37,4.455,-2.745,1.19,2.59,"ffc486")
	f.prop("conference_chair",9.887,-3.666,.991,FLOOR,-1.828,true)
	f.prop("book_case",11.326,-4.779,1.91,FLOOR,-PI*.5,true)
	f.prop("Box_wood",11.018,-1.312,.672,FLOOR,-.082,true)
	f.prop("Bags_1",11.018,-1.312,.503,FLOOR+.674,.2)
	# Bolts of fabric left on a shallow timber rack and a hanging sample.
	for x in [2.675,4.111]:b.piece(x,4.31,-5.977,.073,2.22,.636,WALNUT,"wood")
	for i in 5:
		var y=3.325+.509*i
		b.piece(3.393,y,-5.977,1.518,.073,.638,OAK,"wood")
		if i==4:break
		for j in 3:
			if i==2 and j==1:continue
			var x=2.951+j*.435
			var cloth=[RED,FADED,OCHRE,FLEECE][(i+j)%4]
			for k in 4:b.piece(x,y+.241,-5.921,.374,.16,.624,cloth,"cloth",0.,k*PI*.25)
			b.piece(x,y+.241,-5.6,.071,.069,.032,WALNUT,"wood")
	b.solid(3.393,4.31,-5.977,1.518,2.22,.642,"wood")
	var sample=FABRIC._fabric(b.shell,FABRIC._rug(),Vector2(1.83,2.537),Vector3(9.848,4.793,-6.239))
	sample.rotation.z=PI*.5
	b.piece(9.848,5.728,-6.197,2.741,.052,.077,OAK,"wood")
	b.piece(6.284,6.253,-3.479,1.239,.12,.259,IRON)
	b.piece(6.284,6.177,-3.479,1.157,.045,.131,b.LIGHT,"")
	f.glow(6.284,5.91,-3.479,1.71,5.531,"ffe1ae")

static func _machine(b,y):
	# Low-poly gooseneck arm, brass plate, presser foot and a spoked handwheel.
	b.piece(8.407,y+.027,-3.618,.455,.052,1.008,IRON)
	b.piece(8.407,y+.058,-3.823,.296,.012,.363,OCHRE)
	b.piece(8.407,y+.218,-3.322,.218,.361,.203,IRON)
	b.piece(8.407,y+.392,-3.559,.154,.136,.651,IRON)
	b.piece(8.407,y+.351,-3.847,.177,.222,.125,IRON)
	b.piece(8.407,y+.151,-3.847,.021,.171,.022,FLEECE)
	b.piece(8.407,y+.077,-3.847,.071,.022,.082,IRON)
	b.piece(8.321,y+.397,-3.575,.026,.025,.32,OCHRE)
	b.piece(8.407,y+.514,-3.658,.073,.103,.074,RED,"cloth")
	b.piece(8.407,y+.516,-3.658,.022,.152,.021,OCHRE)
	for i in 12:
		var a=i*PI/6.
		b.piece(8.407,y+.369+.139*cos(a),-3.124+.139*sin(a),.079,.032,.078,IRON,"steel",a)
		if i<3:b.piece(8.407,y+.369,-3.124,.022,.281,.02,OCHRE,"steel",a*2.)
	b.piece(8.407,y+.369,-3.18,.058,.058,.185,IRON)
