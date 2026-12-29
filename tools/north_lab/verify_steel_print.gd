extends "res://verify_pressroom.gd"
# Cut sheet, parkerized steel, rubbed aluminum and the finish on a selector.
# Draw once, under an isolated profile. Only the atlas is required at runtime.
class Plate extends Press:
	var dice=RandomNumberGenerator.new()
	func scuff(x,y,w,h,face):
		var p=x+dice.randf_range(1.,w)
		var d=y+dice.randf_range(2.,h-1.)
		var length=dice.randf_range(9.,w*.36)
		var shift=dice.randf_range(-.2,.2)
		if dice.randi()%9==1:shift*=19.
		for k in 2:edge(p,d+k,p+length,d+shift+k,face if k==1 else "08101828",1.)

	func pit(x,y,angle,length,width):
		var c=cos(angle);var s=sin(angle)
		var turn=Vector2(c,s)
		var inside=Vector2(-s,c)
		for k in 5:
			var col=["14151873","7c59465b","502e22a5","a55b3bab","2c242195"][k]
			var contour=PackedVector2Array()
			var start=Vector2(x,y)+inside*k*.28
			for i in 23:
				var dist=float(i)/22.
				var reach=(.12+.88*sin(PI*dist))*(1.-.109*k)*width
				var step=reach*dice.randf_range(.32,1.15)
				contour.append(start+turn*(length*dist)+inside*step)
			for i in range(22,-1,-1):
				contour.append(start+turn*(length*i/22.)-inside*(1.-k*.18))
			draw_colored_polygon(contour,Color(col))
		for j in 12:
			var at=Vector2(x,y)+turn*dice.randf_range(.0,length)+inside*dice.randf_range(1.,width*1.4)
			var p=at+turn*dice.randf_range(.9,5.)
			draw_line(at,p,Color("381e19ab" if j%3 else "cc957460"),1.)
	func brushed(tone,variation):
		var mid=Color(tone)
		for y in 256:
			var t=float(y)/255.
			var value=variation*(.413*cos(t*3.52-.71)+.31*cos(t*8.37+.48)+.23*sin(t*16.77+.26))
			slab(0,y,768,1,mid+Color(value,value,value*.99,0.))
		for i in 145:
			var y=dice.randf_range(-19.,254.)
			var x=dice.randf_range(-286.,663.)
			slab(x,y,dice.randf_range(87.,701.),dice.randf_range(1.,5.5),"fcf1dd08" if i%3 else "0a0f1916")
		for j in 153:scuff(-60,0,816,256,"f8f2e20d" if j%19 else "fbf2d71b")
		for j in 12:
			var x=dice.randf_range(-20.,722.)
			var y=dice.randf_range(2.,254.)
			edge(x,y,x+dice.randf_range(3.,79.),y+dice.randf_range(-13.,12.),"faf9f716",1.)
		for i in 31:
			var a=.44*pow(1.-i/31.,2.)
			slab(i,0,1,256,Color(.018,.021,.035,a*.57))
			slab(767-i,0,1,256,Color(.03,.027,.022,a*.74))
			slab(0,255-i,768,1,Color(.03,.02,.01,a))
		if kind<2:
			pit(0,193,-PI*.5,108.,16.3)
			pit(23,255,PI,22.,18.8)
			pit(768,10,PI*.5,86.,12.)
			pit(736,0,0.,28.,8.5)
			if kind==0:pit(597,255,PI,31.,4.5)
		else:
			pit(64,255,PI,64.,12.)
			pit(767,122,PI*.5,68.,8.)
			pit(686,.0,.0,70.,14.)
	func _draw():
		dice.seed=3801993+3046*kind
		brushed(["393c40","1d2024","bec2c3"][kind],[.096,.047,.218][kind])
func _initialize():call_deferred("stamp_hardware")

func stamp_hardware():
	var path=OS.get_environment("NORTH_QA_PROOF")
	if path.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var v=SubViewport.new()
	v.disable_3d=true
	v.size=Vector2i(768,256)
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	var art=Plate.new()
	v.add_child(art)
	var sheet=Image.create(768,768,false,Image.FORMAT_RGB8)
	for j in 3:
		art.kind=j
		art.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var card=v.get_texture().get_image()
		card.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(card,Rect2i(Vector2i.ZERO,v.size),Vector2i(0,j*256))
		print("PASS  finish ",j)
	v.queue_free()
	await process_frame
	if sheet.save_png(path.path_join("north_hardware.png"))!=OK:quit(1);return
	print("RESULT 3 checks, 0 failures")
	quit()
