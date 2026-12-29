extends RefCounted
# The survey is fixed per landscape revision. Only numeric planting rows
# and byte maps are serialised. No scene resources or script objects.
const STORE="res://finishes/windbreak.bin"
const Land=preload("res://coast_plan.gd")
const Grove=preload("res://coast_grove.gd")
const Beds=preload("res://district_beds.gd")
const SECTOR=112.
const BURIAL=.042
static var charts={}
static var roots={}
static var shadows={}

static func chart(n):
	if charts.is_empty():
		var file=FileAccess.open_compressed(STORE,FileAccess.READ,FileAccess.COMPRESSION_ZSTD)
		assert(file!=null,"Run bake_windbreak.gd before testing the town edge")
		charts=file.get_var(false)
	return charts[n]

static func obstructions(n):
	if not roots.has(n):
		var points=PackedVector3Array()
		var rows=chart(n)[1]
		for i in range(0,rows.size(),6):
			if int(rows[i+5])!=Grove.Kind.SCRUB:points.append(Vector3(rows[i],rows[i+1],rows[i+2]))
		roots[n]=points
	return roots[n]

static func bind(k,mat):
	var cell=Rect2(Vector2(k)*Land.CELL,Vector2.ONE*Land.CELL)
	for row in Land.plots.get(k,[]):
		if row[3] not in ["city","town","quay","village"]:continue
		var region=Rect2(row[0]-row[1],row[1]*2.).grow(9.)
		if not cell.intersects(region):continue
		var n=row[4]
		if not shadows.has(n):
			var size=Vector2i(region.size)
			var cover=Image.create_from_data(size.x,size.y,false,Image.FORMAT_R8,chart(n)[2])
			cover.generate_mipmaps()
			shadows[n]=ImageTexture.create_from_image(cover)
		var a=region.position
		mat.set_shader_parameter("root_field",shadows[n])
		mat.set_shader_parameter("root_box",Vector4(a.x,a.y,1./region.size.x,1./region.size.y))
		return

static func install(forest,scene):
	var v=scene.plan
	var data=chart(v.index)
	scene.beds=Beds.new()
	scene.beds.restore(data[0])
	var rows:PackedFloat32Array=data[1]
	var sectors={}
	var root=Node3D.new()
	root.name="WoodMargins"
	scene.root.add_child(root)
	var body=StaticBody3D.new()
	body.name="OuterTrunks"
	body.set_meta("surface","wood")
	body.add_to_group("grove_trunks")
	for i in range(0,rows.size(),6):
		var p=v.here(Vector3(rows[i],0.,rows[i+2]))
		var local=Vector3(p.x,rows[i+1],p.y)
		var tile=Vector2i((p/SECTOR).floor())
		if not sectors.has(tile):sectors[tile]=[[],[],[],[]]
		var group=sectors[tile]
		var kind=int(rows[i+5])
		var height=rows[i+3]
		if kind!=Grove.Kind.SCRUB:
			var slot=body.create_shape_owner(body)
			body.shape_owner_add_shape(slot,forest.trunk)
			body.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,local+Vector3.UP*1.946))
		forest.add_pose(group[kind],local-Vector3.UP*(height*BURIAL),rows[i+4],height)
	if body.get_shape_owners().is_empty():body.free()
	else:root.add_child(body)
	scene.copses=[]
	for tile in sectors:
		var crown=Node3D.new()
		root.add_child(crown)
		var h=sectors[tile]
		forest.batch(crown,Grove.Kind.SPRUCE,h[Grove.Kind.SPRUCE],true)
		forest.batch(crown,Grove.Kind.BIRCH,h[Grove.Kind.BIRCH],true)
		forest.batch(crown,Grove.Kind.BARK,h[Grove.Kind.BIRCH],true)
		forest.batch(crown,Grove.Kind.SCRUB,h[Grove.Kind.SCRUB],true)
		var middle=v.global((Vector2(tile)+Vector2(.5,.5))*SECTOR)
		scene.copses.append([crown,middle])
