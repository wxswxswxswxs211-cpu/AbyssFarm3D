extends "res://verify_field_route.gd"
# Render what actually spawns in a fresh, isolated street, never a portrait draft.
# A repeatable local seed is used by this check alone to cover all four sockets.
func run():
	if DisplayServer.get_name()=="headless" or album=="" or FileAccess.file_exists("user://tishina_auto.json.previous"):
		quit(2)
		return
	await start("lite","birth")
	await calendar(152,944.)
	await warp(Vector3(-.22,.04,2.08))
	var who=g.identity
	var seen=[]
	var strip=Image.create(1534,836,false,Image.FORMAT_RGB8)
	strip.fill(Color("1d2024"))
	who.casting.seed=873153
	g.first=false
	g.yaw=0.;g.pawn.rotation.y=0.
	g.ui.hide()
	g.pawn.show()
	for i in 48:
		if seen.size()==4:break
		# Reuse the actual deployment, wardrobe and save path on every draw.
		g.spawn_survivor()
		var d=who.style.duplicate()
		var key=d.id+2*d.origin
		if key in seen:continue
		seen.append(key)
		print("SAMPLE ",key," ",JSON.stringify(d))
		var saved=JSON.parse_string(FileAccess.get_file_as_string(g.auto_path()))
		t.check(who.normalized(saved.survivor)==d and saved.female==(d.id==1) and who.locked,"assigned exactly once "+str(key))
		t.check(g.portrait_stage==null and g.looks.face_mat.get_shader_parameter("east")==bool(d.origin),"direct actor "+str(key))
		t.check(g.actor.scale==Vector3.ONE and g.rig.has_node("Stature") and d.height==179,"uniform rig "+str(key))
		t.check(g.slots.shirt=="top" and g.slots.trousers=="legs" and g.slots.shoes=="feet","wearable starter kit "+str(key))
		g.actor.show()
		g.anim.play("idle",0.)
		g.anim.seek(.28,true)
		g.anim.pause()
		g.looks.fix_lids(.0)
		g.hand_view.hide()
		g.body_shadow.sync(g)
		await t.wait_frames(3)
		var head=g.rig.find_bone("head")
		var chest=g.rig.find_bone("spine_03")
		for k in 2:
			var bone=head if k==0 else chest
			var target=Vector3(0.,1.594,-.042) if k==0 else Vector3(.0,.90,.0)
			var aim=g.rig.global_transform*(g.rig.get_bone_global_pose(bone)*g.rig.get_bone_global_rest(bone).affine_inverse()*target)
			var delta=Vector3(.204,.028,-.885) if k==0 else Vector3(.403,.15,-2.771)
			g.cam.near=.018
			g.cam.fov=36. if k==0 else 40.
			g.cam.look_at_from_position(aim+delta,aim)
			await t.wait_frames(4)
			await RenderingServer.frame_post_draw
			var frame_=root.get_texture().get_image()
			var panel_h=365 if k==0 else 441
			var panel_w=371
			var width=roundi(frame_.get_height()*float(panel_w)/panel_h)
			var crop=frame_.get_region(Rect2i((frame_.get_width()-width)/2,0,width,frame_.get_height()))
			crop.convert(Image.FORMAT_RGB8)
			crop.resize(panel_w,panel_h,Image.INTERPOLATE_LANCZOS)
			strip.blit_rect(crop,Rect2i(0,0,panel_w,panel_h),Vector2i(10+key*(panel_w+10),10 if k==0 else 385))
	t.check(seen.size()==4,"all four profiles represented")
	t.check(strip.save_jpg(album+"/born_street.jpg",.965)==OK,"write visual comparison")
	end()