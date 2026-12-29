extends "res://coast_props.gd"
# Dock workers' estate. All X/Z anchors are relative to PortLayout.ORIGIN.
# The loading bays, canteen apron and both pedestrian lanes stay unobstructed.
const Flats=preload("res://port_blocks.gd")
const Grove=preload("res://coast_grove.gd")
const HOMES=[
	[4,834,-35,1],[7,860,-34,1],[0,849,-65,1],[2,893,-65,1],
	[6,940,-64,1],[1,951,-37,1],[7,930,36,3],[4,957,41,3]
]
const LOTS=[
	Rect2(822,-81,58,60),Rect2(880,-81,28,42),
	Rect2(908,-81,65,60),Rect2(916,21,54,60),
	# Keep a tight cut around the dining room. Its floor sits at +11 mm,
	# exactly the same elevation as the seasonal exterior surface.
	Rect2(880,-39,4.98,18),Rect2(903.02,-39,4.98,18),
	Rect2(884.98,-39,18.04,3.98),Rect2(884.98,-22.98,18.04,1.98),
	Rect2(822,-21,151,9),Rect2(925,12,45,9)
]
const GRID=Rect2(822,-81,151,162)
const SIGN=Rect2(914.41,-22.73,1.18,.86)
const MENU=Rect2(872.66,-23.11,2.68,.62)
const PHONE=Rect2(920.88,-23.06,1.24,1.12)
const LOCKERS=Rect2(941.85,23.45,4.3,1.1)
const BEDS=[Rect2(886,-20.5,4,1.35),Rect2(898,-20.5,4,1.35)]
const BIRCHES=[
	Vector2(846,-25),Vector2(850,-24),Vector2(875,-51),
	Vector2(924,-34),Vector2(928,-29),Vector2(946,35)
]
static var _footprints=[]

static func footprints()->Array:
	if _footprints.is_empty():
		for row in HOMES:_footprints.append_array(Flats.plates(row))
		_footprints.append_array([SIGN,MENU,PHONE,LOCKERS])
		_footprints.append_array(BEDS)
		for at in BIRCHES:_footprints.append(Rect2(at-Vector2(.18,.18),Vector2(.36,.36)))
		_footprints.make_read_only()
	return _footprints

var enamel
var ochre
var crimson
var iron
var ivory
var frost
var cement
var glow

static func build(g,parent):
	# Reuse the city weather controller and draw all the small ironwork in
	# material batches. Freeing the road node frees the whole estate.
	var group=Flats.new()
	group.name="DockHousing"
	group.shift=g.zone.shift
	parent.add_child(group)
	var lane=new()
	group.add_child(lane)
	lane.setup(g.zone)
	lane.apartments(g,group)
	lane.verges(g.region.grove)
	lane.street()
	lane.finish()
	return group

func apartments(g,group):
	var meshes=[]
	if FileAccess.file_exists("res://art/port_urban.glb"):
		var source=zone.make_asset("port_urban")
		for piece in source.find_children("*","MeshInstance3D",true,false):meshes.append(piece.mesh)
		source.free()
	if meshes.size()==Flats.HEIGHTS.size():
		group.facade_material(zone)
		paving(g,group)
	else:group.set_process(false)
	for i in HOMES.size():
		var row=HOMES[i]
		var kind=row[0]
		for slab in Flats.plates(row):
			var at=slab.get_center()
			var size=Vector3(slab.size.x,Flats.HEIGHTS[kind],slab.size.y)
			var pos=Vector3(at.x,size.y*.5-.035,at.y)
			block(pos,size,"stone")
			if not group.facade:
				var fallback=zone.make_asset("Building_5")
				var bounds=zone.bounds(fallback)
				fallback.scale=size/bounds.size
				fallback.position=pos-bounds.get_center()*fallback.scale
				group.add_child(fallback)
		if not group.facade:continue
		var shell=MeshInstance3D.new()
		shell.mesh=meshes[kind]
		shell.name="URBAN_%02d"%(i+19)
		shell.material_override=group.facade
		shell.transform=Transform3D(Basis(Vector3.UP,row[3]*PI*.5),Vector3(row[1],-.035,row[2]))
		group.add_child(shell)
		group.detail(self,zone,shell.transform,kind,i+18)

static func pave(mask,r):
	var area=r.intersection(GRID)
	if area.has_area():
		mask.fill_rect(Rect2i((area.position-GRID.position)*2.,area.size*2.),Color.WHITE)

func paving(g,group):
	# One surface for paths and seasonal soil, clipped around the canteen.
	var mask=Image.create(302,324,false,Image.FORMAT_R8)
	for row in HOMES:
		for rect in Flats.plates(row):pave(mask,rect.grow(1.5))
		var side=signf(row[2])
		var x=row[1]-side*(3. if row[0]<4 else 0.)
		pave(mask,Rect2(x-1.25,minf(row[2],side*21.),2.5,absf(row[2])-21.))
	for z in [-24.,21.]:pave(mask,Rect2(822.,z,151.,3.))
	# Paths cross the grass verge only at entrances, not across the entire lot.
	for x in [834.,860.,874.,915.,921.5,954.]:
		pave(mask,Rect2(x-1.5,-21.,3.,9.))
	for x in [930.,944.,957.]:pave(mask,Rect2(x-1.5,12.,3.,9.))
	pave(mask,Rect2(891.5,-23.,5.,11.))
	pave(mask,Rect2(884.5,-23.,19.,4.5))
	pave(mask,Rect2(883.,-36.,2.,14.))
	pave(mask,Rect2(903.,-36.,2.,14.))
	pave(mask,Rect2(822.,-51.,151.,3.5))
	pave(mask,LOCKERS.grow(1.))
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lot in LOTS:
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var at=lot.position+lot.size*corner
			surface.set_normal(Vector3.UP)
			surface.set_uv((at-GRID.position)/GRID.size)
			surface.add_vertex(Vector3(at.x,.011,at.y))
	group.court_material(g,mask)
	var yard=MeshInstance3D.new()
	yard.mesh=surface.commit()
	yard.material_override=group.paving
	yard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(yard)
	group._process(1.)

func verges(grove):
	var trunks=[]
	var brush=[]
	for at in BIRCHES:
		var pos=Vector3(at.x,-.29,at.y)
		grove.add_pose(trunks,pos,at.x,8.92+sin(at.x)*2.13)
		block(pos+Vector3.UP*2.,Vector3(.36,4.,.36),"wood")
		for i in 3:
			grove.add_pose(brush,pos+Vector3(i*.86-.8,.162,-.66),at.x+i,1.2+.38*sin(i+at.y))
	for bed in BEDS:
		var q=bed.get_center()
		for j in 4:
			grove.add_pose(brush,Vector3(q.x-1.4+.94*j,.435,q.y),q.x+j,.84+.23*cos(q.x+j))
	grove.batch(self,Grove.Kind.BIRCH,trunks,true)
	grove.batch(self,Grove.Kind.BARK,trunks,true)
	grove.batch(self,Grove.Kind.SCRUB,brush,true)

func street():
	enamel=zone.surf("30585e","steel")
	ochre=zone.surf("c68e45","steel")
	crimson=zone.surf("9d4936","steel")
	iron=zone.surf("343b39","steel")
	ivory=zone.surf("d2cbb4","plaster")
	frost=zone.surf("d2d6cf","snow")
	cement=zone.surf("999686","concrete")
	glow=zone.surf("edc695","",true)
	for bed in BEDS:
		var q=bed.get_center()
		var center=Vector3(q.x,.248,q.y)
		box(center,Vector3(3.92,.496,1.27),cement,"stone")
		box(center+Vector3.UP*.249,Vector3(4.,.118,1.35),cement)
		box(center+Vector3.UP*.31,Vector3(3.78,.028,1.12),iron)
		box(center+Vector3.UP*.34,Vector3(3.91,.067,1.28),frost)
		for j in 9:
			box(center+Vector3(-1.72+.43*j,.0,.642),Vector3(.351,.124,.031),enamel if j%2 else ochre)
	# Both arrows face the main road. Only one existing-size base projects
	# onto the footpath, well behind the patrol strip.
	var post=SIGN.get_center()
	var x=post.x
	var d=post.y
	box(Vector3(x,.274,d),Vector3(SIGN.size.x,.548,SIGN.size.y),cement,"stone")
	box(Vector3(x,1.879,d),Vector3(.214,3.73,.203),iron,"metal")
	for y in [.776,1.126,1.476]:
		box(Vector3(x,y,d),Vector3(.232,.14,.213),ochre)
	for s in [-1.,1.]:
		var y=2.655+.416*s
		var c=x+.489*s
		box(Vector3(c,y,d+.134),Vector3(4.363,.776,.093),ivory)
		box(Vector3(c,y,d+.188),Vector3(4.277,.693,.032),enamel if s>0. else crimson)
		box(Vector3(c,y+.418,d+.128),Vector3(4.377,.069,.157),frost)
		sign_text("ВЕРФЬ  70 м" if s>0. else "СТОЛОВАЯ",Vector3(c-.378*s,y,d+.225),.422)
		box(Vector3(c+1.562*s,y,d+.235),Vector3(.768,.092,.039),ivory)
		for dy in [-.227,.227]:
			strut(Vector3(c+1.687*s,y+dy,d+.256),Vector3(c+1.939*s,y,d+.256),.089,ivory)
	box(Vector3(x,3.766,d+.222),Vector3(1.087,.122,.705),iron)
	box(Vector3(x,3.674,d+.437),Vector3(.861,.079,.192),glow)
	lamp(Vector3(x,3.52,d+.874),"ffce92",7.41,3.11)
	menu_board()
	payphone()
	tool_lockers()

func menu_board():
	# Painted shift rota and faded daily menu under a short zinc hood.
	var at=MENU.get_center()
	var x=at.x
	var d=at.y
	block(Vector3(x,1.137,d),Vector3(MENU.size.x,2.274,MENU.size.y),"metal")
	box(Vector3(x,.216,d),Vector3(2.673,.432,.611),cement)
	box(Vector3(x,1.315,d),Vector3(2.538,1.929,.253),enamel)
	for dx in [-1.271,1.271]:
		box(Vector3(x+dx,1.217,d),Vector3(.121,2.175,.316),iron)
	box(Vector3(x,2.327,d),Vector3(2.793,.138,.792),iron)
	box(Vector3(x,2.425,d),Vector3(2.808,.07,.806),frost)
	sign_text("МЕНЮ   /   СМЕНА  2",Vector3(x,2.013,d+.16),.202)
	for i in 3:
		var a=x-.803+i*.809
		box(Vector3(a,1.173,d+.148),Vector3(.705,1.023,.036),ivory)
		box(Vector3(a,1.481,d+.172),Vector3(.469,.052,.018),crimson)
		for j in 6:
			box(Vector3(a-.026,1.327-.101*j,d+.173),Vector3(.364+.124*sin(j*2.+i),.026,.022),iron)
	box(Vector3(x,2.231,d+.264),Vector3(1.405,.069,.171),glow)
	lamp(Vector3(x,2.121,d+.48),"ffcb89",5.8,2.52)

func payphone():
	var at=PHONE.get_center()
	var x=at.x
	var d=at.y
	block(Vector3(x,1.214,d),Vector3(PHONE.size.x,2.428,PHONE.size.y),"metal")
	box(Vector3(x,1.163,d-.462),Vector3(1.204,2.326,.17),enamel)
	for s in [-1.,1.]:
		box(Vector3(x+.566*s,1.172,d),Vector3(.097,2.32,1.071),crimson)
		box(Vector3(x+.566*s,1.568,d+.541),Vector3(.107,.827,.064),ivory)
	box(Vector3(x,2.343,d),Vector3(1.331,.174,1.259),crimson)
	box(Vector3(x,2.468,d),Vector3(1.349,.087,1.262),frost)
	box(Vector3(x,2.125,d+.508),Vector3(1.18,.294,.099),ivory)
	sign_text("ТЕЛЕФОН",Vector3(x,2.121,d+.573),.219,"673729")
	box(Vector3(x,1.332,d-.158),Vector3(.726,.843,.465),iron)
	box(Vector3(x+.128,1.373,d+.092),Vector3(.371,.586,.053),cement)
	for k in 12:
		box(Vector3(x+.036+(k%3)*.089,1.496-floori(k/3.)*.082,d+.134),Vector3(.06,.054,.048),iron)
	box(Vector3(x-.201,1.376,d+.155),Vector3(.083,.441,.103),ochre)
	for y in [1.171,1.58]:box(Vector3(x-.201,y,d+.152),Vector3(.167,.114,.172),ochre)
	strut(Vector3(x-.20,1.15,d+.15),Vector3(x-.144,.683,d+.125),.022,iron)
	strut(Vector3(x-.144,.683,d+.125),Vector3(x,.989,d+.082),.022,iron)

func tool_lockers():
	var at=LOCKERS.get_center()
	var x=at.x
	var d=at.y
	block(Vector3(x,1.028,d),Vector3(LOCKERS.size.x,2.056,LOCKERS.size.y),"metal")
	box(Vector3(x,1.023,d),Vector3(4.225,2.046,1.05),iron)
	box(Vector3(x,2.11,d),Vector3(4.355,.121,1.174),frost)
	for j in 6:
		var a=x+(j-2.5)*.692
		box(Vector3(a,1.03,d-.538),Vector3(.659,1.875,.069),enamel if j!=2 else crimson)
		box(Vector3(a+.252,1.05,d-.612),Vector3(.066,.253,.08),iron)
		for y in [1.591,1.672,1.753]:
			box(Vector3(a,y,d-.587),Vector3(.389,.039,.033),iron)
		box(Vector3(a,1.366,d-.586),Vector3(.212,.112,.046),ivory)
