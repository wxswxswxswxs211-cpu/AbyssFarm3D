extends SceneTree
# Standalone. Use the supplied residential kit read-only, without a running save.
const Blocks=preload("res://port_blocks.gd")
const Sash=preload("res://residential_sash.gd")
var t=preload("res://checks.gd").new()

func inspect(piece,expected):
	var original=piece.mesh
	var before=original.surface_get_arrays(0)
	var shell=before[Mesh.ARRAY_INDEX].size()/3
	var cut=Sash.new()
	var made=cut.fit(original)
	var tag=str(piece.name)+" "
	t.check(cut.apertures==expected,tag+str(expected)+" separate recesses")
	if made==original:return 0
	t.check(before[Mesh.ARRAY_VERTEX]==original.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] and made.surface_get_material(0)==original.surface_get_material(0),tag+"source unchanged")
	var window=made.get_aabb()
	var base=original.get_aabb()
	t.check(window.has_point(base.get_center()) and is_equal_approx(window.size.y,base.size.y) and is_equal_approx(window.size.x-base.size.x,.32),tag+"160 mm sill, original building height")
	var buffer=RenderingServer.mesh_get_surface(made.get_rid(),0)
	t.check(buffer.vertex_count<65536 and buffer.index_count==3*(shell+46*expected) and buffer.lods.size()==2,tag+"one 16-bit near draw with two coarser index sets")
	if buffer.lods.size()!=2:return 0
	var first=buffer.lods[0]
	var last=buffer.lods[1]
	t.check(first.edge_length<last.edge_length and first.index_data.size()==6*(shell+18*expected) and last.index_data.size()==6*shell,tag+"street and skyline budgets")
	var plain=PackedByteArray()
	plain.resize(6*shell)
	for i in 3*shell:plain.encode_u16(i*2,before[Mesh.ARRAY_INDEX][i])
	t.check(plain==last.index_data,tag+"far silhouette keeps exact original topology")
	var n=before[Mesh.ARRAY_VERTEX].size()
	var offsets={}
	var size=cut.points.size()
	var safe=true
	for j in range(n,size):
		var at=cut.points[j]
		var uv=cut.texels[j]
		var axis=cut.axes[j]
		if not at.is_finite() or not axis.is_normalized() or not uv.is_finite():safe=false
		if uv.x>=.0:
			offsets[Vector3i(((at+axis.round()*.143)*1000.).round())]=true
	t.check(safe and offsets.size()==4*expected,tag+"finite surfaces and four corners per pane")
	var vertices={}
	for j in n:
		var point=Vector3i((cut.points[j]*1000.).round())
		if offsets.has(point):vertices[point]=true
	t.check(vertices.size()==4*expected,tag+"every pane is 143 mm behind its reveal")
	var indices=made.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var collapsed=0
	for j in range(0,indices.size(),3):
		var a=cut.points[indices[j]]
		var b=cut.points[indices[j+1]]
		var c=cut.points[indices[j+2]]
		if (b-a).cross(c-a).length_squared()<.0000000001:collapsed+=1
	t.check(collapsed==0,tag+"positive triangle area "+str(collapsed))
	print("MESH ",piece.name," ",buffer.index_count/3," / ",first.index_data.size()/6," / ",shell)
	return cut.apertures

func pavements():
	var paths=Blocks.approaches()
	var mask=Image.create(int(Blocks.YARD.size.x*2),int(Blocks.YARD.size.y*2),false,Image.FORMAT_R8)
	var clear=true
	for route in paths:
		Blocks.stamp(mask,route,1.)
		for plot in Blocks.LAWNS:
			if plot.intersects(route):clear=false
		for peer in paths:
			if peer!=route and route.intersects(peer):clear=false
		if route.intersects(Rect2(-140.5,9.,5.,2.)):clear=false
	t.check(clear,"path polygons avoid duplicate coverage and parked car")
	var sources=0
	var ends=0
	for rect in paths:
		if is_equal_approx(absf(rect.position.y),8.5) or is_equal_approx(absf(rect.end.y),8.5):ends+=1
	for row in Blocks.WINGS:
		if row==Blocks.OPEN_FLAT or absf(row[2])>=60. or row[1]>=335:continue
		var side=signf(row[2])
		var center=row[1]-side*(3. if row[0]<4 else 0.)
		var pixel=Vector2i((Vector2(center,19.75*side)-Blocks.YARD.position)*2.)
		t.check(mask.get_pixelv(pixel).r>.99,"private entrance reaches verge at "+str(center))
		sources+=1
	t.check(ends==sources and sources>16,"public footway connections "+str(ends))

func _initialize():
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_file("res://art/port_urban.glb",state)!=OK:quit(2);return
	var model=doc.generate_scene(state)
	var expected=[72,54,126,126,39,39,39,39]
	var kit=model.find_children("*","MeshInstance3D",true,false)
	t.check(kit.size()==8,"supplied residential kit")
	var count=0
	for i in mini(kit.size(),expected.size()):count+=inspect(kit[i],expected[i])
	t.check(count==534,"all residential panes audited once")
	pavements()
	model.free()
	print("RESULT ",t.count," checks, ",t.errors," failures")
	quit(1 if t.errors else 0)
