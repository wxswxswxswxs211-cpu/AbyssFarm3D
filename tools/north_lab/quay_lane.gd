extends "res://coast_props.gd"
# The hospital and station 11 share this street. Local coordinates are
# relative to the industrial road, including the separate workshop scene.
const Map=preload("res://port_layout.gd")
const Flats=preload("res://port_blocks.gd")
const Grove=preload("res://coast_grove.gd")
const Shop=preload("res://quay_service.gd")
const Yards=preload("res://quay_yards.gd")
# Rear wings wrap the courts instead of repeating the main street alignment.
const RENOVATED=[[3,406,67,0],[4,441,66,1],[6,475,62,0],[2,546,67,2],
	[1,605,66,1],[5,648,66,2],[3,704,66,0],[2,518,-67,2],[4,559,-68,3]]
const HOMES=[
	[5,403,31,3],[1,434,37,3],[7,471,31,3],
	RENOVATED[0],RENOVATED[1],RENOVATED[2],
	[0,512,34,3],Flats.OPEN_STORE,[5,564,33,3],
	[7,512,67,2],RENOVATED[3],
	[4,592,36,3],[7,615,36,3],[2,645,39,3],
	RENOVATED[4],RENOVATED[5],
	[6,682,32,3],[0,711,38,3],RENOVATED[6],
	[7,516,-33,1],[3,551,-36,1],[6,575,-32,1],
	RENOVATED[7],RENOVATED[8]
]
# Never put poles, parked cars or gardens on the centre lanes, on the
# hospital handoff, or on the pedestrian and motor approach to station 11.
const PARKED=[
	["quay_renault",409.,8.83,1.61,1.49,"b8b7a7"],
	["car",446.,8.95,-1.54,1.53,"998e76"],
	["quay_renault",470.,-13.8,-1.52,1.49,"908780"],
	["quay_bmw",484.,-14.32,1.79,1.31,"b4aa99"],
	["car",505.,9.11,1.65,1.52,"72817c"],
	["quay_renault",541.4,9.08,-1.64,1.49,"aba794"],
	["car",549.,8.88,-1.53,1.51,"baa589"],
	["quay_renault",568.2,-9.1,-1.48,1.49,"b6b7c1"],
	["quay_renault",612.,9.12,1.54,1.49,"c8b5ae"],
	["car",650.,9.08,-1.51,1.52,"77878b"],
	["quay_renault",686.,9.1,1.53,1.49,"bfbbb5"],
	["quay_porsche",413.,-41.,-.31,1.28,"c0b5a7"],
	["quay_renault",402.,-48.6,.46,1.49,"887a74"]
]
const POLES=[394.,424.,456.,486.,517.,546.,571.,604.,636.,659.,690.,720.]
const LOTS=[Rect2(390.,12.,337.,72.),Rect2(501.,-84.,84.,72.)]
const GRID=Rect2(390.,-84.,337.,168.)
const THROUGH=[493.,578.,669.]
const STOPS=[Vector2(511.,13.82),Vector2(622.,13.72)]
const MAIL=[Vector2(404.8,21.),Vector2(469.2,21.),Vector2(545.9,22.8),
	Vector2(517.9,-22.8),Vector2(576.9,-21.8),Vector2(593.8,25.9),Vector2(683.8,21.3)]
const FACADES=[
	[403.,22.5,"ХЛЕБ","943f2c"],[471.,22.5,"ОБУВЬ","375a52"],
	[516.,-24.5,"ПОЧТА","32536d"],
	[575.,-23.5,"ЦВЕТЫ","6e5940"],[615.,27.5,"РЫБА","385a6c"],
	[682.,23.5,"ПРОДУКТЫ","596444"]]
const ISLANDS=[Vector2(421,47),Vector2(429,68),Vector2(457,35),Vector2(459,59),
	Vector2(484,42),Vector2(529,66),Vector2(533,37),Vector2(571,61),
	Vector2(586,64),Vector2(599,49),Vector2(621,64),Vector2(657,68),
	Vector2(675,45),Vector2(720,68),Vector2(536,-70),Vector2(578,-55)]
const TREES=[
	Vector2(398,14),Vector2(411,16),Vector2(415,17),Vector2(422,14),Vector2(440,16),
	Vector2(450,15),Vector2(463,14),Vector2(475,16),Vector2(481,14),Vector2(501,14),
	Vector2(515,16),Vector2(531,14),Vector2(536,17),Vector2(553,14),Vector2(560,16),
	Vector2(568,14),Vector2(586,14),Vector2(598,16),Vector2(610,14),
	Vector2(626,17),Vector2(631,14),Vector2(649,15),Vector2(656,14),Vector2(681,15),
	Vector2(695,14),Vector2(701,17),Vector2(714,14),Vector2(723,16),
	Vector2(504,-15),Vector2(509,-14),Vector2(521,-16),Vector2(529,-14),
	Vector2(544,-14),Vector2(552,-16),Vector2(557,-14),Vector2(572,-16),Vector2(581,-14)
]
static var new_lots=[]

static func renovated(point:Vector3,pad:float):
	var pt=Vector2(point.x,point.z)-Map.CENTER
	if not GRID.grow(pad).has_point(pt):return false
	if new_lots.is_empty():
		for row in RENOVATED:new_lots.append_array(Flats.plates(row))
		new_lots.append_array(Yards.PADS)
		for at in Yards.POSTS+Yards.SHADE:new_lots.append(Rect2(at-Vector2(.212,.212),Vector2(.424,.424)))
		new_lots.make_read_only()
	for rect in new_lots:
		if rect.grow(pad).has_point(pt):return true
	return false

static var plates=[]
static var obstructions=[]

static func footprints()->Array:
	if plates.is_empty():
		for row in HOMES:plates.append_array(Flats.plates(row))
		plates.make_read_only()
	return plates

static func occupied(point:Vector3,pad:float)->bool:
	if renovated(point,pad) or Grove.RIDGE.blocked(Vector2(point.x,point.z),pad):return true
	var pt=Vector2(point.x,point.z)-Map.CENTER
	if not GRID.grow(pad+1.).has_point(pt):return false
	if obstructions.is_empty():
		obstructions.append_array(footprints())
		for at in TREES:obstructions.append(Rect2(at-Vector2(.19,.19),Vector2(.38,.38)))
		for at in evergreens():obstructions.append(Rect2(at-Vector2(.19,.19),Vector2(.38,.38)))
		for x in POLES:obstructions.append(Rect2(x-.16,12.14,.32,.32))
		for at in STOPS:obstructions.append(Rect2(at-Vector2(.69,.69),Vector2(1.38,1.38)))
		for at in MAIL:obstructions.append(Rect2(at-Vector2(.72,.183),Vector2(1.44,.366)))
		for face in FACADES:
			var pos=Vector2(face[0],face[1])
			obstructions.append(Rect2(pos-Vector2(8.,.54),Vector2(16.,1.08)))
		# Static, parked cars are centred under the visual meshes.
		for row in PARKED:
			var rect=Transform2D(-row[3],Vector2(row[1],row[2]))*Rect2(-1.,-2.42,2.,4.84)
			obstructions.append(rect)
		obstructions.make_read_only()
	for rect in obstructions:
		if rect.grow(pad).has_point(pt):return true
	return false

static func evergreens():
	var list=[]
	for at in ISLANDS:
		for offset in [Vector2.ZERO,Vector2(2.31,1.85),Vector2(-2.12,2.03),Vector2(-1.55,-2.54)]:
			var pt=at+offset
			var clear=true
			for home in footprints():
				if home.grow(2.).has_point(pt):clear=false;break
			for area in Yards.PADS+Yards.WALK:
				if area.grow(.83).has_point(pt):clear=false;break
			if clear:list.append(pt)
	return list

static func build(g,parent):
	var group=Flats.new()
	group.name="HarborEast"
	parent.add_child(group)
	group.erect(g.zone,HOMES,Flats.WINGS.size())
	var lane=new()
	lane.name="RepairRow"
	group.add_child(lane)
	lane.setup(g.zone)
	var mask=lane.paving(g,group)
	lane.woodland(g.region.grove,mask)
	lane.cables()
	lane.shopfronts()
	lane.cars()
	Yards.build(lane)
	lane.finish()
	Shop.build(g,group)
	g.region.port.arcade.attach(g,group)
	return group

static func stamp(mask,area,shade=1.):
	var r=area.intersection(GRID)
	if r.has_area():mask.fill_rect(Rect2i((r.position-GRID.position)*2.,r.size*2.),Color(shade,0,0))

func paving(g,group):
	var mask=Image.create(674,336,false,Image.FORMAT_R8)
	for rect in footprints():stamp(mask,rect.grow(1.7),.76)
	for row in HOMES:
		var entry=Vector2(-10.5,3.) if row[0]<4 else Vector2(-8.5,0.)
		var pt=Vector2(row[1],row[2])+entry.rotated(-row[3]*PI*.5)
		var p=signf(pt.y)*(53. if absf(row[2])>50. else 20.)
		if row[3] in [0,2]:
			var elbow=pt.x+(4.21 if row[3]==2 else -4.21)
			stamp(mask,Rect2(minf(pt.x,elbow)-.65,pt.y-.936,5.612,1.87),.84)
			stamp(mask,Rect2(elbow-.931,minf(pt.y,p)-.885,1.862,absf(pt.y-p)+1.77),.84)
		else:stamp(mask,Rect2(pt.x-1.,minf(pt.y,p),2.,absf(pt.y-p)))
	for path in Yards.WALK:stamp(mask,path,.8)
	for pad in Yards.PADS:stamp(mask,pad.grow(.403),.734)
	for lot in LOTS:
		var side=signf(lot.get_center().y)
		for z in [20.,53.]:stamp(mask,Rect2(lot.position.x,z*side-1.6,lot.size.x,3.2),.81)
		for x in [418.,461.,525.,556.,602.,627.,697.]:
			stamp(mask,Rect2(x-1.4,minf(side*12.,side*20.),2.8,8.))
	for x in THROUGH:stamp(mask,Rect2(x-3.5,12.,7.,72.),.5)
	for pt in STOPS:stamp(mask,Rect2(pt.x-1.55,12.,3.,3.))
	for pt in MAIL:stamp(mask,Rect2(pt.x-2.,pt.y-1.,4.,2.))
	stamp(mask,Rect2(531.,-54.,7.,42.),.5)
	if not group.facade:return mask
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
	add_child(yard)
	group._process(1.)
	return mask

func woodland(grove,mask):
	var trunks=[]
	var spruce=[]
	var brush=[]
	var stones=[]
	var grass=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=419024
	for pt in TREES+Yards.SHADE:
		var pos=Vector3(pt.x,-.28,pt.y)
		var cone=int(pt.x)%5==1 or int(pt.x)%7==2
		grove.add_pose(spruce if cone else trunks,pos,pt.x,rng.randf_range(7.4,16.6))
		block(pos+Vector3.UP*2.,Vector3(.36,4.,.36),"wood")
		for i in rng.randi_range(0,4):
			var off=Vector2.from_angle(rng.randf_range(0.,TAU))*rng.randf_range(.42,1.65)
			grove.add_pose(brush,pos+Vector3(off.x,.156,off.y),pt.x+i,rng.randf_range(.57,1.41))
	for pt in evergreens():
		var pos=Vector3(pt.x,-.31,pt.y)
		grove.add_pose(spruce,pos,pt.x,rng.randf_range(6.4,16.8))
		block(pos+Vector3.UP*2.,Vector3(.35,4.,.35),"wood")
	for lot in LOTS:
		var inner=lot.grow(-2.)
		for i in floori(inner.get_area()/13.):
			var pt=inner.position+inner.size*Vector2(rng.randf(),rng.randf())
			if mask.get_pixelv(Vector2i((pt-GRID.position)*2.)).r>.1:continue
			var pos=Vector3(pt.x,-.082,pt.y)
			var yaw=rng.randf_range(.0,TAU)
			if i%5==0:
				grove.add_pose(brush,pos,yaw,rng.randf_range(.6,1.75))
			elif i%11==0:
				grove.add_pose(stones,pos,yaw,rng.randf_range(.16,.45))
			for j in 3:
				var off=Vector2.from_angle(yaw+2.4*j)*(.29*j)
				grove.add_pose(grass,pos+Vector3(off.x,.04,off.y),yaw+j,.81+.13*j)
	grove.batch(self,Grove.Kind.BIRCH,trunks,true)
	grove.batch(self,Grove.Kind.BARK,trunks,true)
	grove.batch(self,Grove.Kind.SPRUCE,spruce,true)
	grove.batch(self,Grove.Kind.SCRUB,brush,true)
	grove.batch(self,Grove.Kind.STONE,stones,true)
	grove.batch(self,Grove.Kind.GRASS,grass,true)

func cables():
	var pitch=zone.surf("282927","steel")
	var cement=zone.surf("978a76","concrete")
	var glaze=zone.surf("c3b898","steel")
	for j in POLES.size():
		var x=POLES[j]
		var h=8.42+.29*sin(x)
		var z=12.3
		box(Vector3(x,h*.5,z),Vector3(.24,h,.24),cement,"stone")
		box(Vector3(x,h-.41,z),Vector3(.13,.116,2.9),pitch)
		for t in [-1.,1.]:strut(Vector3(x,h-1.25,z),Vector3(x,h-.41,z+t*.96),.056,pitch)
		for offset in [-1.24,.0,1.24]:
			var top=Vector3(x,h-.18,z+offset)
			box(top-Vector3.UP*.105,Vector3(.12,.24,.12),glaze)
			if j==0:continue
			var last=Vector3(POLES[j-1],8.24+.29*sin(POLES[j-1]),z+offset)
			var a=last
			for k in range(1,9):
				var t=k/8.
				var b=last.lerp(top,t)-Vector3.UP*(4.*t*(1.-t)*(.91+offset*.06))
				strut(a,b,.027,pitch)
				a=b

func cars():
	for row in PARKED:
		var id=row[0]
		if not FileAccess.file_exists("res://art/"+id+".glb"):id="car"
		var car=prop(id,Vector3(row[1],.018,row[2]),row[4],row[3]+(PI*.5 if id=="car" else 0.),true)
		for mesh in car.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var src=mesh.get_active_material(i)
				if src is StandardMaterial3D:
					var paint=src.duplicate()
					paint.albedo_color*=Color(row[5])
					mesh.set_surface_override_material(i,paint)

func shopfronts():
	var shadow=zone.surf("272d2d","steel")
	var brass=zone.surf("c88b4e","steel")
	var ivory=zone.surf("d8c7a2","plaster")
	var steel=zone.surf("636a68","steel")
	var silver=zone.surf("aaa392","steel")
	var letter=zone.surf("345966","steel")
	var timber=zone.surf("7b6042","wood")
	# Street-level shutters flank the original recessed apartment doors.
	for row in FACADES:
		var signboard=zone.surf(row[3],"steel")
		var s=-signf(row[1])
		var heading=PI if s<0. else 0.
		var base=Vector3(row[0],0.,row[1])
		for side in [-1.,1.]:
			if side!=s and row[0] in [403.,516.,575.]:continue
			var at=base+Vector3(4.86*side,0.,0.)
			box(at+Vector3(0,1.37,.13*s),Vector3(5.71,2.76,.27),shadow,"metal")
			box(at+Vector3(0,1.38,.288*s),Vector3(5.45,2.51,.083),steel)
			for y in 15:
				box(at+Vector3(0,.196+y*.163,.35*s),Vector3(5.47,.032,.056),shadow)
			for dx in [-2.65,0.,2.65]:
				box(at+Vector3(dx,1.34,.39*s),Vector3(.104,2.67,.124),steel)
			for dx in [-1.44,1.41]:
				box(at+Vector3(dx,.32,.421*s),Vector3(.38,.092,.12),shadow)
			var sign_at=at+Vector3(0,3.28,.38*s)
			box(sign_at,Vector3(5.94,1.056,.273),signboard)
			for y in [-.486,.486]:
				box(sign_at+Vector3(0,y,.156*s),Vector3(5.91,.045,.053),silver)
			var second={471.:"РЕМОНТ",615.:"МЯСО",682.:"24 Ч"}
			sign_text(row[2] if side==s else second.get(row[0],""),sign_at+Vector3(0.,0.,.151*s),.632,"f8dfaa",heading)
			if row[0] in [471.,516.,615.]:
				box(at+Vector3(0,2.684,.661*s),Vector3(5.991,.118,.901),silver)
				box(at+Vector3(0,2.622,1.131*s),Vector3(5.971,.143,.058),signboard)
				if side==s:
					for j in 3:
						var brace=at+Vector3(-1.42,1.089+j*.26,.498*s)
						bucket(timber).append(Transform3D(Basis(Vector3.BACK,.24 if j<2 else -.334).scaled_local(Vector3(2.57,.204,.059)),brace))
				if row[0]==516.:lamp(at+Vector3(0,2.337,1.146*s),Color("ffcb94"),4.8,1.56)
				continue
			# Alternating old canvas panels with a dropped front hem.
			for i in 15:
				var top=at+Vector3(-2.8+i*.4,2.72,1.*s)
				var mat=ivory if i%2 else signboard
				bucket(mat).append(Transform3D(Basis(Vector3.RIGHT,s*.22).scaled_local(Vector3(.399,.048,1.61)),top))
				box(top+Vector3(0,-.269,.763*s),Vector3(.399,.209,.04),mat)
			for end in [-2.83,2.83]:
				strut(at+Vector3(end,2.08,.44*s),at+Vector3(end,2.54,1.72*s),.047,shadow)
			if side>0:
				for j in 2:
					var corner=at+Vector3(-2.19,1.77+j*.18,.392*s)
					bucket(timber).append(Transform3D(Basis(Vector3.BACK,.2 if j else -.29).scaled_local(Vector3(1.7,.135,.035)),corner))
	for pt in MAIL:
		var anchor=Vector3(pt.x,0.,pt.y)
		var s=-signf(pt.y)
		for side in [-.58,.58]:
			box(anchor+Vector3(side,.74,0.),Vector3(.082,1.48,.083),shadow)
		box(anchor+Vector3.UP*1.16,Vector3(1.44,.871,.298),shadow)
		box(anchor+Vector3.UP*1.63,Vector3(1.53,.055,.367),steel)
		block(anchor+Vector3.UP*.82,Vector3(1.44,1.64,.31),"metal")
		for i in 6:
			var door=anchor+Vector3((i%3-1)*.47,.943+.427*floori(i/3.),s*.158)
			if i==4 and pt.x<480.:continue
			box(door,Vector3(.451,.407,.031),letter if i%3 else steel)
			box(door+Vector3(0,.068,s*.023),Vector3(.291,.038,.014),shadow)
			box(door+Vector3(.074,-.071,s*.023),Vector3(.144,.066,.017),ivory)
			box(door+Vector3(-.148,-.086,s*.028),Vector3(.032,.032,.019),brass)

# Validate and upgrade a parsed snapshot, never the file. New saves keep
# their exact parking and inventory, including an already looted table.
static func adapt(d):
	if d.version==3:
		if d.has("quay"):return false
		d.loads.pet_quay=true
		return true
	var drops=d.scene.drops
	if d.has("quay"):
		if not d.quay is bool or not d.quay or not d.loads.get("pet_quay") is bool:return false
		for id in Shop.STOCK:
			if not d.items.has(id) or (d.items[id]=="world")!=drops.has(id):return false
			if drops.has(id) and not Shop.RECORD.finite_vector(drops[id]):return false
		if not d.has("arcade"):clear_wagon(d,true)
		return true
	if d.loads.has("pet_quay"):return false
	for id in Shop.STOCK:
		if d.items.has(id) or drops.has(id):return false
	for i in Shop.STOCK.size():
		var at=Map.ORIGIN+Shop.POINTS[i]
		d.items[Shop.STOCK[i]]="world"
		drops[Shop.STOCK[i]]=[at.x,at.y,at.z]
	d.loads.pet_quay=true
	clear_wagon(d,false)
	return true

static func clear_wagon(d,rearranged):
	if d.has("motor"):
		var m=d.motor
		var at=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
		if (renovated(at,2.69) if rearranged else occupied(at,2.7)):
			move_wagon(d)

static func move_wagon(d):
	var m=d.motor
	var at=Vector3(m.xyz[0],m.xyz[1],m.xyz[2])
	var safe=shoulder(at)
	if m.seat>=0:
		var old=Basis.from_euler(Vector3(m.slope[0],m.yaw,m.slope[1]))
		var offset=old.inverse()*(Vector3(d.p[0],d.p[1],d.p[2])-at)
		var rider=safe+Basis(Vector3.UP,m.yaw)*offset
		d.p=[rider.x,rider.y,rider.z]
	m.xyz=[safe.x,safe.y,safe.z];m.slope=[0.,0.]
	m.metres=maxf(m.metres,safe.distance_to(Vector3(5284.,-15.792,1479.)))

static func shoulder(point):
	if point.z>Map.ORIGIN.z+85.:
		var exit_x=493. if point.x-Map.ORIGIN.x<534. else 578. if point.x-Map.ORIGIN.x<624. else 669.
		return Map.ORIGIN+Vector3(exit_x,.008,81.)
	var side=1. if point.z>=Map.ORIGIN.z else -1.
	return Vector3(point.x,Map.ORIGIN.y+.008,Map.ORIGIN.z+side*2.24)

static func restore(g,d):
	if d.has("quay"):return
	if g.motor.seat<0 and occupied(g.pawn.position,.44):
		var safe=shoulder(g.pawn.position)
		if safe.distance_to(g.motor.position)<3.7:safe.x+=4.2
		g.pawn.position=safe;g.kit.previous=safe
	for id in g.drops:
		if g.slots[id]!="world":continue
		var at=g.drops[id].position
		if at.is_equal_approx(g.WORLD[id][2]) or not occupied(at,.2):continue
		var pt=shoulder(at)+Vector3.UP*.028
		if pt.distance_to(g.motor.position)<3.7:pt.x-=4.2
		g.drops[id].position=pt
		if id in g.street.dropped:g.street.dropped[id]=[pt.x,pt.y,pt.z]
