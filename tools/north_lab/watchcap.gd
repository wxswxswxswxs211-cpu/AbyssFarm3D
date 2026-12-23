extends RefCounted
# Rest-space measurements in millimetres, in survivor selection order.
# Each row is the centre of the rear hem (x, y, z), width and depth.
# The hair, hoods and helmets are part of the skin on most imported casts.
const FITS=[
	[0,1674,-66,212,257], [0,1675,-68,194,253],
	[-57,1676,56,195,234], [0,1693,-152,219,242],
	[14,1674,-60,219,232], [0,1680,-32,196,248],
	[0,1695,-69,177,211], [0,1686,-107,221,255],
	[0,1682,-114,209,242], [0,1659,-81,189,224],
	[0,1685,-98,222,264], [-18,1684,-108,298,269],
	[62,1667,-87,216,242], [0,1689,35,254,262],
	[0,1690,-110,211,246], [0,1683,-173,220,262],
	[0,1679,-185,232,262], [0,1692,-113,194,249],
	[0,1681,-177,230,254], [0,1692,-47,217,254],
	[0,1686,-173,238,261], [0,1684,-228,205,269],
	[0,1690,-177,198,268], [0,1695,-76,216,265],
	[0,1699,-114,189,246], [0,1687,-115,223,261],
	[0,1673,38,217,241], [0,1675,127,223,253],
	[0,1688,79,208,252], [0,1678,66,223,247],
	[0,1678,49,220,241], [0,1689,-107,216,255],
	[0,1680,128,222,251], [0,1687,33,217,251],
	[0,1690,-118,202,236], [0,1675,58,206,239],
	[0,1685,-16,207,240], [0,1687,83,204,235],
]
var origin:Vector3
var size:Vector3
var bare={}
var tucked={}

func attach(g,index):
	bare.clear()
	tucked.clear()
	var f=FITS[index]
	origin=Vector3(f[0],f[1],f[2])*.001
	size=Vector3(f[3],maxi(1828-f[1],142),f[4])*.001
	var rest=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
	# zone.fit already floors and centres the mesh. Cancel the joint's rest
	# translation AND rotation, then allow the socket to follow head motion.
	var dims=g.zone.bounds(g.cap).size
	g.cap.transform=rest.affine_inverse()*Transform3D(Basis.from_scale(size/dims),origin)
	# Centre each optional hairstyle on the same skull, inside the growth rig.
	for part in g.looks.hair.get_children():
		part.scale=Vector3(size.x/.207,1.,size.z/.251)
		part.position=Vector3(origin.x,.007,origin.z-rest.origin.z+.018*part.scale.z)
		# Keep the cropped fringe above the eyebrows without lifting the crown.
		var fringe=part.get_child(0)
		if fringe is MeshInstance3D and fringe.get_aabb().position.y>.10:
			fringe.scale.y=.86
			fringe.position.y=.035

func wear(mesh,visible):
	if not bare.has(mesh):bare[mesh]=mesh.mesh
	if visible and not tucked.has(mesh):tucked[mesh]=under_hat(bare[mesh])
	var next=tucked[mesh] if visible else bare[mesh]
	if next!=mesh.mesh:mesh.mesh=next

# Keep the original resource untouched. Build a fitted copy only when the
# cap is worn. This also works for hair and skin sharing the same material.
func under_hat(src:ArrayMesh):
	if src.get_aabb().end.y<origin.y-.045:return src
	var copy=ArrayMesh.new()
	copy.blend_shape_mode=src.blend_shape_mode
	for j in src.get_blend_shape_count():copy.add_blend_shape(src.get_blend_shape_name(j))
	for j in src.get_surface_count():
		var arrays=src.surface_get_arrays(j)
		var shapes=src.surface_get_blend_shape_arrays(j)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var covered=PackedInt32Array()
		var weights=PackedFloat32Array()
		for k in points.size():
			var v=points[k]
			if v.y<origin.y-.045:continue
			var p=(v-origin)/size
			# Front edge of the turnover is 22 mm higher than the back.
			var rise=.145*clampf(p.z+.5,0.,1.)
			var weight=clampf((rise-.105-p.y)*size.y/.025,0.,1.)
			if weight>=1.:continue
			covered.append(k)
			weights.append(weight)
			if weight>0.:continue
			var r=Vector2(p.x,p.z)
			# Tuck the upper scalp into a convex envelope inside the knit.
			var height=clampf((p.y-.40)/.55,0.,1.)
			var limit=.439*sqrt(1.-height*height)
			if r.length()>limit:r=r.normalized()*limit
			points[k]=origin+Vector3(r.x,minf(p.y,.94),r.y)*size
		arrays[Mesh.ARRAY_VERTEX]=points
		# glTF morphs imported in normalized mode carry absolute coordinates.
		# Keep the concealed scalp fitted even with several sliders at maximum.
		for shape in shapes:
			var targets:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
			for n in covered.size():
				var k=covered[n]
				var rest=points[k] if src.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else Vector3.ZERO
				targets[k]=rest.lerp(targets[k],weights[n])
			shape[Mesh.ARRAY_VERTEX]=targets
		copy.add_surface_from_arrays(src.surface_get_primitive_type(j),arrays,shapes)
		copy.surface_set_material(j,src.surface_get_material(j))
	return copy
