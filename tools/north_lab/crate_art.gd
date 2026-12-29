extends RefCounted

# Local metres. The two skids sit on Y=0 and the hasps face +Z.
# Reuse the wagon's indexed mesh builder and part-space wood/steel mapping.
const Parts=preload("res://motor_parts.gd")
const CACHE=&"supply_crate_meshes"
const HINGE=Vector3(0,.344,-.196)
const GRIP_Z=-.05
const OPEN=-105.
const IRON="333937"
const ZINC="aca58b"
const RUST="80523b"
const TEAL="357563"
const CHALK="e5d9ad"
const CUT="dbaf72"
const BOARDS=["916748","b58450","a87548"]
const LEVELS=[.084,.18,.284]
const HEIGHTS=[.092,.094,.108]

static func landing(props,at:Vector3):
	var ochre=props.zone.surf("cf9948","steel")
	var faded=props.zone.surf("b88c4d","steel")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var corner=at+Vector3(.618*x,0,.505*z)
			props.box(corner-Vector3(.144*x,0,0),Vector3(.342,.004,.054),ochre)
			props.box(corner-Vector3(0,0,.164*z),Vector3(.054,.004,.268),faded)
		for i in 3:
			props.box(at+Vector3(x*(.114+.099*i),0,.505),Vector3(.042,.004,.106),faded,"",-.49)

static func build(g,parent:Node3D)->Node3D:
	var zone=g.zone
	if not zone.has_meta(CACHE):
		zone.set_meta(CACHE,{"Case":_case(zone),"Front":_front(zone),"Cover":_cover(zone),"Splinters":_wreck(zone)})
	var meshes:Dictionary=zone.get_meta(CACHE)
	var root=Node3D.new()
	root.name="SupplyCrate"
	parent.add_child(root)
	var lid=Node3D.new()
	lid.name="Lid"
	lid.position=HINGE
	root.add_child(lid)
	for key in meshes:
		var part=MeshInstance3D.new()
		part.mesh=meshes[key]
		part.name=key
		if key=="Cover":
			lid.add_child(part)
			part.position=-HINGE
		else:
			root.add_child(part)
	zone.fit("gauze",root,Vector3(-.124,.142,-.048),.054,-.19).name="Gauze"
	zone.fit("tin0",root,Vector3(.117,.142,-.052),.113,.24).name="Tin"
	pose(root,0.,false,0)
	return root

static func pose(root:Node3D,opened_fraction:float,broken:bool,stock_mask:int):
	var amount=clampf(opened_fraction,0.,1.) if not broken else 0.
	var lid:Node3D=root.get_node("Lid")
	lid.rotation.x=deg_to_rad(OPEN)*amount
	lid.visible=not broken
	root.get_node("Front").visible=not broken
	root.get_node("Splinters").visible=broken
	root.get_node("Gauze").visible=amount>.09 and (stock_mask & 1)!=0
	root.get_node("Tin").visible=amount>.09 and (stock_mask & 2)!=0

static func _case(zone)->ArrayMesh:
	var p=Parts.new()
	p.begin()
	p.block(Vector3(0,.026,0),Vector3(.628,.024,.37),"65432d")
	# Slatted packing tray on two bearers, with open space underneath.
	for side in [-1.,1.]:
		p.block(Vector3(.232*side,.009,0),Vector3(.064,.018,.386),"6c482e")
		p.block(Vector3(.253*side,.08,-.021),Vector3(.036,.084,.255),"66432d")
	for i in 4:
		p.block(Vector3(0,.132,-.119+.066*i),Vector3(.574,.02,.064),"856041" if i%2 else "795237")
	p.block(Vector3(0,.155,-.022),Vector3(.018,.026,.26),"9e7044")
	for i in 3:
		p.block(Vector3(0,LEVELS[i],-.1735),Vector3(.628,HEIGHTS[i],.023),BOARDS[i])
		if i==0:p.block(Vector3(0,LEVELS[i],.1735),Vector3(.628,HEIGHTS[i],.023),BOARDS[i])
	for side in [-1.,1.]:
		var x=.302*side
		for i in 2:
			p.block(Vector3(x,LEVELS[i],0),Vector3(.024,HEIGHTS[i],.324),BOARDS[1-i])
		# The grip is a through-cut, with the upper edge rubbed pale.
		p.block(Vector3(x,.244,0),Vector3(.024,.028,.324),"a57849")
		p.block(Vector3(x,.319,0),Vector3(.024,.038,.324),"b78954")
		p.block(Vector3(.316*side,.312,GRIP_Z),Vector3(.009,.023,.16),CUT)
		for end in [-1.,1.]:
			p.block(Vector3(x,.279,.116*end+GRIP_Z*.5),Vector3(.024,.042,.092-GRIP_Z*end),"9f6c40")
			p.block(Vector3(.319*side,.181,.145*end),Vector3(.012,.314,.034),"b48655")
			p.block(Vector3(.278*side,.188,.148*end),Vector3(.026,.299,.028),"785237")
	p.finish(zone,"wood",.94)
	p.begin()
	for side in [-1.,1.]:
		var x=.232*side
		for end in [-1.,1.]:
			p.block(Vector3(x,.177,.19*end),Vector3(.041,.322,.01),IRON)
			p.block(Vector3(.32*side,.046,.145*end),Vector3(.02,.064,.042),IRON)
			p.block(Vector3(.32*side,.314,.145*end),Vector3(.02,.046,.042),IRON)
			for y in [.062,.181,.251]:
				p.can(Vector3(x,y,.196*end),Vector3.BACK,.007,.004,ZINC,6)
		p.block(Vector3(x,.287,.197),Vector3(.051,.05,.007),"55554b")
		p.can(Vector3(x,.287,.201),Vector3.RIGHT,.009,.055,ZINC,8)
		p.can(Vector3(x,.344,-.196),Vector3.RIGHT,.014,.068,IRON,8)
		p.can(Vector3(x,.344,-.196),Vector3.RIGHT,.007,.079,ZINC,6)
	p.finish(zone,"steel",.75)
	return p.mesh

static func _front(zone)->ArrayMesh:
	var p=Parts.new()
	p.begin()
	for i in [1,2]:
		p.block(Vector3(0,LEVELS[i],.1735),Vector3(.628,HEIGHTS[i],.023),BOARDS[i])
	# Enamel first-aid plate and a pair of upright shipping arrows.
	p.block(Vector3(-.081,.195,.188),Vector3(.13,.126,.006),TEAL)
	p.block(Vector3(-.081,.195,.192),Vector3(.084,.028,.003),CHALK)
	p.block(Vector3(-.081,.195,.192),Vector3(.028,.084,.004),CHALK)
	for x in [.06,.124]:
		p.block(Vector3(x,.187,.186),Vector3(.015,.081,.003),CHALK)
		for s in [-1.,1.]:
			p.block(Vector3(x+.012*s,.218,.186),Vector3(.014,.045,.003),CHALK,Basis(Vector3.BACK,.76*s))
	p.block(Vector3(.092,.14,.186),Vector3(.122,.009,.003),CHALK)
	for line in [[-.11,.316,.117],[.106,.294,.076],[-.224,.149,.051],[.04,.101,.123]]:
		p.block(Vector3(line[0],line[1],.186),Vector3(line[2],.004,.003),CUT)
	p.finish(zone,"wood",.94)
	return p.mesh

static func _cover(zone)->ArrayMesh:
	var p=Parts.new()
	p.begin()
	# Break the faded stencil at the plank seams, including the two arms.
	for i in 5:
		var z=(i-2)*.076
		p.block(Vector3(0,.356,z),Vector3(.642,.03,.074),BOARDS[(i+1)%3])
		if i in [1,2,3]:
			p.block(Vector3(0,.3715,z),Vector3(.222,.002,.074),CHALK)
			if i==2:
				p.block(Vector3(0,.373,z),Vector3(.163,.002,.052),TEAL)
				for end in [-1.,1.]:
					p.block(Vector3(0,.373,.0315*end),Vector3(.054,.002,.011),TEAL)
			else:
				p.block(Vector3(0,.373,z*.79),Vector3(.054,.002,.042),TEAL)
	for x in [-.232,.232]:
		p.block(Vector3(x,.375,0),Vector3(.066,.01,.383),"865532")
	for mark in [[-.121,-.056,.086],[.091,.086,.066],[-.057,.016,.03],[.142,-.139,.071]]:
		p.block(Vector3(mark[0],.372,mark[1]),Vector3(mark[2],.006,.005),"a1784d")
	p.finish(zone,"wood",.94)
	p.begin()
	for x in [-.232,.232]:
		p.block(Vector3(x,.383,0),Vector3(.04,.008,.385),IRON)
		for z in [-.151,0.,.151]:
			p.can(Vector3(x,.388,z),Vector3.UP,.007,.004,ZINC,6)
		p.block(Vector3(x,.362,-.19),Vector3(.04,.048,.01),IRON)
		p.block(Vector3(x,.359,.194),Vector3(.04,.056,.011),IRON)
		p.block(Vector3(x,.329,.202),Vector3(.029,.068,.007),ZINC)
		p.block(Vector3(x,.313,.206),Vector3(.019,.018,.008),RUST)
		p.can(Vector3(x,.357,.201),Vector3.RIGHT,.008,.044,ZINC,8)
	p.finish(zone,"steel",.71)
	return p.mesh

static func _wreck(zone)->ArrayMesh:
	var p=Parts.new()
	p.begin()
	# Both split boards terminate in a different, solid zigzag fracture.
	for side in [-1.,1.]:
		for i in [1,2]:
			var edge=[.057,.136,.085,.173,.151,.192] if i==1 else [.192,.168,.207,.094,.185,.155]
			if side<0.:edge.reverse()
			var back=Vector3.FORWARD*.023
			for j in 5:
				var y=LEVELS[i]-HEIGHTS[i]*.5+j*HEIGHTS[i]/5.
				var a=Vector3(-.314 if side<0. else edge[j],y,.185)
				var b=Vector3(-.314 if side<0. else edge[j+1],y+HEIGHTS[i]/5.,.185)
				var c=Vector3(.314 if side>0. else -edge[j+1],b.y,.185)
				var d=Vector3(.314 if side>0. else -edge[j],y,.185)
				p.quad(a,b,c,d,BOARDS[i])
				p.quad(a+back,d+back,c+back,b+back,"795338")
				p.quad(a,a+back,b+back,b,CUT if side>0. else BOARDS[i])
				p.quad(c,c+back,d+back,d,CUT if side<0. else BOARDS[i])
				if j==4:p.quad(b,b+back,c+back,c,CUT)
				if j==0:p.quad(d,d+back,a+back,a,"795338")
	p.block(Vector3(-.039,.184,-.022),Vector3(.41,.032,.073),"9a6941",Basis(Vector3.UP,-.31))
	p.block(Vector3(.075,.2165,.018),Vector3(.319,.033,.066),CUT,Basis(Vector3.UP,.55))
	p.block(Vector3(0,.321,-.115),Vector3(.548,.025,.069),"754c32",Basis(Vector3.RIGHT,.4))
	p.finish(zone,"wood",.94)
	return p.mesh
