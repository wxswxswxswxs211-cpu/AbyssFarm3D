extends SceneTree
var pack=PCKPacker.new()
var count=0
func add(path,source=""):
	var disk=ProjectSettings.globalize_path("res://"+path) if source=="" else source
	var code=pack.add_file("res://"+path,disk)
	if code!=OK:push_error(path);return false
	count+=1
	return true
func _initialize():
	var args=OS.get_cmdline_user_args()
	var target=args[0]
	var compact=args[1] if args.size()>1 else ""
	if pack.pck_start(target)!=OK:quit(1);return
	# No global class_name declarations in this standalone project.
	var cfg=FileAccess.open("user://demo_classes.cfg",FileAccess.WRITE)
	cfg.store_string("list=[]\n");cfg.close()
	if pack.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("user://demo_classes.cfg"))!=OK:quit(4);return
	for file in DirAccess.get_files_at("res://"):
		var script=file.ends_with(".gd") and file!="package_demo.gd" and not file.begins_with("verify_")
		if script or file in ["review.tscn","project.godot"] or file.ends_with(".gdshader"):
			if not add(file):quit(2);return
	for file in DirAccess.get_files_at("res://art"):
		if file in ["tree02_winter.glb","knit.glb","thumb_knit.png","Pill_Gdt.glb"]:continue
		if compact!="" and file in ["MedKit_Gdt.glb","PillBottle_Gdt.glb","cast_14_00.glb"]:
			if not add("art/"+file,compact.path_join(file)):quit(3);return
			continue
		if file.get_extension() in ["json","glb","png","ogg","wav","ttf","txt"]:
			if not add("art/"+file):quit(3);return
	for folder in ["sfx","portraits"]:
		for file in DirAccess.get_files_at("res://"+folder):
			if file.get_extension() in ["ogg","txt","png"] and not add(folder+"/"+file):quit(3);return
	print("PACKED ",count)
	quit(pack.flush())
