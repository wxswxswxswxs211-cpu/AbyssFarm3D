extends SceneTree
# Offline. Keep each umbel rooted in the twig/leaf masks, with enough
# clearance at tile edges for the first three mip levels.
func _initialize():call_deferred("paint")

func flower(im,centre,size,rotation):
	var radius=ceili(size)
	for i in range(-radius,radius+1):
		for j in range(-radius,radius+1):
			var p=Vector2(i,j)/size
			var theta=p.angle()+rotation
			if p.length()>.793+.19*sin(5.*theta):continue
			var v=centre+Vector2i(i,j)
			var px=im.get_pixelv(v)
			var value=.41 if p.length()<.261 else .77+.093*sin(5.*theta)+.128*p.length()
			px.a=maxf(px.a,value)
			im.set_pixelv(v,px)

func paint():
	var src=Image.load_from_file(ProjectSettings.globalize_path("res://finishes/silverleaf.png"))
	var dst=Image.create(src.get_width(),src.get_height(),false,Image.FORMAT_RGBA8)
	var size=src.get_width()/2
	var rng=RandomNumberGenerator.new()
	rng.seed=345337
	for y in src.get_height():
		for x in src.get_width():
			var color=src.get_pixel(x,y)
			color.a=.0
			dst.set_pixel(x,y,color)
	var complete=true
	for i in 4:
		var offset=Vector2i(i%2,i/2)*size
		var occupied=[]
		for j in 1596:
			var p=offset+Vector2i(rng.randi_range(24,size-28),rng.randi_range(25,size-26))
			var px=dst.get_pixelv(p)
			if px.b<.58 or px.g<.27:continue
			var far=true
			for prior in occupied:
				if prior.distance_squared_to(p)<447:far=false;break
			if not far:continue
			occupied.append(p)
			var a=rng.randf()*TAU
			for k in 3:
				var shift=Vector2.from_angle(a+TAU*k/3.)*rng.randf_range(4.,9.)
				flower(dst,p+Vector2i(shift),rng.randf_range(5.,9.),a*.737+k*.64)
			if occupied.size()>=20+i*2:break
		print("UMBELS ",i," ",occupied.size())
		if occupied.size()<13:complete=false
	var ok=complete and dst.save_png(ProjectSettings.globalize_path("res://../proof/pome.png"))==OK
	print("PASS  blossom atlas" if ok else "FAIL  blossom atlas")
	print("RESULT 1 checks, ",0 if ok else 1," failures")
	quit(0 if ok else 1)
