extends RefCounted
# Whole workbench assets are assembled once. All placements, hands and
# icon photographs instantiate the same mesh and material resources.
static func levels(m:ArrayMesh,loose=false):
	# Cook once per source, not once per instance. Keep full-resolution
	# vertices for posing and close contact, simplify indices at distance.
	var imp=ImporterMesh.new()
	for i in m.get_surface_count():
		imp.add_surface(Mesh.PRIMITIVE_TRIANGLES,m.surface_get_arrays(i),[],{},m.surface_get_material(i))
	imp.generate_lods(60.,43.,[])
	var steps=[]
	for i in imp.get_surface_count():
		var triangles=[]
		for j in imp.get_surface_lod_count(i):
			triangles.append(imp.get_surface_lod_indices(i,j).size()/3)
		steps.append(triangles)
	var ready
	if loose:
		# Set projected thresholds explicitly for loosely coupled fittings.
		# The automatic error on clear lenses is so small that it used
		# to drop two steps during a close-up. Use the SAME surfaces and
		# index buffers, synchronising their transition distances only.
		ready=ArrayMesh.new()
		for i in imp.get_surface_count():
			var table={}
			for j in imp.get_surface_lod_count(i):
				table[.00258*pow(1.813,j)]=imp.get_surface_lod_indices(i,j)
			ready.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,imp.get_surface_arrays(i),[],table)
			ready.surface_set_material(i,m.surface_get_material(i))
	else:
		ready=imp.get_mesh()
	ready.set_meta("lod_triangles",steps)
	return ready

static func finish(z,key:String,source:ArrayMesh):
	var m=levels(source,key in ["GasMask","ruck"])
	var parent=Node3D.new()
	var body=MeshInstance3D.new()
	body.mesh=m
	body.name="Body"
	parent.add_child(body)
	body.owner=parent
	m.resource_name=key
	var bundle=PackedScene.new()
	var err=bundle.pack(parent)
	assert(err==OK)
	z.cache[key]=bundle
	parent.free()

static func mip(tex:Texture2D):
	var im=tex.get_image()
	if im.has_mipmaps():return tex
	im.generate_mipmaps()
	var out=ImageTexture.create_from_image(im)
	out.resource_name=tex.resource_name
	return out

static func read_model(key:String):
	var m=preload("res://visage.gd").read_shape("field_"+key)
	for j in m.get_surface_count():
		var mat=m.surface_get_material(j)
		if mat.albedo_texture==null:continue
		var surface=ShaderMaterial.new()
		surface.resource_name=mat.resource_name
		surface.shader=preload("res://supplies.gdshader")
		surface.set_shader_parameter("colour",mip(mat.albedo_texture))
		surface.set_shader_parameter("detail",mip(mat.normal_texture))
		surface.set_shader_parameter("response",mip(mat.ao_texture))
		surface.set_shader_parameter("finish",{"Suede":1,"Seal":2}.get(mat.resource_name,0))
		m.surface_set_material(j,surface)
	return m

static func rucksack(z):
	var finish_by_part={}
	for texture in ["linen","saddle","twill"]:
		var fiber=z.materials.image("field_"+texture+"_fiber")
		var texture_n=z.materials.image("field_"+texture+"_normal")
		z.materials.pigments["field_"+texture]=fiber
		z.materials.grain["field_"+texture]=texture_n
		for k in {"linen":["Waxed"],"saddle":["Harness","Hardware"],"twill":["Webbing"]}[texture]:
			var cloth=ShaderMaterial.new()
			cloth.resource_name=k
			cloth.shader=preload("res://sailcloth.gdshader")
			cloth.set_shader_parameter("fiber",fiber)
			cloth.set_shader_parameter("normal_gl",texture_n)
			cloth.set_shader_parameter("part",["Waxed","Harness","Webbing","Hardware"].find(k))
			finish_by_part[k]=cloth
	for key in ["ruck","ruck_worn"]:
		var m=preload("res://visage.gd").read_shape("field_"+key)
		for j in m.get_surface_count():
			m.surface_set_material(j,finish_by_part[m.surface_get_material(j).resource_name])
		finish(z,key,m)

static func clothes(z):
	rucksack(z)
	var glove=read_model("mitts")
	finish(z,"mitts",glove)
	# A repairable cloth glove has a different palm. Reuse the fit
	# and all texture pages, leave the heavier glove independent.
	var woven=glove.surface_get_material(0).duplicate()
	woven.resource_name="Linen"
	woven.set_shader_parameter("finish",3)
	glove.surface_set_material(0,woven)
	finish(z,"mitt_linen",glove)
	var m=read_model("seal")
	var lens=ShaderMaterial.new()
	lens.shader=preload("res://lens.gdshader")
	lens.resource_name="SmokedGlass"
	m.surface_set_material(1,lens)
	finish(z,"GasMask",m)

static func hood(g,head):
	var holder=Node3D.new()
	holder.name="prop_GasMask"
	head.add_child(holder)
	var asset=g.zone.make_asset("GasMask")
	holder.add_child(asset)
	var bone=g.rig.get_bone_global_rest(g.rig.find_bone("head"))
	holder.transform=bone.affine_inverse()
	asset.position=Vector3(0,1.662 if g.female else 1.659,-.047 if g.female else -.051)
	asset.scale=Vector3(1.048 if g.female else 1.102,1.031,1.081)
	# Stretch only the flexible part behind the lens seats. The eye
	# windows and fitting threads remain rigid. Avoid shared overrides
	# on dropped gear, including masks worn by another preview rig.
	var body=asset.get_child(0)
	var worn=body.mesh.surface_get_material(0).duplicate()
	worn.set_shader_parameter("worn",true)
	body.set_surface_override_material(0,worn)
	body.lod_bias=1.29
	body.extra_cull_margin=.095
	return holder
