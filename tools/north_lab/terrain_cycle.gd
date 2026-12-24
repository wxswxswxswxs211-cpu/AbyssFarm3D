extends RefCounted

# Station Street, the lane by the grocer, the southern route and its
# northern L-shaped extension share the same asphalt GLB.
const AXIS=6.5
const BEND=-219.85
const WIDTH=3.59
var ground:ShaderMaterial
var trail=preload("res://snow_trail.gd").new()
var pavement:ShaderMaterial
var verge:MultiMeshInstance3D
var meadow=preload("res://warm_verge.gd").new()
var rain_marks:ShaderMaterial
var foliage=[]
var caps=[]
var last_season=-1
var last_snow=-1.
var last_ice=-1.
var last_water=-1.
var last_storm=-1.

static func road(p:Vector3)->bool:
	if p.y>.55 or p.y<-.32:return false
	if absf(p.z-12.15)<=3.63 and absf(p.x)<41.555:return true
	if absf(p.z-BEND)<=WIDTH and p.x>=-181.5 and p.x<=AXIS+WIDTH:return true
	if p.z<BEND or p.z>144.77:return false
	var half_width=WIDTH
	if p.z>=-14. and p.z<3.57:half_width=1.75
	elif p.z>=3.57 and p.z<8.53:half_width=.685
	elif p.z>=15.77 and p.z<31.8:half_width=1.99
	return absf(p.x-AXIS)<=half_width

static func drift(p:Vector3)->float:
	# The plough throws snow beyond the painted edge. At the bus stop,
	# checkpoint, yard and plant driveways the banks taper to ground level.
	if p.y>.55 or p.y<-.32:return 0.
	var edge=absf(p.x-AXIS)-WIDTH
	var along=p.z
	var amount=0.
	if p.x<-2. and p.z<-210.:
		edge=absf(p.z-BEND)-WIDTH
		along=p.x
		amount=smoothstep(-160.,-150.,along)*(1.-smoothstep(-14.,-3.,along))
		if p.z>BEND:amount*=smoothstep(11.,17.,absf(along+96.))
	elif along<-14.:
		amount=smoothstep(-214.,-205.,along)*(1.-smoothstep(-28.,-16.,along))
		if p.x>AXIS:
			amount*=smoothstep(5.,10.,absf(along+67.85))
			amount*=smoothstep(3.8,7.,absf(along-preload("res://road_hut.gd").DOOR.z))
	elif along>32.:
		amount=smoothstep(32.,42.,along)*(1.-smoothstep(136.,145.,along))
		if p.x<AXIS:amount*=smoothstep(7.,12.,absf(along-52.))*smoothstep(11.,18.,absf(along-118.))
	else:return 0.
	if amount<=0. or edge<.04 or edge>5.5:return 0.
	var ridge=1.04+.228*sin(.47*along)
	var shape=smoothstep(.04,ridge,edge)*(1.-smoothstep(ridge,4.7+.59*sin(.43*along),edge))
	return amount*shape*(.84+.105*sin(along*.654)+.055*cos(along*.37+edge))

# Concentrate vertices along the ploughed verges. Heights are supplied in
# UV2; changing snow depth only updates a uniform, never a mesh or collider.
static func _coordinates(bands):
	var samples=PackedFloat32Array()
	for band in bands:
		var x=band[0]
		while x<band[1]:
			samples.append(x)
			x+=band[2]
	samples.append(bands.back()[1])
	return samples

static func _land():
	var xs=_coordinates([[-306.,-18.,3.],[-18.,2.,2.],[2.,11.,.5],[11.,18.,1.],[18.,134.,4.]])
	var zs=_coordinates([[-353.,-229.,4.],[-229.,-210.,.5],[-210.,146.,2.],[146.,299.,4.]])
	var pts=PackedVector3Array()
	var weights=PackedVector2Array()
	var norm=PackedVector3Array()
	var indices=PackedInt32Array()
	var w=xs.size()
	for j in zs.size():
		for i in w:
			var p=Vector3(xs[i],-.02,zs[j])
			var a=pts.size()
			pts.append(p)
			weights.append(Vector2(drift(p),0.))
			norm.append(Vector3.UP)
			if i==0 or j==0:continue
			indices.append(a-w-1);indices.append(a-w);indices.append(a)
			indices.append(a-w-1);indices.append(a);indices.append(a-1)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=norm
	arrays[Mesh.ARRAY_TEX_UV2]=weights
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Cluster short grass off the road using a single batch. Keep the first
# metre of gravel and all widened junctions free of vegetation.
static func _tufts(z):
	var rng=RandomNumberGenerator.new()
	rng.seed=14032
	var stems=SurfaceTool.new()
	stems.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var p=dir*rng.randf_range(.025,.17)
		var blade=dir.cross(Vector3.UP)*rng.randf_range(.009,.026)
		stems.add_vertex(p+blade)
		stems.add_vertex(p-blade)
		stems.add_vertex(p*1.63+Vector3.UP*rng.randf_range(.083,.247))
	stems.generate_normals()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=stems.commit()
	var poses=[]
	for i in 750:
		var side=-1. if i%2 else 1.
		var leg=rng.randf_range(-208.,139.)
		var d=rng.randf_range(5.43,8.36)
		var center=Vector3(AXIS+side*d,-.024,leg)
		if leg>-27. and leg<39.:continue
		if i%3==1:center=Vector3(rng.randf_range(-150.,-11.),-.024,BEND+side*d)
		if drift(center)<.03:continue
		for j in rng.randi_range(3,8):
			var at=center+Vector3(rng.randf_range(-.58,.58),0.,rng.randf_range(-.58,.58))
			var size=Vector3.ONE*rng.randf_range(.42,1.26)
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0.,TAU)).scaled(size),at))
	batch.instance_count=poses.size()
	for i in poses.size():batch.set_instance_transform(i,poses[i])
	var field=MultiMeshInstance3D.new()
	field.multimesh=batch
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	field.material_override=mat
	z.add_child(field)
	return field

static func _material(file):
	# Same runtime loading as the sky, including in the asset-review project
	# where no editor import cache is available.
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=FileAccess.get_file_as_string("res://"+file+".gdshader")
	return m

func setup(g):
	var z=g.zone
	var snow=z.soil.material_override.albedo_texture
	ground=_material("season_earth")
	trail.setup(ground)
	ground.set_shader_parameter("grain",snow)
	z.soil.position=Vector3.ZERO
	z.soil.mesh=_land()
	z.soil.material_override=ground
	z.soil.custom_aabb=AABB(Vector3(-306.,-.03,-353.),Vector3(440.,.41,652.))
	z.soil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	verge=_tufts(z)
	pavement=_material("season_asphalt")
	pavement.set_shader_parameter("grain",snow)
	rain_marks=_material("season_ripple")
	rain_marks.set_shader_parameter("grain",snow)
	rain_marks.render_priority=1
	for key in ["roofs","bounds"]:
		rain_marks.set_shader_parameter(key,g.kit.rain.mesh.material.get_shader_parameter(key))
	meadow.setup(g,_material("season_meadow"))
	var leaves=_material("season_leaves")
	var overrides={}
	for mesh in z.weather_meshes:
		var kind=z.weather_meshes[mesh]
		for i in mesh.get_surface_count():
			var mat=mesh.surface_get_material(i)
			if not mat is StandardMaterial3D or not mat.albedo_texture:continue
			if kind=="road":
				pavement.set_shader_parameter("tar",mat.albedo_texture)
				mesh.surface_set_material(i,pavement)
			elif not "bark" in mat.resource_name.to_lower():
				mesh.surface_set_material(i,_leaf(leaves,mat,kind))
	# Imported billboard overrides bypass the GLB surfaces. These occur
	# in both individual props and instanced forest stands.
	for n in z.find_children("*","GeometryInstance3D",true,false):
		var mat=n.material_override
		if not mat is StandardMaterial3D:continue
		var mesh=null
		if n is MeshInstance3D:mesh=n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:mesh=n.multimesh.mesh
		if z.weather_meshes.has(mesh) and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			if not overrides.has(mat):overrides[mat]=_leaf(leaves,mat,z.weather_meshes[mesh])
			n.material_override=overrides[mat]
		elif mat.has_meta("snow_cap"):
			caps.append(n)
	tick(g)

func _leaf(base,original,kind):
	var mat=base.duplicate()
	var canopy=original.albedo_texture
	var bare=canopy
	if kind in ["tree04_winter","tree03","bush01_winter","bush02","bush03_winter"]:
		var tree=kind.begins_with("tree")
		canopy=_texture("tree03_fall" if tree else "bush2_fall")
		bare=_texture("tree04_winter" if tree else "bush1_winter")
	mat.set_shader_parameter("summer_tex",canopy)
	mat.set_shader_parameter("bare_tex",bare)
	mat.set_shader_parameter("pine",kind=="pine_tree_snow")
	mat.set_shader_parameter("has_bare",canopy!=bare)
	foliage.append(mat)
	return mat

var textures={}
func _texture(id):
	if not textures.has(id):
		var img=Image.load_from_file(ProjectSettings.globalize_path("res://art/"+id+".png"))
		img.generate_mipmaps()
		textures[id]=ImageTexture.create_from_image(img)
	return textures[id]

func tick(g):
	var s=g.zone.shift
	var depth=snappedf(clampf(s.snow_depth,0.,.36),.002)
	var ice=snappedf(s.ice,.01)
	var wet=snappedf(s.wetness,.01)
	var storm=snappedf(s.overcast,.025) if g.kit.raining and s.air>0. else 0.
	if s.season!=last_season or wet!=last_water or storm!=last_storm or depth!=last_snow:
		meadow.update(s.season,depth,wet,storm)
		for m in foliage:
			m.set_shader_parameter("storm",storm)
			m.set_shader_parameter("wet",wet)
		last_storm=storm
	# Draw expanding drops on wet, thawed asphalt only. The original road
	# pass remains untouched when dry, under snow or on black ice.
	var raining=storm>.01 and wet>.04 and depth<.013 and ice<.15
	if raining:
		if pavement.next_pass==null:pavement.next_pass=rain_marks
		rain_marks.set_shader_parameter("strength",storm*smoothstep(.04,.70,wet))
		rain_marks.set_shader_parameter("light_level",s.daylight)
	elif pavement.next_pass!=null:pavement.next_pass=null
	if s.season!=last_season or depth!=last_snow:
		verge.visible=depth<.11
		verge.material_override.albedo_color=Color(["8c8a50","637443","ae793e","876947"][s.season])
		ground.set_shader_parameter("season",s.season)
		ground.set_shader_parameter("depth_m",depth)
		pavement.set_shader_parameter("depth_m",depth)
		for m in foliage:
			m.set_shader_parameter("season",s.season)
			m.set_shader_parameter("depth_m",depth)
		if last_snow<0. or (depth>=.013)!=(last_snow>=.013):
			for cap in caps:cap.visible=depth>=.013
		last_snow=depth
		last_season=s.season
	if ice!=last_ice or wet!=last_water:
		pavement.set_shader_parameter("ice",ice)
		pavement.set_shader_parameter("wetness",wet)
		ground.set_shader_parameter("wetness",wet)
		last_ice=ice
		last_water=wet
