extends SceneTree
var pack=PCKPacker.new()
var count=0
func add(path):
	var disk=ProjectSettings.globalize_path("res://"+path)
	var code=pack.add_file("res://"+path,disk)
	if code!=OK:push_error(path);return false
	count+=1
	return true
func _initialize():
	var target=OS.get_cmdline_user_args()[0]
	if pack.pck_start(target)!=OK:quit(1);return
	# No global class_name declarations in this standalone project.
	var cfg=FileAccess.open("user://demo_classes.cfg",FileAccess.WRITE)
	cfg.store_string("list=[]\n");cfg.close()
	if pack.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("user://demo_classes.cfg"))!=OK:quit(4);return
	for file in DirAccess.get_files_at("res://"):
		if (file.ends_with(".gd") and file not in ["package_demo.gd","verify_stove_saves.gd"]) or file in ["review.tscn","project.godot"]:
			if not add(file):quit(2);return
	for file in DirAccess.get_files_at("res://art"):
		if file.get_extension() in ["json","glb","png","ogg","wav","ttf","txt"]:
			if not add("art/"+file):quit(3);return
	print("PACKED ",count)
	quit(pack.flush())
