extends RefCounted
# [authoring study, width in metres (zero for a mask), square plate size].
# One reference per world; all of the streamed terrain tiles share these.
const SHEETS={
	"sod":[0,2.86,2048],"loam":[1,3.17,1024],"scree":[2,3.79,1024],
	"gneiss":[3,8.61,1536],"dune":[4,4.72,1024],"powder":[5,5.33,1024],
	"pitch":[6,7.16,2048],"catchment":[7,0.,768],"wavelet":[8,6.39,768]
}
const UNDERFOOT=["sod","loam","powder"]
const INLAND=["scree","gneiss","dune","pitch"]
const ROOTS={"farm_soil":UNDERFOOT,"port_court":UNDERFOOT,"season_earth":UNDERFOOT,"season_asphalt":["pitch","powder"],
	"coast_ground":UNDERFOOT+INLAND,"coast_sea":["wavelet"],"season_ripple":[]}

var maps={}

func bind(book,mat,file):
	for kind in ["catchment"]+ROOTS[file]:
		if not maps.has(kind) and kind in ["gneiss","scree","powder"]:
			book.load_pair(kind)
			maps[kind]=book.pigments[kind]
			maps[kind+"_nr"]=book.grain[kind]
		elif not maps.has(kind):
			maps[kind]=book.image(kind)
			if SHEETS[kind][1]>0.:
				maps[kind+"_nr"]=book.image(kind+"_nr")
		mat.set_shader_parameter(kind+"_map",maps[kind])
		if SHEETS[kind][1]>0.:
			mat.set_shader_parameter(kind+"_nr",maps[kind+"_nr"])
			mat.set_shader_parameter(kind+"_metres",SHEETS[kind][1])
	return mat

# Compose only the uniforms needed for this pass. The shared GLSL library
# lives beside the other runtime shaders and is also shipped in the PCK.
static func sky_pass(shader_text:String)->String:
	var code=FileAccess.get_file_as_string("res://north_vault.gdshader").trim_prefix("shader_type sky;")
	return shader_text.replace("// @north_vault",code)

static func source(file:String,shader_text:String)->String:
	if file=="coast_sea":shader_text=sky_pass(shader_text)
	if not ROOTS.has(file):return shader_text
	var declarations=FileAccess.get_file_as_string("res://field_blend.gdshader").trim_prefix("shader_type spatial;")
	if file in ["port_court","coast_ground"]:
		declarations+="\n"+FileAccess.get_file_as_string("res://city_passage.gdshader").trim_prefix("shader_type spatial;")
	var defs=""
	if "powder" in ROOTS[file]:defs+="#define FIELD_STONE\n"
	if "sod" in ROOTS[file]:defs+="#define FIELD_SOIL\n"
	if "pitch" in ROOTS[file]:defs+="#define FIELD_TAR\n"
	for kind in ROOTS[file]:
		var hint="" if kind=="wavelet" else "source_color, "
		defs+="uniform sampler2D "+kind+"_map : "+hint+"repeat_enable, filter_linear_mipmap_anisotropic;\n"
		defs+="uniform sampler2D "+kind+"_nr : repeat_enable, filter_linear_mipmap_anisotropic;\n"
		defs+="uniform float "+kind+"_metres;\n"
	return shader_text.replace("// @field_blend",defs+declarations)
