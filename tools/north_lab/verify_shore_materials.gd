extends "res://verify_frontage.gd"
# Exercise the in-game loader in an isolated copy. Both a missing mip
# chain and white-speckle high frequencies can shimmer at street scale.
const LIB=preload("res://shore_materials.gd")
var textures={}
func examine(kind):
	var spec=LIB.SHEETS[kind]
	var a=g.zone.surf("efeadd",kind)
	var b=g.zone.surf("7c8174",kind)
	var colour=a.albedo_texture
	var packed=a.normal_texture
	var size=int(spec[2])
	var span=float(spec[1])
	var tag=kind+" · "
	t.check(a.get_meta("north_finish","")==kind and a.uv1_triplanar and a.uv1_scale.is_equal_approx(Vector3.ONE/span) and colour.get_size()==Vector2.ONE*size and packed.get_size()==colour.get_size(),tag+"physical span and pair")
	t.check(a!=b and colour==b.albedo_texture and packed==b.normal_texture and not textures.has(colour) and not textures.has(packed) and colour!=packed,tag+"unique set shared across tints")
	textures[colour]=true
	textures[packed]=true
	t.check(a.normal_enabled and a.normal_scale>0. and packed==a.roughness_texture and a.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE and a.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC,tag+"surface relief, finish and oblique filtering")
	var im=colour.get_image()
	var nr=packed.get_image()
	t.check(im.has_mipmaps() and nr.has_mipmaps() and im.get_mipmap_count()==nr.get_mipmap_count() and im.get_mipmap_count()>=8,tag+"mip chains")
	if im.is_compressed():t.check(im.decompress()==OK,tag+" readable colour")
	if nr.is_compressed():t.check(nr.decompress()==OK,tag+" readable relief")
	var step=0.
	var low=1.
	var high=0.
	var normal=0.
	var gloss_min=1.
	var gloss_max=0.
	var n=0
	for y in range(1,size,5):
		for x in range(1,size,5):
			var l=im.get_pixel(x,y).get_luminance()
			low=minf(l,low);high=maxf(l,high)
			step+=absf(im.get_pixel((x+1)%size,y).get_luminance()-l)
			step+=absf(im.get_pixel(x,(y+1)%size).get_luminance()-l)
			var q=nr.get_pixel(x,y)
			normal=maxf(normal,maxf(absf(q.r-.5),absf(q.g-.5)))
			gloss_min=minf(q.b,gloss_min)
			gloss_max=maxf(q.b,gloss_max)
			n+=2
	step/=n
	print("FIELD %s  neighbour=%.5f  range=%.3f tilt=%.3f roughness=%.3f"%[kind,step,high-low,normal,gloss_max-gloss_min])
	t.check(normal>.006 and gloss_max-gloss_min>.005 and high-low>.04 and step<.05,tag+"readable structure without high contrast pixel scatter")

func scan(id):
	var n=g.zone.make_asset(id)
	var examined={}
	var ok=true
	var restored=0
	var tags=0
	for m in n.find_children("*","MeshInstance3D",true,false):
		for j in m.mesh.get_surface_count():
			var mat=m.mesh.surface_get_material(j)
			if not mat:continue
			var tx
			if mat is BaseMaterial3D:
				tx=mat.albedo_texture
				if tx and mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and LIB.WORKSHOP.has(id):ok=false
			elif mat is ShaderMaterial and mat.has_meta("north_finish"):
				tx=mat.get_shader_parameter("layout_map")
				var recipe=LIB.WORKSHOP[id][0]
				var book=g.zone.materials
				ok=ok and mat.get_shader_parameter("face_map")==book.pigments[recipe] and mat.get_shader_parameter("relief_map")==book.grain[recipe]
				restored+=1
			elif mat is ShaderMaterial and id=="road":
				tx=mat.get_shader_parameter("tar")
			elif mat is ShaderMaterial and id.begins_with("tree"):
				tx=mat.get_shader_parameter("summer_tex")
			if tx and not examined.has(tx):
				examined[tx]=true
				var im=tx.get_image()
				if im.get_width()>2 and im.get_height()>2:
					tags+=1
					ok=ok and im.has_mipmaps()
	n.free()
	print("ASSET ",id," atlases=",tags," overlaid=",restored)
	t.check(ok and tags>0,id+" imported atlas, mips and overlays")

func trip():
	if not OS.get_cmdline_user_args().has("--ward"):quit(1);return
	change_scene_to_file("res://review.tscn")
	for i in 12:await physics_frame
	g=current_scene;t.g=g;g.set_physics_process(false);g.running_tests=true
	t.check(g.zone.loft.apertures==6 and g.zone.loft.old_stairwell==8,"No.12 entry, south stair removal, upper windows intact")
	for kind in LIB.SHEETS:examine(kind)
	for id in LIB.WORKSHOP:scan(id)
	for id in ["tree12","tree3","road","ilya","mira","ref_m4","ref_romero","car","quay_bmw","quay_renault","water_cooler","Animal_Dog","Animal_Crow"]:scan(id)
	print("RESULT ",t.count," checks, ",t.errors," failures")
	await t.finish()
