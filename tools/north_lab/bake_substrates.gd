extends "res://verify_weave.gd"
# Offline only. Author the broad fields at final density before joining
# the surface samples. Runtime shaders never depend on the source directory.
const Land=preload("res://field_surfaces.gd")
const REGISTER="res://finishes/surface_sources.txt"
const MODULE="res://bake_substrates.gdshader"

# Authored finish : [photo, colour relief, tangent gain, roughness weight, repetitions].
# Repeat counts use the world span in shore_materials or field_surfaces.
const STOCK={
	"lime":["plastered_wall_04",1.38,.61,.18,2],
	"oil":["blue_metal_plate",.74,.57,.29,2],
	"enamel":["blue_metal_plate",.45,.24,.18,1],
	"lino":["smooth_concrete_floor",.82,.47,.27,2],
	"perforated":["plastered_wall_04",.86,.52,.16,2],
	"aggregate":["concrete_floor_03",.96,.76,.33,2],
	"veneer":["plywood",1.37,.5,.27,3],
	"linen":["rough_linen",.66,.54,.19,3],
	"plaster":["plastered_wall_04",2.16,.97,.3,2],
	"wood":["brown_planks_03",.91,.77,.32,2],
	"tile":["smooth_concrete_floor",.51,.31,.16,2],
	"brick":["brick_wall_001",.69,.94,.31,2],
	"steel":["blue_metal_plate",.97,.73,.42,1],
	"cloth":["denim_fabric_06",.91,.48,.29,3],
	"concrete":["smooth_concrete_floor",1.56,.96,.32,2],
	"snow":["snow_02",.39,.57,.11,2],
	"slip":["concrete_floor_03",.66,.46,.22,2],
	"leather":["brown_leather",1.41,.81,.26,2],
	"zinc":["blue_metal_plate",.61,.61,.28,1],
	"rubber":["clean_asphalt",.29,.38,.24,1],
	"ash":["plywood",1.05,.56,.27,3],
	"roof":["blue_metal_plate",.95,.57,.33,2],
	"paper":["rough_linen",.45,.14,.15,4],
	"limestone":["rock_face_03",.59,.63,.34,1],
	"flags":["concrete_floor_03",.94,.91,.35,2],
	"thresh":["stony_dirt_path",.66,.86,.3,3],
	"sod":["grass_ground",1.46,1.02,.32,1],
	"loam":["forest_ground_04",1.04,.88,.37,1],
	"scree":["rocky_gravel",.79,.85,.32,2],
	"gneiss":["rock_face_03",1.34,1.04,.41,2],
	"dune":["coast_sand_03",.67,.77,.29,1],
	"powder":["snow_02",.42,.74,.22,2],
	"pitch":["asphalt_04",1.22,.87,.4,2]
}

var source=""
var records={}
var family=-1
var have=""

func prepare_model(index):
	if family==index:return
	family=index
	have=""
	var file="res://verify_weave.gdshader" if index==0 else "res://verify_field_press.gdshader"
	var code=FileAccess.get_file_as_string(file).get_slice("void fragment()",0)
	var extra=FileAccess.get_file_as_string(MODULE).get_slice("// END SOURCE",1)
	assert("void print_base(" in code and "void fragment()" in extra)
	var sh=Shader.new()
	sh.code=code+"\n"+extra
	mat.shader=sh
	panel.material=mat
	mat.set_shader_parameter("terrain",index!=0)

func field_photo(id):
	if id not in STOCK:
		mat.set_shader_parameter("apply_detail",false)
		return true
	var s=STOCK[id]
	if have!=s[0]:
		var entry=records[s[0]]
		var keys=["negative","normal_gl","occlusion_roughness"]
		for ch in 3:
			var meta=entry.files[ch]
			var f=source.path_join(meta.file)
			if not FileAccess.file_exists(f) or FileAccess.get_sha256(f)!=meta.checksum:
				print("FAIL  verify source ",meta.file)
				return false
			var im=Image.load_from_file(f)
			if im==null or im.is_empty():return false
			im.convert(Image.FORMAT_RGB8)
			if im.generate_mipmaps()!=OK:return false
			var tex=ImageTexture.create_from_image(im)
			mat.set_shader_parameter(keys[ch],tex)
			if ch==0:
				var data=im.get_data()
				var offset=im.get_mipmap_offset(im.get_mipmap_count())
				var average=Vector3(data[offset],data[offset+1],data[offset+2])/255.
				mat.set_shader_parameter("centre",average)
		have=s[0]
	mat.set_shader_parameter("apply_detail",true)
	mat.set_shader_parameter("weights",Vector3(s[1],s[2],s[3]))
	mat.set_shader_parameter("cycles",float(s[4]))
	return true

func build():
	source=OS.get_environment("NORTH_SCANS")
	records=JSON.parse_string(FileAccess.get_file_as_string(REGISTER))
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or not source.is_absolute_path() or not DirAccess.dir_exists_absolute(source):
		print("Set NORTH_SCANS to the directory of registered maps.")
		view.free();panel.free();quit(2);return
	view.disable_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(view);view.add_child(panel)
	panel.material=mat;panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for index in 2:
		var book=LIB.SHEETS if index==0 else Land.SHEETS
		for kind in book:
			if args and not args.has("--"+kind):continue
			prepare_model(index)
			if not field_photo(kind):
				errors+=1
				continue
			var spec=book[kind]
			view.size=Vector2i.ONE*int(spec[2])
			mat.set_shader_parameter("finish",spec[0])
			mat.set_shader_parameter("size_px",float(spec[2]))
			emit(await sample(0),kind)
			if spec[1]<=0.:continue
			var elevation=await sample(1)
			mat.set_shader_parameter("elevation",ImageTexture.create_from_image(elevation))
			emit(await sample(2),kind+"_nr")
	if written==0:errors+=1
	print("RESULT ",written+errors," checks, ",errors," failures")
	view.queue_free()
	await process_frame
	await process_frame
	quit(1 if errors else 0)
