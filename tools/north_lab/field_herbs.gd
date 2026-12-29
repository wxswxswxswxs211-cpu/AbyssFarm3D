extends RefCounted
# The floor layer has no gameplay colliders. Tangent vectors follow the
# length of the bend, not the face of a strip. A shared print contains twelve
# vertically registered plants. Its UV2 is constant across each rosette.
enum Site { COUNTRY, UNDERWOOD, FRUIT, DITCH }

static func dress(book,site:int):
	book.load_pair("sward")
	var ground=ShaderMaterial.new()
	ground.shader=Shader.new()
	ground.shader.code=FileAccess.get_file_as_string("res://herbs.gdshader")
	ground.set_shader_parameter("site",site)
	ground.set_shader_parameter("sprigs",book.pigments.sward)
	ground.set_shader_parameter("fibres",book.grain.sward)
	return ground

static func petal(builder,point:Vector3,edge:Vector3,uv:Vector2,mark:Vector2):
	builder.set_normal(edge)
	builder.set_uv(uv)
	builder.set_uv2(mark)
	builder.add_vertex(point)

# Four discrete heels per tussock, never camera-facing billboards. The first
# cross section bends out towards the open space, the second curls at the tip.
static func cluster()->ArrayMesh:
	var b=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 4:
		var theta=.43+2.39996*j
		var reach=Vector3.RIGHT.rotated(Vector3.UP,theta)
		var side=reach.cross(Vector3.UP).rotated(Vector3.UP,.54*sin(3.78*j))
		var base=reach*(.098 if j>0 else .018)
		var width=[.497,.392,.462,.419][j]
		var height=[.484,.365,.396,.333][j]
		var mark=Vector2(float(j),(.5+.47*sin(j*1.84)))
		var start=j*8
		for ring in 4:
			var rise=[.0,.439,.783,1.][ring]
			var lean=[.0,.047,.153,.208][ring]*(.55+.162*j)
			var edge=side.rotated(Vector3.UP,lean*(.813 if j%2 else -.76))
			var foot=base+reach*lean+Vector3.UP*((rise-.079)*height)
			for k in 2:
				var point=foot+edge*(float(k)-.5)*width*(.296+.827*pow(rise,.798))
				point.y+=rise*.051*sin(j*1.71+k*3.142)
				petal(b,point,edge,Vector2(k,1.-rise),mark)
			if ring==0:continue
			var index=start+ring*2
			for o in [-2,0,-1,-1,0,1]:b.add_index(index+o)
	# Close blades have their own folded silhouette when the camera looks
	# down on an otherwise edge-on tussock. The shader retreats them first.
	for k in 16:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,k*2.39996)
		var edge=dir.cross(Vector3.UP)
		var base=dir*(.026+.094*(1.+cos(k*4.72)))
		var h=.19+.134*(.5+.5*sin(k*2.782))
		var w=.0043+.0031*(.5+.5*sin(8.45*k))
		var mark=Vector2(4.,.5+.43*cos(k*3.861))
		var start=32+k*6
		for j in 3:
			var t=.5*j
			var at=base+dir*(t*t*(.16+.072*sin(k*.703)))+Vector3.UP*(t*h-.027)
			var wing=edge.rotated(Vector3.UP,t*1.26)
			for s in 2:
				var p=at+wing*((2.*s-1.)*w*(1.-.967*t*t))
				petal(b,p,wing,Vector2(float(s),1.-t),mark)
			if j==0:continue
			var index=start+j*2
			for o in [-2,0,-1,-1,0,1]:b.add_index(index+o)
	var a=b.commit_to_arrays()
	var middle=a[Mesh.ARRAY_INDEX].slice(0,72)
	var distant=PackedInt32Array()
	for j in 4:
		for ix in [0,6,1,1,6,7]:distant.append(8*j+ix)
	var mesh=ArrayMesh.new()
	# The angular tolerance is in local metres. The driver picks LOD
	# according to the camera and current viewport's pixel threshold.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.016:middle,.054:distant})
	return mesh

# Below shin height every leaf is a separate three-dimensional ribbon.
# Full, half and quarter density share the same root and bend positions.
const STRANDS=36
static func lawn()->ArrayMesh:
	var b=SurfaceTool.new()
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r=RandomNumberGenerator.new()
	r.seed=692926
	var far_=PackedInt32Array()
	for i in STRANDS:
		var direction=Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
		var at=direction*sqrt(r.randf())*.371
		var dir=direction.rotated(Vector3.UP,r.randf_range(-1.76,1.78))
		var h=r.randf_range(.171,.393)
		var w=r.randf_range(.0034,.0071)
		var tone=r.randf()
		var tangent=dir.cross(Vector3.UP).rotated(Vector3.UP,r.randf_range(-.54,.54))
		var foot=at-Vector3.UP*.026
		var bow=at+dir*r.randf_range(.013,.08)+Vector3.UP*(h*.612)
		var end=at+dir*r.randf_range(.062,.207)+Vector3.UP*h
		var brim=tangent.rotated(Vector3.UP,.72)
		var mark=i*5
		for j in 5:
			var rise=[.0,.0,.615,.615,1.][j]
			var p=[foot-tangent*w,foot+tangent*w,bow-brim*w*.75,bow+brim*w*.75,end][j]
			b.set_uv(Vector2(rise,tone))
			b.set_normal((Vector3.UP*.61+dir*.68-tangent*(.432-j%2)).normalized())
			b.add_vertex(p)
		for j in [0,2,1,1,2,3,2,4,3]:b.add_index(mark+j)
		if i<18:
			for j in [0,4,1]:far_.append(mark+j)
	var a=b.commit_to_arrays()
	var middle=a[Mesh.ARRAY_INDEX].slice(0,18*9)
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{.014:middle,.033:far_})
	return mesh
