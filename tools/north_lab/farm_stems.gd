extends "res://field_mesh.gd"
# The orchard and fields follow the same sun, precipitation, calendar and wind.
var crops=preload("res://farm_canopy.gd").new()
const Tussock=preload("res://field_herbs.gd")
var turf:ShaderMaterial
var growth
var rows=preload("res://orchard_rows.gd").new()
var detailed={}
var tool:SurfaceTool
var seed=RandomNumberGenerator.new()

func bake(zone):
	if growth:return
	prepare(zone)
	zone.woods.setup(zone.materials)
	turf=Tussock.dress(zone.materials,Tussock.Site.FRUIT)
	detailed.meadow=zone.woods.sward
	growth=ShaderMaterial.new()
	growth.shader=Shader.new()
	growth.shader.code=FileAccess.get_file_as_string("res://farm_growth.gdshader")
	crops.prepare(zone.materials)
	for kind in ["rice","flower","stubble","hay"]:
		detailed[kind]=crops.mesh(kind in ["rice","stubble"],kind in ["stubble","hay"])
	seed.seed=28591
	for kind in ["flake","mulch"]:
		begin_plant()
		match kind:
			"flake":leaf(O,X*.113,Z*.042,12,.5)
			"mulch":
				for i in 237:
					var theta=seed.randf()*TAU
					var dir=X.rotated(Y,theta)
					var at=dir*seed.randf_range(.18,3.957)+Y*seed.randf_range(.008,.032)
					var length=seed.randf_range(.139,.266)
					dir=dir.rotated(Y,i*2.403)
					leaf(at,dir*length,dir.cross(Y)*length*.345,11,seed.randf())
		detailed[kind]=finish_plant()
	rows.prepare(zone)
	detailed.merge(rows.near_parts)

func begin_plant():
	tool=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(growth)

func finish_plant():
	tool.index()
	var out=tool.commit()
	tool=null
	return out

func tri(a,b,c,k,colors):
	var normal=(c-a).cross(b-a).normalized()
	if normal.y<0.:normal=-normal
	if normal.length_squared()<.8:normal=Y
	tool.set_normal(normal)
	tool.set_uv(Vector2(k,colors.x));tool.add_vertex(a)
	tool.set_uv(Vector2(k,colors.y));tool.add_vertex(b)
	tool.set_uv(Vector2(k,colors.z));tool.add_vertex(c)

func diamond(a,b,c,d,k,colors):
	tri(a,b,c,k,colors)
	tri(a,c,d,k,Vector3(colors.x,colors.z,colors.y))

func leaf(a,axis,width,k,hue):
	var waist=a+axis*.486
	diamond(a,waist-width, a+axis+Y*.013,waist+width,k,Vector3(.49*hue,hue,.405+.595*hue))
