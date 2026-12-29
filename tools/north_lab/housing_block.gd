extends RefCounted

# The threshold is the local origin. The south pavement and the house share
# the same walking surface. The centre stair serves the east flat above.
const ENTRY=Vector3(-181.5,0.,-225.85)
const FOOD=ENTRY+Vector3(-7.9,.92,-5.31)
const BAG=ENTRY+Vector3(.85,.018,-6.5)
const CLOTHES=ENTRY+Vector3(4.18,.89,-10.98)
const SHOES=ENTRY+Vector3(7.45,.018,-9.35)
const KIT=ENTRY+Vector3(8.13,.55,-3.16)
const CREAM="c6beaa"
const TEAL="57756f"
const DARK="343c39"
const OAK="855e42"
const RUST="914633"
const SNOW="d0d6d0"
const FABRIC=preload("res://watch_room.gd")
# Reuse the ticket hall's material batches, wood/stone hit proxies and signs.
var b=preload("res://freight_hall.gd").new()
var glazing=StandardMaterial3D.new()

static func indoor(p:Vector3):
	var d=p-ENTRY
	if d.y>=6.34:return false
	if d.z>0.:return absf(d.x)<1.83 and d.z<1.9 and d.y<2.56
	return absf(d.x)<12. and d.z> -12.

static func build(line):
	var flat=new()
	flat.b.zone=line.z
	flat.b.finishes={"wood":"veneer","plaster":"lime","steel":"enamel","tile":"lino","concrete":"aggregate","cloth":"linen"}
	flat.b.shell=Node3D.new()
	flat.b.shell.name="House14"
	flat.b.shell.position=ENTRY
	line.z.add_child(flat.b.shell)
	flat.facade()
	flat.porch()
	flat.hallway()
	flat.kitchen()
	flat.sitting_room()
	flat.bedroom()
	preload("res://landing.gd").build(flat)
	preload("res://upper_rooms.gd").build(flat)
	flat.b.bake()

func prop(id,x,z,h,y=.014,rot=0.,solid=false):
	b.zone.fit(id,b.shell,Vector3(x,y,z),h,rot,solid)

func glow(x,y,z,power,radius,col):
	var lamp=b.zone.light(ENTRY+Vector3(x,y,z),power,radius,col)
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=44.
	lamp.distance_fade_length=10.

func tube(x,z,col):
	b.piece(x,3.035,z,1.16,.126,.273,DARK)
	b.piece(x,2.958,z,1.04,.065,.131,b.LIGHT,"")
	glow(x,2.69,z,1.64,5.55,col)

func panel(x,y,z,w,h,d,color,tile="plaster"):
	b.piece(x,y,z,w,h,d,color,tile)
	b.solid(x,y,z,w,h,d,"wood" if tile=="wood" else "stone")

func facade():
	# The top two storeys and the west flat on the second remain closed.
	b.piece(0,-.036,-6,24,.1,12,"a2957c","tile")
	panel(0,9.565,-6,24,6.45,12,CREAM,"concrete")
	panel(-7.1,4.77,-6,9.8,3.14,12,CREAM,"concrete")
	glazing.albedo_color=Color("a4b6b340")
	glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.roughness=.38
	b.parts[glazing]=[]
	panel(0,1.57,-11.9,1.8,3.14,.2,CREAM)
	panel(0,2.77,-.1,1.8,.74,.2,TEAL)
	for side in [-1.,1.]:
		panel(11.9*side,1.57,-6,.2,3.14,11.6,CREAM)
		window_wall(side,-.1)
		window_wall(side,-11.9)
		b.piece(6.48*side,.301,.049,11.07,.602,.038,"6d5246","brick")
		b.piece(11.998*side,1.565,-6,.054,3.14,12.06,TEAL,"plaster")
		b.piece(11.998*side,.301,-6,.098,.602,12.09,"6d5246","brick")
		# Exposed rainwater stacks and rusted steel brackets.
		for x in [1.96*side,11.64*side]:
			b.piece(x,6.544,.176,.128,12.875,.151,"77695a")
			for j in 8:b.piece(x,.64+j*1.6,.154,.16,.057,.27,DARK)
		for i in 3:
			var x=side*(3.63+i*3.21)
			for level in range(1,4):
				var y=level*3.2
				var lit=level==2 and i==0 and side<0
				if level!=1 or side<0:
					window(x,y,.093,lit)
					window(x,y,-12.052,false)
				if i==1:balcony(x,y,side)
			b.piece(x+1.598*side,7.96,.021,.048,9.55,.053,"7f776a","concrete")
	for level in range(1,4):
		b.piece(0,3.15+level*3.2,-6,24.2,.156,12.216,"867969","concrete")
		if level>1:window(0,level*3.2,.09,false)
	b.piece(0,12.854,-6,24.44,.176,12.5,DARK)
	b.piece(0,13.006,-6,24.53,.134,12.57,SNOW,"snow")
	for x in [-8.,-2.,5.]:
		b.piece(x,13.56,-6.7,1.67,1.11,.89,"a0765b","brick")
		b.piece(x,14.16,-6.7,1.86,.13,1.08,SNOW,"snow")
	b.piece(-5.,14.98,-2.16,.061,3.94,.061,DARK)
	for j in 4:b.piece(-5.,15.84+.31*j,-2.16,2.14-.36*j,.052,.052,DARK)
	# District colour band and painted street number read from the eastern road.
	b.piece(12.038,7.945,-4.72,.093,9.43,5.15,RUST,"plaster")
	b.piece(12.099,7.945,-4.72,.049,9.43,4.88,"693e32","brick")
	b.sign_text("14",12.129,8.04,-4.72,3.4,PI*.5)
	for j in [-1.,1.]:
		for k in range(-2,3):
			b.piece(12.14,8.04+j*2.56,-4.72+k*.865,.048,.55,.55,CREAM,"tile",PI*.25)

func window(x,y,z,lit):
	var s=1. if z>0. else -1.
	b.piece(x,y+1.692,z,1.879,1.633,.113,"aaa78d","wood")
	for i in [-1.,1.]:
		b.piece(x+i*.442,y+1.692,z+s*.05,.806,1.455,.057,b.PANE if lit else ("414848" if i>0. else "353e3f"))
	b.piece(x,y+2.063,z+s*.089,1.789,.067,.05,"9b9887","wood")
	b.piece(x,y+.849,z+s*.064,2.03,.093,.318,"726456","concrete")
	b.piece(x,y+.921,z+s*.155,2.04,.065,.145,SNOW,"snow")

func masonry(x,y,z,w,h):
	panel(x,y,z,w,h,.2,CREAM)
	if z> -1.:b.piece(x,y,.013,w,h,.053,TEAL,"plaster")

func window_wall(side,z):
	# The sill and lintel span all three bays. Piers fill only the spaces
	# between frames, leaving real apertures in both the mesh and physics.
	masonry(side*6.45,.44,z,11.1,.88)
	masonry(side*6.45,2.825,z,11.1,.63)
	var edge=.9
	for i in 3:
		var x=3.63+3.21*i
		masonry(side*(edge+x-.94)*.5,1.695,z,x-.94-edge,1.63)
		sash(side*x,z,i==1)
		edge=x+.94
	masonry(side*(edge+12.)*.5,1.695,z,12.-edge,1.63)

func pane(x,y,z,w,h):
	var size=Vector3(w,h,.017)
	b.parts[glazing].append(Transform3D(Basis.from_scale(size),Vector3(x,y,z)))
	b.solid(x,y,z,w,h,.023)

func sash(x,z,broken,base=0.):
	var out=1. if z> -1. else -1.
	var paint="ac9878"
	for dx in [-.89,0.,.89]:
		panel(x+dx,base+1.695,z,.1,1.63,.226,paint,"wood")
	for y in [.93,2.06,2.46]:
		panel(x,base+y,z,1.878,.1,.22,paint,"wood")
	pane(x,base+2.26,z,1.69,.3)
	pane(x+.445,base+1.495,z,.79,1.03)
	if broken:shards(x-.445,z,base)
	else:pane(x-.445,base+1.495,z,.79,1.03)
	panel(x,base+.861,z,2.03,.092,.57,"806b51","wood")
	b.piece(x,base+.942,z+out*.221,2.028,.074,.145,SNOW,"snow")
	# Gathered curtains remain above the furniture in the east flat.
	if x>8.:
		b.piece(x,base+2.607,z-out*.255,2.58,.045,.053,DARK)
		for side in [-1.,1.]:
			for i in 5:
				var len_y=1.51+.033*(i%3)
				b.piece(x+side*(.706+.095*i),base+2.6-len_y*.5,z-out*(.248+.044*(i%2)),.108,len_y,.061,
					"934d3c" if i%2 else "763a30","cloth")

func shards(x,z,base):
	# A handful of edge fragments, well clear of the open half-sash.
	var triangles=SurfaceTool.new()
	triangles.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[-.395,.98,-.113,.98,-.294,1.233],[-.113,.98,.027,.98,-.017,1.11],
		[.213,.98,.395,.98,.34,1.331],[-.395,2.01,-.112,2.01,-.368,1.704],
		[.075,2.01,.395,2.01,.264,1.826]]:
		for i in [0,2,4]:triangles.add_vertex(Vector3(tri[i],tri[i+1],0))
	triangles.generate_normals()
	var bits=MeshInstance3D.new()
	bits.mesh=triangles.commit()
	bits.position=Vector3(x,base,z)
	bits.material_override=glazing.duplicate()
	bits.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	bits.material_override.albedo_color=Color("aacbc98a")
	bits.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.visibility_range_end=44.
	b.shell.add_child(bits)

func balcony(x,y,side):
	b.piece(x,y+.025,.765,3.09,.167,1.543,"968f80","concrete")
	b.piece(x,y+.157,.765,3.096,.108,1.545,SNOW,"snow")
	for dx in [-1.45,1.45]:
		b.piece(x+dx,y+.66,.71,.091,1.05,1.415,TEAL)
		b.piece(x+dx,y+1.188,.725,.108,.069,1.453,SNOW,"snow")
	b.piece(x,y+.584,1.456,2.98,.862,.067,DARK)
	for i in 8:b.piece(x-1.27+.363*i,y+.597,1.507,.34,.781,.07,TEAL if side>0 else RUST)
	for j in 6:b.piece(x-1.41+.564*j,y+1.061,1.457,.044,.325,.044,DARK)
	b.piece(x,y+1.192,1.456,3.014,.073,.077,DARK)
	b.piece(x,y+1.247,1.456,3.03,.056,.092,SNOW,"snow")
	b.solid(x,y+.026,.765,3.09,.168,1.54)
	b.solid(x,y+.665,1.456,2.98,1.14,.117,"metal")

func porch():
	panel(0,2.642,.92,3.68,.164,1.976,"938874","concrete")
	b.piece(0,2.782,.939,3.719,.126,2.001,SNOW,"snow")
	for side in [-1.,1.]:
		b.piece(side*.972,1.213,.022,.144,2.426,.16,DARK)
		b.piece(side*1.58,2.37,.48,.084,.1,1.06,DARK,"steel",-.45)
	b.piece(0,2.461,.02,2.085,.121,.169,DARK)
	b.piece(0,2.497,.728,.642,.086,.195,b.LIGHT,"")
	glow(0,2.28,.807,1.65,4.32,"ffc981")
	b.piece(0,2.944,1.885,3.106,.719,.129,"d5d2b8")
	b.piece(0,2.944,1.92,3.011,.631,.107,"264859")
	b.sign_text("Д О М   1 4",0,2.944,1.979,.402)
	b.piece(1.23,1.416,.123,.258,.41,.133,DARK)
	for j in 5:b.piece(1.23,1.314+.056*j,.199,.152,.023,.035,"9b9078")

func moulding(x,floor_y,z,across_x,height,col=OAK):
	# 1.8 m rough opening. The timber spans the cut edge of every paint
	# layer, leaving 1.704 m clear. Collision follows the finished reveal.
	var rise=height-.044
	var trim=.096
	for s in [-1.,1.]:
		var xp=x+.9*s if across_x else x
		var zp=z if across_x else z+.9*s
		panel(xp,floor_y+rise*.5,zp,trim if across_x else .264,rise,.264 if across_x else trim,col,"wood")
	var span=1.979
	panel(x,floor_y+rise+.062,z,span if across_x else .259,.124,.259 if across_x else span,col,"wood")

func hallway():
	for s in [-1.,1.]:
		for pair in [[-1.2,2.],[-7.9,7.8]]:
			var z=pair[0]
			var d=pair[1]
			panel(s*2.2,1.57,z,.17,3.14,d,CREAM)
			b.piece(s*2.103,.696,z,.04,1.392,d,TEAL,"plaster")
			b.piece(s*2.092,.094,z,.068,.188,d,DARK,"wood")
		panel(s*2.2,2.715,-3.1,.17,.85,1.8,TEAL)
		moulding(s*2.2,0.,-3.1,false,2.29)
		# Rear room pockets. Doors sit clear of furniture on both sides.
		panel(s*3.517,1.57,-6,2.466,3.14,.17,TEAL)
		panel(s*9.175,1.57,-6,5.25,3.14,.17,TEAL)
		panel(s*5.65,2.715,-6,1.8,.85,.17,TEAL)
		moulding(s*5.65,0.,-6.,true,2.29)
		b.piece(s*2.075,1.79,-4.43,.064,.294,.389,"593929")
		b.sign_text("0"+("1" if s<0. else "2"),s*2.033,1.79,-4.43,.21,-s*PI*.5)
	b.piece(0,.017,-1.22,1.8,.006,1.16,"5c483c","cloth")
	tube(0,-3.27,"ffdfaa")
	# Communal post boxes, a missing drawer and abandoned removal boxes.
	for i in 4:
		for j in 3:
			var at=-4.99-i*.51
			var y=1.04+j*.391
			b.piece(2.007,y,at,.212,.379,.504,DARK)
			if i==1 and j==1:continue
			b.piece(1.89,y,at,.06,.34,.464,TEAL)
			b.piece(1.858,y+.088,at,.021,.043,.33,"211f19")
			b.piece(1.854,y-.061,at,.015,.074,.123,CREAM)
	b.solid(2.,1.43,-5.755,.27,1.16,2.037,"metal")
	prop("Box_wood",1.45,-7.46,.861,.014,.11,true)
	prop("Bags_1",1.453,-7.46,.55,.877,.19)
	prop("GarbageBag",-1.434,-9.72,.736,.014,.47,true)
	prop("GarbageBag",-1.01,-9.345,.541)
	b.piece(0,1.17,-11.74,1.64,2.34,.115,DARK)
	b.piece(0,1.17,-11.676,1.474,2.25,.062,RUST)
	b.sign_text("ЛИФТ",0,2.58,-11.706,.25)
	for i in [-1,1]:b.piece(0,1.16,-11.607,2.11,.164,.059,OAK,"wood",0.,i*.746)
	glow(.2,2.51,-8.3,.94,4.6,"afc2bc")

func kitchen():
	# Enamel counter and tiled splashback. Keep the near edge below the tin.
	panel(-8.366,.42,-5.436,3.48,.814,.827,TEAL,"wood")
	panel(-8.366,.87,-5.436,3.558,.088,.911,"c9c9ae","tile")
	for i in 5:
		var x=-9.73+.682*i
		b.piece(x,.438,-5.006,.656,.711,.075,"8a9782","wood")
		b.piece(x+.212,.713,-4.961,.113,.037,.052,DARK)
		b.piece(x,1.266,-5.88,.671,.727,.088,CREAM,"tile")
	for k in 2:
		b.piece(-8.89+k*1.214,2.052,-5.675,1.173,.833,.458,TEAL,"wood")
		for j in [-1.,1.]:
			b.piece(-8.89+k*1.214+j*.286,2.056,-5.445,.552,.792,.068,CREAM,"wood")
			b.piece(-8.89+k*1.214+j*.084,1.804,-5.398,.036,.182,.054,DARK)
	prop("mug",-7.17,-5.302,.114,.916)
	prop("wall_clock",-3.56,-5.787,.41,1.876)
	tube(-7.46,-3.813,"ffe1ac")
	panel(-8.36,.411,-1.605,1.982,.794,1.102,OAK,"wood")
	b.piece(-8.36,.823,-1.605,2.025,.038,1.136,"b99c78","cloth")
	prop("conference_chair",-9.884,-1.634,.94,.014,-1.234,true)
	prop("conference_chair",-6.99,-1.553,.94,.014,1.62,true)
	prop("paper_stack",-8.24,-1.747,.032,.846,.227)
	prop("mug",-8.89,-1.428,.118,.846,.16)
	# Service room, water feed and disused enamel washing machines.
	tube(-7.51,-8.98,"b4ccc8")
	for i in 3:
		var x=-10.75+i*1.03
		panel(x,.531,-11.114,.914,1.034,.981,"aea695","steel")
		b.piece(x,.979,-10.61,.828,.126,.06,DARK)
		for n in 2:b.piece(x+.25-.17*n,.979,-10.565,.066,.072,.04,CREAM)
		for ring in 2:
			for j in 10:
				var a=j*PI*.1
				b.piece(x,.492,-10.604+ring*.021,.691-ring*.161,.21,.034,DARK if ring==0 else "43494c","steel",0.,a)
	b.piece(-8.12,1.46,-11.621,6.69,.084,.084,"704837")
	for x in [-11.1,-8.021,-6.12]:b.piece(x,.747,-11.635,.086,1.485,.089,"704837")
	prop("Metal_cabinet_1",-3.036,-9.28,1.82,.014,-PI*.5,true)
	prop("Box_wood",-3.564,-7.574,.815,.014,-.12,true)
	prop("Bags_1",-3.541,-7.577,.491,.833,.066)
	prop("Bags_1",-10.7,-7.41,.765,.014,.51,true)

func sitting_room():
	# A woven wall hanging and an old television beside the communal wall.
	var rug=FABRIC._fabric(b.shell,FABRIC._rug(),Vector2(1.968,3.154),Vector3(9.394,1.79,-5.868))
	rug.rotation.z=PI*.5
	prop("couch_green",9.36,-5.101,1.024,.014,0.,true)
	prop("armchair_red",10.505,-2.93,.953,.014,-1.825,true)
	prop("file_cabinet_large_open",8.35,-.937,.782,.014,PI,true)
	prop("crt",8.21,-.907,.615,.799,PI-.118)
	prop("book_case",11.393,-1.26,1.85,.014,-PI*.5,true)
	tube(7.69,-3.46,"ffd9a6")
	var floor_rug=FABRIC._fabric(b.shell,FABRIC._rug(),Vector2(2.37,3.58),Vector3(8.57,.019,-3.11))
	floor_rug.rotation=Vector3(-PI*.5,.041,0.)
	for dx in [-.795,.795]:
		for dz in [-.283,.283]:b.piece(8.52+dx,.252,-3.16+dz,.076,.47,.076,OAK,"wood")
	b.piece(8.52,.511,-3.16,1.799,.066,.826,OAK,"wood")
	b.solid(8.52,.28,-3.16,1.797,.529,.823,"wood")
	prop("paper_stack",8.943,-3.224,.03,.545,.13)
	prop("mug",9.177,-2.931,.127,.545,.73)
	prop("book_case",3.633,-5.55,1.814,.014,0.,true)
	prop("armchair_red",3.158,-1.118,.862,.014,2.36,true)

func bedroom():
	# Dresser, folded clothing, reading lamp and a pair of narrow beds.
	panel(3.785,.407,-11.237,2.413,.786,.869,OAK,"wood")
	panel(3.785,.844,-11.237,2.51,.081,.922,"73543b","wood")
	for i in 3:
		b.piece(3.785,.181+.244*i,-10.776,2.353,.22,.054,"a47449","wood")
		for h in [-.68,.68]:b.piece(3.785+h,.181+.244*i,-10.732,.152,.048,.051,DARK)
	prop("circular_desklamp",3.11,-11.279,.465,.885)
	glow(3.07,1.217,-11.049,.811,2.2,"ffb062")
	tube(6.618,-9.15,"ffdaa8")
	for x in [8.918,10.898]:
		panel(x,.224,-10.317,1.388,.419,2.412,OAK,"wood")
		panel(x,.465,-11.541,1.47,.914,.097,OAK,"wood")
		b.piece(x,.547,-10.301,1.363,.226,2.361,CREAM,"cloth")
		b.piece(x,.671,-9.908,1.39,.12,1.604,TEAL if x>9. else RUST,"cloth")
		b.piece(x,.743,-10.596,1.396,.054,.227,"c4ad8f","cloth")
		b.piece(x,.762,-11.097,.986,.199,.489,"d1cbb8","cloth",.108)
		for i in 3:b.piece(x,.738,-9.241-i*.149,1.399,.021,.056,"ae9274","cloth")
	prop("book_case",11.383,-7.476,1.832,.014,-PI*.5,true)
	prop("desk1_weathered",8.784,-6.785,.819,.014,PI,true)
	prop("books",8.094,-6.762,.28,.836,PI)
	prop("desk_phone",9.32,-6.789,.141,.837,PI)
	prop("conference_chair",8.571,-7.894,.94,.014,2.585,true)
	prop("Metal_cabinet_1",3.043,-7.636,1.847,.014,PI*.5,true)
