extends RefCounted
# Roadside plants occupy the established snow-bank footprint. The same
# seed is used on every load and never consumes the weather or AI stream.
var patches=[]
var material:ShaderMaterial
var stem_count=0
var tool:SurfaceTool

func triangle(a,b,c,kind):
	tool.set_uv(Vector2(kind,0.))
	tool.add_vertex(a);tool.add_vertex(b);tool.add_vertex(c)

func leaf(start,end,width,kind):
	var mid=start.lerp(end,.57)+Vector3.UP*.016
	triangle(start,mid+width,mid-width,kind)
	triangle(mid-width,mid+width,end,kind)

func cluster(rng):
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in 22:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var base=dir*rng.randf_range(.02,.23)
		var tip=base+dir*rng.randf_range(.03,.21)+Vector3.UP*rng.randf_range(.14,.43)
		leaf(base,tip,dir.cross(Vector3.UP)*rng.randf_range(.013,.034),0.)
	for i in 4:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var base=dir*rng.randf_range(.03,.23)
		var head=base*1.33+Vector3.UP*rng.randf_range(.33,.55)
		var edge=dir.cross(Vector3.UP)
		leaf(base,head,edge*.009,0.)
		leaf(base.lerp(head,.45),head+edge*.12-Vector3.UP*.07,dir*.022,0.)
		# Cream and yellow spring flowers. The second pair carry seed
		# heads instead, exposed progressively as the summer grasses rise.
		if i<2:
			for j in 5:
				var ray=dir.rotated(Vector3.UP,j*TAU/5.)
				triangle(head,head+ray*.047+Vector3.UP*.017,head+ray.rotated(Vector3.UP,.95)*.046+Vector3.UP*.018,1.)
		else:
			leaf(head,head+Vector3.UP*.145+dir*.047,edge*.023,2.)
			leaf(head,head+Vector3.UP*.145+dir*.047,dir*.018,2.)
	var mesh=tool.commit()
	tool=null
	return mesh

func distribution(g,rng):
	var groups={}
	for i in 2080:
		var side=-1. if i%2 else 1.
		var d=rng.randf_range(4.91,9.31)*side
		var centre=Vector3(g.terrain.AXIS+d,-.023,rng.randf_range(-208.,139.))
		if i%3==1:centre=Vector3(rng.randf_range(-151.,-12.),-.023,g.terrain.BEND+d)
		if g.terrain.drift(centre)<.052 or g.kit.covered_pixel(centre):continue
		var cell=Vector2i(floori(centre.x/39.),floori(centre.z/39.))
		if cell not in groups:groups[cell]=[]
		var variety=rng.randf()
		for j in rng.randi_range(3,7):
			var p=centre+Vector3(rng.randf_range(-.74,.74),0.,rng.randf_range(-.74,.74))
			if g.terrain.road(p) or g.kit.covered_pixel(p) or g.terrain.drift(p)<.012:continue
			var size=rng.randf_range(.50,1.23)
			var basis=Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(Vector3.ONE*size)
			groups[cell].append([Transform3D(basis,p),Color(variety,rng.randf(),rng.randf())])
	return groups

func generate(g):
	var rng=RandomNumberGenerator.new()
	rng.seed=746130
	var mesh=cluster(rng)
	return [mesh,distribution(g,rng)]

func setup(g,mat):
	material=mat
	var content=generate(g)
	var mesh=content[0]
	var groups=content[1]
	for cell in groups:
		var rows=groups[cell]
		if not rows:continue
		var batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=mesh
		batch.instance_count=rows.size()
		stem_count+=rows.size()
		var origin=Vector3(cell.x+.5,0.,cell.y+.5)*39.
		for i in rows.size():
			var pose=rows[i][0]
			pose.origin-=origin
			batch.set_instance_transform(i,pose)
			batch.set_instance_custom_data(i,rows[i][1])
		var field=MultiMeshInstance3D.new()
		field.position=origin
		field.multimesh=batch
		field.visibility_range_end=72.
		field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		field.material_override=material
		g.zone.add_child(field)
		patches.append(field)

func update(season,depth,wet,storm):
	var active=season in [0,1] and depth<.035
	for patch in patches:patch.visible=active
	material.set_shader_parameter("summer",season==1)
	material.set_shader_parameter("growth",1.-smoothstep(.001,.035,depth))
	material.set_shader_parameter("storm",storm)
	material.set_shader_parameter("wet",wet)
