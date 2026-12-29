extends RefCounted
# A metre here is a metre in the world. Keep pigment, fibre and cut
# joints at their own scales, even when instances use different tints.
# [bake index, repeat in metres, raster size, relief gain, metal fraction]
const SHEETS={
	"lime":[0,5.32,1024,.34,.0],
	"oil":[1,4.64,768,.23,.0],
	"enamel":[2,2.04,768,.19,.057],
	"lino":[3,4.48,1024,.28,.0],
	"perforated":[4,4.8,1024,.29,.0],
	"aggregate":[5,5.94,1024,.52,.0],
	"veneer":[6,2.17,768,.37,.0],
	"linen":[7,1.46,768,.32,.0],
	"plaster":[8,6.26,1536,.44,.0],
	"wood":[9,3.51,1024,.53,.0],
	"tile":[10,3.36,1024,.43,.0],
	"brick":[11,3.12,2048,.73,.0],
	"steel":[12,2.81,1024,.32,.29],
	"cloth":[13,1.28,768,.44,.0],
	"concrete":[14,6.74,1536,.57,.0],
	"snow":[15,5.67,1024,.49,.0],
	"slip":[16,3.6,1024,.51,.0],
	"leather":[17,1.11,768,.36,.0],
	"zinc":[18,1.79,768,.24,.47],
	"rubber":[19,1.13,512,.23,.0],
	"ash":[20,2.96,768,.42,.0],
	"roof":[21,4.68,1024,.74,.17],
	"paper":[22,1.43,512,.18,.0],
	"mineral":[23,11.37,768,.38,.0],
	"limestone":[24,2.82,1024,.566,.0],
	"flags":[25,4.672,1024,.742,.0],
	"thresh":[26,6.678,1024,.612,.0]
}
# The red and green channels contain the tangent-space normal. Blue is
# linear roughness. No copy of this texture per colour or instance.
var pigments={}
var grain={}
func image(name_):
	var stem:String="res://finishes/"+name_
	var im=Image.new()
	# The building and terrain library ships with baked BC7 mip chains.
	# Small independent atlases keep their native PNG registration.
	if FileAccess.file_exists(stem+".dds"):
		var err=im.load_dds_from_buffer(FileAccess.get_file_as_bytes(stem+".dds"))
		if err==OK and im.has_mipmaps() and im.get_format()==Image.FORMAT_BPTC_RGBA:
			if not OS.has_feature("bptc"):
				err=im.decompress()
		else:
			err=ERR_FILE_CORRUPT
		if err!=OK:
			push_error("Unreadable material "+stem+".dds")
			im=Image.new()
	if im.is_empty():
		im=Image.load_from_file(ProjectSettings.globalize_path(stem+".png"))
		assert(im and not im.is_empty(),stem)
		im.generate_mipmaps()
	var tex=ImageTexture.create_from_image(im)
	tex.resource_name=name_
	return tex

func load_pair(kind):
	if pigments.has(kind):return
	pigments[kind]=image(kind)
	grain[kind]=image(kind+"_nr")

func apply(s:StandardMaterial3D,kind:String):
	load_pair(kind)
	var info=SHEETS[kind]
	s.set_meta("north_finish",kind)
	s.albedo_texture=pigments[kind]
	s.normal_enabled=true
	s.normal_texture=grain[kind]
	s.normal_scale=info[3]
	s.roughness=1.
	s.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	s.roughness_texture=grain[kind]
	s.metallic=info[4]
	s.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	s.uv1_triplanar=true
	s.uv1_world_triplanar=true
	s.uv1_triplanar_sharpness=5.
	s.uv1_scale=Vector3.ONE/float(info[1])
	return s

# A GLB may put a door, a label, glass and masonry in the same atlas.
# Replace its physical substrate without overwriting the source or UVs.
const WORKSHOP={
	"Building_1":["aggregate",0],"Building_2":["plaster",0],
	"Building_5":["lime",0],"Building_11":["concrete",0],"home":["plaster",6],
	"wooden_fence_closed":["wood",1],"wooden_fence_broken":["wood",1],
	"Palet_stack":["ash",1],"Box_wood":["ash",1],"desk1_weathered":["veneer",2],
	"Metal_cabinet_1":["oil",3],"file_cabinet_large_open":["enamel",3],
	"Conditioner":["enamel",3],"Ventilation_2":["zinc",3],
	"armchair_red":["leather",4],"couch_green":["cloth",4],"conference_chair":["linen",4],
	"Bags_1":["linen",4],"Barrel_1":["steel",5],"Barrel":["steel",5],
	"Cargo_1_close":["steel",5],"Liquid_reservoir_1":["zinc",5],
	"Pipes_arch":["steel",5],"TrashCan":["steel",5],"metaltrashcan_beaten_filled":["zinc",5],
	"Cooling_tower":["concrete",0],"book_case":["veneer",7],"leaf":["oil",3],
	"barrier":["aggregate",0],"busstop_bench":["wood",1]
}
var repaint:Shader
# Preserve authored detail through the full mip chain. Do not shrink
# the source photograph before it has a chance to reach a close camera.
static func field_copy(tex):
	var im=tex.get_image()
	if not im or im.is_empty() or im.has_mipmaps():return tex
	if im.is_compressed() and im.decompress()!=OK:return tex
	if im.generate_mipmaps()!=OK:return tex
	return ImageTexture.create_from_image(im)

func imported(id,mat,scans):
	var tex=mat.albedo_texture
	if tex:
		mat.set_meta("source_size",tex.get_size())
		if not scans.has(tex):scans[tex]=field_copy(tex)
		mat.albedo_texture=scans[tex]
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var section=mat.resource_name.to_lower()
	if id.begins_with("quay_") or id=="car":
		var tyre="tire" in section or "tyre" in section
		mat.roughness=.838 if tyre else .452
		mat.metallic=.016 if tyre else .177
		mat.metallic_specular=.235 if tyre else .372
	elif id in ["tool_machete","tool_katana","ref_m4","ref_romero","utility","hatchet","Flashlight","tool_fire_axe","tool_baseball_bat","scissors"]:
		if "hand" in section or "glove" in section or "arms" in section:
			mat.roughness=.849;mat.metallic_specular=.26
		elif "stock" in section or id=="tool_baseball_bat":
			mat.roughness=.709;mat.metallic_specular=.292
		elif "bullet" in section or "shells" in section:
			mat.roughness=.48;mat.metallic=.332;mat.metallic_specular=.34
		else:
			mat.roughness=.594;mat.metallic=.217;mat.metallic_specular=.367
	elif id in ["desk_phone","computer_keyboard","computer_monitor","crt","TV","mug","water_cooler","wall_clock","circular_desklamp"]:
		mat.roughness=.37 if id in ["mug","water_cooler","wall_clock"] else .589
	elif id in ["apple","pear","plum","glass","flask","pet","MedKit_Gdt","PillBottle_Gdt"]:
		mat.roughness=.351 if id in ["glass","pet"] else .557
	elif id in ["street_light","traffic_light","metalfence_both_sides_topbar","pump","lever"]:
		mat.roughness=.507;mat.metallic=.241
	if not tex or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or not WORKSHOP.has(id):return mat
	var profile=WORKSHOP[id]
	var kind=profile[0]
	load_pair(kind)
	if not repaint:
		repaint=Shader.new()
		repaint.code=FileAccess.get_file_as_string("res://shore_reclaim.gdshader")
	var out=ShaderMaterial.new()
	out.resource_name=mat.resource_name
	out.shader=repaint
	out.set_meta("north_finish",kind)
	out.set_shader_parameter("layout_map",mat.albedo_texture)
	out.set_shader_parameter("tint",mat.albedo_color)
	out.set_shader_parameter("face_map",pigments[kind])
	out.set_shader_parameter("relief_map",grain[kind])
	out.set_shader_parameter("job",profile[1])
	out.set_shader_parameter("span",SHEETS[kind][1])
	out.set_shader_parameter("depth",SHEETS[kind][3])
	out.set_shader_parameter("metalness",SHEETS[kind][4])
	return out
