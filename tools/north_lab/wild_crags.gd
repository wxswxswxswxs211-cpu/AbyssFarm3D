extends RefCounted
# A small outcrop is batched in local metres. The irregular faces are
# projected in world space by the same gneiss material as the forest.
const UP=Vector3.UP
const F=Vector3.FORWARD
var form=preload("res://field_guide.gd").new()
var stone:MeshInstance3D
var rng=RandomNumberGenerator.new()
var root:Node3D
var solid:StaticBody3D

func start(g,parent,name_,seed_):
	root=parent
	stone=MeshInstance3D.new()
	stone.name=name_
	root.add_child(stone)
	stone.material_override=g.zone.woods.paints.gneiss
	rng.seed=seed_
	solid=StaticBody3D.new()
	solid.set_meta("surface","stone")
	solid.name=name_+"Faces"
	root.add_child(solid)
	form.geo=SurfaceTool.new()
	form.geo.begin(Mesh.PRIMITIVE_TRIANGLES)
	form.geo.set_uv(Vector2.ZERO);form.geo.set_uv2(Vector2.ZERO)

func end():
	form.geo.index()
	stone.mesh=form.geo.commit()
	solid.force_update_transform()
	form.geo=null

func rock(center,radii,rot=Vector3.ZERO,physical=true):
	var a=rng.randf_range(-.19,.19)
	var tilt=Basis.from_euler(rot)
	var rings=[]
	var spots=PackedVector3Array()
	var n=rng.randi_range(6,9)
	var slope=rng.randf_range(-.24,.24)
	var scuffs=[]
	for i in n:scuffs.append(rng.randf_range(.876,1.045))
	for row in [[-1.,.719],[-.54,1.],[.58,.941],[.92,.69]]:
		var ring=[]
		for j in n:
			var v=j*TAU/n+a
			var size=row[1]*scuffs[j]*rng.randf_range(.956,1.073)
			var p=Vector3(cos(v)*size+slope*row[0],row[0]+rng.randf_range(-.096,.087),sin(v)*size)
			var q=center+tilt*(p*radii)
			ring.append(q);spots.append(q)
		rings.append(ring)
	for j in n:
		var next=(j+1)%n
		form.tri(center-tilt.y*radii.y,rings[0][j],rings[0][next],-tilt.y,Color.WHITE)
		form.tri(center+tilt.y*radii.y,rings[-1][j],rings[-1][next],tilt.y,Color.WHITE)
		for i in 3:
			var l=rings[i];var h=rings[i+1]
			var normal=(l[j]+l[next]+h[j]+h[next])*.25-center
			form.panel(l[j],l[next],h[next],h[j],normal,Color.WHITE)
	if physical:
		var shape=ConvexPolygonShape3D.new()
		shape.points=spots
		var slot=solid.create_shape_owner(solid)
		solid.shape_owner_add_shape(slot,shape)

# Ground-compensated additional conifers with colliding trunks.
static func grove(g,parent,poses):
	if poses.is_empty():return
	var grove_=g.region.grove
	grove_.batch(parent,grove_.Kind.SPRUCE,poses,true)
	var body=StaticBody3D.new()
	body.set_meta("surface","wood")
	parent.add_child(body)
	for tree in poses:
		var slot=body.create_shape_owner(body)
		body.shape_owner_add_shape(slot,grove_.trunk)
		body.shape_owner_set_transform(slot,Transform3D(Basis.IDENTITY,tree.origin+Vector3.UP*1.96))
	body.force_update_transform()
