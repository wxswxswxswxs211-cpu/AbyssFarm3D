extends RefCounted
# Register both BC5 fields once. They describe the surface only. The
# individual albedo, animation colours and identity settings stay separate.
static var master={}
static func load_field(key:String)->ImageTexture:
	if master.has(key):return master[key]
	var image=Image.new()
	var data=FileAccess.get_file_as_bytes("res://finishes/"+key+".dds")
	var status=image.load_dds_from_buffer(data)
	var mode=Image.FORMAT_RGBA8 if key=="ciliary" else Image.FORMAT_RGTC_RG
	if status!=OK or image.get_format()!=mode or not image.has_mipmaps():
		push_error("Invalid portrait relief field "+key)
		return null
	if mode==Image.FORMAT_RGTC_RG and not OS.has_feature("rgtc") and image.decompress()!=OK:
		push_error("Could not expand skin microstructure "+key)
		return null
	var resource=ImageTexture.create_from_image(image)
	resource.resource_name=key
	master[key]=resource
	return resource

static func bind(s:ShaderMaterial):
	s.set_shader_parameter("cutis",load_field("cutis"))
	s.set_shader_parameter("cutis_finish",load_field("cutis_finish"))

static func freckles()->ImageTexture:
	if not master.has("sunmarks"):
		var im=Image.load_from_file("res://finishes/sunmarks.png")
		assert(im!=null and im.get_size()==Vector2i(2048,1536))
		im.convert(Image.FORMAT_R8)
		im.generate_mipmaps()
		var tex=ImageTexture.create_from_image(im)
		tex.resource_name="sunmarks"
		master["sunmarks"]=tex
	return master["sunmarks"]
