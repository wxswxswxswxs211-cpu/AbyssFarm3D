extends SceneTree
# From an empty directory with an isolated APPDATA, run Godot 4.8:
# godot --headless --script /path/to/compact_medical_glbs.gd -- /path/to/art /path/to/p3c_mobile_art
# The three standalone GLBs share a large embedded base color map. Only replace
# DemoBake. Keep the kit's separate transparent logo and all mesh bytes intact.

const MODELS := ["MedKit_Gdt.glb", "PillBottle_Gdt.glb", "Pill_Gdt.glb"]
const GLB := 0x46546c67
const JSON_CHUNK := 0x4e4f534a
const BIN_CHUNK := 0x004e4942
const SIZE := 1024

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].is_absolute_path() or not args[1].is_absolute_path():
		printerr("Expected absolute paths to the art directory and a new output directory.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(args[1]) != OK:
		printerr("Cannot create ", args[1])
		quit(1)
		return
	for name in MODELS:
		var target := args[1].path_join(name)
		if FileAccess.file_exists(target):
			printerr("Refusing to overwrite ", target)
			quit(1)
			return
		if not compact(args[0].path_join(name), target):
			printerr("Cannot repack ", name)
			quit(1)
			return
	quit()

func compact(path: String, target: String) -> bool:
	var source := FileAccess.open(path, FileAccess.READ)
	if not source or source.get_32() != GLB or source.get_32() != 2 or source.get_32() != source.get_length():
		return false
	var json_size := source.get_32()
	if source.get_32() != JSON_CHUNK:
		return false
	var header := source.get_buffer(json_size).get_string_from_utf8().strip_edges()
	var doc: Dictionary = JSON.parse_string(header)
	var bin_size := source.get_32()
	if source.get_32() != BIN_CHUNK or source.get_position() + bin_size != source.get_length():
		return false
	if doc.buffers.size() != 1 or doc.buffers[0].byteLength != bin_size:
		return false
	var atlas: Dictionary = doc.images[0]
	if atlas.name != "DemoBake" or atlas.mimeType != "image/png":
		return false
	var view: Dictionary = doc.bufferViews[int(atlas.bufferView)]
	var start := int(view.byteOffset)
	var length := int(view.byteLength)
	if start % 4 or length % 4 or start + length > bin_size:
		return false
	var prefix := source.get_buffer(start)
	var image := Image.new()
	if image.load_png_from_buffer(source.get_buffer(length)) != OK or image.get_size() != Vector2i(4096, 4096):
		return false
	var suffix := source.get_buffer(bin_size - start - length)
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	var png := image.save_png_to_buffer()
	if png.is_empty():
		return false
	# Keep the Blender export's exact transform values and integer indices.
	# JSON.stringify would convert all the original numbers to floats.
	header = header.replace('"byteLength":%d' % length, '"byteLength":%d' % png.size())
	view.byteLength = float(png.size())
	# Buffer views must stay aligned. Padding counts toward BIN, never PNG.
	png.resize((png.size() + 3) & ~3)
	var delta := png.size() - length
	for other in doc.bufferViews:
		if other.byteOffset >= start + length:
			var offset := int(other.byteOffset)
			header = header.replace('"byteOffset":%d' % offset, '"byteOffset":%d' % (offset + delta))
			other.byteOffset += delta
	header = header.replace('"byteLength":%d' % bin_size, '"byteLength":%d' % (bin_size + delta))
	bin_size += delta
	doc.buffers[0].byteLength = float(bin_size)
	if JSON.parse_string(header) != doc:
		return false
	var json := header.to_utf8_buffer()
	while json.size() % 4:
		json.append(32)
	var total := 28 + json.size() + bin_size
	var output := FileAccess.open(target, FileAccess.WRITE)
	if not output:
		return false
	for field in [GLB, 2, total, json.size(), JSON_CHUNK]:
		output.store_32(field)
	output.store_buffer(json)
	output.store_32(bin_size)
	output.store_32(BIN_CHUNK)
	output.store_buffer(prefix)
	output.store_buffer(png)
	output.store_buffer(suffix)
	output.close()
	if FileAccess.get_size(target) != total:
		return false
	print(path.get_file(), "  ", source.get_length(), " -> ", total, " bytes")
	return true
