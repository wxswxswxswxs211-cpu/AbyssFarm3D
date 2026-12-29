extends SceneTree
# Original markings, set in two columns. This is a local draw pass.
const Brands=preload("res://tool_marks.gd")
func _initialize():call_deferred("draw_page")
func draw_page():
	var view=SubViewport.new()
	view.size=Vector2i(2048,3072)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var font=SystemFont.new()
	font.font_names=["Bahnschrift","Arial"]
	font.font_weight=550
	for i in Brands.KEYS.size():
		var label=Label.new()
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",44)
		label.position=Vector2(1024*(i%2),64*(i/2))
		label.size=Vector2(1024,64)
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.text=Brands.NAME[i]
		view.add_child(label)
	for k in 4:await process_frame
	await RenderingServer.frame_post_draw
	var page=view.get_texture().get_image()
	var paint=Image.create_empty(2048,3072,false,Image.FORMAT_L8)
	var count=0
	for i in Brands.KEYS.size():
		var origin=Vector2i(1024*(i%2),64*(i/2))
		var slice=page.get_region(Rect2i(origin,Vector2i(1024,64)))
		var area=slice.get_used_rect()
		if area.size.x<40:continue
		var section=slice.get_region(area)
		section.resize(998,50,Image.INTERPOLATE_LANCZOS)
		for j in 50:
			for k in 998:
				var v=section.get_pixel(k,j).a
				paint.set_pixel(origin.x+13+k,origin.y+7+j,Color(v,v,v))
		print("PASS  inscription ",Brands.KEYS[i])
		count+=1
	view.free()
	if paint.save_png("res://finishes/foundry_type.png")!=OK:quit(2);return
	print("RESULT ",count," checks, ",Brands.KEYS.size()-count," failures")
	quit(0 if count==Brands.KEYS.size() else 1)
