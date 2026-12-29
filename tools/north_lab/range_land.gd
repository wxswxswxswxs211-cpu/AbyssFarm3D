extends RefCounted
# One low-resolution survey surface, no physics, no decorative hills
# outside the map. Packed heights are decoded in the vertex stage.
const Raster=preload("res://bake_landform.gd")
const P=preload("res://coast_plan.gd")
const FAR=8620.
var sheet:MeshInstance3D
var ground:ImageTexture

func install(g):
	var im=Raster.read_grid()
	assert(im!=null and im.get_size()==Vector2i(Raster.WIDTH,Raster.HEIGHT))
	ground=ImageTexture.create_from_image(im)
	var material=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code=FileAccess.get_file_as_string("res://range_land.gdshader")
	var size=Vector2(Raster.WIDTH-1,Raster.HEIGHT-1)*Raster.STEP
	sheet=MeshInstance3D.new()
	sheet.name="Hinterland"
	var mesh=PlaneMesh.new()
	mesh.size=size
	mesh.subdivide_width=Raster.WIDTH-2
	mesh.subdivide_depth=Raster.HEIGHT-2
	sheet.mesh=mesh
	sheet.custom_aabb=AABB(Vector3(-size.x*.5,-190.,-size.y*.5),Vector3(size.x,1290.,size.y))
	sheet.material_override=material
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid=P.REGION.position+size*.5
	sheet.position=Vector3(mid.x,0.,mid.y)
	g.zone.add_child(sheet)
	for mat in [material,g.zone.post.material_override]:
		mat.set_shader_parameter("contour_grid",ground)
		mat.set_shader_parameter("grid_base",Vector3(P.REGION.position.x,P.REGION.position.y,Raster.STEP))
	weather(g)

func weather(g):
	var s=g.zone.shift
	var air=sheet.material_override
	air.set_shader_parameter("skyline",g.zone.natural_horizon)
	air.set_shader_parameter("light",Vector3(s.daylight,s.overcast,s.fog))
	g.zone.post.material_override.set_shader_parameter("veil",Vector2(s.season,s.snow_depth))
