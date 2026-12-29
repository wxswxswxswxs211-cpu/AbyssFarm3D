extends RefCounted

# Metres from Cedar's three-way junction. North of the bus line, the
# clinic has its own forecourt, entry and collision in a separate scene.
const Flats=preload("res://port_blocks.gd")
const Street=preload("res://port_street.gd")
const Grove=preload("res://coast_grove.gd")
const Props=preload("res://coast_props.gd")
const HOMES=[
	[4,-129,-31,1],[1,-89,-34,1],[6,-49,-70,1],[0,-5,-46,1],
	[7,34,-29,1],[5,74,-34,1],[1,117,-42,1],
	[6,-113,32,3],[4,-75,31,3],[0,102,35,3]
]
const OPEN_HOME=[5,74,-34,1]
const THRESHOLD=Vector3(74.,0.,-25.5)
const POLES=[-147.,-106.,-68.,-22.,19.,63.,109.,146.]
const TREES=[
	Vector2(-139,-24),Vector2(-109,-21),Vector2(-74,-23),Vector2(-69,-24),
	Vector2(-61,-52),Vector2(-52,-53),Vector2(-30,-55),Vector2(-21,-29),
	Vector2(14,-24),Vector2(49,-21),Vector2(54,-25),Vector2(98,-24),
	Vector2(-97,21),Vector2(-58,23),Vector2(33,22),Vector2(64,21),Vector2(79,24)
]
const YARDS=[
	Rect2(-149,-86,85,75),Rect2(-64,-86,38,42),Rect2(-26,-86,175,75),
	# Cut the clinic footprint out rather than laying grass through its floor.
	Rect2(-64,-44,38,10),Rect2(-64,-34,9,12),Rect2(-37,-34,11,12),Rect2(-64,-22,38,11),
	Rect2(-149,11,93,38),Rect2(28,11,46,15),Rect2(74,11,75,38)
]
const GRID=Rect2(-150,-86,300,136)
const BUS=Rect2(39.,12.5,8.,3.4)
const SEAT=Vector3(42.,.55,15.08)
const FENCES=[Rect2(-60.6,-17.1,7.6,.2),Rect2(-39.,-17.1,7.6,.2)]
static var _slabs=[]

static func plates()->Array:
	if _slabs.is_empty():
		for row in HOMES:_slabs.append_array(Flats.plates(row))
		_slabs.make_read_only()
	return _slabs

static func obstacles()->Array:
	var list=[BUS,Rect2(49.3,13.3,1.4,1.4)]
	list.append_array(FENCES)
	for x in POLES:list.append(Rect2(x-.16,-12.66,.32,.32))
	for at in TREES:list.append(Rect2(at-Vector2(.2,.2),Vector2(.4,.4)))
	return list

var pairs=ceili(HOMES.size()*.5)
var homes
var fixtures
var source_meshes=[]
var phase=0

# Every node belongs to the streamed root immediately. No deferred calls
# survive a return trip that unloads the district partway through construction.
static func begin(g,parent):
	var job=new()
	job.homes=Flats.new()
	job.homes.name="CedarHomes"
	job.homes.hide()
	job.homes.set_process(false)
	job.homes.shift=g.zone.shift
	parent.add_child(job.homes)
	job.fixtures=Props.new()
	job.homes.add_child(job.fixtures)
	job.fixtures.setup(g.zone)
	return job

static func build(g,parent):
	var job=begin(g,parent)
	while not job.step(g):pass
	return job.homes

func step(g)->bool:
	if phase>=pairs+5 or not is_instance_valid(homes):return true
	if phase==0:
		if FileAccess.file_exists("res://art/port_urban.glb"):
			var source=g.zone.make_asset("port_urban")
			for part in source.find_children("*","MeshInstance3D",true,false):source_meshes.append(part.mesh)
			source.free()
	elif phase==1:
		facade_material(g.zone,homes,source_meshes)
	elif phase<2+pairs:
		var first=(phase-2)*2
		residences(g.zone,homes,fixtures,source_meshes,first)
	elif phase==2+pairs:
		source_meshes.clear()
		yards(g,homes)
	elif phase==3+pairs:
		terminal(g.zone,fixtures)
	else:
		fixtures.finish()
		homes.set_process(homes.facade!=null)
		homes.show()
	phase+=1
	return phase>=pairs+5

static func facade_material(zone,group,meshes):
	if meshes.size()==Flats.HEIGHTS.size():
		group.facade_material(zone)

static func residences(zone,group,p,meshes,first:int):
	for i in range(first,mini(first+2,HOMES.size())):
		var row=HOMES[i]
		var kind=row[0]
		var cut=4. if row==OPEN_HOME else 0.
		for slab in Flats.plates(row):
			var mid=slab.get_center()
			var size=Vector3(slab.size.x,Flats.HEIGHTS[kind]-cut,slab.size.y)
			var pos=Vector3(mid.x,cut+size.y*.5-.035,mid.y)
			p.block(pos,size,"stone")
			if not group.facade:
				var backup=zone.make_asset("Building_5")
				var bounds=zone.bounds(backup)
				backup.scale=size/bounds.size
				backup.position=pos-bounds.get_center()*backup.scale
				group.add_child(backup)
		var pose=Transform3D(Basis(Vector3.UP,row[3]*PI*.5),Vector3(row[1],-.035,row[2]))
		if cut>0.:
			# The independent flat supplies the first storey. The generic
			# residential detail pass would board over its moving door.
			if group.facade:
				group.upper_floors(meshes[kind],pose,cut,kind)
				group.get_child(-1).name="URBAN_%02d"%(i+1)
			entrance(zone,p,i+1)
			continue
		if not group.facade:continue
		# Share the source mesh but keep individual bounds for street culling.
		var draw=MeshInstance3D.new()
		draw.name="URBAN_%02d"%(i+1)
		draw.mesh=meshes[kind]
		draw.material_override=group.facade
		draw.transform=pose
		group.add_child(draw)
		group.detail(p,zone,draw.transform,kind,i)

static func entrance(zone,p,number):
	var concrete=zone.surf("99937e","concrete")
	var steel=zone.surf("393c39","steel")
	var enamel=zone.surf("335967","steel")
	var copper=zone.surf("8f513d","steel")
	var snow=zone.surf("d2d6cf","snow")
	# Snow-capped canopy on two steel ties; no supports in the door swing.
	p.box(THRESHOLD+Vector3(0,2.82,.81),Vector3(3.54,.185,1.65),concrete)
	p.box(THRESHOLD+Vector3(0,2.953,.81),Vector3(3.56,.086,1.69),snow)
	p.box(THRESHOLD+Vector3(0,2.78,1.652),Vector3(3.56,.188,.063),enamel)
	for s in [-1.,1.]:
		p.strut(THRESHOLD+Vector3(s*1.46,3.5,.04),THRESHOLD+Vector3(s*1.46,2.908,1.47),.054,steel)
	p.box(THRESHOLD+Vector3(1.532,2.12,.063),Vector3(.823,.612,.104),concrete)
	p.box(THRESHOLD+Vector3(1.532,2.12,.128),Vector3(.77,.549,.038),enamel)
	p.sign_text("%02d"%number,THRESHOLD+Vector3(1.532,2.12,.158),.41)
	# Letter slots are flush against the pier between door frame and casement.
	for i in 3:
		var at=THRESHOLD+Vector3(-1.536,1.03+i*.289,.093)
		p.box(at,Vector3(.69,.273,.171),enamel if i!=1 else copper)
		p.box(at+Vector3(-.037,.069,.092),Vector3(.471,.035,.02),steel)
		p.box(at+Vector3(.249,-.047,.091),Vector3(.077,.089,.036),concrete)
	p.box(THRESHOLD+Vector3(0.,2.675,.781),Vector3(.744,.093,.201),steel)
	p.box(THRESHOLD+Vector3(0.,2.614,.781),Vector3(.637,.041,.15),zone.surf("f9ce8a","",true))
	p.lamp(THRESHOLD+Vector3(0.,2.431,.871),"ffd294",6.8,3.65)
	p.box(THRESHOLD+Vector3(-7.906,8.22,.114),Vector3(.175,16.106,.184),steel)
	for floor_no in 4:
		p.box(THRESHOLD+Vector3(-7.906,1.086+4.*floor_no,.114),Vector3(.216,.101,.229),copper)
		if floor_no==0:continue
		var base=THRESHOLD+Vector3(3.178,floor_no*4.+.846,.647)
		p.box(base,Vector3(3.279,.19,1.33),concrete)
		p.box(base+Vector3(0.,.552,.624),Vector3(3.282,.93,.106),copper if floor_no==2 else enamel)
		p.box(base+Vector3(0.,1.064,.624),Vector3(3.315,.096,.155),steel)
		for side in [-1.,1.]:
			p.box(base+Vector3(1.573*side,.553,0.),Vector3(.11,.933,1.264),enamel)

static func mark(mask,r):
	var area=r.intersection(GRID)
	if area.has_area():mask.fill_rect(Rect2i((area.position-GRID.position)*2.,area.size*2.),Color.WHITE)

static func yards(g,group):
	if group.facade:
		var mask=Image.create(600,272,false,Image.FORMAT_R8)
		for r in plates():mark(mask,r.grow(2.))
		for row in HOMES:
			var side=signf(row[2])
			var x=row[1]-side*(3. if row[0]<4 else 0.)
			mark(mask,Rect2(x-1.,minf(row[2],11.*side),2.,absf(row[2])-11.))
		for z in [-15.,11.]:mark(mask,Rect2(-149.,z,298.,4.))
		mark(mask,BUS.grow(1.5))
		mark(mask,Rect2(-47.5,-22.,3.,11.))
		mark(mask,Rect2(-53.5,-22.,15.,2.))
		var plane=SurfaceTool.new()
		plane.begin(Mesh.PRIMITIVE_TRIANGLES)
		for rect in YARDS:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var at=rect.position+rect.size*corner
				plane.set_normal(Vector3.UP)
				plane.set_uv((at-GRID.position)/GRID.size)
				plane.add_vertex(Vector3(at.x,.009,at.y))
		group.court_material(g,mask)
		var lawn=MeshInstance3D.new()
		lawn.mesh=plane.commit()
		lawn.material_override=group.paving
		lawn.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(lawn)
		group._process(1.)
	var grove=g.region.grove
	var birch=[]
	var pine=[]
	var shrubs=[]
	for fence in FENCES:
		for i in 7:
			var at=Vector3(fence.position.x+.612+i*1.08,-.16,-17.79-.26*sin(i*7.))
			grove.add_pose(shrubs,at,i*1.4,.88+.47*cos(i*.937))
	for i in TREES.size():
		var point=Vector3(TREES[i].x,-.27,TREES[i].y)
		grove.add_pose(pine if i%3==0 else birch,point,i*1.42,10.65+2.75*sin(i*1.83))
		grove.add_pose(shrubs,point+Vector3(1.,.17,-.764),i,.96+.27*sin(i))
		g.zone.collide(group,point+Vector3.UP*2.,Vector3(.34,4.,.34)).set_meta("surface","wood")
	grove.batch(group,Grove.Kind.SPRUCE,pine,true)
	grove.batch(group,Grove.Kind.BIRCH,birch,true)
	grove.batch(group,Grove.Kind.BARK,birch,true)
	grove.batch(group,Grove.Kind.SCRUB,shrubs,true)

static func terminal(zone,p):
	var s=Street.new()
	s.p=p
	s.rust=zone.surf("8f513d","steel")
	s.red=zone.surf("b44834","steel")
	s.dark=zone.surf("282826","steel")
	s.white=zone.surf("dbd6bb","plaster")
	s.blue=zone.surf("345e66","steel")
	s.metal=zone.surf("88908f","steel")
	s.snow=zone.surf("d2d6cf","snow")
	s.booth(50.,14.)
	# Paired enamel signs share an existing utility pole. The fronts look
	# south: the clinic lies to the left and entrance 06 to the right.
	for direction in [-1.,1.]:
		var height=3.332 if direction<0. else 2.66
		var x=19.+.46*direction
		s.box(x,height,-12.304,3.56,.64,.119,s.white)
		s.box(x,height,-12.233,3.49,.573,.04,s.blue if direction<0. else s.rust)
		s.box(x,height+.344,-12.297,3.572,.06,.164,s.snow)
		p.sign_text("МЕДПУНКТ" if direction<0. else "ДОМ  06",Vector3(x-.292*direction,height,-12.198),.369)
		s.box(x+1.283*direction,height,-12.198,.563,.077,.042,s.white)
		for dy in [-.175,.175]:
			p.strut(Vector3(x+1.389*direction,height+dy,-12.17),Vector3(x+1.574*direction,height,-12.17),.066,s.white)
	p.lamp(Vector3(19.,3.925,-11.532),"f3d198",4.72,1.84)
	var timber=zone.surf("816142","wood")
	var stone=zone.surf("a79f88","concrete")
	for fence in FENCES:
		var mid=fence.get_center().x
		p.block(Vector3(mid,.55,-17.),Vector3(fence.size.x,1.1,.2),"wood")
		for y in [.28,.82]:s.box(mid,y,-17.04,7.59,.097,.085,timber)
		for i in 36:
			if i==11 or i==29:continue
			var x=mid+float(i-17.5)*.209
			var h=1.033+.041*sin(i*.81)-(.245 if i%13==0 else .0)
			s.box(x,h*.5,-16.965,.147,h,.055,s.blue if i%5 else timber)
		for dx in [-3.71,0.,3.71]:
			s.box(mid+dx,.603,-17.028,.169,1.206,.158,timber)
			s.box(mid+dx,1.234,-17.028,.197,.064,.189,s.snow)
	s.box(43.,2.79,14.2,7.96,.23,3.29,s.blue,"metal")
	s.box(43.,2.944,14.2,7.98,.089,3.31,s.snow)
	s.box(43.,1.36,15.74,7.81,2.72,.18,stone,"stone")
	s.box(43.,2.864,12.529,6.18,.655,.09,s.white)
	p.sign_text("КЕДРОВЫЙ",Vector3(43.,2.868,12.464),.48,"21454b",PI)
	for edge in [39.17,46.83]:
		s.box(edge,1.35,14.42,.173,2.7,2.79,s.blue,"metal")
		s.box(edge,.471,13.003,.229,.948,.126,s.rust)
	for i in 26:
		var x=39.51+i*.278
		var y=1.57+.38*sin(i*.46)
		s.box(x,y,15.607,.273,.815,.047,s.blue if i%6 else s.rust)
		s.box(x,y+.483,15.607,.273,.115,.047,s.white)
	s.box(45.819,1.447,15.541,1.19,1.49,.064,s.white)
	for i in 10:
		s.box(45.819,1.991-.114*i,15.488,.827 if i%4 else .542,.044,.055,s.blue if i%4 else s.red)
	for x in [40.,42.,44.]:
		s.box(x,.215,15.08,.153,.43,.541,s.dark)
	s.box(SEAT.x,SEAT.y-.06,SEAT.z,4.63,.12,.59,timber,"wood")
	for y in [.79,1.02]:s.box(42.,y,15.4,4.62,.192,.068,timber)
	p.lamp(Vector3(44.,2.51,14.09),"ffd7a1",6.,2.82)
	for i in POLES.size():
		var x=POLES[i]
		s.box(x,3.91,-12.5,.235,7.82,.235,timber,"wood")
		s.box(x,.531,-12.5,.297,1.056,.297,stone)
		s.box(x,7.27,-12.5,.111,.142,2.318,s.dark)
		for z in [-13.43,-11.57]:
			s.box(x,7.437,z,.124,.207,.124,s.white)
			if not i:continue
			var mid=Vector3((x+POLES[i-1])*.5,6.63,z)
			p.strut(Vector3(POLES[i-1],7.52,z),mid,.034,s.dark)
			p.strut(mid,Vector3(x,7.52,z),.034,s.dark)
		if i%2==1:
			p.strut(Vector3(x,6.28,-12.5),Vector3(x,6.82,-11.04),.083,s.metal)
			p.lamp_head(Vector3(x,6.778,-10.86),-PI*.5,.894,"ffcb8a",5.27,13.78)
