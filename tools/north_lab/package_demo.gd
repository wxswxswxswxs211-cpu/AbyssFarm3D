extends SceneTree
const Demo=preload("res://demo_routes.gd")
var pack=PCKPacker.new()
var count=0
func add(path,source=""):
	var disk=ProjectSettings.globalize_path("res://"+path) if source=="" else source
	var code=pack.add_file("res://"+path,disk)
	if code!=OK:push_error(path);return false
	count+=1
	return true
# Opt in when exporting the playable Windows build. Keep direct starts and
# ordinary review exports on their existing profile and main scene.
func menu_config():
	var settings=FileAccess.get_file_as_string("res://project.godot")
	var changes={
		'config/name="TISHINA"':'config/name="'+Demo.TITLE+'"',
		'config/custom_user_dir_name="TISHINA_Street_Playtest"':'config/custom_user_dir_name="'+Demo.PROFILE+'"',
		'run/main_scene="'+Demo.GAME+'"':'run/main_scene="'+Demo.MENU+'"'
	}
	for line in changes:
		if settings.count(line)!=1:push_error("Missing project setting: "+line);return false
		settings=settings.replace(line,changes[line])
	if not settings.contains("config/use_custom_user_dir=true"):return false
	settings=settings.replace("[application]","[application]\nboot_splash/show_image=false\nboot_splash/bg_color=Color(0.032, 0.037, 0.045, 1)")
	var file=FileAccess.open("user://north_demo_project.godot",FileAccess.WRITE)
	if file==null:return false
	file.store_string(settings);file.close()
	if not add("project.godot",ProjectSettings.globalize_path("user://north_demo_project.godot")):return false
	if not add("demo_menu.tscn"):return false
	for plate in Demo.PLATES:
		var path="demo_views/plate_"+plate+".jpg"
		if not FileAccess.file_exists("res://"+path) or not add(path):
			push_error("Missing demo photo: "+path)
			return false
	return true
func _initialize():
	var args=OS.get_cmdline_user_args()
	var with_menu=args.has("--north-menu")
	if with_menu:args.remove_at(args.find("--north-menu"))
	if args.is_empty() or args[0]=="":push_error("Expected output PCK path");quit(1);return
	var target=args[0]
	var compact=args[1] if args.size()>1 else ""
	if pack.pck_start(target)!=OK:quit(1);return
	# No global class_name declarations in this standalone project.
	var cfg=FileAccess.open("user://demo_classes.cfg",FileAccess.WRITE)
	cfg.store_string("list=[]\n");cfg.close()
	if pack.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("user://demo_classes.cfg"))!=OK:quit(4);return
	if with_menu and not menu_config():quit(5);return
	for file in DirAccess.get_files_at("res://"):
		if file.begins_with("verify_") or (with_menu and file=="project.godot"):continue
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
	for folder in ["sfx","portraits","finishes"]:
		for file in DirAccess.get_files_at("res://"+folder):
			if file.get_extension() in ["ogg","txt","png"] and not add(folder+"/"+file):quit(3);return
	print("PACKED ",count)
	quit(pack.flush())
