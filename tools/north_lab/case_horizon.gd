extends RefCounted
# Each model has a separate, non-executable light field. Match topology
# before using UV seams or index buffers. Old/missing tables stay usable.
const CUSTOM=Mesh.ARRAY_CUSTOM_RG_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
const DISTANCE=[.0038,.012,.03,.072]
const VERSION=3

static func seal(parts):
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	for m in parts:
		var mesh=m.mesh
		if mesh.get_surface_count()!=1:return ""
		var a=mesh.surface_get_arrays(0)
		if a[Mesh.ARRAY_INDEX]==null:return ""
		digest.update(String(m.name).to_utf8_buffer())
		if m.transform!=Transform3D.IDENTITY:digest.update(var_to_bytes(m.transform))
		digest.update(a[0].to_byte_array())
		digest.update(a[Mesh.ARRAY_INDEX].to_byte_array())
	return digest.finish().hex_encode()

static func encode(data):
	return [data.size(),Marshalls.raw_to_base64(data.compress(FileAccess.COMPRESSION_ZSTD))]

static func unpack(row):
	return Marshalls.base64_to_raw(row[1]).decompress(int(row[0]),FileAccess.COMPRESSION_ZSTD)

static func seam(a,entry):
	if entry.has("copy"):
		var extra=unpack(entry.copy).to_int32_array()
		var pairs=unpack(entry.patch).to_int32_array()
		for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
			if a[channel]==null:continue
			var field=a[channel]
			for v in extra:
				if channel==Mesh.ARRAY_TANGENT:
					for k in 4:field.append(field[v*4+k])
				else:field.append(field[v])
			a[channel]=field
		var indices=a[Mesh.ARRAY_INDEX]
		for k in range(0,pairs.size(),2):indices[pairs[k]]=pairs[k+1]
		a[Mesh.ARRAY_INDEX]=indices
	a[Mesh.ARRAY_CUSTOM0]=unpack(entry.uv).to_float32_array()
	return a

static func restore(m,entry):
	var a=seam(m.mesh.surface_get_arrays(0),entry)
	# Godot compares screen-space error after effective instance scaling.
	# The animated source rigs mix metre and centimetre local frames.
	var factor=maxf(.0001,m.transform.basis.get_scale().abs().length()/sqrt(3.))
	return surface(a,entry,m.mesh.resource_name,m.mesh.surface_get_material(0),factor)

static func surface(a,entry,label,material,factor=1.):
	var counts=[a[Mesh.ARRAY_INDEX].size()/3]
	var lod={}
	for step in entry.levels:
		var indices=unpack(step).to_int32_array()
		lod[DISTANCE[lod.size()]/factor]=indices
		counts.append(indices.size()/3)
	var out=ArrayMesh.new()
	out.resource_name=label
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],lod,CUSTOM)
	out.surface_set_material(0,material)
	out.set_meta(&"counts",counts)
	return out

# A change of pigment or ink leaves the cavity map, seams and LODs
# intact. If the shape changes, author its own record first.
const COMMON={
	"ns_gold":"eagle",
	"ns_silver":"eagle",
	"ns_rose":"ns_derr",
	"buck12":"ammo9",
	"slug12":"ammo9",
	"bird12":"ammo9",
	"carton_east":"carton_acp",
	"carton_hunt":"carton_acp",
	"carton_light":"carton_acp",
	"carton_long":"carton_acp",
	"carton_rim":"carton_acp",
	"carton_short":"carton_acp",
	"carton_small":"carton_acp",
	"carton_star":"carton_acp",
	"carton_sub":"carton_acp",
	"carton_wheel":"carton_acp",
}
static func path_for(id):
	return "res://art/case_"+COMMON.get(id,id)+".txt"

static func apply(id,root):
	var path=path_for(id)
	if not FileAccess.file_exists(path):return false
	var record=JSON.parse_string(FileAccess.get_file_as_string(path))
	var parts=root.find_children("*","MeshInstance3D",true,false)
	if not record is Dictionary or record.get("version")!=VERSION or record.get("sha","")!=seal(parts):return false
	if parts.size()!=record.parts.size():return false
	var visibility=light_field(record,id)
	var coatings={}
	for i in parts.size():
		var m=parts[i]
		var parent=m.get_active_material(0)
		if not coatings.has(parent):
			var finish=parent.duplicate()
			finish.set_shader_parameter("cavities",visibility)
			coatings[parent]=finish
		m.mesh=restore(m,record.parts[i])
		m.material_override=coatings[parent]
	return true


static func light_field(record,id):
	var img=Image.create_from_data(int(record.width),int(record.height),false,Image.FORMAT_R8,unpack(record.ambient))
	img.generate_mipmaps()
	var visibility=ImageTexture.create_from_image(img)
	visibility.resource_name="Cabinet_"+id
	return visibility
