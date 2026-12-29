extends RefCounted
# Optional, local, non-executable reduction data, generated from the
# corresponding GLB. Never apply a reduction to a different revision.
const THRESHOLDS=[.021,.043,.073]
var entries={}

func load_for(id):
	var table="res://art/"+id+"_levels.txt"
	if not FileAccess.file_exists(table):return
	var data=JSON.parse_string(FileAccess.get_file_as_string(table))
	if data is Dictionary and data.get("sha")==FileAccess.get_sha256("res://art/"+id+".glb"):
		entries=data.get("parts",{})

func restore(part):
	var label=String(part.name)
	var mesh=part.mesh
	if not entries.has(label):return mesh
	var data=mesh.surface_get_arrays(0)
	var steps={}
	var last=data[Mesh.ARRAY_INDEX].size()
	for row in entries[label]:
		var count=int(row[0])
		if count>=last or count<3 or count%3 or steps.size()>=THRESHOLDS.size():break
		var indices=Marshalls.base64_to_raw(row[1]).decompress(count*4,FileAccess.COMPRESSION_DEFLATE).to_int32_array()
		if indices.size()!=count:break
		steps[THRESHOLDS[steps.size()]]=indices
		last=count
	if not steps:return mesh
	var out=ArrayMesh.new()
	out.resource_name=mesh.resource_name
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],steps)
	out.surface_set_name(0,mesh.surface_get_name(0))
	out.surface_set_material(0,mesh.surface_get_material(0))
	out.set_meta(&"draw_levels",steps.size()+1)
	return out
