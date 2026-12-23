extends SceneTree
# Godot 4.8 --headless --script /path/to/repair_cow_hooves.gd -- /path/to/art /path/to/p3c_mobile_art
# Both cast/14/cow.FBX and cow.obj lack UVs on the four hooves (OBJ v//vn).
# Use the COW diffuse color from cow.mtl, keeping the body texture and BIN intact.
const MODEL := "cast_14_00.glb"
const HOOVES := ["COWcas", "COWcas01", "COWcas02", "COWcas03"]
const DIFFUSE := [0.8627, 0.8627, 0.8392, 1.0]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].is_absolute_path() or not args[1].is_absolute_path():
		printerr("Expected absolute paths to art and a separate output directory.")
		quit(1)
		return
	var target := args[1].path_join(MODEL)
	if FileAccess.file_exists(target) or DirAccess.make_dir_recursive_absolute(args[1]) != OK:
		printerr("Cannot create a new copy at ", target)
		quit(1)
		return
	var data := FileAccess.get_file_as_bytes(args[0].path_join(MODEL))
	if not repair(data):
		printerr("Unexpected cow GLB or hoof material. No output written.")
		quit(1)
		return
	var output := FileAccess.open(target, FileAccess.WRITE)
	if not output or not output.store_buffer(data):
		printerr("Write failed for ", target)
		quit(1)
		return
	output.close()
	print("Repaired four hooves in ", target, " (", data.size(), " bytes)")
	quit()

func repair(data: PackedByteArray) -> bool:
	if data.size() < 28 or data.decode_u32(0) != 0x46546c67 or data.decode_u32(4) != 2:
		return false
	var end := 20 + data.decode_u32(12)
	if data.decode_u32(8) != data.size() or end + 8 > data.size() or data.decode_u32(16) != 0x4e4f534a:
		return false
	if data.decode_u32(end + 4) != 0x004e4942 or end + 8 + data.decode_u32(end) != data.size():
		return false
	var header := data.slice(20, end).get_string_from_utf8().strip_edges()
	var doc: Dictionary = JSON.parse_string(header)
	var remaining := HOOVES.duplicate()
	for node in doc.nodes:
		for surface in doc.meshes[int(node.mesh)].primitives:
			if surface.material == 1:
				if node.name not in remaining or "TEXCOORD_0" in surface.attributes:
					return false
				remaining.erase(node.name)
	if not remaining.is_empty():
		return false
	var pbr: Dictionary = doc.materials[1].pbrMetallicRoughness
	if pbr.get("baseColorTexture") != {"index": 0.0, "texCoord": -1.0}:
		return false
	pbr.erase("baseColorTexture")
	pbr.baseColorFactor = DIFFUSE
	# Restrict the edit to this exact field and verify the entire new header.
	header = header.replace('"baseColorTexture":{"index":0,"texCoord":-1}', '"baseColorFactor":' + JSON.stringify(DIFFUSE))
	if JSON.parse_string(header) != doc:
		return false
	var binary := data.slice(end)
	data.resize(20)
	data.append_array(header.to_utf8_buffer())
	while data.size() % 4:
		data.append(32)
	data.encode_u32(12, data.size() - 20)
	data.append_array(binary)
	data.encode_u32(8, data.size())
	return true
