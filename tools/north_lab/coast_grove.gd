extends RefCounted
# All transforms are local to a disposable 250 m cell. The placement stream
# is independent of both the order of cell visits and the weather simulation.
const LAND=preload("res://coast_plan.gd")
const RIDGE=preload("res://quay_ridge.gd")
enum Kind { SPRUCE, BIRCH, BARK, SCRUB, STONE, GRASS, FIR }
var parts:Dictionary={}
var granite=preload("res://glacial_stones.gd").new()
var distant:Dictionary={}
var crowns_layer=preload("res://local_boughs.gd").new()
var forms
var cover:FastNoiseLite
var trunk:CylinderShape3D

func setup(g):
	if forms:return
	cover=FastNoiseLite.new()
	cover.seed=31777
	cover.frequency=.0053
	cover.fractal_octaves=3
	trunk=CylinderShape3D.new()
	trunk.radius=.191;trunk.height=4.7
	forms=g.zone.woods
	forms.setup(g.zone.materials)
	crowns_layer.setup(g,forms)
	for kind in [Kind.SPRUCE,Kind.BIRCH,Kind.BARK,Kind.SCRUB,Kind.FIR]:
		var key=["needles","silverleaf","silver","thicket","","","furrow"][kind]
		parts[kind]=[forms.near_parts[key],Transform3D.IDENTITY,forms.paints[key]]
		if kind!=Kind.SCRUB:
			distant[kind]=[forms.distant_parts[key],Transform3D.IDENTITY,forms.paints[key]]
	granite.prepare(forms.paints.gneiss)
	# Existing estuary paths and forest spinneys also request the static
	# small-stone batch directly, with a buried origin and no cell survey.
	parts[Kind.STONE]=[granite.middle[0],Transform3D(Basis.IDENTITY,Vector3.UP*.24),forms.paints.gneiss]
	parts[Kind.GRASS]=[forms.sward,Transform3D.IDENTITY,forms.paints.rushes]
	weather(g)

func weather(g):
	forms.weather(g.zone.shift)

func batch(parent:Node3D,kind:int,poses:Array,detail:bool):
	if poses.is_empty():return
	var piece=parts[kind] if detail else distant.get(kind,parts[kind])
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=piece[0]
	mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i]*piece[1])
	var draw=MultiMeshInstance3D.new()
	draw.multimesh=mm
	if distant.has(kind):draw.extra_cull_margin=3.
	draw.name=["Spruce","Birch","Wood","Scrub","Granite","Rushes","Fir"][kind]
	draw.material_override=piece[2]
	if detail and distant.has(kind):draw.set_meta("crown_type",kind)
	if not detail or kind in [Kind.SCRUB,Kind.GRASS,Kind.STONE]:draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in [Kind.SCRUB,Kind.STONE,Kind.GRASS]:
		draw.visibility_range_end=390. if kind==Kind.STONE else 325. if kind==Kind.SCRUB else 246.
	if detail and kind in [Kind.SPRUCE,Kind.BIRCH,Kind.SCRUB]:
		crowns_layer.survey(draw,str(draw.name),poses)
	parent.add_child(draw)
	if kind==Kind.SPRUCE:batch(parent,Kind.FIR,poses,detail)

# Replace only the render surface. The instance buffer, seeds and physical
# trunks are unchanged. Hysteresis prevents reloading at every reversal.
func silhouette(parent:Node3D,distance:float):
	granite.range_at(parent,distance)
	var simplified=parent.get_meta("light_crown",false)
	var next=distance>(284. if simplified else 336.)
	if next==simplified:return
	parent.set_meta("light_crown",next)
	for n in parent.get_children():
		if not n.has_meta("crown_type"):continue
		var kind=n.get_meta("crown_type")
		n.multimesh.mesh=(distant if next else parts)[kind][0]

func add_pose(out:Array,pos:Vector3,angle:float,h:float):
	out.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*h),pos))

func grow(g,parent:Node3D,cell:Vector2i,detail:bool):
	var dice=RandomNumberGenerator.new()
	dice.seed=hash(Vector3i(cell.x,cell.y,72439))
	var origin=Vector2(cell*LAND.CELL)
	var trees:Array=[]
	var crowns:Array=[]
	var wood:Array=[]
	var brush:Array=[]
	var stones:Array=[]
	var grass:Array=[]
	var ground=g.region
	# Sampling a common coordinate noise field avoids visible cell boundaries.
	# Generate undergrowth on a separate pass, never advancing the tree RNG.
	for i in 98:
		var center=Vector2(dice.randf_range(1.,249.),dice.randf_range(1.,249.))
		var world=center+origin
		var density=cover.get_noise_2d(world.x,world.y)
		if density<-.18 and dice.randf()>.13:continue
		var pines=cover.get_noise_2d(world.x*.5+137.,world.y*.5)-density*.3
		var count=clampi(2+floori(density*5.),1,5)
		for j in count:
			var p=center
			if j:p+=Vector2.from_angle(j*2.4+center.y)*(4.+2.7*j)
			if minf(p.x,p.y)<.5 or maxf(p.x,p.y)>249.5:continue
			world=origin+p
			if LAND.clear_land(world.x,world.y):continue
			var h:float=ground.ground_at(world.x,world.y)
			if h<LAND.SEA+1. or h>492.:continue
			if LAND.FLOW.RIDGE.BOUNDS.has_point(world) and (absf(h-ground.ground_at(world.x+.68,world.y))>.533 or absf(h-ground.ground_at(world.x,world.y+.68))>.533):continue
			var frost=smoothstep(286.,490.,h)
			if dice.randf()<frost*.93:continue
			var pine=h>201. or dice.randf()<.54+pines
			var tall=dice.randf_range(10.4,18.7) if pine else dice.randf_range(7.6,13.6)
			tall*=1.-.59*frost
			var point=Vector3(p.x,h-.042*tall,p.y)
			var yaw=dice.randf_range(-PI,PI)
			if detail and h<360.:
				for k in 3:
					var f=Vector2.from_angle(yaw+2.4*k)*(.45+.25*k)
					var foot=ground.ground_at(world.x+f.x,world.y+f.y)
					add_pose(grass,Vector3(p.x+f.x,foot-.13,p.y+f.y),yaw+k,.76+.24*k)
			if pine:
				add_pose(trees,point,yaw,tall)
				if detail:add_pose(wood,point,yaw,tall*.71)
			else:
				add_pose(crowns,point,yaw,tall)
				add_pose(wood,point,yaw,tall)
	if RIDGE.touches(cell):
		RIDGE.add(self,ground,origin,cell,detail,trees,crowns,wood,brush,stones,grass)
		if detail:RIDGE.markers(g,parent,cell)
	batch(parent,Kind.SPRUCE,trees,detail)
	batch(parent,Kind.BIRCH,crowns,detail)
	batch(parent,Kind.BARK,crowns,detail)
	if not detail:return
	if not wood.is_empty():
		var haunts=PackedFloat32Array()
		for tree in wood:
			var pos=tree.origin
			haunts.append(pos.x);haunts.append(pos.y);haunts.append(pos.z)
			haunts.append(tree.basis.y.length());haunts.append(atan2(tree.basis.z.x,tree.basis.z.z))
		parent.set_meta("roosts",haunts)
		var body=StaticBody3D.new()
		body.set_meta("surface","wood")
		body.add_to_group("grove_trunks")
		body.name="Trunks"
		for tree in wood:
			var slot=body.create_shape_owner(body)
			body.shape_owner_add_shape(slot,trunk)
			body.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,tree.origin+Vector3.UP*1.96))
		parent.add_child(body)
	dice.seed=hash(Vector3i(cell.x,cell.y,21403))
	for i in 76:
		var x=dice.randf_range(1.,249.)
		var z=dice.randf_range(1.,249.)
		var p=origin+Vector2(x,z)
		if LAND.clear_land(p.x,p.y):continue
		if RIDGE.AREA.has_point(p) and RIDGE.clearance(p):continue
		var h:float=ground.ground_at(p.x,p.y)
		if h<LAND.SEA+.05:continue
		var yaw=dice.randf_range(-PI,PI)
		var alpine=smoothstep(231.,495.,h)
		var beach=h<LAND.SEA+1.1
		if beach or dice.randf()<.22+.73*alpine:
			var size=dice.randf_range(.28,1.05)*(1.+alpine*2.5)
			add_pose(stones,Vector3(x,h-size*.32,z),yaw,size)
			if beach or h>420.:continue
		elif dice.randf()<.73:
			add_pose(brush,Vector3(x,h-.13,z),yaw,dice.randf_range(.87,2.04))
		for k in 6:
			var ray=Vector2.from_angle(yaw+2.4*k)*(.29+.17*k)
			var foot=ground.ground_at(p.x+ray.x,p.y+ray.y)
			add_pose(grass,Vector3(x+ray.x,foot-.11,z+ray.y),yaw+k,dice.randf_range(.75,1.38))
	batch(parent,Kind.SCRUB,brush,true)
	granite.scatter(parent,ground,origin,stones)
	batch(parent,Kind.GRASS,grass,true)
