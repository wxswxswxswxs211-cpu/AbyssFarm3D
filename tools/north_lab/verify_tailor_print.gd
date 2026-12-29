extends "res://verify_pressroom.gd"
# Sixteen separate tailor's swatches. The rendered plates ship with the
# game. Regenerate only from a disposable project with NORTH_QA_PROOF set.
class Print extends Press:
	var rng=RandomNumberGenerator.new()

	func seam(x,y,to,end,col="76664f",radius=2.):
		var a=Vector2(x,y)
		var b=Vector2(to,end)
		var unit=a.direction_to(b)
		var n=maxi(1,int(a.distance_to(b)/10.))
		for j in n:
			var p=a.lerp(b,float(j)/n)
			draw_line(p,p+unit*6.3,Color(col),radius,false)

	func canvas(t):
		slab(0,0,256,256,"eeebdf")
		# Bias-cut panels, restrained changes in thread direction. The fine
		# weave softens into one tone under minification.
		for j in 83:
			var x=rng.randi_range(-70,255)
			var y=rng.randi_range(-30,255)
			var length=rng.randi_range(31,104)
			var diag=(length*.16 if t==2 else -length*.53 if t==5 else 0.)
			if j%3 or t==5:edge(x,y,x+length,y+diag,"8f786410" if j%4 else "ffffff39",rng.randi_range(1,4))
			else:edge(x,y,x,y+length,"96846213",rng.randi_range(1,3))
		for k in 12:
			var y=rng.randf_range(-52.,249.)
			var s=rng.randf_range(20.,65.)
			var x=rng.randf_range(-99.,178.)
			var dy=rng.randf_range(-24.,18.)
			poly([x,y,x+s,y+dy-4,x+1.9*s,y+dy*.7,x+s,y+dy+4],"785f5012")
			edge(x+.36*s,y+dy*.45+3,x+s,y+dy+6,"ffffff26",3.)
		if t==5:
			for i in range(0,412,6):edge(0,i,256,i-136,"8b78620c",2.)
		if t==2:
			for i in 13:
				var y=rng.randf_range(-28.,228.)
				var x=rng.randf_range(24.,226.)
				var width=rng.randf_range(5.,19.)
				for j in 4:
					var dx=rng.randf_range(-24.,17.)
					var dy=rng.randf_range(6.,25.)
					edge(x,y,x+dx,y+dy,"8c6e521a",width)
					edge(x+1.,y,x+dx+1.,y+dy,"8c6e5222",1.)
					width*=.68;x+=dx;y+=dy
			return
		if t in [3,4]:
			var step_px=8 if t==4 else 6
			for i in range(0,256,step_px):
				slab(i,0,2,256,"82746053" if t==4 else "82746027")
				slab(i+2,0,2,256,"ffffff67")
			if t==3:
				for y in range(0,256,12):edge(0,y,256,y,"947e631a",3.)
				for i in [21,232]:
					slab(i,0,5,256,"85725e81");seam(i+3,0,i+3,256,"fffbdf",3.)
		elif t in [0,8,9,10]:
			var layers=3 if t in [8,10] else 1
			for i in layers:
				var y=[48.,156.,206.][i]
				var slope=-1. if i==1 else 1.
				poly([0,y-20,117,y+18*slope,256,y-5,256,y+21,120,y+18*slope+13.,0,y+1],"60514315" if i!=1 else "ffffff31")
				edge(0,y+4,114,y+24*slope,"836c5721",4.)
				edge(118,y+24*slope,255,y+12,"ffffff40",5.)
			if t==9:
				for y in [24.,220.]:
					slab(0,y,256,6,"773f257b")
					slab(0,y+6,256,2,"ffffde")
					seam(1.,y+11.,253.,y+11.,"90806d",2.)
			if t==10:
				for y in [54.,129.,204.]:
					slab(0,y-10,256,20,"a28a7155")
					slab(0,y-3,256,6,"66584166")
					slab(0,y+7,256,7,"fffad866")
					seam(4,y,256,y,"a89174")

	func stamp():
		if kind==12:
			slab(0,0,256,256,"ebc781")
			slab(18,18,220,220,"1d4547")
			slab(25,26,205,142,SEA)
			circle(161,79,28,"ffc15c")
			poly([25,118,78,58,106,96,142,117,173,87,231,131,231,166,25,166],"e3dcb8")
			poly([25,118,62,93,73,113,83,107,126,137,166,113,224,150,231,166,25,166],"183a40")
			gull(190,64,18,"142f34");gull(113,53,14,"142f34")
			middle(128,218,"СЕВЕР",42,"fff0bd")
		elif kind==13:
			slab(0,0,256,256,"e7d4b2")
			for x in [29,227]:seam(x,16,x,240,"816849",3.)
			middle(128,70,"БЕРЕГ",36,DEEP)
			slab(46,86,164,4,RUST)
			middle(128,151,"04",58,DEEP)
			middle(128,201,"ЛЁН  85",27,SEA)
		elif kind==14:
			slab(0,0,256,256,"d8ccaf")
			for y in [22,219]:slab(0,y,256,15,"87452f")
			middle(128,90,"ФП  7",43,DEEP)
			middle(128,131,"СМЕНА",23,SEA)
			for i in 3:
				circle(i*41+87,172,12,DEEP)
				circle(i*41+87,172,6,"e3dac2")
		else:
			slab(0,0,256,256,"cbb789")
			slab(15,15,226,226,"64392e")
			middle(128,189,"57",160,"e8dcaf")
			for i in [26,219]:slab(27,i,203,9,"ccaf81")

	func _draw():
		rng.seed=6071+kind*751
		if kind in [0,2,3,4,5,8,9,10]:canvas(kind)
		elif kind>=12:stamp()
		elif kind==6:
			slab(0,0,256,256,"dfdedb")
			for j in 2:
				slab(0,36+j*163,256,15,"645d5358")
				slab(0,41+j*163,256,8,"fcfbeb6f")
		elif kind==7:
			slab(0,0,256,256,"808281")
			for y in range(-10,256,43):
				for d in [1.,-1.]:
					var m=127+12*d
					var edge_=127+142*d
					poly([m,y,edge_,y+29,edge_,y+60,m,y+28],"efefec")
		elif kind==1:
			slab(0,0,256,256,"e6e5e2")
			for j in 46:
				var x=rng.randf_range(-128.,211.)
				var y=rng.randf_range(0.,256.)
				edge(x,y,x+rng.randf_range(21.,188.),y-rng.randf_range(0.,7.),"353d4510" if j%3 else "ffffff65",2.)
		elif kind==11:
			slab(0,0,256,256,"556972")
			poly([0,0,256,0,256,83,0,189],"7b9c9f")
			poly([0,81,153,0,226,0,0,129],"bad0c697")
			poly([0,152,256,43,256,57,0,167],"e7e1b99c")
			poly([0,202,57,177,150,169,256,114,256,256,0,256],"253541")

func _initialize():call_deferred("bake")

func bake():
	var path=OS.get_environment("NORTH_QA_PROOF")
	if path.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	var v=SubViewport.new()
	v.disable_3d=true
	v.size=Vector2i(256,256)
	v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(v)
	var art=Print.new()
	v.add_child(art)
	var page=Image.create(1024,1024,false,Image.FORMAT_RGB8)
	var depth=Image.create(1024,1024,false,Image.FORMAT_RGB8)
	var count=0
	for i in 16:
		art.kind=i
		art.queue_redraw()
		v.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var tile=v.get_texture().get_image()
		tile.convert(Image.FORMAT_RGB8)
		var start=Vector2i(i%4,i/4)*256
		page.blit_rect(tile,Rect2i(0,0,256,256),start)
		var rough=[.894,.386,.705,.911,.968,.864,.808,.906,.915,.898,.922,.196,.87,.84,.61,.73][i]
		var gain=[.47,.17,.82,.87,.66,.57,.31,1.29,.44,.51,.62,.105,.24,.22,.27,.29][i]
		for y in 256:
			for x in 256:
				var k=tile.get_pixel(x,y).g
				var dx=tile.get_pixel(maxi(x-1,0),y).g-tile.get_pixel(mini(x+1,255),y).g
				var dy=tile.get_pixel(x,mini(y+1,255)).g-tile.get_pixel(x,maxi(y-1,0)).g
				var normal=Vector3(dx*gain,dy*gain,1.).normalized()
				depth.set_pixel(start.x+x,start.y+y,Color(.5+.5*normal.x,.5+.5*normal.y,rough-.172*(k-.762)))
		if tile.get_used_rect().size==Vector2i(256,256):count+=1;print("PASS  cloth swatch ",i)
	for row in [[page,"tailor"],[depth,"tailor_nr"]]:
		if row[0].save_png(path.path_join(row[1]+".png"))==OK:count+=1;print("PASS  baked ",row[1])
	v.queue_free()
	await process_frame
	print("RESULT ",count," checks, ",18-count," failures")
	quit(0 if count==18 else 1)
