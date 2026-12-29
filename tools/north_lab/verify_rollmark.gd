extends SceneTree
# Bake one shared grayscale stamp atlas for the tiny engraved markings.
# Lettering is part of the moving slide or receiver, never floating labels.
const STAMPS=[
	"DESERT EAGLE    .50 AE", "NORTH   •   XIX", "MK XIX    S/N 052781", "50 AE",
	"MODEL 1911   .45", "9 × 19   /   01", "PT  9 mm", "NORTH   •   9",
	"7.62    N° 04867", "5.45   /   17", "AUTO   S   F", "NSS  296707",
	"7.62     1946", "12 GA.    76", "BOLT   •   .308", ".357 MAG",
	"5.56     CARBINE", "SPORT    22", "S     E     F", "NORTHERN ARMS",
	"02    04    06", "314120", "9 × 39", "N° 772193"
]
func _initialize():call_deferred("make")
func make():
	var out=OS.get_environment("NORTH_QA_PROOF")
	if not out or DisplayServer.get_name()=="headless":quit(2);return
	var view=SubViewport.new()
	view.size=Vector2i(1024,1536)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var font=SystemFont.new()
	font.font_names=["Bahnschrift","Arial","Tahoma"]
	font.font_weight=500
	for i in STAMPS.size():
		var label=Label.new()
		label.text=STAMPS[i]
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",46)
		label.position=Vector2(0,64*i)
		label.size=Vector2(1024,64)
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		view.add_child(label)
	for j in 5:await process_frame
	await RenderingServer.frame_post_draw
	var im=view.get_texture().get_image()
	var plate=Image.create_empty(1024,1536,false,Image.FORMAT_L8)
	var count=0
	for i in STAMPS.size():
		var slice=im.get_region(Rect2i(0,64*i,1024,64))
		var occupied=slice.get_used_rect()
		if occupied.get_area()<100:continue
		var piece=slice.get_region(occupied)
		piece.resize(1008,52,Image.INTERPOLATE_LANCZOS)
		for y in 52:
			for x in 1008:
				var value=piece.get_pixel(x,y).a
				plate.set_pixel(x+8,y+64*i+6,Color(value,value,value))
		count+=1
		print("PASS  stamp ",i)
	if plate.save_png(out+"/rollmark.png")!=OK:quit(1);return
	view.free()
	print("RESULT ",count," checks, ",STAMPS.size()-count," failures")
	quit(0 if count==STAMPS.size() else 1)
