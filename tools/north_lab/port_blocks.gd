extends Node3D
# Coordinates relative to the coastal crossroads. Orientations count quarter
# turns about +Y. All eight URBAN flats have a recessed entrance facing -X.
const WINGS=[
	# West of the first side street
	[4,-199,-34,1],[0,-168,-36,1],[7,-135,-37,1],
	[3,-195,37,3],[6,-161,33,3],[1,-137,39,3],
	[2,-193,-100,0],[5,-154,-96,3],[5,-132,-96,3],
	[7,-197,92,2],[1,-155,106,2],
	# Old residential court opposite the community clinic
	[1,-82,-35,1],[6,-51,-32,1],
	[4,-85,-88,3],[2,-53,-100,0],
	[3,-85,106,0],[7,-49,95,1],
	[5,51,33,3],[0,86,36,3],[1,128,37,3],
	[2,85,-103,0],[4,122,-97,3],[4,144,-97,3],
	[6,51,90,1],[3,92,108,2],[5,136,88,1],
	# East of the freight junction
	[6,189,-35,1],[4,212,-35,1],[0,250,-36,1],[7,292,-33,1],[7,316,-33,1],
	[1,196,37,3],[7,234,36,3],[2,266,37,3],[4,309,32,3],
	[3,195,-110,0],[5,231,-85,3],[6,266,-85,3],[1,307,-108,2],
	[0,198,106,0],[7,243,92,1],[6,268,92,1],[2,311,111,2],
	# Staff residences and the courtyard opposite emergency, on level ground.
	[6,348,-74,1],[4,378,-74,1],[0,351,38,3],[7,378,33,3],
]
const HOSPITAL_LOTS=Rect2(335.,-85.,55.,170.)
const HEIGHTS=[17.,13.,29.,29.,17.,17.,17.,17.]
const ELBOW=[Rect2(-10.5,-4.5,21.,18.),Rect2(-1.5,-13.5,12.,9.)]
const SQUARE=[Rect2(-8.5,-8.5,17.,17.)]
const PROPS=preload("res://coast_props.gd")
# Slot 14A is infill. Keep all existing house numbers, including the east
# side, even though a new upper floor mesh is batched with this row.
# Local origins of four solid end walls. The sign selects the local Z
# face, the magnitude selects an illustration. No marks on playable floors.
const MURALS={Vector2i(-199,-34):1,Vector2i(144,-97):-2,Vector2i(-51,-32):3,Vector2i(471,31):-4}
const MARKET=[6,84,-29.5,1]
const OPEN_FLAT=[5,51,33,3]
const OPEN_STORE=[6,544,33,3]
const OPEN_COURT=[5,564,33,3]
static var _footprints=[]
var facade:ShaderMaterial
var windows
var paving:ShaderMaterial
var shift
var clock=0.

static func plates(row):
	var output=[]
	# Positive 3D yaw turns +X toward -Z when projected onto the X/Z map.
	var turn=Transform2D(-row[3]*PI*.5,Vector2(row[1],row[2]))
	for slab in (ELBOW if row[0]<4 else SQUARE):
		var rect=turn*slab
		output.append(Rect2(rect.position.snapped(Vector2(.5,.5)),rect.size.snapped(Vector2(.5,.5))))
	return output

static func footprints()->Array:
	if _footprints.is_empty():
		for row in WINGS:_footprints.append_array(plates(row))
		_footprints.make_read_only()
	return _footprints

static func build(g,parent:Node3D):
	var blocks=new()
	blocks.name="PortApartments"
	parent.add_child(blocks)
	blocks.erect(g.zone,WINGS+[MARKET])
	if blocks.facade:blocks.courts(g)
	return blocks

const SERVICE_N=-73.
const SERVICE_S=76.5
const YARD=Rect2(-215,-145,605,290)
const GROVE=preload("res://coast_grove.gd")
const LAWNS=[Rect2(-215,-145,94,125),Rect2(-215,20,94,125),
	Rect2(-99,-145,66,125),Rect2(-99,66,66,79),
	Rect2(34,-145,120,79),Rect2(34,20,120,125),
	Rect2(176,-145,159,125),Rect2(176,20,159,125),
	Rect2(335,-85,55,34),Rect2(335,20,55,65)]

# The edge of the public footway is 8.5 m from the median. Keep the
# private paths out of the medical plaza and the occupied ground floor.
static func approaches():
	var paths=[]
	for row in WINGS:
		if row==OPEN_FLAT or absf(row[2])>=60. or row[1]>=335:continue
		var side=signf(row[2])
		var x=row[1]-side*(3. if row[0]<4 else 0.)
		if x==-140. and side>0.:
			# Dogleg round the permanent parking bay. Shared edges only.
			paths.append_array([Rect2(-141.,16.,2.,4.),Rect2(-144.,14.,5.,2.),Rect2(-144.,8.5,2.,5.5)])
		else:
			paths.append(Rect2(x-1.,-20. if side<0. else 8.5,2.,11.5))
	return paths

static func stamp(mask,plot,value):
	var r=plot.intersection(YARD)
	if r.has_area():mask.fill_rect(Rect2i((r.position-YARD.position)*2.,r.size*2.),Color(value,0.,0.))

func courts(g):
	# One opaque surface with a half-metre land-use mask. Bake intersections
	# into the mask so none of the entrance paths and slabs are coplanar.
	var mask=Image.create(int(YARD.size.x*2),int(YARD.size.y*2),false,Image.FORMAT_R8)
	for slab in footprints():stamp(mask,slab.grow(2.),.77)
	if g.get("region") and g.region:
		for r in g.region.boroughs.plan_for(20).paths:stamp(mask,r,.77)
	for row in WINGS:
		var facing=row[3]
		var side=-1. if row[2]<0 else 1.
		var entrance=3. if row[0]<4 else 0.
		var center=Vector2(row[1],row[2])
		var access=SERVICE_S if side>0. else SERVICE_N
		var x=center.x-side*entrance
		if absf(center.y)<60.:
			stamp(mask,Rect2(x-1.,minf(center.y,side*20.),2.,absf(center.y)-20.),1.)
		elif facing==0 or facing==2:
			var end=center.x+(-16. if facing==0 else 16.)
			stamp(mask,Rect2(minf(center.x,end),center.y-1.+(entrance if facing==0 else -entrance),16.,2.),1.)
			stamp(mask,Rect2(end-1.,minf(center.y,access)-4.,2.,absf(center.y-access)+8.),1.)
		else:
			stamp(mask,Rect2(center.x-1.,minf(center.y,access),2.,absf(center.y-access)),1.)
	for plot in LAWNS:
		var sign_z=signf(plot.get_center().y)
		stamp(mask,Rect2(plot.position.x,(SERVICE_S if sign_z>0. else SERVICE_N)-2.,plot.size.x,4.),.53)
	stamp(mask,Rect2(361.5,-73.,3.,22.),1.)
	# Clip the yard pass to the independent lots. This leaves the
	# clinic forecourt, bus station and through streets entirely untouched.
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paths=approaches()
	for walk in paths:stamp(mask,walk,1.)
	for plot in LAWNS+paths:
		for ec in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var pos=plot.position+plot.size*ec
			tool.set_normal(Vector3.UP)
			tool.set_uv((pos-YARD.position)/YARD.size)
			tool.add_vertex(Vector3(pos.x,.009,pos.y))
	var tiles=MeshInstance3D.new()
	tiles.mesh=tool.commit()
	court_material(g,mask)
	tiles.material_override=paving
	tiles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tiles)
	_process(1.)
	var region=g.get("region")
	if not region:return
	var grass=g.region.herbs
	if grass.courts.is_empty():grass.courts=grass.Survey.Beds.planting_plan(mask,LAWNS,YARD)
	# Engine visibility_range_end is applied to the centre of a MultiMesh.
	# A single draw for 605 metres hid grass under the player's feet at both
	# ends. Give each lot its own centre and an independent random stream.
	for i in LAWNS.size():garden(g.region.grove,mask,i)

static func patch_ok(mask,lot:Rect2,pt:Vector2,r:float)->bool:
	if not lot.grow(-r).has_point(pt):return false
	var q=Vector2i((pt-YARD.position)*2.)
	if mask.get_pixelv(q).r>.1:return false
	for off in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		if mask.get_pixelv(Vector2i((pt+off*r-YARD.position)*2.)).r>.1:return false
	return true

func garden(grove,mask,index:int):
	var lot=LAWNS[index]
	var group=Node3D.new()
	group.name="Garden_%02d"%index
	add_child(group)
	var dice=RandomNumberGenerator.new()
	dice.seed=98456+index*173
	var bushes=[]
	var grass=[]
	var margin=lot.grow(-.65)
	for i in floori(lot.get_area()/84.):
		var at=margin.position+Vector2(dice.randf(),dice.randf())*margin.size
		if not patch_ok(mask,lot,at,.29):continue
		var angle=dice.randf_range(.0,TAU)
		var size=dice.randf_range(.62,1.52)
		# Plants spread out of old beds towards the edges of the entry walks.
		if i%4==0 and patch_ok(mask,lot,at,size*.61):
			grove.add_pose(bushes,Vector3(at.x,-.093,at.y),angle,size)
		for j in 4:
			var pos=at+Vector2.from_angle(angle+2.4*j)*(.411*j)
			var h=dice.randf_range(.39,.79)
			if patch_ok(mask,lot,pos,h*.41):
				grove.add_pose(grass,Vector3(pos.x,-.022,pos.y),angle+j,h)
	# Along the street most front gardens are only two metres deep. An
	# area-weighted scatter alone leaves them nearly empty. Plant in runs
	# with real gaps at gates, avoiding the entrances and paved aprons.
	if absf(lot.get_center().y)-lot.size.y*.5<21.:
		var side=signf(lot.get_center().y)
		var x=margin.position.x
		while x<margin.end.x:
			x+=dice.randf_range(1.48,5.93)
			var row=dice.randi_range(2,7)
			var depth=dice.randf_range(.91,2.31)
			for j in row:
				x+=dice.randf_range(.53,1.07)
				var at=Vector2(x,(20.+depth+dice.randf_range(-.34,.34))*side)
				var angle=dice.randf_range(.0,TAU)
				var h=dice.randf_range(.57,1.08)
				if j%2==0 and patch_ok(mask,lot,at,h*.61):
					grove.add_pose(bushes,Vector3(at.x,-.081,at.y),angle,h)
				for k in 3:
					var pos=at+Vector2.from_angle(angle+2.4*k)*(.74-.22*k)
					if patch_ok(mask,lot,pos,.26):
						grove.add_pose(grass,Vector3(pos.x,-.024,pos.y),angle+k,dice.randf_range(.29,.69))
	grove.batch(group,GROVE.Kind.SCRUB,bushes,true)
	grove.batch(group,GROVE.Kind.GRASS,grass,true)

func court_material(g,mask):
	var file="port_court"
	var ground=g.terrain.field
	paving=ShaderMaterial.new()
	paving.shader=Shader.new()
	paving.shader.code=ground.source(file,FileAccess.get_file_as_string("res://"+file+".gdshader"))
	ground.bind(g.zone.materials,paving,file)
	if g.get("region") and g.region:
		preload("res://city_passage.gd").bind(paving,g.region.boroughs.plan_for(20))
	paving.set_shader_parameter("back_streets",Vector2(SERVICE_N,SERVICE_S))
	paving.set_shader_parameter("plan",ImageTexture.create_from_image(mask))
	for key in ["slab","slab_nr"]:paving.set_shader_parameter(key,facade.get_shader_parameter(key))

# Reuse the same plates on the harbour, eastern row and cedar road.
func facade_material(zone):
	windows=zone.windows
	facade=ShaderMaterial.new()
	facade.shader=Shader.new()
	facade.shader.code=FileAccess.get_file_as_string("res://port_blocks.gdshader")
	var media=zone.materials
	for key in ["brick","lime","concrete","mineral"]:media.load_pair(key)
	for pair in [["brick","fired"],["lime","lime"],["concrete","slab"]]:
		facade.set_shader_parameter(pair[1],media.pigments[pair[0]])
		facade.set_shader_parameter(pair[1]+"_nr",media.grain[pair[0]])
	if not media.pigments.has("landing"):media.pigments.landing=media.image("landing")
	facade.set_shader_parameter("panels",media.pigments.landing)
	if not media.pigments.has("harbour_paint"):media.pigments.harbour_paint=media.image("harbour_paint")
	facade.set_shader_parameter("end_walls",media.pigments.harbour_paint)
	facade.set_shader_parameter("grain",media.pigments.mineral)
	facade.set_shader_parameter("glaze",zone.clouds.get_shader_parameter("cloudbank"))
	_process(1.)

func erect(zone,rows=WINGS,number_offset=0,materials=null):
	shift=zone.shift
	var available=FileAccess.file_exists("res://art/port_urban.glb")
	var groups=[]
	if materials:
		groups=materials[0];facade=materials[1];windows=zone.windows
		set_process(false)
	elif available:
		var root=zone.make_asset("port_urban")
		for piece in root.find_children("*","MeshInstance3D",true,false):groups.append(piece.mesh)
		root.free()
		available=groups.size()==HEIGHTS.size()
	if available:
		if not materials:facade_material(zone)
	else:
		# Older art directories have no URBAN conversion. Fit the skyline
		# meshes to the same plate boundaries, retaining the recessed corners.
		set_process(false)
	var details=PROPS.new()
	add_child(details)
	details.setup(zone)
	var poses={}
	for index in rows.size():
		var row=rows[index]
		var kind=row[0]
		var height=HEIGHTS[kind]
		var new_roof=row.size()>5 and available
		if new_roof:height-=1.
		var cut=4. if row in [OPEN_FLAT,OPEN_STORE,OPEN_COURT,MARKET] else 0.
		var rise=row[4] if row.size()>5 else 0.
		var pose=Transform3D(Basis(Vector3.UP,row[3]*PI*.5),Vector3(row[1],rise-.035,row[2]))
		for rect in plates(row):
			var mid=rect.get_center()
			var size=Vector3(rect.size.x,height-cut,rect.size.y)
			var center=Vector3(mid.x,rise+(height+cut)*.5-.035,mid.y)
			if row.size()>5:
				var plinth=row[5]
				details.box(Vector3(mid.x,rise-plinth*.5-.02,mid.y),Vector3(size.x+.105,plinth,size.z+.105),zone.surf("756f66","concrete"))
				center.y-=plinth*.5
				size.y+=plinth
			var body=zone.collide(self,center,size)
			body.set_meta("surface","stone")
			body.set_meta("impact_depth",.24)
			if not available:
				var shell=zone.make_asset(["Building_1","Building_5","Building_11"][kind%3])
				var bounds=zone.bounds(shell)
				shell.scale=size/bounds.size
				shell.position=center-bounds.get_center()*shell.scale
				add_child(shell)
		if not available:continue
		detail(details,zone,pose,kind,index+number_offset,cut>0.)
		if new_roof:preload("res://west_roofs.gd").new().install(details,pose,kind,index+number_offset,HEIGHTS[kind])
		if cut>0.:
			upper_floors(groups[kind],pose,cut,kind)
			continue
		if not poses.has(kind):poses[kind]=[]
		poses[kind].append(pose)
	details.finish()
	details.set_process(false)
	for kind in poses:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=kind>=4
		mm.mesh=groups[kind]
		mm.instance_count=poses[kind].size()
		for i in mm.instance_count:
			var pose:Transform3D=poses[kind][i]
			mm.set_instance_transform(i,pose)
			if mm.use_custom_data:
				var pos=Vector2i(roundi(pose.origin.x),roundi(pose.origin.z))
				var design=MURALS.get(pos,0)
				mm.set_instance_custom_data(i,Color(absf(design)*.2,float(design<0),.375,0.))
		var draw=MultiMeshInstance3D.new()
		draw.multimesh=mm
		draw.material_override=facade
		draw.name="URBAN_%d"%kind
		add_child(draw)

	return [groups,facade] if available else null

func upper_floors(source,pose,cut,kind):
	# Both square URBAN variants have a complete edge loop at the storey
	# boundary. Keep the original UVs and omit only the triangles below it.
	var src=source.surface_get_arrays(0)
	var vertices=src[Mesh.ARRAY_VERTEX]
	var indices=src[Mesh.ARRAY_INDEX]
	if not indices or indices.is_empty():indices=range(vertices.size())
	var upper=PackedInt32Array()
	for i in range(0,indices.size(),3):
		if minf(vertices[indices[i]].y,minf(vertices[indices[i+1]].y,vertices[indices[i+2]].y))<cut-.001:continue
		for k in 3:upper.append(indices[i+k])
	src[Mesh.ARRAY_INDEX]=upper
	var draw=MeshInstance3D.new()
	draw.name="URBAN_%d_Upper"%kind
	draw.mesh=ArrayMesh.new()
	draw.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src)
	draw.transform=pose
	draw.material_override=facade
	add_child(draw)

# No per-window nodes. Use the existing steel, stone and zinc instancing
# groups. Square shells have five bays on -X. Elbows have three, centred
# at 0, 6, 12 rather than on the three-metre lobby opening.
func architectural_trim(p,z,pose,index,large,cut,balcony,floors):
	var edge=10.5 if large else 8.5
	var bays=[0.,6.,12.] if large else [-6.,-3.,0.,3.,6.]
	var angle=pose.basis.get_euler().y
	var sill=z.surf("99937e","concrete")
	var frame=z.surf("393c39","steel")
	var pipe=z.surf("665953","steel")
	var drip=z.surf("817e71","zinc")
	var wood=z.surf("8b7154","wood")
	for j in floors:
		var y=j*4.
		if j==0 and cut:continue
		for col in bays:
			if j==0 and not large and col==.0:continue
			var front=-edge-.067
			# Asymmetric trim on stone and exposed brick stacks.
			if j==0 or (index+int(col))%4==0:
				p.box(pose*Vector3(front+.048,y+3.447,col),Vector3(.065,.109,1.276),sill,"",angle)
			if j>0:continue
			if posmod(index+int(col),7)==3:
				for k in 5:
					p.box(pose*Vector3(front-.025,2.354,col-.442+.221*k),Vector3(.023,2.046,.027),frame,"",angle)
				for k in [1.733,2.992]:
					p.box(pose*Vector3(front-.035,k,col),Vector3(.031,.042,1.106),pipe,"",angle)
			if posmod(index+int(col),11)==8:
				# One shuttered window, leaving the actual entry unaffected.
				for k in 2:
					var basis=pose.basis*Basis(Vector3.RIGHT,-.21 if k==0 else .029)
					var pos=pose*Vector3(front-.033-.041*k,1.66+.36*k,col)
					p.bucket(wood).append(Transform3D(basis.scaled_local(Vector3(.042,.218,1.31)),pos))
			if index%4!=2:
				# Vented crawl space below the first sill.
				p.box(pose*Vector3(front+.058,.537,col),Vector3(.023,.236,.527),frame,"",angle)
				for k in 3:p.box(pose*Vector3(front+.038,.462+.073*k,col),Vector3(.036,.026,.518),drip,"",angle)
		if j>0 and (j+index)%4!=1:
			# Raised parapet seams and an underside rail support the overhang.
			for v in [-1.02,.0,1.02]:
				p.box(pose*Vector3(-edge-1.412,y+1.49,balcony+v),Vector3(.019,.798,.051),pipe,"",angle)
			p.box(pose*Vector3(-edge-1.264,y+.833,balcony),Vector3(.137,.093,3.35),frame,"",angle)
	if cut:return
	var door=3. if large else .0
	var side=door-1.352
	# Junction box, conduit up to the rain hood and a porcelain service light.
	p.box(pose*Vector3(-edge-.061,1.598,side),Vector3(.144,.489,.328),pipe,"",angle)
	p.box(pose*Vector3(-edge-.139,1.601,side),Vector3(.027,.421,.279),drip,"",angle)
	p.box(pose*Vector3(-edge-.165,1.538,side+.071),Vector3(.039,.048,.091),frame,"",angle)
	p.box(pose*Vector3(-edge-.069,2.273,side),Vector3(.048,.857,.048),frame,"",angle)
	p.box(pose*Vector3(-edge-.59,2.644,door),Vector3(.297,.108,.574),frame,"",angle)
	p.box(pose*Vector3(-edge-.59,2.56,door),Vector3(.222,.071,.448),z.surf("cfc8ae","enamel"),"",angle)

func detail(p,zone,pose,kind,index,accessible=false):
	var large=kind<4
	var h=HEIGHTS[kind]-.96
	var edge=10.5 if large else 8.5
	var entry=3. if large else 0.
	var axis=pose.basis.get_euler().y
	var steel=zone.surf("665953","steel")
	var black=zone.surf("393c39","steel")
	var concrete=zone.surf("99937e","concrete")
	var enamel=zone.surf("335967","steel")
	var door=pose*Vector3(-edge,0,entry)
	var outward=pose.basis*Vector3.LEFT
	# Rain hood, weathered steel ties and enamel building number.
	p.box(door+outward*.78+Vector3.UP*2.788,Vector3(1.62,.184,3.48),concrete,"",axis)
	p.box(door+outward*1.577+Vector3.UP*2.722,Vector3(.091,.189,3.49),black,"",axis)
	for z in [-1.44,1.44]:
		p.strut(pose*Vector3(-edge,3.37,entry+z),pose*Vector3(-edge-1.39,2.84,entry+z),.05,steel)
	var num=pose*Vector3(-edge-.044,2.142,entry+1.647)
	p.box(num,Vector3(.082,.5,.706),enamel,"",axis)
	p.sign_text("14А" if index==WINGS.size() and kind==6 and pose.origin.x==84. else "%02d"%(index+1),num+outward*.052,.336,"e8dcbd",axis-PI*.5)
	# Two-piece downpipe, rooftop furnace flue and occasional TV aerial.
	var z=(-4.5 if large else -8.5)+.581
	p.box(pose*Vector3(-edge-.093,h*.5,z),Vector3(.17,h-.56,.17),steel,"",axis)
	p.strut(pose*Vector3(-edge-.093,.321,z),pose*Vector3(-edge-.394,.121,z),.164,steel)
	# Seal inaccessible entrances with planks and roof old steel balconies
	# along a single window stack. Keep walkways clear under the projections.
	var timber=zone.surf("8b7154","wood")
	var paint=zone.surf(["6f887b","914c38","698391","9d8463"][index%4],"steel")
	var planks=1.15 if large else .876
	for s in [-1.,1.]:
		if accessible:break
		var frame=pose.basis*Basis(Vector3.RIGHT,s*(.12+.042*(index%3)))
		var board=pose*Vector3(-edge-.076+.04*s,1.22+.43*s,entry)
		p.bucket(timber).append(Transform3D(frame.scaled_local(Vector3(.067,.188,planks*2.)),board))
	var balcony=entry+3.*(1. if index%2==0 else -1.)
	var floors=roundi(h/4.)
	architectural_trim(p,zone,pose,index,large,accessible,balcony,floors)
	for j in floors:
		p.box(pose*Vector3(-edge-.093,1.55+j*4.,z),Vector3(.219,.086,.242),black,"",axis)
		if j==0 or (j+index)%4==1:continue
		var y=j*4.+.95
		var base=pose*Vector3(-edge,y,balcony)
		p.box(base+outward*.695,Vector3(1.447,.213,3.36),concrete,"",axis)
		p.box(base+outward*1.35+Vector3.UP*.55,Vector3(.109,.853,3.21),paint,"",axis)
		p.box(base+outward*1.35+Vector3.UP*1.051,Vector3(.135,.093,3.266),black,"",axis)
		for s in [-1.,1.]:
			var side=base+pose.basis.z*1.552*s
			p.box(side+outward*.67+Vector3.UP*.55,Vector3(1.36,.869,.092),paint,"",axis)
			p.box(side+outward*.67+Vector3.UP*1.05,Vector3(1.352,.091,.1),black,"",axis)
		for bar in [-1.56,-.51,.51,1.56]:
			p.box(base+pose.basis.z*bar+outward*1.413+Vector3.UP*.563,Vector3(.054,.922,.055),steel,"",axis)
	var stack=pose*Vector3(4.,h+.913,4.)
	p.box(stack,Vector3(1.545,1.842,1.191),concrete,"",axis)
	p.box(stack+Vector3.UP*.979,Vector3(1.724,.238,1.396),black,"",axis)
	if index%3!=0:
		var base=pose*Vector3(-4.,h,5.)
		p.strut(base,base+Vector3.UP*4.18,.09,steel)
		for k in 3:
			var a=base+Vector3.UP*(3.18+.455*k)
			var arm=pose.basis*Vector3.RIGHT*(1.73-.35*k)
			p.strut(a-arm,a+arm,.061,black)
		for s in [-1.,1.]:
			p.strut(base+Vector3.UP*2.92,base+pose.basis*Vector3(0,.03,2.37*s),.027,steel)

func _process(dt):
	clock-=dt
	if clock>0. or not facade:return
	clock=.38
	facade.set_shader_parameter("weather",Vector2(shift.wetness,shift.snow_depth))
	facade.set_shader_parameter("skyline",windows.sky_colour)
	facade.set_shader_parameter("sun_dir",shift.sun_dir)
	facade.set_shader_parameter("light_cycle",Vector4(shift.daylight,1.-smoothstep(-8.,.5,shift.air),shift.overcast,1.-smoothstep(.013,.31,absf(shift.sun_dir.y))))
	if paving:
		paving.set_shader_parameter("weather",Vector2(shift.wetness,shift.snow_depth))
		paving.set_shader_parameter("season",shift.season)
